//----------------------------------------------------------------
//  KeyCheckTakeOver.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Replaced any function in the engine's import table for other callers
//      Paulinchen  2026-11-18: Shared the functions that change code in memory with the patch of the screen size
//      Paulinchen  2026-11-15: Took over a function that starts with a jump through an address by repeating that jump in its stub
//      Paulinchen  2026-11-14: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using MGQParadox.ModFramework.Runtime;

namespace MGQParadox.ModFramework.Windows;

/// <summary>
/// Puts an answer of the framework's own in place of one of user32.dll's key checks for the calls of
/// the engine, RGSS301.dll: first in the slots of the engine's import table in memory that hold the
/// function's address, found by their value after the engine unpacked itself; else by a jump at the
/// function's start, a hot-patch start or a jump through an address, whose answers change only for
/// calls from the engine. Every other caller gets the real answer.
/// </summary>
/// <remarks>
/// RGSS301.dll is packed, so its import table on disk names none of these functions and the one in
/// memory is found by its values; on current Windows user32.dll's GetKeyboardState is only a jump
/// through an address into win32u.dll. Only a 32-bit process is taken over, as the stub's code is x86.
/// </remarks>
internal static unsafe partial class KeyCheckTakeOver
{
    /// <summary>
    /// The engine's DLL, found by name when the game window's procedure lies in no RGSS DLL.
    /// </summary>
    internal const string EngineFile = "RGSS301.dll";

    /// <summary>
    /// The DLL of the key checks.
    /// </summary>
    private const string KeyLibrary = "user32.dll";

    /// <summary>
    /// Where in a stub the instruction that goes on to the function lies, see <see cref="Stub"/>.
    /// </summary>
    internal const int OnwardAt = 22;

    /// <summary>
    /// How many bytes an absolute indirect jump takes: jmp [address].
    /// </summary>
    private const int IndirectJumpSize = 6;

    /// <summary>
    /// The room each stub gets in the stubs' page.
    /// </summary>
    private const int StubRoom = 32;

    /// <summary>
    /// The bytes of a hot-patch start: mov edi, edi.
    /// </summary>
    private const ushort HotPatchStart = 0xFF8B;

    /// <summary>
    /// A short jump 5 bytes back, over mov edi, edi.
    /// </summary>
    private const ushort JumpBack = 0xF9EB;

    /// <summary>
    /// The first byte of a near jump.
    /// </summary>
    private const byte NearJump = 0xE9;

    /// <summary>
    /// The first byte of a short jump.
    /// </summary>
    private const byte ShortJump = 0xEB;

    /// <summary>
    /// The first two bytes of an absolute indirect jump, jmp [address].
    /// </summary>
    private const ushort IndirectJumpStart = 0x25FF;

    /// <summary>
    /// The filler bytes a hot-patch start has before it: int3 and nop.
    /// </summary>
    private const byte Int3 = 0xCC;

    /// <summary>
    /// A nop, the other filler.
    /// </summary>
    private const byte Nop = 0x90;

    /// <summary>
    /// MEM_COMMIT, memory in use.
    /// </summary>
    private const uint Committed = 0x1000;

    /// <summary>
    /// MEM_COMMIT and MEM_RESERVE, for a new page.
    /// </summary>
    private const uint CommitAndReserve = 0x3000;

    /// <summary>
    /// The protections that let a page be read.
    /// </summary>
    private const uint Readable = 0x02 | 0x04 | 0x08 | 0x20 | 0x40 | 0x80;

    /// <summary>
    /// The protections that let a page run code.
    /// </summary>
    private const uint Runnable = 0x10 | 0x20 | 0x40 | 0x80;

    /// <summary>
    /// PAGE_GUARD, a page that must not be touched.
    /// </summary>
    private const uint Guarded = 0x100;

    /// <summary>
    /// PAGE_READWRITE.
    /// </summary>
    private const uint ReadWrite = 0x04;

    /// <summary>
    /// PAGE_EXECUTE_READ.
    /// </summary>
    private const uint ExecuteRead = 0x20;

    /// <summary>
    /// PAGE_EXECUTE_READWRITE.
    /// </summary>
    private const uint ExecuteReadWrite = 0x40;

    /// <summary>
    /// The page the stubs lie in, 0 until the first is needed.
    /// </summary>
    private static nint stubs;

    /// <summary>
    /// How many stubs the page holds.
    /// </summary>
    private static int stubCount;

    /// <summary>
    /// How a function's start takes the jump, or why it cannot.
    /// </summary>
    internal enum StartVerdict
    {
        /// <summary>It starts with the hot-patch start, filler before it: it takes the jump.</summary>
        HotPatch,

