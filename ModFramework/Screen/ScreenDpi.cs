//----------------------------------------------------------------
//  ScreenDpi.cs
//
//  Changelog:
//      Paulinchen  2026-11-18: Created
//
//----------------------------------------------------------------

using System;
using System.Globalization;
using MGQParadox.ModFramework.Runtime;

namespace MGQParadox.ModFramework.Screen;

/// <summary>
/// The monitors' real pixels: Windows stretches the window of a program that knows nothing of
/// display scaling, such as this game, on a scaled monitor, and tells it smaller sizes. Each
/// function newer than Windows 7 is looked up at run time and has a fallback, since Windows before
/// 10 and Wine may lack it.
/// </summary>
internal static unsafe class ScreenDpi
{
    /// <summary>The DPI of a monitor at 100%.</summary>
    public const int Base = 96;

    /// <summary>DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2.</summary>
    private const nint PerMonitorContext = -4;

    /// <summary>shcore's PROCESS_PER_MONITOR_DPI_AWARE, before Windows 10's contexts.</summary>
    private const int ProcessPerMonitor = 2;

    /// <summary>GetDpiForMonitor's MDT_EFFECTIVE_DPI.</summary>
    private const int EffectiveDpi = 0;

    /// <summary>The user32 library.</summary>
    private const string User32 = "user32.dll";

    /// <summary>The shcore library, Windows 8.1 and later.</summary>
    private const string Shcore = "shcore.dll";

    /// <summary>The names of GetAwarenessFromDpiAwarenessContext's answers.</summary>
    private static readonly string[] AwarenessNames = ["unaware", "system aware", "per-monitor aware"];

    /// <summary>Whether the game takes the monitors' real pixels; <see langword="null"/> until it was asked to.</summary>
    private static bool? aware;

    /// <summary>
    /// Gets whether the game took the monitors' real pixels, without asking Windows for them.
    /// </summary>
    public static bool Aware => aware == true;

    /// <summary>
    /// Runs a function with this thread's calls of Windows in the monitors' real pixels.
    /// </summary>
    /// <typeparam name="T">What it answers.</typeparam>
    /// <param name="function">The function.</param>
    /// <returns>What it answers.</returns>
    public static T Real<T>(Func<T> function)
    {
        nint before = EnterReal();
        try
        {
            return function();
        }
        finally
        {
            LeaveReal(before);
        }
    }

    /// <summary>
    /// Makes the game take the monitors' real pixels, once: the process becomes per-monitor DPI
    /// aware, which its window, made before any script ran, follows.
    /// </summary>
    /// <remarks>
    /// Only once a size above 640x480 shows, so a game kept at 640x480 looks as before; Windows takes
    /// a process' awareness once and keeps it until the game ends.
    /// </remarks>
    /// <param name="window">The game's window.</param>
    /// <returns>Whether the window takes real pixels.</returns>
    public static bool MakeAware(nint window)
    {
        if (aware is bool known)
        {
            return known;
        }

        string? how = SetProcessAwareness();
        int? awareness = WindowAwareness(window);
        aware = awareness is int value ? value > 0 : how is not null;
        Log.Write(string.Create(CultureInfo.InvariantCulture,
            $"screen: the game's window is {(awareness is int named ? AwarenessNames[named] : "of unknown awareness")} now, "
            + $"{(how is null ? "Windows took no awareness" : "set " + how)}, at {OfWindow(window)} DPI"));
        return aware.Value;
    }

    /// <summary>
    /// Tells a window's DPI.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <returns>Its DPI, <see cref="Base"/> where Windows cannot tell.</returns>
    public static int OfWindow(nint window)
    {
        nint read = ScreenNative.Function(User32, "GetDpiForWindow");
        uint dpi = read == 0 || window == 0 ? 0 : ((delegate* unmanaged[Stdcall]<nint, uint>)read)(window);
        return dpi > 0 ? (int)dpi : Base;
    }

