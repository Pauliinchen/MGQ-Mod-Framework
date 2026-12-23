//----------------------------------------------------------------
//  ScreenWindow.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Kept the window where the player left it on a scaling change and where the engine's resize_screen moved it
//                            - Told the canvas of Fullscreen++'s window at the window's real pixels, up to the largest size offered
//                            - Measured and sized Fullscreen++'s window in the monitor's unscaled pixels once the game takes real pixels
//                            - Told the scripts when the window's monitor scaling changed under a canvas that follows the window
//                            - Told the canvas of Fullscreen++'s window without a largest size too
//      Paulinchen  2026-12-03: Painted the black window black and had the taskbar step behind fullscreen
//                            - Sized the canvas of fullscreen to its monitor without the Resolution cap
//      Paulinchen  2026-12-02: Showed the framework's fullscreen at 640x480 too and switched it by the engine's fullscreen command
//      Paulinchen  2026-11-18: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.Runtime.InteropServices;
using MGQParadox.ModFramework.Runtime;
using MGQParadox.ModFramework.Windows;

namespace MGQParadox.ModFramework.Screen;

/// <summary>
/// A monitor as the game's window sees it.
/// </summary>
/// <param name="Handle">The monitor.</param>
/// <param name="Area">Its whole area.</param>
/// <param name="Work">Its work area, without the taskbar.</param>
/// <param name="Primary">Whether it is the primary monitor.</param>
/// <param name="Dpi">Its DPI.</param>
internal sealed record MonitorSeen(nint Handle, Box Area, Box Work, bool Primary, int Dpi)
{
    /// <summary>
    /// Names the monitor for the log.
    /// </summary>
    /// <returns>Such as "the primary monitor 0,0 2560x1440 at 120 DPI".</returns>
    public override string ToString() => string.Create(CultureInfo.InvariantCulture, $"the {(Primary ? "primary" : "other")} monitor {Area} at {Dpi} DPI");
}

/// <summary>
/// The game's window: above 640x480 the framework sizes and places it, its inside the canvas
/// centered on its monitor or where the player left it, and in fullscreen at every size the canvas
/// centered on the whole monitor before a black window; the 640x480 window Fullscreen++ sizes,
/// measured on the monitor the window is on, and the framework keeps it there. Game.ini's Fullscreen++ section keeps whether the game
/// shows fullscreen. The scripts keep reading and setting Fullscreen++'s own state.
/// </summary>
internal static unsafe class ScreenWindow
{
    /// <summary>MonitorFromWindow's MONITOR_DEFAULTTONEAREST.</summary>
    private const uint Nearest = 2;

    /// <summary>MONITORINFO's flag of the primary monitor.</summary>
    private const uint PrimaryFlag = 1;

    /// <summary>SW_SHOWMINNOACTIVE: a placement keeps a minimized window minimized, without the focus.</summary>
    private const uint MinimizedQuiet = 7;

    /// <summary>GUITHREADINFO's GUI_INMOVESIZE: a window of the thread is in Windows' move or size loop.</summary>
    private const uint InMoveSize = 2;

    /// <summary>SW_HIDE.</summary>
    private const int Hidden = 0;

    /// <summary>GetWindowLong's GWL_STYLE.</summary>
    private const int StyleIndex = -16;

    /// <summary>GetWindowLong's GWL_EXSTYLE.</summary>
    private const int ExtendedStyleIndex = -20;

    /// <summary>The window's style with its title bar, as Fullscreen++'s show_borders sets it.</summary>
    private const uint Framed = 0x14CA0000;

    /// <summary>The window's style without a frame, as Fullscreen++'s hide_borders sets it.</summary>
    private const uint Frameless = 0x14000000;

    /// <summary>WS_CAPTION, the title bar <see cref="Framed"/> has.</summary>
    private const uint Caption = 0x00C00000;

    /// <summary>WS_POPUP, which the engine's own fullscreen gives the game's window until it leaves it.</summary>
    private const uint Popup = 0x80000000;

    /// <summary>SetWindowPos' HWND_NOTOPMOST.</summary>
    private const nint NotTopmost = -2;

    /// <summary>
    /// SetWindowPos' SWP_NOSIZE | SWP_NOMOVE | SWP_NOACTIVATE: the window keeps its place and the
    /// focus stays where it is.
    /// </summary>
    private const uint OrderOnly = 0x13;

    /// <summary>SetWindowPos' SWP_NOZORDER | SWP_NOACTIVATE: the window takes a place and a size alone.</summary>
    private const uint MoveQuiet = 0x14;

    /// <summary>
    /// SetWindowPos' SWP_NOSIZE | SWP_NOMOVE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED,
    /// after a change of the style.
    /// </summary>
    private const uint FrameOnly = 0x37;

    /// <summary>SetWindowPos' SWP_NOZORDER | SWP_NOACTIVATE | SWP_SHOWWINDOW.</summary>
    private const uint ShowQuiet = 0x54;

    /// <summary>The style of the black window around fullscreen's picture, WS_POPUP.</summary>
    private const uint BarsStyle = 0x80000000;

    /// <summary>
    /// Its extended style: never active and off the taskbar (WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE),
    /// not topmost.
    /// </summary>
    private const uint BarsExtendedStyle = 0x08000080;

