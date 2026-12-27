//----------------------------------------------------------------
//  MessageHistory.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using Microsoft.Win32.SafeHandles;
using MGQParadox.ModFramework.Bridge;

namespace MGQParadox.ModFramework.Ui.Messages;

/// <summary>
/// The whole message log of a playthrough, in a file that is only ever added to. A save keeps the
/// file's id and the position it had got to; the first row written after a load of an earlier
/// position starts a branch, whose note names the position it goes on from, so each save's log is
/// the way back from its position along those notes.
/// </summary>
/// <param name="gameFolder">The game's folder.</param>
/// <param name="log">Where its lines go: ids, positions and reasons, never a player's text.</param>
internal sealed partial class MessageHistory(string gameFolder, IBridgeLog log)
{
    /// <summary>
    /// The histories' folder, relative to the game's folder, beside the framework's settings whichever copy runs.
    /// </summary>
    public const string Folder = "Patch/Mod_Framework/Message_Log";

    /// <summary>
    /// The extension of a history, after its id.
    /// </summary>
    public const string Extension = ".txt";

    /// <summary>
    /// The history's id, its file's name.
    /// </summary>
    private string _id = NewId();

    /// <summary>
    /// The end of the last row written, where the next one goes on from; until the file is made, where <see cref="_opening"/> will end.
    /// </summary>
    private long _position = HistoryRecords.Header.Length;

    /// <summary>
    /// What a history without a file starts with once its first line comes: the header and the rows of the save it starts from.
    /// </summary>
    private byte[] _opening = HistoryRecords.Header;

    /// <summary>
    /// The file, open for writing so a second game cannot write into it; null until the history has one.
    /// </summary>
    private SafeFileHandle? _file;

    /// <summary>
    /// Whether a line could not be written, which leaves the log to memory until it starts anew.
    /// </summary>
    private bool _off;

    /// <summary>
    /// Whether the log told that a line could not be written.
    /// </summary>
    private bool _offTold;

    /// <summary>
    /// The rows up to the position, null until they are asked for.
    /// </summary>
    private HistoryRows? _rows;

    /// <summary>
    /// Tells what a save keeps to find its way back: the id and the position, null while the log is in memory alone.
    /// </summary>
    public string? Saved => _off ? null : string.Create(CultureInfo.InvariantCulture, $"{_id}:{_position}");

    /// <summary>
    /// Goes on from what a save kept, or with a new history that starts with the save's rows where
    /// the save has none or its history does not hold the save's last line there.
    /// </summary>
    /// <remarks>A battle's retry and a duel's end come through here too, so it reads no more of the file than that line.</remarks>
    /// <param name="saved">What <see cref="Saved"/> told, null for none; any text, since saves pass between players.</param>
    /// <param name="rows">The save's rows, as <see cref="MessageLog.Newest"/> lists them; empty for a new game.</param>
    public void Start(string? saved, List<object> rows)
    {
        _rows = null;
        string? refusal = null;
        if (saved is not null)
        {
            try
            {
                refusal = GoOn(saved, rows);
            }
            catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
            {
                refusal = $"its file could not be read: {ex.GetType().Name}: {ex.Message}";
            }

            if (refusal is null)
            {
                return;
            }

            log.Write($"message log: {refusal}; the next line starts a new history from the save's lines");
        }

        Begin(NewId(), rows);
    }