    /// <summary>
    /// Tells a monitor's DPI, its scaling times <see cref="Base"/>.
    /// </summary>
    /// <param name="monitor">The monitor.</param>
    /// <returns>Its DPI, <see cref="Base"/> where Windows cannot tell.</returns>
    public static int OfMonitor(nint monitor)
    {
        nint read = ScreenNative.Function(Shcore, "GetDpiForMonitor");
        if (read == 0)
        {
            return Base;
        }

        return Real(() =>
        {
            uint x = 0;
            uint y = 0;
            int result = ((delegate* unmanaged[Stdcall]<nint, int, uint*, uint*, int>)read)(monitor, EffectiveDpi, &x, &y);
            return result == 0 ? Math.Max((int)x, Base) : Base;
        });
    }

    /// <summary>
    /// Tells the width and height a frame of a style adds to a window's inside at a DPI, by
    /// AdjustWindowRectExForDpi, else by AdjustWindowRectEx at the system's DPI.
    /// </summary>
    /// <param name="dpi">The DPI the frame is drawn at.</param>
    /// <param name="style">The window's style.</param>
    /// <param name="extended">The window's extended style.</param>
    /// <returns>The width and height it adds.</returns>
    public static ScreenSize Frame(int dpi, uint style, uint extended)
    {
        var box = default(ScreenNative.Rect);
        nint forDpi = ScreenNative.Function(User32, "AdjustWindowRectExForDpi");
        if (forDpi != 0)
        {
            ((delegate* unmanaged[Stdcall]<ScreenNative.Rect*, uint, int, uint, uint, int>)forDpi)(&box, style, 0, extended, (uint)dpi);
        }
        else
        {
            ScreenNative.AdjustWindowRectEx(ref box, style, 0, extended);
        }

        return box.ToBox().Size;
    }

    /// <summary>
    /// Puts this thread's calls of Windows into the monitors' real pixels.
    /// </summary>
    /// <returns>The thread's awareness before, for <see cref="LeaveReal"/>; 0 where Windows cannot set it.</returns>
    private static nint EnterReal()
    {
        nint set = ScreenNative.Function(User32, "SetThreadDpiAwarenessContext");
        return set == 0 ? 0 : ((delegate* unmanaged[Stdcall]<nint, nint>)set)(PerMonitorContext);
    }

    /// <summary>
    /// Puts this thread's awareness back.
    /// </summary>
    /// <param name="before">What <see cref="EnterReal"/> answered.</param>
    private static void LeaveReal(nint before)
    {
        nint set = ScreenNative.Function(User32, "SetThreadDpiAwarenessContext");
        if (set != 0 && before != 0)
        {
            ((delegate* unmanaged[Stdcall]<nint, nint>)set)(before);
        }
    }

    /// <summary>
    /// Asks Windows to make the process per-monitor aware, by the newest way it knows.
    /// </summary>
    /// <returns>The way that took; <see langword="null"/> for none.</returns>
    private static string? SetProcessAwareness()
    {
        nint context = ScreenNative.Function(User32, "SetProcessDpiAwarenessContext");
        if (context != 0 && ((delegate* unmanaged[Stdcall]<nint, int>)context)(PerMonitorContext) != 0)
        {
            return "by SetProcessDpiAwarenessContext (per-monitor v2)";
        }

        nint process = ScreenNative.Function(Shcore, "SetProcessDpiAwareness");
        if (process != 0 && ((delegate* unmanaged[Stdcall]<int, int>)process)(ProcessPerMonitor) == 0)
        {
            return "by SetProcessDpiAwareness (per-monitor)";
        }

        nint legacy = ScreenNative.Function(User32, "SetProcessDPIAware");
        return legacy != 0 && ((delegate* unmanaged[Stdcall]<int>)legacy)() != 0 ? "by SetProcessDPIAware (system)" : null;
    }

    /// <summary>
    /// Tells a window's DPI awareness.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <returns>An index of <see cref="AwarenessNames"/>; <see langword="null"/> where Windows cannot tell.</returns>
    private static int? WindowAwareness(nint window)
    {
        nint context = ScreenNative.Function(User32, "GetWindowDpiAwarenessContext");
        nint awareness = ScreenNative.Function(User32, "GetAwarenessFromDpiAwarenessContext");
        if (context == 0 || awareness == 0 || window == 0)
        {
            return null;
        }

        int value = ((delegate* unmanaged[Stdcall]<nint, int>)awareness)(((delegate* unmanaged[Stdcall]<nint, nint>)context)(window));
        return value >= 0 && value < AwarenessNames.Length ? value : null;
    }
}