    /// <summary>The class of the black window, which fills it with Windows' black brush.</summary>
    /// <remarks>
    /// The Static class' SS_BLACKRECT paints in the frame color, which is grey on Windows 10 and 11.
    /// </remarks>
    private const string BarsClass = "MGQ Framework fullscreen bars";

    /// <summary>GetStockObject's BLACK_BRUSH.</summary>
    private const int BlackBrush = 4;

    /// <summary>LoadCursorW's IDC_ARROW.</summary>
    private const int Arrow = 32512;

    /// <summary>CoInitializeEx's COINIT_APARTMENTTHREADED.</summary>
    private const uint ApartmentThreaded = 2;

    /// <summary>CoCreateInstance's CLSCTX_INPROC_SERVER.</summary>
    private const uint InProcess = 1;

    /// <summary>The place of ITaskbarList's HrInit in its table of functions.</summary>
    private const int TaskbarInitSlot = 3;

    /// <summary>The place of ITaskbarList2's MarkFullscreenWindow in its table of functions.</summary>
    private const int MarkFullscreenSlot = 8;

    /// <summary>CombineRgn's RGN_DIFF, which cuts the picture's place out of the black window.</summary>
    private const int RegionDiff = 4;

    /// <summary>CLSID_TaskbarList.</summary>
    private static readonly Guid TaskbarListClass = new("56FDF344-FD6D-11D0-958A-006097C9A090");

    /// <summary>IID_ITaskbarList2.</summary>
    private static readonly Guid TaskbarList2 = new("602D4995-B13A-429B-A66E-1935E44F4317");

    /// <summary>The section of Game.ini where Fullscreen++ keeps its settings.</summary>
    private const string IniSection = "Fullscreen++";

    /// <summary>The key of that section that keeps whether the game shows fullscreen, "1" or "0".</summary>
    private const string IniKey = "Fullscreen";

    /// <summary>
    /// The frames the window's title bar and frame added to its inside, by the window's DPI, kept
    /// for while it is minimized.
    /// </summary>
    /// <remarks>
    /// A minimized window moved onto a monitor at 96 DPI kept the 120 DPI it had, and shown there it
    /// kept the 35 pixels of title bar it had at 120 DPI, where Windows' frame at 96 DPI has 29.
    /// </remarks>
    private static readonly Dictionary<int, ScreenSize> FramesSeen = [];

    /// <summary>The game's window, 0 until found.</summary>
    private static nint window;

    /// <summary>Whether the framework sizes the window, above 640x480 and in fullscreen.</summary>
    private static bool own;

    /// <summary>Whether the window covers its monitor in the framework's fullscreen.</summary>
    private static bool full;

    /// <summary>The inside the window shows the canvas in while the framework sizes it.</summary>
    private static ScreenSize insideShown;

    /// <summary>
    /// The DPI of the window's monitor when the canvas last followed the window; <see langword="null"/>
    /// before it followed.
    /// </summary>
    private static int? followDpi;

    /// <summary>
    /// Whether the next placement keeps the window where the player left it, as its monitor's
    /// scaling changed.
    /// </summary>
    private static bool keepPlace;

    /// <summary>
    /// The window's box, in real pixels, before the engine's resize_screen; <see langword="null"/>
    /// outside it and once the window is back in its place.
    /// </summary>
    /// <remarks>
    /// The engine's resize_screen moves the window onto the primary monitor.
    /// </remarks>
    private static Box? held;

    /// <summary>
    /// The inside Fullscreen++ asked for at 640x480, in the pixels it is told; <see langword="null"/>
    /// before it asked.
    /// </summary>
    private static ScreenSize? asked;

    /// <summary>The inside Windows kept from the last size tried, which is tried only once.</summary>
    private static ScreenSize? tried;

    /// <summary>The window borders Fullscreen++ was last given.</summary>
    private static ScreenSize? bordersGiven;

    /// <summary>The black window of fullscreen, 0 before the first fullscreen.</summary>
    private static nint bars;

    /// <summary>The monitor the black window covers; <see langword="null"/> while it is hidden.</summary>
    private static Box? barsArea;

    /// <summary>The picture's place the black window leaves out.</summary>
    private static Box picture;

    /// <summary>The taskbar's ITaskbarList2, 0 before the first fullscreen or where Windows gave none.</summary>
    private static nint taskbar;

    /// <summary>Whether the taskbar was asked for already.</summary>
    private static bool taskbarAsked;

    /// <summary>Whether the taskbar takes the game's window for a fullscreen one.</summary>
    private static bool markedFull;

    /// <summary>
    /// Asks the scripts to switch the framework's fullscreen; <see langword="null"/> until they took
    /// the engine's fullscreen command.
    /// </summary>
    private static Action? switchAsked;

    /// <summary>The monitor and the sizes that fit last logged.</summary>
    private static string? fittingLogged;

    /// <summary>
    /// Gets whether the game runs where its window can be sized: Windows or Wine, not JoiPlay.
    /// </summary>
    public static bool OnWindows => OperatingSystem.IsWindows() && Platforms.Current != GamePlatform.JoiPlay;

    /// <summary>
    /// Gets Game.ini, as Fullscreen++ names it.
    /// </summary>
    private static string IniPath => ModFolder.GamePathOf("Game.ini");

