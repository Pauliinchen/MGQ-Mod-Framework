//----------------------------------------------------------------
//  ScreenNative.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Added the call that tells which window the player moves
//      Paulinchen  2026-12-03: Added the window class, stock brush and COM calls of the black window and the taskbar
//      Paulinchen  2026-11-18: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

namespace MGQParadox.ModFramework.Screen;

/// <summary>
/// The Windows functions that size and place the game's window, and those looked up at run time
/// that Windows before 10 or Wine may lack.
/// </summary>
internal static unsafe partial class ScreenNative
{
    /// <summary>The functions looked up so far by "library!name", 0 for one that is missing.</summary>
    private static readonly Dictionary<string, nint> Found = [];

    /// <summary>
    /// Looks a function up once, loading its library where it is not loaded yet.
    /// </summary>
    /// <param name="library">The library, such as "user32.dll".</param>
    /// <param name="name">The function's name.</param>
    /// <returns>Its address, 0 where the library or the function is missing.</returns>
    public static nint Function(string library, string name)
    {
        string key = library + "!" + name;
        if (!Found.TryGetValue(key, out nint address))
        {
            address = NativeLibrary.TryLoad(library, out nint module) && NativeLibrary.TryGetExport(module, name, out nint export) ? export : 0;
            Found[key] = address;
        }

        return address;
    }

    /// <summary>
    /// Finds the monitor a window is on.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="flags">Which monitor where it is on none, such as MONITOR_DEFAULTTONEAREST.</param>
    /// <returns>The monitor, 0 for none.</returns>
    [LibraryImport("user32.dll")]
    public static partial nint MonitorFromWindow(nint window, uint flags);

    /// <summary>
    /// Reads what a thread's windows do, such as which one is in Windows' move or size loop.
    /// </summary>
    /// <param name="thread">The thread, 0 for the one of the active window.</param>
    /// <param name="info">What it reads, its size set first.</param>
    /// <returns><see langword="true"/> when it read.</returns>
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool GetGUIThreadInfo(uint thread, ref GuiThreadInfo info);

    /// <summary>
    /// Reads a monitor's area and work area.
    /// </summary>
    /// <param name="monitor">The monitor.</param>
    /// <param name="info">What it reads, its size set first.</param>
    /// <returns><see langword="true"/> when it read.</returns>
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool GetMonitorInfoW(nint monitor, ref MonitorInfo info);

    /// <summary>
    /// Reads a window's inside.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="inside">Its inside, from 0,0.</param>
    /// <returns><see langword="true"/> when it read.</returns>
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool GetClientRect(nint window, out Rect inside);

    /// <summary>
    /// Reads a window's box on the screen.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="box">Its box.</param>
    /// <returns><see langword="true"/> when it read.</returns>
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool GetWindowRect(nint window, out Rect box);

    /// <summary>
    /// Tells whether a window is minimized.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <returns>Whether it is.</returns>
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool IsIconic(nint window);

    /// <summary>
    /// Tells whether a window shows.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <returns>Whether it does.</returns>
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool IsWindowVisible(nint window);

    /// <summary>
    /// Reads one of a window's values.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="index">Which value, such as GWL_STYLE.</param>
    /// <returns>The value.</returns>
    [LibraryImport("user32.dll")]
    public static partial int GetWindowLongW(nint window, int index);

    /// <summary>
    /// Replaces one of a window's values.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="index">Which value, such as GWL_STYLE.</param>
    /// <param name="value">The new value.</param>
    /// <returns>The value before.</returns>
    [LibraryImport("user32.dll")]
    public static partial int SetWindowLongW(nint window, int index, int value);

    /// <summary>
    /// Moves, sizes or orders a window.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="after">The window it goes behind, or HWND_TOPMOST and HWND_NOTOPMOST.</param>
    /// <param name="x">Its left edge.</param>
    /// <param name="y">Its top edge.</param>
    /// <param name="width">Its width.</param>
    /// <param name="height">Its height.</param>
    /// <param name="flags">What it leaves alone, such as SWP_NOACTIVATE.</param>
    /// <returns><see langword="true"/> when it took.</returns>
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool SetWindowPos(nint window, nint after, int x, int y, int width, int height, uint flags);

