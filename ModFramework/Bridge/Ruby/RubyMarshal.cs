//----------------------------------------------------------------
//  RubyMarshal.cs
//
//  Changelog:
//      Paulinchen  2026-12-22: Read the game's data files again, such as its maps
//      Paulinchen  2026-11-07: Moved into the framework's project
//                            - Read plain values only, without the game data reading no one called
//      Paulinchen  2026-10-28: Moved into the Mod Framework
//      Paulinchen  2026-10-23: Read game data through a pruner
//                            - Created
//
//----------------------------------------------------------------

using System;
using System.Buffers;

namespace MGQParadox.ModFramework.Bridge.Ruby;

/// <summary>
/// Reads and writes Ruby's Marshal format, version 4.8, which RGSS3's Ruby 1.9.2 and Ruby 3.3 both
/// write.
/// </summary>
public static class RubyMarshal
{
    /// <summary>
    /// The major version every Marshal dump starts with.
    /// </summary>
    internal const byte MajorVersion = 4;

    /// <summary>
    /// The minor version every Marshal dump starts with.
    /// </summary>
    internal const byte MinorVersion = 8;

    /// <summary>
    /// Reads one plain value.
    /// </summary>
    /// <param name="data">The Marshal dump, nothing after its value.</param>
    /// <returns>The value.</returns>
    /// <exception cref="RubyValueException">The data is broken, or holds a value that is no plain value.</exception>
    public static RubyValue Read(ReadOnlySpan<byte> data)
    {
        var reader = new MarshalReader(data);
        return reader.ReadDump();
    }

    /// <summary>
    /// Reads a game's data file, such as a map's: its objects and Structs as Hashes of their instance
    /// variables or members with their class under "class", symbols as Strings, and nil for the
    /// values the engine loads itself (a Table, a Color, a Tone), Floats, Regexps and classes.
    /// </summary>
    /// <param name="data">The file's bytes.</param>
    /// <returns>The value.</returns>
    /// <exception cref="RubyValueException">The data is broken.</exception>
    public static RubyValue ReadGameData(ReadOnlySpan<byte> data)
    {
        var reader = new MarshalReader(data, gameData: true);
        return reader.ReadDump();
    }

    /// <summary>
    /// Writes a plain value.
    /// </summary>
    /// <param name="value">The value: nil, true, false, Integer, String, Array or Hash with String or Integer keys.</param>
    /// <returns>The Marshal dump.</returns>
    /// <exception cref="RubyValueException">The value holds something that cannot cross the bridge.</exception>
    public static byte[] Write(RubyValue value)
    {
        ArrayBufferWriter<byte> output = new();
        Write(value, output);
        return output.WrittenSpan.ToArray();
    }

    /// <summary>
    /// Writes a plain value into a buffer.
    /// </summary>
    /// <param name="value">The value: nil, true, false, Integer, String, Array or Hash with String or Integer keys.</param>
    /// <param name="output">Takes the Marshal dump.</param>
    /// <exception cref="RubyValueException">The value holds something that cannot cross the bridge; part of it may be written.</exception>
    public static void Write(RubyValue value, IBufferWriter<byte> output)
    {
        ArgumentNullException.ThrowIfNull(value);
        ArgumentNullException.ThrowIfNull(output);
        new MarshalWriter(output).WriteDump(value);
    }
}