    /// <summary>
    /// Lists the canvases whose window fits the work area of the monitor the game's window is on,
    /// in its real pixels.
    /// </summary>
    /// <param name="canvases">The canvases.</param>
    /// <returns>Those that fit, in their order; none without a monitor.</returns>
    public static List<ScreenSize> Fitting(IReadOnlyList<ScreenSize> canvases)
    {
        MonitorSeen? found = Monitor(true);
        List<ScreenSize> fitting = found is null ? [] : ScreenMath.Fitting(canvases, Frame(FrameDpi(found)), found.Work.Size);
        string seen = found is null ? "found no monitor of the game's window: no size fits" : $"on {found}, these sizes fit: {(fitting.Count == 0 ? "none" : string.Join(", ", fitting))}";
        if (seen != fittingLogged)
        {
            fittingLogged = seen;
            Log.Write("screen: " + seen);
        }

        return fitting;
    }

    /// <summary>
    /// Tells the canvas of fullscreen: the largest 4:3 size of the height of the monitor the window
    /// is on, in its real pixels.
    /// </summary>
    /// <returns>The canvas; <see langword="null"/> without a monitor above 640x480.</returns>
    public static ScreenSize? FullCanvas() => Monitor(true) is MonitorSeen found ? ScreenMath.FullCanvas(found.Area.Size) : null;

    /// <summary>
    /// Tells the canvas of Fullscreen++'s window at 640x480 at the window's real pixels: the inside
    /// it asks for as large as Windows shows it on the window's scaled monitor, the largest 4:3 size
    /// of it whose framed window fits the monitor's work area; the canvas is that inside up to the
    /// largest size the scripts offer, which the engine stretches over the rest.
    /// </summary>
    /// <param name="asked">The inside Fullscreen++ asks for, in the pixels it is told.</param>
    /// <param name="largest">The largest canvas the scripts offer; <see langword="null"/> for none.</param>
    /// <returns>The canvas and the inside; <see langword="null"/> when the inside is not above 640x480 or without a monitor.</returns>
    public static (ScreenSize Canvas, ScreenSize Inside)? FollowCanvas(ScreenSize asked, ScreenSize? largest)
    {
        if (Monitor(true) is not MonitorSeen found)
        {
            return null;
        }

        followDpi = found.Dpi;
        ScreenSize frame = Frame(FrameDpi(found));
        return ScreenMath.FollowCanvas(ScreenMath.Scaled(asked, found.Dpi), new ScreenSize(found.Work.Width - frame.Width, found.Work.Height - frame.Height), largest);
    }

    /// <summary>
    /// Shows a canvas above 640x480, in a window or in fullscreen: makes the game take real pixels,
    /// takes the window over the first time and sizes and places it.
    /// </summary>
    /// <param name="canvas">The canvas' width and height.</param>
    /// <param name="fullscreen">Whether the window covers its monitor.</param>
    /// <param name="back">Fullscreen++'s black window, hidden at the take-over; 0 for none.</param>
    /// <param name="inside">The window's inside in a window, which the engine stretches the canvas
    /// over; <see langword="null"/> for the canvas' own size.</param>
    /// <returns>Whether the window shows the canvas; false without the window or its monitor.</returns>
    public static bool Show(ScreenSize canvas, bool fullscreen, nint back, ScreenSize? inside = null)
    {
        nint handle = Window();
        if (handle == 0)
        {
            Log.Write($"screen: found no window of the game: refused to show {canvas}");
            return false;
        }

        ScreenDpi.MakeAware(handle);
        if (!own)
        {
            own = true;
            full = false;
            if (back != 0)
            {
                ScreenNative.ShowWindow(back, Hidden);
            }

            Log.Write($"screen: took the game's window {handle} over from Fullscreen++{(back != 0 ? ", its black window hidden" : "")}");
        }

        insideShown = fullscreen ? canvas : inside ?? canvas;
        return Fit(insideShown, fullscreen);
    }

    /// <summary>
    /// Hands the window back to Fullscreen++ as its framed window at 640x480, which Fullscreen++
    /// then sizes.
    /// </summary>
    public static void Release()
    {
        if (!own)
        {
            return;
        }

        HideBars();
        MarkFull(false);
        own = false;
        full = false;
        Restyle(Framed);
        Order(NotTopmost);
        Log.Write($"screen: handed the game's window {window} back to Fullscreen++ as a window");
    }

    /// <summary>
    /// Looks at the window, every 10 frames once the game takes real pixels, unless the engine's own
    /// fullscreen is on: while the canvas follows the window, tells once its monitor's scaling
    /// changed; in the framework's fullscreen shows the black window once the game's window shows;
    /// else keeps the inside at the one shown, or at the size Fullscreen++ asked for at 640x480 times
    /// the monitor's scaling.
    /// </summary>
    /// <param name="following">Whether the canvas follows Fullscreen++'s window.</param>
    /// <returns>The window's borders for Fullscreen++ where they changed, in the pixels it is told, and
    /// whether the canvas should follow the window anew.</returns>
    public static (ScreenSize? Borders, bool Refollow) Tick(bool following)
    {
        if (Window() == 0 || EngineFull())
        {
            return (null, false);
        }

        if (following && ScaleChanged())
        {
            return (null, true);
        }

        if (own)
        {
            if (full)
            {
                FollowMinimized();
            }
            else
            {
                KeepInside(insideShown);
            }

            return (null, false);
        }

        if (asked is ScreenSize size && ScreenDpi.Aware && Monitor(true) is MonitorSeen found
            && KeepInside(ScreenMath.Scaled(size, found.Dpi)) is ScreenSize frame && GiveBorders(ScreenMath.Told(frame, found.Dpi)))
        {
            return (ScreenMath.Told(frame, found.Dpi), false);
        }

        return (null, false);
    }