    /// <summary>
    /// Shows or hides a window.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="command">How, such as SW_HIDE.</param>
    /// <returns>Whether it showed before.</returns>
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool ShowWindow(nint window, int command);

    /// <summary>
    /// Reads a window's placement.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="placement">What it reads, its length set first.</param>
    /// <returns><see langword="true"/> when it read.</returns>
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool GetWindowPlacement(nint window, ref WindowPlacement placement);

    /// <summary>
    /// Sets a window's placement.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="placement">The placement.</param>
    /// <returns><see langword="true"/> when it took.</returns>
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool SetWindowPlacement(nint window, in WindowPlacement placement);

    /// <summary>
    /// Grows an inside by the frame of a style at the system's DPI.
    /// </summary>
    /// <param name="box">The inside, grown in place.</param>
    /// <param name="style">The window's style.</param>
    /// <param name="menu">Non-zero for a window with a menu bar.</param>
    /// <param name="extended">The window's extended style.</param>
    /// <returns>Non-zero when it took.</returns>
    [LibraryImport("user32.dll")]
    public static partial int AdjustWindowRectEx(ref Rect box, uint style, int menu, uint extended);

    /// <summary>
    /// Makes a window.
    /// </summary>
    /// <param name="extended">Its extended style.</param>
    /// <param name="className">Its class.</param>
    /// <param name="title">Its title.</param>
    /// <param name="style">Its style.</param>
    /// <param name="x">Its left edge.</param>
    /// <param name="y">Its top edge.</param>
    /// <param name="width">Its width.</param>
    /// <param name="height">Its height.</param>
    /// <param name="owner">The window that owns it.</param>
    /// <param name="menu">Its menu, 0 for none.</param>
    /// <param name="instance">The module it belongs to, 0 for this process.</param>
    /// <param name="parameter">What its creation is handed, 0 for nothing.</param>
    /// <returns>The window, 0 when it failed.</returns>
    [LibraryImport("user32.dll", StringMarshalling = StringMarshalling.Utf16)]
    public static partial nint CreateWindowExW(uint extended, string className, string title, uint style, int x, int y, int width, int height, nint owner, nint menu, nint instance, nint parameter);

    /// <summary>
    /// Registers a window class.
    /// </summary>
    /// <param name="windowClass">The class.</param>
    /// <returns>The class' atom, 0 when it failed.</returns>
    [LibraryImport("user32.dll")]
    public static partial ushort RegisterClassExW(in WindowClass windowClass);

    /// <summary>
    /// Loads one of Windows' own pointers.
    /// </summary>
    /// <param name="instance">0 for Windows' own pointers.</param>
    /// <param name="name">The pointer, such as IDC_ARROW.</param>
    /// <returns>The pointer, 0 when it failed.</returns>
    [LibraryImport("user32.dll")]
    public static partial nint LoadCursorW(nint instance, nint name);

    /// <summary>
    /// Gives a window a region outside which it is not there.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="region">The region, which the window owns afterwards.</param>
    /// <param name="redraw">Non-zero to draw the window anew.</param>
    /// <returns>Non-zero when it took.</returns>
    [LibraryImport("user32.dll")]
    public static partial int SetWindowRgn(nint window, nint region, int redraw);

