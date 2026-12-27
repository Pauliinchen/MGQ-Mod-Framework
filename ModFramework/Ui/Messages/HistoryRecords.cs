//----------------------------------------------------------------
//  HistoryRecords.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using Microsoft.Win32.SafeHandles;

namespace MGQParadox.ModFramework.Ui.Messages;

/// <summary>
/// The records of a history file (<see cref="MessageHistory"/>): each one line of UTF-8 text, its
/// kind and its fields parted by tabs, under a header that names the form's version.
/// </summary>
internal static class HistoryRecords
{
    /// <summary>
    /// What ends each record, and no field holds.
    /// </summary>
    public const byte End = (byte)'\n';

    /// <summary>
    /// The first line of every history.
    /// </summary>
    public static readonly byte[] Header = "MGQ Paradox message log 1\n"u8.ToArray();

    /// <summary>
    /// What the record of a line begins with.
    /// </summary>
    private static readonly byte[] LineKind = "line\t"u8.ToArray();

    /// <summary>
    /// What the record of a place begins with.
    /// </summary>
    private static readonly byte[] PlaceKind = "place\t"u8.ToArray();

    /// <summary>
    /// What the note that starts a branch begins with.
    /// </summary>
    private static readonly byte[] BranchKind = "from\t"u8.ToArray();

    /// <summary>
    /// Writes a row of the log as a record.
    /// </summary>
    /// <param name="row">A <see cref="LoggedLine"/> or a marker's place name.</param>
    /// <returns>The record with its end.</returns>
    public static byte[] Of(object row) => row is LoggedLine line
        ? Record(LineKind, line.Name, line.Picture, line.File, line.Index.ToString(CultureInfo.InvariantCulture), line.Text)
        : Record(PlaceKind, (string)row);

    /// <summary>
    /// Writes the note that the records after it go on from an earlier position.
    /// </summary>
    /// <param name="position">The position.</param>
    /// <returns>The record with its end.</returns>
    public static byte[] Branch(long position) => Record(BranchKind, position.ToString(CultureInfo.InvariantCulture));

    /// <summary>
    /// Tells whether a record is a line.
    /// </summary>
    /// <param name="record">The record.</param>
    /// <returns>Whether it is.</returns>
    public static bool IsLine(ReadOnlySpan<byte> record) => record.StartsWith(LineKind);

    /// <summary>
    /// Tells whether a record is a place.
    /// </summary>
    /// <param name="record">The record.</param>
    /// <returns>Whether it is.</returns>
    public static bool IsPlace(ReadOnlySpan<byte> record) => record.StartsWith(PlaceKind);

    /// <summary>
    /// Reads where a branch goes on from.
    /// </summary>
    /// <param name="record">The record.</param>
    /// <returns>The position, 0 for one that is damaged; null for another record.</returns>
    public static long? BranchOf(ReadOnlySpan<byte> record)
    {
        if (!record.StartsWith(BranchKind))
        {
            return null;
        }

        return long.TryParse(record[BranchKind.Length..], NumberStyles.None, CultureInfo.InvariantCulture, out long position) ? position : 0;
    }

    /// <summary>
    /// Reads the record of a row; a field that is missing or damaged is empty.
    /// </summary>
    /// <param name="record">The record without its end.</param>
    /// <returns>A <see cref="LoggedLine"/> or a marker's place name.</returns>
    public static object RowOf(ReadOnlySpan<byte> record)
    {
        string[] fields = Encoding.UTF8.GetString(record).Split('\t');
        string Field(int place) => place < fields.Length ? Unescaped(fields[place]) : "";
        return IsLine(record)
            ? new LoggedLine(Field(1), Field(2), Field(3), int.TryParse(Field(4), NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture, out int index) ? index : 0, Field(5))
            : Field(1);
    }

    /// <summary>
    /// Writes a record.
    /// </summary>
    /// <param name="kind">What it begins with.</param>
    /// <param name="fields">Its fields.</param>
    /// <returns>The record with its end.</returns>
    private static byte[] Record(byte[] kind, params string[] fields) => [.. kind, .. Encoding.UTF8.GetBytes(string.Join('\t', fields.Select(Escaped))), End];

    /// <summary>
    /// Takes what parts fields and records out of a field.
    /// </summary>
    /// <param name="field">The field.</param>
    /// <returns>The field on one line without a tab.</returns>
    private static string Escaped(string field) => field.Replace("\\", "\\\\").Replace("\t", "\\t").Replace("\n", "\\n");

    /// <summary>
    /// Undoes <see cref="Escaped"/>.
    /// </summary>
    /// <param name="field">The field as written.</param>
    /// <returns>The field.</returns>
    private static string Unescaped(string field)
    {
        if (!field.Contains('\\'))
        {
            return field;
        }

        var text = new StringBuilder(field.Length);
        for (int place = 0; place < field.Length; place++)
        {
            bool escape = field[place] == '\\' && place + 1 < field.Length;
            text.Append(!escape ? field[place] : field[++place] switch { 't' => '\t', 'n' => '\n', char other => other });
        }

        return text.ToString();
    }

    /// <summary>
    /// Reads records of a history from the disk a stretch at a time.
    /// </summary>
    /// <param name="file">The file.</param>
    internal sealed class Reader(SafeFileHandle file)
    {
        /// <summary>
        /// The bytes of the stretch read last.
        /// </summary>
        private byte[] _bytes = new byte[1 << 16];

        /// <summary>
        /// Where the stretch starts in the file.
        /// </summary>
        private long _start;

        /// <summary>
        /// How many bytes it has.
        /// </summary>
        private int _length;

        /// <summary>
        /// Reads the record that starts at a position.
        /// </summary>
        /// <param name="position">The position.</param>
        /// <returns>The record without its end, good until the next one is read; what is left of the file where it has none.</returns>
        public ReadOnlySpan<byte> At(long position)
        {
            if (position >= _start && position < _start + _length)
            {
                ReadOnlySpan<byte> left = _bytes.AsSpan((int)(position - _start).._length);
                int end = left.IndexOf(End);
                if (end >= 0)
                {
                    return left[..end];
                }
            }

            while (true)
            {
                _start = position;
                _length = RandomAccess.Read(file, _bytes, position);
                int end = _bytes.AsSpan(0, _length).IndexOf(End);
                if (end >= 0 || _length < _bytes.Length)
                {
                    return _bytes.AsSpan(0, end >= 0 ? end : _length);
                }

                Array.Resize(ref _bytes, _bytes.Length * 2);
            }
        }
    }
}