    /// <summary>
    /// Tells once that the window's monitor has another scaling than when the canvas last followed
    /// the window, as on a move onto another monitor, once the player let go of the window; the
    /// next placement keeps the window where the player left it.
    /// </summary>
    /// <returns>Whether it changed since.</returns>
    private static bool ScaleChanged()
    {
        if (followDpi is not int seen || Moving() || Monitor(true) is not MonitorSeen found || found.Dpi == seen)
        {
            return false;
        }

        Log.Write($"screen: the window's monitor went from {seen} to {found.Dpi} DPI under a canvas that follows the window");
        followDpi = found.Dpi;
        keepPlace = true;
        return true;
    }

    /// <summary>
    /// Tells whether the player moves or sizes the window now.
    /// </summary>
    /// <returns>Whether it is in Windows' move or size loop.</returns>
    private static bool Moving()
    {
        var info = new ScreenNative.GuiThreadInfo { Size = (uint)sizeof(ScreenNative.GuiThreadInfo) };
        return ScreenNative.GetGUIThreadInfo(0, ref info) && (info.Flags & InMoveSize) != 0 && info.MoveSize == window;
    }

    /// <summary>
    /// Sizes the window as Fullscreen++ asks at 640x480, without making it the active window: its
    /// inside the size asked, times the monitor's scaling once the game takes real pixels as Windows
    /// scales it before, with its borders placed on the work area of the monitor the window is on,
    /// see <see cref="Where"/>.
    /// </summary>
    /// <remarks>
    /// Fullscreen++ activates the window, which pulled a minimized game in front of what the player
    /// used at every size change, and centers it on the primary monitor.
    /// </remarks>
    /// <param name="size">The inside asked for.</param>
    /// <param name="borders">Fullscreen++'s window borders.</param>
    /// <returns>Whether it was placed; else Fullscreen++ sizes it itself.</returns>
    public static bool PlusPlace(ScreenSize size, ScreenSize borders)
    {
        asked = size;
        tried = null;
        bool keep = keepPlace;
        keepPlace = false;
        MonitorSeen? found = Monitor(false);
        if (found is null)
        {
            Log.Write($"screen: found no monitor of window {window}: Fullscreen++ sizes it to {size} itself");
            return false;
        }

        ScreenSize outer = ScreenDpi.Aware ? ScreenMath.Scaled(size, found.Dpi) + Frame(FrameDpi(found)) : size + borders;
        Box box = Place(Where(outer, found, keep), found);
        Order(NotTopmost);
        Log.Write($"screen: placed window {window} as Fullscreen++ sized it on {found}: {box}");
        return true;
    }

    /// <summary>
    /// Measures for Fullscreen++ on the monitor the window is on: the monitor, the work area for its
    /// window, and once the game takes real pixels the window's borders, all in the monitor's
    /// pixels without its scaling, as Windows tells them before, which <see cref="PlusPlace"/> and
    /// <see cref="FollowCanvas"/> scale.
    /// </summary>
    /// <remarks>
    /// Fullscreen++ measures the primary monitor once, and the borders at the DPI the window had
    /// then, which a move onto a monitor of another DPI changes.
    /// </remarks>
    /// <returns>The monitor and the borders, <see langword="null"/> before the game takes real pixels; <see langword="null"/> without a monitor.</returns>
    public static (MonitorSeen Monitor, ScreenSize? Borders)? PlusMeasure()
    {
        if (Monitor(false) is not MonitorSeen found)
        {
            return null;
        }

        if (!ScreenDpi.Aware)
        {
            return (found, null);
        }

        ScreenSize borders = ScreenMath.Told(Frame(FrameDpi(found)), found.Dpi);
        GiveBorders(borders);
        return (found with { Area = ScreenMath.Told(found.Area, found.Dpi), Work = ScreenMath.Told(found.Work, found.Dpi) }, borders);
    }

    /// <summary>
    /// Tells whether Game.ini keeps the game in fullscreen, as Fullscreen++ reads it at the start.
    /// </summary>
    /// <returns>Whether it does.</returns>
    public static bool FullRemembered()
    {
        char* buffer = stackalloc char[8];
        uint length = ScreenNative.GetPrivateProfileStringW(IniSection, IniKey, "0", buffer, 8, IniPath);
        return new string(buffer, 0, (int)length) == "1";
    }

    /// <summary>
    /// Has the engine's fullscreen command switch the framework's fullscreen from now on, see
    /// <see cref="SwitchForEngine"/>.
    /// </summary>
    /// <param name="ask">Asks the scripts to switch the framework's fullscreen.</param>
    public static void TakeFullscreen(Action ask)
    {
        switchAsked = ask;
        Log.Write("screen: the engine's fullscreen command switches the framework's fullscreen from now on");
    }