    /// <summary>
    /// Queues a message for a window.
    /// </summary>
    /// <param name="window">The window.</param>
    /// <param name="message">The message.</param>
    /// <param name="wParam">The message's first value.</param>
    /// <param name="lParam">The message's second value.</param>
    /// <returns><see langword="true"/> when it was queued.</returns>
    [LibraryImport("user32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool PostMessageW(nint window, uint message, nint wParam, nint lParam);

    /// <summary>
    /// Gets one of Windows' stock brushes, pens or fonts, which are never deleted.
    /// </summary>
    /// <param name="kind">Which, such as BLACK_BRUSH.</param>
    /// <returns>The object, 0 when it failed.</returns>
    [LibraryImport("gdi32.dll")]
    public static partial nint GetStockObject(int kind);

    /// <summary>
    /// Makes a rectangular region.
    /// </summary>
    /// <param name="left">Its left edge.</param>
    /// <param name="top">Its top edge.</param>
    /// <param name="right">Its right edge.</param>
    /// <param name="bottom">Its bottom edge.</param>
    /// <returns>The region, 0 when it failed.</returns>
    [LibraryImport("gdi32.dll")]
    public static partial nint CreateRectRgn(int left, int top, int right, int bottom);

    /// <summary>
    /// Combines two regions into a third.
    /// </summary>
    /// <param name="into">The region that takes the result.</param>
    /// <param name="first">The first region.</param>
    /// <param name="second">The second region.</param>
    /// <param name="mode">How, such as RGN_DIFF.</param>
    /// <returns>The kind of the result, 0 for an error.</returns>
    [LibraryImport("gdi32.dll")]
    public static partial int CombineRgn(nint into, nint first, nint second, int mode);

    /// <summary>
    /// Frees a drawing object, such as a region.
    /// </summary>
    /// <param name="handle">The object.</param>
    /// <returns><see langword="true"/> when it was freed.</returns>
    [LibraryImport("gdi32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool DeleteObject(nint handle);

    /// <summary>
    /// Reads a key of an ini file.
    /// </summary>
    /// <param name="section">The section.</param>
    /// <param name="key">The key.</param>
    /// <param name="fallback">What it reads where the key is missing.</param>
    /// <param name="buffer">Where the value goes.</param>
    /// <param name="size">The buffer's length in characters.</param>
    /// <param name="file">The file.</param>
    /// <returns>The value's length.</returns>
    [LibraryImport("kernel32.dll", StringMarshalling = StringMarshalling.Utf16)]
    public static partial uint GetPrivateProfileStringW(string section, string key, string fallback, char* buffer, uint size, string file);

    /// <summary>
    /// Writes a key of an ini file, keeping the rest of the file as it is.
    /// </summary>
    /// <param name="section">The section.</param>
    /// <param name="key">The key.</param>
    /// <param name="value">The value.</param>
    /// <param name="file">The file.</param>
    /// <returns><see langword="true"/> when it was written.</returns>
    [LibraryImport("kernel32.dll", StringMarshalling = StringMarshalling.Utf16)]
    [return: MarshalAs(UnmanagedType.Bool)]
    public static partial bool WritePrivateProfileStringW(string section, string key, string value, string file);

    /// <summary>
    /// Gets the module of a name loaded in this process.
    /// </summary>
    /// <param name="name">The module's name, 0 for the game's own program.</param>
    /// <returns>The module, 0 when it is not loaded.</returns>
    [LibraryImport("kernel32.dll")]
    public static partial nint GetModuleHandleW(nint name);

    /// <summary>
    /// Readies COM on this thread.
    /// </summary>
    /// <param name="reserved">0.</param>
    /// <param name="mode">The threading, such as COINIT_APARTMENTTHREADED.</param>
    /// <returns>0 or 1 when COM is ready, RPC_E_CHANGED_MODE when the thread has it in another threading, which works as well.</returns>
    [LibraryImport("ole32.dll")]
    public static partial int CoInitializeEx(nint reserved, uint mode);

    /// <summary>
    /// Makes a COM object.
    /// </summary>
    /// <param name="classId">Its class.</param>
    /// <param name="outer">0 for none.</param>
    /// <param name="context">Where it runs, such as CLSCTX_INPROC_SERVER.</param>
    /// <param name="interfaceId">The interface asked for.</param>
    /// <param name="made">The interface.</param>
    /// <returns>0 when it was made.</returns>
    [LibraryImport("ole32.dll")]
    public static partial int CoCreateInstance(in Guid classId, nint outer, uint context, in Guid interfaceId, out nint made);

    /// <summary>
    /// A box by its edges, RECT.
    /// </summary>
    [StructLayout(LayoutKind.Sequential)]
    public struct Rect
    {
        /// <summary>Its left edge.</summary>
        public int Left;

        /// <summary>Its top edge.</summary>
        public int Top;

        /// <summary>Its right edge.</summary>
        public int Right;

        /// <summary>Its bottom edge.</summary>
        public int Bottom;

        /// <summary>
        /// Makes the edges of a box.
        /// </summary>
        /// <param name="box">The box.</param>
        /// <returns>Its edges.</returns>
        public static Rect Of(Box box) => new() { Left = box.X, Top = box.Y, Right = box.X + box.Width, Bottom = box.Y + box.Height };

        /// <summary>
        /// Makes the box of the edges.
        /// </summary>
        /// <returns>The box.</returns>
        public readonly Box ToBox() => new(Left, Top, Right - Left, Bottom - Top);
    }

    /// <summary>
    /// A monitor's area, work area and flags, MONITORINFO.
    /// </summary>
    [StructLayout(LayoutKind.Sequential)]
    public struct MonitorInfo
    {
        /// <summary>The structure's size.</summary>
        public uint Size;

        /// <summary>The monitor's area.</summary>
        public Rect Monitor;

        /// <summary>Its work area, without the taskbar.</summary>
        public Rect Work;

        /// <summary>Its flags, such as MONITORINFOF_PRIMARY.</summary>
        public uint Flags;
    }

    /// <summary>
    /// What a thread's windows do, GUITHREADINFO.
    /// </summary>
    [StructLayout(LayoutKind.Sequential)]
    public struct GuiThreadInfo
    {
        /// <summary>The structure's size.</summary>
        public uint Size;

        /// <summary>Its flags, such as GUI_INMOVESIZE.</summary>
        public uint Flags;

        /// <summary>The thread's active window.</summary>
        public nint Active;

        /// <summary>The window with the keyboard focus.</summary>
        public nint Focus;

        /// <summary>The window that holds the mouse.</summary>
        public nint Capture;

        /// <summary>The window whose menu is open.</summary>
        public nint MenuOwner;

        /// <summary>The window in the move or size loop.</summary>
        public nint MoveSize;

        /// <summary>The window with the caret.</summary>
        public nint Caret;

        /// <summary>The caret's box.</summary>
        public Rect CaretBox;
    }

    /// <summary>
    /// A window's placement, WINDOWPLACEMENT.
    /// </summary>
    [StructLayout(LayoutKind.Sequential)]
    public struct WindowPlacement
    {
        /// <summary>The structure's size.</summary>
        public uint Length;

        /// <summary>Its flags.</summary>
        public uint Flags;

        /// <summary>How the window shows, such as SW_SHOWMINNOACTIVE.</summary>
        public uint ShowCommand;

        /// <summary>The left edge of the window minimized.</summary>
        public int MinimizedX;

        /// <summary>The top edge of the window minimized.</summary>
        public int MinimizedY;

        /// <summary>The left edge of the window maximized.</summary>
        public int MaximizedX;

        /// <summary>The top edge of the window maximized.</summary>
        public int MaximizedY;

        /// <summary>The window's restored place, from the work area's top left.</summary>
        public Rect Normal;
    }

    /// <summary>
    /// A window class, WNDCLASSEXW.
    /// </summary>
    [StructLayout(LayoutKind.Sequential)]
    public struct WindowClass
    {
        /// <summary>The structure's size.</summary>
        public uint Size;

        /// <summary>The class' styles.</summary>
        public uint Style;

        /// <summary>The window procedure.</summary>
        public nint Procedure;

        /// <summary>The bytes kept with the class.</summary>
        public int ClassExtra;

        /// <summary>The bytes kept with each window.</summary>
        public int WindowExtra;

        /// <summary>The module the class belongs to.</summary>
        public nint Instance;

        /// <summary>The icon.</summary>
        public nint Icon;

        /// <summary>The pointer shown over its windows.</summary>
        public nint Cursor;

        /// <summary>The brush its windows are filled with.</summary>
        public nint Background;

        /// <summary>The menu's name.</summary>
        public nint MenuName;

        /// <summary>The class' name.</summary>
        public nint ClassName;

        /// <summary>The small icon.</summary>
        public nint SmallIcon;
    }
}