        /// <summary>It starts with an absolute indirect jump, which the stub repeats as it is: it takes the jump.</summary>
        IndirectJump,

        /// <summary>It starts with a relative jump, which would point elsewhere once moved into a stub.</summary>
        Jump,

        /// <summary>It starts with code the framework does not know.</summary>
        Unknown,
    }

    /// <summary>
    /// Takes over one of user32.dll's key checks for the engine's calls, the first way that works,
    /// logged.
    /// </summary>
    /// <param name="name">The function, such as "GetKeyState".</param>
    /// <param name="replacement">The framework's answer, of the function's signature.</param>
    /// <param name="setReal">Takes the function as it was, which the answer calls, before any call can reach the answer.</param>
    public static void Take(string name, nint replacement, Action<nint> setReal)
    {
        ArgumentNullException.ThrowIfNull(setReal);
        if (sizeof(nint) != 4)
        {
            Log.Write($"engine keys: {name} left alone: the game is no 32-bit process; the key messages carry the moved keys");
            return;
        }

        nint user32 = GetModuleHandleW(KeyLibrary);
        nint function = user32 == 0 ? 0 : GetProcAddress(user32, name);
        (nint engine, uint engineSize) = Engine();
        if (function == 0 || engine == 0)
        {
            Log.Write($"engine keys: {name} left alone: {(function == 0 ? "user32.dll has no such function" : "the engine's DLL is not found")}; the key messages carry the moved keys");
            return;
        }

        string engineName = Path.GetFileName(NativeMethods.FileOfModuleContaining(engine) ?? EngineFile);
        int slots = ReplaceImport(KeyLibrary, name, replacement, setReal);
        if (slots > 0)
        {
            Log.Write($"engine keys: {name} taken over in {engineName}'s import table ({slots} slot{(slots == 1 ? "" : "s")})");
            return;
        }

        StartVerdict verdict = Judge(new ReadOnlySpan<byte>((byte*)function - 5, 7));
        if (verdict is StartVerdict.Jump or StartVerdict.Unknown)
        {
            string why = verdict == StartVerdict.Jump ? "it starts with a relative jump, which cannot be moved" : "its start is neither a hot-patch start nor a jump through an address";
            Log.Write($"engine keys: {name} left alone: {engineName}'s import table holds it nowhere and {why}; the key messages carry the moved keys");
            return;
        }

        PatchStart(function, verdict, replacement, (uint)engine, (uint)engine + engineSize, setReal);
        string how = verdict == StartVerdict.IndirectJump ? ", whose jump through an address its stub repeats," : "";
        Log.Write($"engine keys: {name} taken over at the start of user32.dll's {name}{how} for the calls of {engineName}");
    }

    /// <summary>
    /// Puts the framework's answer into the slots of the engine's import table that hold a function's address.
    /// </summary>
    /// <param name="library">The function's DLL, such as "kernel32.dll".</param>
    /// <param name="name">The function.</param>
    /// <param name="replacement">The answer, of the function's signature.</param>
    /// <param name="setReal">Takes the function as it was before any call can reach the answer.</param>
    /// <returns>How many slots there were, 0 when the engine, the function or a slot is not found.</returns>
    internal static int ReplaceImport(string library, string name, nint replacement, Action<nint>? setReal = null)
    {
        nint module = sizeof(nint) == 4 ? GetModuleHandleW(library) : 0;
        nint function = module == 0 ? 0 : GetProcAddress(module, name);
        (nint engine, uint engineSize) = Engine();
        if (function == 0 || engine == 0)
        {
            return 0;
        }

        List<nint> slots = ImportSlots(engine, engineSize, (uint)function, (uint)module, (uint)module + ImageSize(module));
        if (slots.Count > 0)
        {
            setReal?.Invoke(function);
        }

        foreach (nint slot in slots)
        {
            WriteSlot(slot, (uint)replacement);
        }

        return slots.Count;
    }

    /// <summary>
    /// Puts the framework's answer at a function's start: a stub that sends the calls from one span of
    /// addresses to the answer and the others on to the function. A hot-patch start jumps to the stub
    /// from the filler before it and the others go on past the start; an absolute indirect jump is
    /// overwritten by a jump to the stub, which repeats it for the others.
    /// </summary>
    /// <param name="function">The function, whose start <see cref="Judge"/> found to take the jump.</param>
    /// <param name="verdict">How it takes it: <see cref="StartVerdict.HotPatch"/> or <see cref="StartVerdict.IndirectJump"/>.</param>
    /// <param name="replacement">The answer.</param>
    /// <param name="from">The first address of the callers the answer gets.</param>
    /// <param name="to">The address past the last of them.</param>
    /// <param name="setReal">Takes the function as it was, which the answer calls, before any call can reach the answer.</param>
    internal static void PatchStart(nint function, StartVerdict verdict, nint replacement, uint from, uint to, Action<nint> setReal)
    {
        ArgumentNullException.ThrowIfNull(setReal);
        bool indirect = verdict == StartVerdict.IndirectJump;
        nint stub = NextStub();
        byte[] onward = indirect ? new ReadOnlySpan<byte>((byte*)function, IndirectJumpSize).ToArray() : NearJumpTo((uint)stub + OnwardAt, (uint)function + 2);
        byte[] code = Stub((uint)stub, from, to, (uint)replacement, onward);
        WithProtection(stubs, 4096, ExecuteReadWrite, () => Marshal.Copy(code, 0, stub, code.Length));
        setReal(indirect ? stub + OnwardAt : function + 2);
        nint patched = indirect ? function : function - 5;
        int size = indirect ? 5 : 7;
        WithProtection(patched, size, ExecuteReadWrite, () =>
        {
            if (indirect)
            {
                Marshal.Copy(NearJumpTo((uint)function, (uint)stub), 0, function, 5);
                return;
            }

            byte* start = (byte*)function;
            start[-5] = NearJump;
            *(int*)(start - 4) = (int)((uint)stub - (uint)function);
            *(ushort*)start = JumpBack;
        });
        FlushInstructionCache(GetCurrentProcess(), patched, (nuint)size);
    }

    /// <summary>
    /// Judges the bytes around a function's start: 5 before it and its first 2.
    /// </summary>
    /// <param name="bytes">The 7 bytes.</param>
    /// <returns>Whether it takes the jump, or why not.</returns>
    internal static StartVerdict Judge(ReadOnlySpan<byte> bytes)
    {
        ushort start = (ushort)(bytes[5] | (bytes[6] << 8));
        if (start == IndirectJumpStart)
        {
            return StartVerdict.IndirectJump;
        }

        if (bytes[5] is NearJump or ShortJump)
        {
            return StartVerdict.Jump;
        }

        if (start != HotPatchStart)
        {
            return StartVerdict.Unknown;
        }

        for (int place = 0; place < 5; place++)
        {
            if (bytes[place] is not (Int3 or Nop))
            {
                return StartVerdict.Unknown;
            }
        }

        return StartVerdict.HotPatch;
    }

    /// <summary>
    /// Writes a stub's code: calls whose return address lies in [from, to) go to the answer, every
    /// other call on to the function by the onward instruction at <see cref="OnwardAt"/>. It reads
    /// the return address into eax, which a stdcall function may change.
    /// </summary>
    /// <param name="at">The stub's address.</param>
    /// <param name="from">The first address of the callers the answer gets.</param>
    /// <param name="to">The address past the last of them.</param>
    /// <param name="answer">The answer.</param>
    /// <param name="onward">The instruction that takes the other calls on to the function.</param>
    /// <returns>The bytes.</returns>
    internal static byte[] Stub(uint at, uint from, uint to, uint answer, byte[] onward)
    {
        var code = new byte[OnwardAt + onward.Length];
        code[0] = 0x8B; // mov eax, [esp]
        code[1] = 0x04;
        code[2] = 0x24;
        code[3] = 0x3D; // cmp eax, from
        BitConverter.TryWriteBytes(code.AsSpan(4), from);
        code[8] = 0x72; // jb onward
        code[9] = 0x0C;
        code[10] = 0x3D; // cmp eax, to
        BitConverter.TryWriteBytes(code.AsSpan(11), to);
        code[15] = 0x73; // jae onward
        code[16] = 0x05;
        code[17] = NearJump; // jmp answer
        BitConverter.TryWriteBytes(code.AsSpan(18), answer - (at + OnwardAt));
        onward.CopyTo(code, OnwardAt);
        return code;
    }

    /// <summary>
    /// Writes a near jump.
    /// </summary>
    /// <param name="at">Where the jump lies.</param>
    /// <param name="target">Where it goes.</param>
    /// <returns>Its 5 bytes.</returns>
    private static byte[] NearJumpTo(uint at, uint target)
    {
        var code = new byte[5];
        code[0] = NearJump;
        BitConverter.TryWriteBytes(code.AsSpan(1), target - (at + 5));
        return code;
    }

    /// <summary>
    /// Finds the import slots of a function in an image: 4-byte-aligned values equal to its address
    /// with a neighbour that points into the same DLL, as the entries of one DLL lie together.
    /// </summary>
    /// <param name="image">The bytes of a readable span of the image.</param>
    /// <param name="target">The function's address.</param>
    /// <param name="dllStart">The first address of the function's DLL.</param>
    /// <param name="dllEnd">The address past its last.</param>
    /// <returns>The slots' offsets in the span.</returns>
    internal static List<int> FindSlots(ReadOnlySpan<byte> image, uint target, uint dllStart, uint dllEnd)
    {
        var found = new List<int>();
        ReadOnlySpan<uint> values = MemoryMarshal.Cast<byte, uint>(image);
        for (int place = 0; place < values.Length; place++)
        {
            if (values[place] != target)
            {
                continue;
            }

            bool before = place > 0 && values[place - 1] >= dllStart && values[place - 1] < dllEnd && values[place - 1] != target;
            bool after = place + 1 < values.Length && values[place + 1] >= dllStart && values[place + 1] < dllEnd && values[place + 1] != target;
            if (before || after)
            {
                found.Add(place * 4);
            }
        }

        return found;
    }

    /// <summary>
    /// Finds the engine's DLL: the module of the game window's own procedure when it is an RGSS DLL,
    /// else RGSS301.dll by name; with the size of its image.
    /// </summary>
    /// <returns>Its address and size, 0 for none.</returns>
    private static (nint Module, uint Size) Engine()
    {
        nint module = GameWindow.EngineModule;
        if (module == 0)
        {
            module = GetModuleHandleW(EngineFile);
        }

        return module == 0 ? (0, 0) : (module, ImageSize(module));
    }

    /// <summary>
    /// Reads the size of a loaded module's image from its headers.
    /// </summary>
    /// <param name="module">The module.</param>
    /// <returns>The size, 0 when its headers are not those of a 32-bit image.</returns>
    private static uint ImageSize(nint module)
    {
        byte* image = (byte*)module;
        if (image[0] != 'M' || image[1] != 'Z')
        {
            return 0;
        }

        byte* headers = image + *(int*)(image + 0x3C);
        return *(uint*)headers == 0x00004550 ? *(uint*)(headers + 0x50) : 0;
    }

    /// <summary>
    /// Finds the import slots of a function in every readable part of the engine's image.
    /// </summary>
    /// <param name="engine">The engine's DLL.</param>
    /// <param name="size">Its image's size.</param>
    /// <param name="target">The function's address.</param>
    /// <param name="dllStart">The first address of the function's DLL.</param>
    /// <param name="dllEnd">The address past its last.</param>
    /// <returns>The slots' addresses.</returns>
    private static List<nint> ImportSlots(nint engine, uint size, uint target, uint dllStart, uint dllEnd)
    {
        var slots = new List<nint>();
        nuint at = (nuint)engine;
        nuint end = (nuint)engine + size;
        while (at < end && VirtualQuery((nint)at, out MemoryInfo info, (nuint)sizeof(MemoryInfo)) != 0)
        {
            nuint regionEnd = (nuint)info.BaseAddress + info.RegionSize;
            regionEnd = regionEnd > end ? end : regionEnd;
            if (info.State == Committed && (info.Protect & Readable) != 0 && (info.Protect & Guarded) == 0)
            {
                foreach (int offset in FindSlots(new ReadOnlySpan<byte>((byte*)at, (int)(regionEnd - at)), target, dllStart, dllEnd))
                {
                    slots.Add((nint)(at + (nuint)offset));
                }
            }

            at = regionEnd;
        }

        return slots;
    }

    /// <summary>
    /// Writes an import slot, its page made writable for the moment.
    /// </summary>
    /// <param name="slot">The slot.</param>
    /// <param name="value">The new address.</param>
    private static void WriteSlot(nint slot, uint value)
    {
        uint protection = VirtualQuery(slot, out MemoryInfo info, (nuint)sizeof(MemoryInfo)) != 0 && (info.Protect & Runnable) != 0 ? ExecuteReadWrite : ReadWrite;
        WithProtection(slot, 4, protection, () => *(uint*)slot = value);
    }

    /// <summary>
    /// Finds room for a stub in the stubs' page, made the first time.
    /// </summary>
    /// <returns>The stub's address.</returns>
    private static nint NextStub()
    {
        if (stubs == 0)
        {
            stubs = VirtualAlloc(0, 4096, CommitAndReserve, ExecuteRead);
            if (stubs == 0)
            {
                throw new InvalidOperationException($"no page for the stubs, Windows error {Marshal.GetLastPInvokeError()}");
            }
        }

        return stubs + (StubRoom * stubCount++);
    }

    /// <summary>
    /// Runs a write with memory made writable, and puts its protection back.
    /// </summary>
    /// <param name="address">The memory.</param>
    /// <param name="size">Its bytes.</param>
    /// <param name="protection">The protection meanwhile.</param>
    /// <param name="write">The write.</param>
    private static void WithProtection(nint address, int size, uint protection, Action write)
    {
        if (!VirtualProtect(address, (nuint)size, protection, out uint before))
        {
            throw new InvalidOperationException($"memory at 0x{address:X} cannot be made writable, Windows error {Marshal.GetLastPInvokeError()}");
        }

        try
        {
            write();
        }
        finally
        {
            VirtualProtect(address, (nuint)size, before, out _);
        }
    }

    /// <summary>
    /// Finds a loaded module by name.
    /// </summary>
    /// <param name="name">The module's file name.</param>
    /// <returns>The module, 0 when it is not loaded.</returns>
    [LibraryImport("kernel32.dll", StringMarshalling = StringMarshalling.Utf16)]
    internal static partial nint GetModuleHandleW(string name);

    /// <summary>
    /// Finds a function a module exports.
    /// </summary>
    /// <param name="module">The module.</param>
    /// <param name="name">The function's name.</param>
    /// <returns>Its address, 0 when the module does not export it.</returns>
    [LibraryImport("kernel32.dll", StringMarshalling = StringMarshalling.Utf8)]
    private static partial nint GetProcAddress(nint module, string name);

    /// <summary>
    /// Reads what kind of memory lies at an address.
    /// </summary>
    /// <param name="address">The address.</param>
    /// <param name="info">What lies there.</param>
    /// <param name="size">The size of <paramref name="info"/>.</param>
    /// <returns>The bytes written, 0 when it failed.</returns>
    [LibraryImport("kernel32.dll")]
    private static partial nuint VirtualQuery(nint address, out MemoryInfo info, nuint size);

    /// <summary>
    /// Changes the protection of memory.
    /// </summary>
    /// <param name="address">The memory.</param>
    /// <param name="size">Its bytes.</param>
    /// <param name="protection">The new protection.</param>
    /// <param name="before">The protection before.</param>
    /// <returns><see langword="true"/> when it changed.</returns>
    [LibraryImport("kernel32.dll", SetLastError = true)]
    [return: MarshalAs(UnmanagedType.Bool)]
    internal static partial bool VirtualProtect(nint address, nuint size, uint protection, out uint before);

    /// <summary>
    /// Makes new memory.
    /// </summary>
    /// <param name="address">Where, 0 for anywhere.</param>
    /// <param name="size">Its bytes.</param>
    /// <param name="kind">How, such as <see cref="CommitAndReserve"/>.</param>
    /// <param name="protection">Its protection.</param>
    /// <returns>The memory, 0 when it failed.</returns>
    [LibraryImport("kernel32.dll", SetLastError = true)]
    private static partial nint VirtualAlloc(nint address, nuint size, uint kind, uint protection);

    /// <summary>
    /// Has the processor read changed code anew.
    /// </summary>
    /// <param name="process">The process.</param>
    /// <param name="address">The code.</param>
    /// <param name="size">Its bytes.</param>
    /// <returns><see langword="true"/> when it was done.</returns>
    [LibraryImport("kernel32.dll")]
    [return: MarshalAs(UnmanagedType.Bool)]
    internal static partial bool FlushInstructionCache(nint process, nint address, nuint size);

    /// <summary>
    /// Names the process itself.
    /// </summary>
    /// <returns>A handle that stands for the process.</returns>
    [LibraryImport("kernel32.dll")]
    internal static partial nint GetCurrentProcess();

    /// <summary>
    /// What kind of memory lies at an address, MEMORY_BASIC_INFORMATION.
    /// </summary>
    /// <param name="BaseAddress">Where its region starts.</param>
    /// <param name="AllocationBase">Where its allocation starts.</param>
    /// <param name="AllocationProtect">The protection it was made with.</param>
    /// <param name="RegionSize">The region's bytes.</param>
    /// <param name="State">Whether it is in use.</param>
    /// <param name="Protect">Its protection now.</param>
    /// <param name="Type">Its kind.</param>
    [StructLayout(LayoutKind.Sequential)]
    private record struct MemoryInfo(nint BaseAddress, nint AllocationBase, uint AllocationProtect, nuint RegionSize, uint State, uint Protect, uint Type);
}