    /// <summary>
    /// Writes a line at once, after its place's marker; never throws for a disk that refuses it.
    /// </summary>
    /// <param name="place">The marker the line brings, null for none.</param>
    /// <param name="line">The line.</param>
    public void Append(string? place, LoggedLine line)
    {
        if (_off)
        {
            return;
        }

        try
        {
            using var written = new MemoryStream();
            long end = Open(written);
            foreach (object row in place is null ? [line] : new object[] { place, line })
            {
                _rows?.Add(end + written.Length, row is string);
                written.Write(HistoryRecords.Of(row));
            }

            RandomAccess.Write(_file!, written.ToArray(), end);
            _position = end + written.Length;
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        {
            Close();
            _off = true;
            if (!_offTold)
            {
                _offTold = true;
                log.Write($"message log: a line could not be written, so the newest {MessageLog.MostLines} lines stay in memory and in the saves: {ex.GetType().Name}: {ex.Message}");
            }
        }
    }

    /// <summary>
    /// Finds the rows up to the position, reading the file once after each start.
    /// </summary>
    /// <returns>The rows, null where there is no file or it cannot be read.</returns>
    public HistoryRows? Rows()
    {
        try
        {
            return _file is null ? null : _rows ??= Find(_file);
        }
        catch (IOException ex)
        {
            log.Write($"message log: the history {_id} could not be read: {ex.GetType().Name}: {ex.Message}");
            return null;
        }
    }

    /// <summary>
    /// Lets go of the file, so another context or another game can go on with it.
    /// </summary>
    public void Close()
    {
        _file?.Dispose();
        _file = null;
        _rows = null;
    }

    /// <summary>
    /// Makes a new history's id.
    /// </summary>
    /// <returns>The id.</returns>
    private static string NewId() => Guid.NewGuid().ToString("N");

    /// <summary>
    /// Matches what a save keeps, whose id is safe as a file's name: the id and the position.
    /// </summary>
    /// <returns>The pattern.</returns>
    [GeneratedRegex(@"\A([0-9a-f]{32}):([1-9][0-9]{0,15})\z", RegexOptions.CultureInvariant)]
    private static partial Regex SavedForm();

    /// <summary>
    /// Readies a history whose file its first line makes.
    /// </summary>
    /// <param name="id">Its id.</param>
    /// <param name="rows">The rows it starts with.</param>
    private void Begin(string id, List<object> rows)
    {
        Close();
        _off = false;
        _id = id;
        _opening = [.. HistoryRecords.Header, .. rows.SelectMany(HistoryRecords.Of)];
        _position = _opening.Length;
    }

    /// <summary>
    /// Moves to the position a save kept.
    /// </summary>
    /// <param name="saved">What the save kept.</param>
    /// <param name="rows">The save's rows.</param>
    /// <returns>Why not, null once it is there.</returns>
    private string? GoOn(string saved, List<object> rows)
    {
        Match match = SavedForm().Match(saved);
        if (!match.Success)
        {
            return "the save names no history";
        }

        string id = match.Groups[1].Value;
        long position = long.Parse(match.Groups[2].Value, CultureInfo.InvariantCulture);
        if (id == _id && _file is null && !_off)
        {
            Begin(id, rows);
            return null;
        }

        if (id != _id || _file is null)
        {
            Close();
            string path = PathOf(id);
            if (!File.Exists(path))
            {
                return $"the history {id} is not in the folder";
            }

            _file = File.OpenHandle(path, FileMode.Open, FileAccess.ReadWrite, FileShare.Read);
            if (!Holds(_file, 0, HistoryRecords.Header))
            {
                return $"the file of the history {id} is damaged or of another version";
            }
        }

        // The last line with the end of the record before it proves that the position is a record's end.
        byte[] before = rows.Count == 0 ? HistoryRecords.Header : [HistoryRecords.End, .. HistoryRecords.Of(rows[^1])];
        long start = position - before.Length;
        if (rows.Count == 0 ? start != 0 : start < HistoryRecords.Header.Length - 1 || !Holds(_file!, start, before))
        {
            return $"the history {id} does not hold the save's last line at position {position}";
        }

        _off = false;
        _id = id;
        _position = position;
        log.Write($"message log: the history {id} goes on from position {position}");
        return null;
    }

    /// <summary>
    /// Readies the file for a line: makes it with what it starts with, or notes a branch where the
    /// position is not its end, after ending a last record that broke off.
    /// </summary>
    /// <param name="written">Takes what goes before the line.</param>
    /// <returns>The end of the file, where it all goes.</returns>
    private long Open(MemoryStream written)
    {
        if (_file is null)
        {
            string path = PathOf(_id);
            Directory.CreateDirectory(Path.GetDirectoryName(path)!);
            _file = File.OpenHandle(path, FileMode.CreateNew, FileAccess.ReadWrite, FileShare.Read);
            written.Write(_opening);
            log.Write($"message log: the history {_id} starts at position {_position}");
            return 0;
        }

        long end = RandomAccess.GetLength(_file);
        if (end != _position)
        {
            if (!Holds(_file, end - 1, [HistoryRecords.End]))
            {
                written.WriteByte(HistoryRecords.End);
            }

            written.Write(HistoryRecords.Branch(_position));
            log.Write($"message log: the history {_id} branches from position {_position} at position {end}");
        }

        return end;
    }

    /// <summary>
    /// Finds the rows up to the position along the notes of its branch.
    /// </summary>
    /// <param name="file">The file.</param>
    /// <returns>The rows.</returns>
    private HistoryRows Find(SafeFileHandle file)
    {
        var reader = new HistoryRecords.Reader(file);
        var found = new List<(long Start, bool Place)>();
        var branches = new List<(long Start, long From, int First)> { (0, 0, 0) };
        for (long at = HistoryRecords.Header.Length; at < _position;)
        {
            ReadOnlySpan<byte> record = reader.At(at);
            if (HistoryRecords.BranchOf(record) is long from)
            {
                branches.Add((at, from, found.Count));
            }
            else if (HistoryRecords.IsLine(record) || HistoryRecords.IsPlace(record))
            {
                found.Add((at, HistoryRecords.IsPlace(record)));
            }

            at += record.Length + 1;
        }

        // From the newest branch back: each holds the rows before the position the one after it goes on from.
        var way = new Stack<(int First, int Last)>();
        long end = _position;
        int last = found.Count;
        for (int branch = branches.Count - 1; branch >= 0; branch--)
        {
            (long start, long from, int first) = branches[branch];
            if (start >= end)
            {
                last = first;
                continue;
            }

            while (last > first && found[last - 1].Start >= end)
            {
                last--;
            }

            way.Push((first, last));
            last = first;
            if (branch > 0 && (from <= 0 || from > start))
            {
                log.Write($"message log: the history {_id} is damaged at position {start}, so the lines before it do not show");
                break;
            }

            end = from;
        }

        var rows = new HistoryRows(file);
        foreach ((int first, int until) in way)
        {
            for (int row = first; row < until; row++)
            {
                rows.Add(found[row].Start, found[row].Place);
            }
        }

        return rows;
    }

    /// <summary>
    /// Tells whether a file holds bytes at a position.
    /// </summary>
    /// <param name="file">The file.</param>
    /// <param name="position">The position.</param>
    /// <param name="bytes">The bytes.</param>
    /// <returns>Whether it does.</returns>
    private static bool Holds(SafeFileHandle file, long position, ReadOnlySpan<byte> bytes)
    {
        var read = new byte[bytes.Length];
        return RandomAccess.Read(file, read, position) == read.Length && bytes.SequenceEqual(read);
    }

    /// <summary>
    /// Builds the path of a history's file.
    /// </summary>
    /// <param name="id">Its id.</param>
    /// <returns>The full path.</returns>
    private string PathOf(string id) => Path.Combine(gameFolder, Folder, id + Extension);
}