    /// <summary>
    /// Takes the engine's fullscreen command, by Alt+Enter or the key it is moved to, for the
    /// framework's fullscreen once the scripts took it, unless the engine's own fullscreen is on,
    /// which the command then leaves.
    /// </summary>
    /// <remarks>
    /// The engine's own fullscreen sends its frames past the drawing the framework and its mods hook.
    /// </remarks>
    /// <returns>Whether the framework's fullscreen switches in place of the engine's.</returns>
    public static bool SwitchForEngine()
    {
        if (switchAsked is null)
        {
            return false;
        }

        if (EngineFull())
        {
            Log.Write("screen: handed the engine its fullscreen command: its own fullscreen is on, which the command leaves");
            return false;
        }

        switchAsked();
        Log.Write("screen: held the engine's fullscreen command back: the framework's fullscreen switches in its place");
        return true;
    }

    /// <summary>
    /// Tells whether the engine's own fullscreen is on, by the game window's style.
    /// </summary>
    /// <returns>Whether it is.</returns>
    public static bool EngineFull()
    {
        nint handle = Window();
        return handle != 0 && ((uint)ScreenNative.GetWindowLongW(handle, StyleIndex) & Popup) != 0;
    }

    /// <summary>
    /// Finds the game's window once.
    /// </summary>
    /// <returns>The window, 0 while there is none.</returns>
    private static nint Window()
    {
        if (window == 0)
        {
            window = GameWindowFinder.Find();
        }

        return window;
    }

    /// <summary>
    /// Tells whether the game's window is minimized.
    /// </summary>
    /// <returns>Whether it is.</returns>
    private static bool Minimized() => ScreenNative.IsIconic(Window());

    /// <summary>
    /// Tells the monitor the game's window is on, or nearest to, the window put back first where
    /// the engine's resize_screen moved it.
    /// </summary>
    /// <param name="real">Whether in the monitor's real pixels, else in those Windows tells the game,
    /// which differ on a scaled monitor until the game takes real pixels.</param>
    /// <returns>The monitor; <see langword="null"/> when Windows tells none.</returns>
    private static MonitorSeen? Monitor(bool real)
    {
        nint handle = Window();
        if (handle == 0)
        {
            return null;
        }

        PutBack();
        return real ? ScreenDpi.Real(() => MonitorOf(handle)) : MonitorOf(handle);
    }

    /// <summary>
    /// Reads the monitor a window is on.
    /// </summary>
    /// <param name="handle">The window.</param>
    /// <returns>The monitor; <see langword="null"/> when Windows tells none.</returns>
    private static MonitorSeen? MonitorOf(nint handle)
    {
        nint monitor = ScreenNative.MonitorFromWindow(handle, Nearest);
        var info = new ScreenNative.MonitorInfo { Size = (uint)sizeof(ScreenNative.MonitorInfo) };
        return monitor != 0 && ScreenNative.GetMonitorInfoW(monitor, ref info)
            ? new MonitorSeen(monitor, info.Monitor.ToBox(), info.Work.ToBox(), (info.Flags & PrimaryFlag) != 0, ScreenDpi.OfMonitor(monitor))
            : null;
    }

    /// <summary>
    /// Tells the DPI the window's frame is drawn at: the window's own once the game takes real
    /// pixels, else its monitor's.
    /// </summary>
    /// <param name="found">The window's monitor.</param>
    /// <returns>The DPI.</returns>
    private static int FrameDpi(MonitorSeen found) => ScreenDpi.Aware ? ScreenDpi.OfWindow(Window()) : found.Dpi;

    /// <summary>
    /// Tells the width and height the title bar and frame add to the window's inside: as the
    /// window showed them at a DPI, else Windows' frame at that DPI.
    /// </summary>
    /// <param name="dpi">The DPI the frame is drawn at.</param>
    /// <returns>The width and height.</returns>
    private static ScreenSize Frame(int dpi)
    {
        ShownFrame();
        return FramesSeen.TryGetValue(dpi, out ScreenSize frame)
            ? frame
            : ScreenDpi.Frame(dpi, Framed, (uint)ScreenNative.GetWindowLongW(Window(), ExtendedStyleIndex));
    }

    /// <summary>
    /// Keeps the frame the shown window shows with its title bar once the game takes real pixels.
    /// </summary>
    private static void ShownFrame()
    {
        if (!ScreenDpi.Aware || Minimized() || ((uint)ScreenNative.GetWindowLongW(Window(), StyleIndex) & Caption) != Caption)
        {
            return;
        }

        (ScreenSize inside, Box box) = Rects();
        SeeFrame(inside, box);
    }

    /// <summary>
    /// Reads the shown window's inside and its box on the screen, in real pixels.
    /// </summary>
    /// <returns>The inside's width and height and the window's box.</returns>
    private static (ScreenSize Inside, Box Box) Rects()
    {
        nint handle = Window();
        return ScreenDpi.Real(() =>
        {
            ScreenNative.GetClientRect(handle, out ScreenNative.Rect inside);
            ScreenNative.GetWindowRect(handle, out ScreenNative.Rect box);
            return (inside.ToBox().Size, box.ToBox());
        });
    }

