//----------------------------------------------------------------
//  NativeMethods.cs
//
//  Changelog:
//      Paulinchen  2026-12-26: Added KeepFineTimer
//      Paulinchen  2026-11-14: Added ModuleContaining
//      Paulinchen  2026-11-07: Moved into the framework's project
//      Paulinchen  2026-10-28: Moved into the Mod Framework
//      Paulinchen  2026-10-08: Added WineVersion
//      Paulinchen  2026-09-28: Created
//
//----------------------------------------------------------------

using System.Runtime.InteropServices;

namespace MGQParadox.ModFramework.Runtime;

/// <summary>
/// The Windows functions a mod DLL needs to find itself and the system it runs on.
/// </summary>
public static unsafe partial class NativeMethods
{
    /// <summary>
    /// Looks the module up by an address inside it instead of by name.
    /// </summary>
    private const uint FromAddress = 0x4;

    /// <summary>
    /// Leaves the module's reference count alone, so nothing has to be released.
    /// </summary>
    private const uint UnchangedRefCount = 0x2;

    /// <summary>
    /// Longest path Windows returns.
    /// </summary>
    private const int MaxPathLength = 32_768;

    /// <summary>
    /// The handle that stands for the calling process.
    /// </summary>
    internal const nint CurrentProcess = -1;

    /// <summary>
    /// ProcessPowerThrottling, what SetProcessInformation sets.
    /// </summary>
    private const int PowerThrottling = 4;

    /// <summary>
    /// PROCESS_POWER_THROTTLING_CURRENT_VERSION, the version of the setting's values.
    /// </summary>
    private const uint PowerThrottlingVersion = 1;

    /// <summary>
    /// PROCESS_POWER_THROTTLING_IGNORE_TIMER_RESOLUTION, whether Windows may leave out the timer the process asked for.
    /// </summary>
    private const uint IgnoreTimerResolution = 0x4;

    /// <summary>
    /// Finds the file of the module that contains an address.
    /// </summary>
    /// <param name="address">An address inside the module, such as one of its functions.</param>
    /// <returns>The full path, or <see langword="null"/> when Windows cannot tell.</returns>
    public static string? FileOfModuleContaining(nint address)
    {
        if (!GetModuleHandleExW(FromAddress | UnchangedRefCount, address, out var module))
        {
            return null;
        }

        var buffer = new char[MaxPathLength];

        fixed (char* start = buffer)
        {
            var length = GetModuleFileNameW(module, start, (uint)buffer.Length);
            return length == 0 ? null : new string(start, 0, (int)length);
        }
    }

    /// <summary>
    /// Finds the module that contains an address.
    /// </summary>
    /// <param name="address">An address inside the module, such as one of its functions.</param>
    /// <returns>The module, 0 when Windows cannot tell.</returns>
    public static nint ModuleContaining(nint address) =>
        GetModuleHandleExW(FromAddress | UnchangedRefCount, address, out var module) ? module : 0;

    /// <summary>
    /// Reads the Wine version the game runs under, as Proton on Linux and the Steam Deck runs it.
    /// </summary>
    /// <returns>The version, or <see langword="null"/> on Windows.</returns>
    public static string? WineVersion()
    {
        var ntdll = GetModuleHandleW("ntdll.dll");
        var getVersion = ntdll == 0 ? 0 : GetProcAddress(ntdll, "wine_get_version");
        return getVersion == 0 ? null : Marshal.PtrToStringUTF8((nint)((delegate* unmanaged[Cdecl]<byte*>)getVersion)());
    }

    /// <summary>
    /// Asks Windows to keep to the fine timer the game asks for, even while its window is covered or minimized.
    /// </summary>
    /// <remarks>
    /// Windows 11 gives such a game waits of up to 16 ms in place of 1 ms, and its steps come unevenly.
    /// </remarks>
    /// <returns><see langword="true"/> when Windows took it; older versions refuse it and always keep to the timer.</returns>
    public static bool KeepFineTimer()
    {
        var set = (delegate* unmanaged[Stdcall]<nint, int, uint*, uint, int>)GetProcAddress(GetModuleHandleW("kernel32.dll"), "SetProcessInformation");
        var values = stackalloc uint[] { PowerThrottlingVersion, IgnoreTimerResolution, 0 };
        return set != null && set(CurrentProcess, PowerThrottling, values, 3 * sizeof(uint)) != 0;
    }

    /// <summary>
    /// Finds a loaded module.
    /// </summary>
    /// <param name="flags">How to look it up.</param>
    /// <param name="address">An address inside the module.</param>
    /// <param name="module">The module handle.</param>
    /// <returns><see langword="true"/> when the module was found.</returns>
    [LibraryImport("kernel32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    private static partial bool GetModuleHandleExW(uint flags, nint address, out nint module);

    /// <summary>
    /// Reads the file path of a loaded module.
    /// </summary>
    /// <param name="module">The module handle.</param>
    /// <param name="fileName">The buffer that receives the path.</param>
    /// <param name="size">The size of the buffer, in characters.</param>
    /// <returns>The length of the path, 0 when it failed.</returns>
    [LibraryImport("kernel32.dll")]
    private static partial uint GetModuleFileNameW(nint module, char* fileName, uint size);

    /// <summary>
    /// Finds a loaded module by name.
    /// </summary>
    /// <param name="moduleName">The module's file name.</param>
    /// <returns>The module handle, 0 when it is not loaded.</returns>
    [LibraryImport("kernel32.dll", StringMarshalling = StringMarshalling.Utf16)]
    private static partial nint GetModuleHandleW(string moduleName);

    /// <summary>
    /// Finds a function a module exports.
    /// </summary>
    /// <param name="module">The module handle.</param>
    /// <param name="procName">The function's name.</param>
    /// <returns>The function's address, 0 when the module does not export it.</returns>
    [LibraryImport("kernel32.dll", StringMarshalling = StringMarshalling.Utf8)]
    private static partial nint GetProcAddress(nint module, string procName);
}
