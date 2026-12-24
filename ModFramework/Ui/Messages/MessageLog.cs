//----------------------------------------------------------------
//  MessageLog.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Restored the log from the rows a save kept, in place of emptying it
//      Paulinchen  2026-12-22: Created
//
//----------------------------------------------------------------

using System.Collections.Generic;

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
/// The message log, like a visual novel's history: the story's lines in order, the oldest dropped
/// past <see cref="MostLines"/>, and the places the party went or fought at between them. Its rows
/// show a place as a marker only where a line follows it before the next place, and not where the
/// marker shown last named the same place.
/// </summary>
internal sealed class MessageLog
{
    /// <summary>
    /// The most lines the log keeps.
    /// </summary>
    public const int MostLines = 300;

    /// <summary>
    /// The lines and the places in order: a <see cref="LoggedLine"/> or a place's name.
    /// </summary>
    private readonly List<object> _entries = new();

    /// <summary>
    /// The lines among the entries.
    /// </summary>
    private int _lines;

    /// <summary>
    /// Tells how many lines the log keeps.
    /// </summary>
    public int Lines => _lines;

    /// <summary>
    /// Adds a line, dropping the oldest past <see cref="MostLines"/>, and a place before it once no
    /// line of that place is left.
    /// </summary>
    /// <param name="line">The line.</param>
    public void AddLine(LoggedLine line)
    {
        _entries.Add(line);
        _lines++;
        while (_lines > MostLines)
        {
            _entries.RemoveAt(_entries.FindIndex(entry => entry is LoggedLine));
            _lines--;
            while (_entries.Count > 1 && _entries[0] is not LoggedLine && _entries[1] is not LoggedLine)
            {
                _entries.RemoveAt(0);
            }
        }
    }

    /// <summary>
    /// Notes a place the party went or fought at, in place of a place no line followed.
    /// </summary>
    /// <remarks>Only a place a line follows shows, so places passed through without a line are not kept.</remarks>
    /// <param name="place">The place's name; an empty one is left out.</param>
    public void AddPlace(string place)
    {
        if (string.IsNullOrWhiteSpace(place))
        {
            return;
        }

        if (_entries.Count > 0 && _entries[^1] is string)
        {
            _entries.RemoveAt(_entries.Count - 1);
        }

        _entries.Add(place.Trim());
    }

    /// <summary>
    /// Starts the log anew from the rows a save kept, as a game loads, or empty, as a new game starts.
    /// </summary>
    /// <param name="rows">Each a <see cref="LoggedLine"/> or a marker's place name, as <see cref="Rows"/> lists them.</param>
    public void Restore(IEnumerable<object> rows)
    {
        _entries.Clear();
        _lines = 0;
        foreach (object row in rows)
        {
            if (row is LoggedLine line)
            {
                AddLine(line);
            }
            else if (row is string place)
            {
                AddPlace(place);
            }
        }
    }

    /// <summary>
    /// Lists the rows the log shows, oldest first: each line, and before it the marker of the
    /// place the party went or fought at last, where that place differs from the marker shown last.
    /// </summary>
    /// <returns>Each row a <see cref="LoggedLine"/> or a marker's place name.</returns>
    public List<object> Rows()
    {
        var rows = new List<object>(_entries.Count);
        string? waiting = null;
        string? shown = null;
        foreach (object entry in _entries)
        {
            if (entry is string place)
            {
                waiting = place;
                continue;
            }

            if (waiting != null && waiting != shown)
            {
                rows.Add(waiting);
                shown = waiting;
            }

            waiting = null;
            rows.Add(entry);
        }

        return rows;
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
        for (int place = _entries.Count - 1; place >= 0 && found.Count < count; place--)
        {
            if (_entries[place] is not LoggedLine line)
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
}