    /// <summary>
    /// Keeps the width and height a window's title bar and frame add to its inside, by the
    /// window's DPI, unless the window has drawn no frame yet.
    /// </summary>
    /// <param name="inside">The inside's width and height.</param>
    /// <param name="box">The window's box.</param>
    /// <returns>The width and height the frame adds.</returns>
    private static ScreenSize SeeFrame(ScreenSize inside, Box box)
    {
        var frame = new ScreenSize(box.Width - inside.Width, box.Height - inside.Height);
        if (!inside.Empty && frame.Width > 0 && frame.Height > 0)
        {
            FramesSeen[ScreenDpi.OfWindow(Window())] = frame;
        }

        return frame;
    }

    /// <summary>
    /// Sizes and places the window for a canvas: its inside the canvas, placed on the work area of
    /// its monitor with its title bar, see <see cref="Where"/>, or without a frame centered on the
    /// whole monitor inside the black window that covers the rest of it, the taskbar told to step
    /// behind it. Neither is topmost.
    /// </summary>
    /// <remarks>
    /// The engine stops its frames while another program is active or the game is minimized, so
    /// nothing could take a topmost window down then.
    /// </remarks>
    /// <param name="canvas">The canvas' width and height.</param>
    /// <param name="fullscreen">Whether the window covers its monitor.</param>
    /// <returns>Whether it found the window's monitor.</returns>
    private static bool Fit(ScreenSize canvas, bool fullscreen)
    {
        bool keep = keepPlace;
        keepPlace = false;
        MonitorSeen? found = Monitor(true);
        if (found is null)
        {
            Log.Write($"screen: found no monitor of window {window}: it keeps its place");
            return false;
        }

        Box box;
        if (fullscreen)
        {
            Restyle(Frameless);
            box = ScreenDpi.Real(() => Place(ScreenMath.Centered(canvas, found.Area), found));
            ScreenDpi.Real(() => ShowBars(found.Area, box));
            MarkFull(true);
        }
        else
        {
            HideBars();
            MarkFull(false);
            Restyle(Framed);
            ScreenSize outer = canvas + Frame(FrameDpi(found));
            box = ScreenDpi.Real(() => Place(Where(outer, found, keep), found));
        }

        Order(NotTopmost);
        full = fullscreen;
        tried = null;
        Log.Write($"screen: {(fullscreen ? "covered" : "placed the window on")} {found}{(fullscreen ? " in fullscreen" : "")}: "
            + $"window {window} at {box}, its inside {canvas}, at {ScreenDpi.OfWindow(window)} DPI");
        Remember(fullscreen);
        return true;
    }

    /// <summary>
    /// Tells where the window goes at a size on its monitor's work area: where the player left it
    /// after its monitor's scaling changed, its middle kept and moved onto the work area as far as
    /// needed, else centered on the work area.
    /// </summary>
    /// <remarks>
    /// Reads the window's box in the pixels the calling thread takes, as the work area was read.
    /// </remarks>
    /// <param name="outer">The window's width and height with its frame.</param>
    /// <param name="found">The window's monitor.</param>
    /// <param name="keep">Whether the window stays where the player left it.</param>
    /// <returns>The window's box.</returns>
    private static Box Where(ScreenSize outer, MonitorSeen found, bool keep) =>
        keep && !Minimized() && ScreenNative.GetWindowRect(window, out ScreenNative.Rect now)
            ? ScreenMath.Within(ScreenMath.Around(now.ToBox(), outer), found.Work)
            : ScreenMath.Centered(outer, found.Work);

    /// <summary>
    /// Keeps the window's place through the engine's resize_screen, which sizes the window for the
    /// screen: notes its box before, and after puts the window back in its place where the engine
    /// moved it, unless a read of its monitor did so meanwhile.
    /// </summary>
    /// <param name="before">Whether the engine's resize_screen comes next, else it is done.</param>
    public static void Hold(bool before)
    {
        if (!before)
        {
            PutBack();
            return;
        }

        held = null;
        if (Window() == 0)
        {
            return;
        }

        if (Minimized())
        {
            Log.Write($"screen: noted no place of window {window} before the engine's resize_screen: it is minimized");
            return;
        }

        held = Rects().Box;
    }

    /// <summary>
    /// Puts the window back in the place it had before the engine's resize_screen, once: its middle
    /// there at the size the engine gave it.
    /// </summary>
    private static void PutBack()
    {
        if (held is not Box before)
        {
            return;
        }

        held = null;
        Box moved = Rects().Box;
        Box back = ScreenMath.Around(before, moved.Size);
        if (moved == back)
        {
            return;
        }

        ScreenDpi.Real(() => ScreenNative.SetWindowPos(window, 0, back.X, back.Y, back.Width, back.Height, MoveQuiet));
        Log.Write($"screen: put window {window} back at {back}: the engine's resize_screen moved it from {before} to {moved}");
    }

    /// <summary>
    /// Keeps whether the game shows fullscreen in Game.ini where it changed, as Fullscreen++ writes
    /// it, so 640x480 and the next start show the same.
    /// </summary>
    /// <param name="fullscreen">Whether the game shows fullscreen.</param>
    private static void Remember(bool fullscreen)
    {
        if (FullRemembered() == fullscreen)
        {
            return;
        }

        string value = fullscreen ? "1" : "0";
        bool written = ScreenNative.WritePrivateProfileStringW(IniSection, IniKey, value, IniPath);
        Log.Write($"screen: {(written ? "wrote" : "could not write")} {IniKey}={value} into Game.ini's {IniSection} section");
    }

