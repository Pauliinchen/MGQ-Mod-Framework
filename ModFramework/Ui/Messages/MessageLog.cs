//----------------------------------------------------------------
//  MessageLog.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Kept every line in a history, of which the newest stay in memory for a save
//      Paulinchen  2026-12-24: Restored the log from the rows a save kept, in place of emptying it
//      Paulinchen  2026-12-22: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;

namespace MGQParadox.ModFramework.Ui.Messages;

/// <summary>
/// A line of the story in the message log: who spoke it, the picture shown beside it and its text.
/// </summary>
/// <param name="Name">The speaker's plain name, empty for a line no one speaks.</param>
/// <param name="Picture">"face" for a face file, "sprite" for a map sprite, "" for none.</param>
/// <param name="File">The picture's file name.</param>
/// <param name="Index">The face's or the sprite's place in its file.</param>
/// <param name="Text">The plain text.</param>
internal sealed record LoggedLine(string Name, string Picture, string File, int Index, string Text);

/// <summary>
/// The message log, like a visual novel's history: the story's lines in order and the places the
/// party went or fought at between them. A place shows as a marker only where a line follows it
/// before the next place, and not where the marker shown last named the same place. All of it is in
/// the history; the newest <see cref="MostLines"/> lines are in memory too, for each save to keep.
/// </summary>
/// <param name="history">The history.</param>
internal sealed class MessageLog(MessageHistory history)
{
    /// <summary>
    /// The most lines in memory and in a save.
    /// </summary>
    public const int MostLines = 300;

    /// <summary>
    /// The newest rows in order: a <see cref="LoggedLine"/> or a marker's place name.
    /// </summary>
    private readonly List<object> _newest = new();

    /// <summary>
    /// The place of the marker shown last, null for none.
    /// </summary>
    private string? _shown;

    /// <summary>
    /// The place noted last, which waits for its first line; null for none.
    /// </summary>
    private string? _waiting;

    /// <summary>
    /// The lines among the newest rows.
    /// </summary>
    private int _lines;

    /// <summary>
    /// Tells what a save keeps to find the history again, see <see cref="MessageHistory.Saved"/>.
    /// </summary>
    public string? History => history.Saved;

    /// <summary>
    /// Tells how many lines are in memory.
    /// </summary>
    public int Lines => _lines;

    /// <summary>
    /// Adds a line, with its place's marker where that is another than the one shown last.
    /// </summary>
    /// <param name="line">The line.</param>
    public void AddLine(LoggedLine line) => history.Append(Keep(line), line);

    /// <summary>
    /// Notes a place the party went or fought at, in place of a place no line followed.
    /// </summary>
    /// <remarks>Only a place a line follows shows, so places passed through without a line are not kept.</remarks>
    /// <param name="place">The place's name; an empty one is left out.</param>
    public void AddPlace(string place)
    {
        if (!string.IsNullOrWhiteSpace(place))
        {
            _waiting = place.Trim();
        }
    }

    /// <summary>
    /// Starts the log anew from what a save kept, as a game loads, or empty, as a new game starts.
    /// </summary>
    /// <param name="rows">Each a <see cref="LoggedLine"/> or a marker's place name, as <see cref="Newest"/> lists them.</param>
    /// <param name="saved">What <see cref="History"/> told, null for none.</param>
    public void Restore(IEnumerable<object> rows, string? saved)
    {
        _newest.Clear();
        _shown = null;
        _waiting = null;
        _lines = 0;
        foreach (object row in rows)
        {
            if (row is LoggedLine line)
            {
                Keep(line);
            }
            else if (row is string place)
            {
                AddPlace(place);
            }
        }

        _waiting = null;
        history.Start(saved, _newest);
    }

    /// <summary>
    /// Lists the rows in memory, which a save keeps, oldest first.
    /// </summary>
    /// <value>Each a <see cref="LoggedLine"/> or a marker's place name.</value>
    public List<object> Newest => _newest;

    /// <summary>
    /// Counts the log's rows, those in memory where the history cannot be read.
    /// </summary>
    /// <returns>How many rows there are, and how many of them are lines.</returns>
    public (int Rows, int Lines) Size() => history.Rows() is { } all ? (all.Count, all.Count - all.Places.Count) : (_newest.Count, _lines);

    /// <summary>
    /// Reads rows of the log, oldest first.
    /// </summary>
    /// <param name="first">The first row's number.</param>
    /// <param name="count">How many.</param>
    /// <returns>Each a <see cref="LoggedLine"/> or a marker's place name; fewer where the log has no more.</returns>
    public List<object> Read(int first, int count)
    {
        HistoryRows? all = history.Rows();
        int rows = all?.Count ?? _newest.Count;
        first = Math.Clamp(first, 0, rows);
        count = Math.Clamp(count, 0, rows - first);
        return all?.Read(first, count) ?? _newest.GetRange(first, count);
    }

    /// <summary>
    /// Finds the places around a row.
    /// </summary>
    /// <param name="row">The row's number.</param>
    /// <returns>The numbers of the place the row was said at, of the place before that and of the next one, each null for none.</returns>
    public (int? At, int? Before, int? After) PlacesAround(int row)
    {
        IReadOnlyList<int> places = history.Rows()?.Places ?? Enumerable.Range(0, _newest.Count).Where(place => _newest[place] is string).ToList();
        int after = 0;
        for (int end = places.Count; after < end;)
        {
            int middle = (after + end) / 2;
            (after, end) = places[middle] <= row ? (middle + 1, end) : (after, middle);
        }

        int? Place(int number) => number >= 0 && number < places.Count ? places[number] : null;
        return (Place(after - 1), Place(after - 2), Place(after));
    }

    /// <summary>
    /// Lists the newest lines, oldest first, leaving out the newest ones skipped.
    /// </summary>
    /// <param name="count">How many.</param>
    /// <param name="skipped">How many of the newest to leave out, such as the line showing now.</param>
    /// <returns>The lines.</returns>
    public List<LoggedLine> Last(int count, int skipped)
    {
        var found = new List<LoggedLine>(count);
        for (int place = _newest.Count - 1; place >= 0 && found.Count < count; place--)
        {
            if (_newest[place] is not LoggedLine line)
            {
                continue;
            }

            if (skipped > 0)
            {
                skipped--;
                continue;
            }

            found.Insert(0, line);
        }

        return found;
    }

    /// <summary>
    /// Keeps a line in memory with the marker it brings, dropping the oldest line past <see
    /// cref="MostLines"/> and the marker before it once no line of that place is left.
    /// </summary>
    /// <param name="line">The line.</param>
    /// <returns>The marker's place, null where the line brings none.</returns>
    private string? Keep(LoggedLine line)
    {
        string? marker = _waiting == _shown ? null : _waiting;
        _waiting = null;
        if (marker is not null)
        {
            _newest.Add(marker);
            _shown = marker;
        }

        _newest.Add(line);
        if (++_lines > MostLines)
        {
            _newest.RemoveAt(_newest[0] is string ? 1 : 0);
            _lines--;
            if (_newest[0] is string && _newest[1] is string)
            {
                _newest.RemoveAt(0);
            }
        }

        return marker;
    }
}