    /// <summary>
    /// Puts the window at a box, its restored place while it is minimized, without the focus.
    /// </summary>
    /// <param name="box">The box.</param>
    /// <param name="on">The monitor the box lies on.</param>
    /// <returns>The box.</returns>
    private static Box Place(Box box, MonitorSeen on)
    {
        if (Minimized())
        {
            SetPlacement(window, box, MinimizedQuiet, on);
        }
        else
        {
            ScreenNative.SetWindowPos(window, 0, box.X, box.Y, box.Width, box.Height, MoveQuiet);
        }

        return box;
    }

    /// <summary>
    /// Puts a window's restored place at a box through its placement, showing it as asked.
    /// </summary>
    /// <remarks>
    /// A minimized window ignores SetWindowPos; a placement counts from the work area of the box's
    /// monitor.
    /// </remarks>
    /// <param name="handle">The window.</param>
    /// <param name="box">The box on the screen.</param>
    /// <param name="show">The show command, such as <see cref="MinimizedQuiet"/>.</param>
    /// <param name="on">The monitor the box lies on.</param>
    private static void SetPlacement(nint handle, Box box, uint show, MonitorSeen on)
    {
        var placement = new ScreenNative.WindowPlacement { Length = (uint)sizeof(ScreenNative.WindowPlacement) };
        ScreenNative.GetWindowPlacement(handle, ref placement);
        placement.Flags = 0;
        placement.ShowCommand = show;
        placement.Normal = ScreenNative.Rect.Of(box with { X = box.X - on.Work.X + on.Area.X, Y = box.Y - on.Work.Y + on.Area.Y });
        ScreenNative.SetWindowPlacement(handle, in placement);
    }

    /// <summary>
    /// Gives the window a style, its frame drawn anew.
    /// </summary>
    /// <param name="style">The style.</param>
    private static void Restyle(uint style)
    {
        ScreenNative.SetWindowLongW(window, StyleIndex, (int)style);
        ScreenNative.SetWindowPos(window, 0, 0, 0, 0, 0, FrameOnly);
    }

    /// <summary>
    /// Puts the window into the topmost windows or out of them, without taking the focus.
    /// </summary>
    /// <param name="order">The order.</param>
    private static void Order(nint order) => ScreenNative.SetWindowPos(window, order, 0, 0, 0, 0, OrderOnly);

    /// <summary>
    /// Puts the black window over a monitor with a hole where the picture lies, shown unless the
    /// game's window is minimized.
    /// </summary>
    /// <remarks>
    /// It is owned by the game's window, so Windows hides it while the game is minimized, when the
    /// engine runs no frames to hide it, and keeps it directly in front of the game's window, hence
    /// the hole.
    /// </remarks>
    /// <param name="area">The monitor.</param>
    /// <param name="shown">The game's window on it.</param>
    /// <returns>Whether the black window is there.</returns>
    private static bool ShowBars(Box area, Box shown)
    {
        if (bars == 0)
        {
            bars = MakeBars();
        }

        if (bars == 0)
        {
            Log.Write("screen: could not make the black window of fullscreen");
            return false;
        }

        barsArea = area;
        picture = shown;
        ScreenNative.SetWindowPos(bars, 0, area.X, area.Y, area.Width, area.Height, Minimized() ? MoveQuiet : ShowQuiet);
        CutHole(area, shown);
        return true;
    }

    /// <summary>
    /// Registers the black window's class and makes the black window, owned by the game's window.
    /// </summary>
    /// <returns>The black window, 0 when it failed.</returns>
    private static nint MakeBars()
    {
        nint program = ScreenNative.GetModuleHandleW(0);
        nint name = Marshal.StringToHGlobalUni(BarsClass);
        try
        {
            var barsClass = new ScreenNative.WindowClass
            {
                Size = (uint)sizeof(ScreenNative.WindowClass),
                Procedure = ScreenNative.Function("user32.dll", "DefWindowProcW"),
                Instance = program,
                Cursor = ScreenNative.LoadCursorW(0, Arrow),
                Background = ScreenNative.GetStockObject(BlackBrush),
                ClassName = name,
            };
            if (barsClass.Procedure == 0 || ScreenNative.RegisterClassExW(in barsClass) == 0)
            {
                Log.Write("screen: could not register the class of the black window of fullscreen");
                return 0;
            }
        }
        finally
        {
            Marshal.FreeHGlobal(name);
        }

        return ScreenNative.CreateWindowExW(BarsExtendedStyle, BarsClass, "", BarsStyle, 0, 0, 0, 0, window, 0, program, 0);
    }

    /// <summary>
    /// Tells the taskbar whether the game's window is a fullscreen one, which the taskbar steps
    /// behind while the game is the active program, where that changed.
    /// </summary>
    /// <remarks>
    /// Windows hides the taskbar on its own only for an active window that covers the whole
    /// monitor, and the game's window covers only the picture.
    /// </remarks>
    /// <param name="on">Whether the window is a fullscreen one.</param>
    private static void MarkFull(bool on)
    {
        if (on == markedFull)
        {
            return;
        }

        nint list = Taskbar();
        if (list == 0)
        {
            return;
        }

        void** functions = *(void***)list;
        int result = ((delegate* unmanaged[Stdcall]<nint, nint, int, int>)functions[MarkFullscreenSlot])(list, window, on ? 1 : 0);
        markedFull = on && result == 0;
        Log.Write($"screen: {(result == 0 ? "told" : "could not tell")} the taskbar that window {window} {(on ? "is" : "is no longer")} a fullscreen one");
    }

    /// <summary>
    /// Gets the taskbar's ITaskbarList2 once.
    /// </summary>
    /// <returns>The interface, 0 where Windows gave none.</returns>
    private static nint Taskbar()
    {
        if (taskbarAsked)
        {
            return taskbar;
        }

        taskbarAsked = true;
        ScreenNative.CoInitializeEx(0, ApartmentThreaded);
        if (ScreenNative.CoCreateInstance(in TaskbarListClass, 0, InProcess, in TaskbarList2, out nint made) != 0 || made == 0)
        {
            Log.Write("screen: found no taskbar list: the taskbar may stay in front of fullscreen");
            return 0;
        }

        void** functions = *(void***)made;
        if (((delegate* unmanaged[Stdcall]<nint, int>)functions[TaskbarInitSlot])(made) != 0)
        {
            Log.Write("screen: could not ready the taskbar list: the taskbar may stay in front of fullscreen");
            return 0;
        }

        taskbar = made;
        return taskbar;
    }

    /// <summary>
    /// Cuts the picture's place out of the black window, so the game's window behind it shows there
    /// and takes the pointer.
    /// </summary>
    /// <param name="area">The black window's place.</param>
    /// <param name="shown">The picture's place.</param>
    private static void CutHole(Box area, Box shown)
    {
        nint region = ScreenNative.CreateRectRgn(0, 0, area.Width, area.Height);
        int left = shown.X - area.X;
        int top = shown.Y - area.Y;
        nint hole = ScreenNative.CreateRectRgn(left, top, left + shown.Width, top + shown.Height);
        ScreenNative.CombineRgn(region, region, hole, RegionDiff);
        ScreenNative.DeleteObject(hole);
        if (ScreenNative.SetWindowRgn(bars, region, 1) != 0)
        {
            return;
        }

        ScreenNative.DeleteObject(region);
        Log.Write("screen: could not cut the picture's place out of the black window of fullscreen");
    }

    /// <summary>
    /// Hides the black window.
    /// </summary>
    private static void HideBars()
    {
        barsArea = null;
        if (bars != 0 && ScreenNative.IsWindowVisible(bars))
        {
            ScreenNative.ShowWindow(bars, Hidden);
        }
    }

    /// <summary>
    /// Shows the black window of fullscreen once the game's window shows without it, as when it was
    /// minimized as fullscreen began.
    /// </summary>
    private static void FollowMinimized()
    {
        if (Minimized() || barsArea is not Box area || ScreenNative.IsWindowVisible(bars))
        {
            return;
        }

        ScreenDpi.Real(() => ShowBars(area, picture));
        Log.Write("screen: showed the black window of fullscreen: the game's window shows again");
    }

    /// <summary>
    /// Keeps the frame the shown window shows and sizes the window anew by it, its middle kept,
    /// once its inside differs from the size it should have, as when it came onto a monitor of
    /// another DPI.
    /// </summary>
    /// <remarks>
    /// The engine stretches the canvas over the window's inside, so a few pixels more would blur the
    /// picture; an inside Windows keeps from the size asked is tried once.
    /// </remarks>
    /// <param name="wanted">The inside's width and height.</param>
    /// <returns>The frame the window was sized by; <see langword="null"/> when it was not sized.</returns>
    private static ScreenSize? KeepInside(ScreenSize wanted)
    {
        if (Minimized())
        {
            return null;
        }

        (ScreenSize inside, Box box) = Rects();
        if (inside.Empty)
        {
            return null;
        }

        ScreenSize frame = SeeFrame(inside, box);
        if (inside == wanted)
        {
            tried = null;
            return null;
        }

        if (inside == tried)
        {
            return null;
        }

        tried = inside;
        Box kept = ScreenMath.Around(box, wanted + frame);
        ScreenDpi.Real(() => ScreenNative.SetWindowPos(window, 0, kept.X, kept.Y, kept.Width, kept.Height, MoveQuiet));
        Log.Write($"screen: sized window {window} anew at {ScreenDpi.OfWindow(window)} DPI by its frame of {frame}: its inside was {inside}, not {wanted}");
        return frame;
    }

    /// <summary>
    /// Notes the window borders Fullscreen++ is given, which its F6 sizes the window by.
    /// </summary>
    /// <param name="frame">The width and height the title bar and frame add.</param>
    /// <returns>Whether they differ from the borders it was last given.</returns>
    private static bool GiveBorders(ScreenSize frame)
    {
        if (bordersGiven == frame)
        {
            return false;
        }

        Log.Write($"screen: Fullscreen++'s window borders are {frame} now{(bordersGiven is ScreenSize before ? $", {before} before" : "")}");
        bordersGiven = frame;
        return true;
    }
}
