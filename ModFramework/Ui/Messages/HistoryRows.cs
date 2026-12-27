//----------------------------------------------------------------
//  HistoryRows.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System.Collections.Generic;
using Microsoft.Win32.SafeHandles;

namespace MGQParadox.ModFramework.Ui.Messages;

/// <summary>
/// The rows of a history up to its position, oldest first: where each starts in the file, which is
/// read only for the rows asked for.
/// </summary>
/// <param name="file">The history's file.</param>
internal sealed class HistoryRows(SafeFileHandle file)
{
    /// <summary>
    /// Where each row starts in the file.
    /// </summary>
    private readonly List<long> _starts = [];

    /// <summary>
    /// The numbers of the rows that are places, in order.
    /// </summary>
    private readonly List<int> _places = [];

    /// <summary>
    /// Tells how many rows there are.
    /// </summary>
    public int Count => _starts.Count;

    /// <summary>
    /// Tells the numbers of the rows that are places, in order.
    /// </summary>
    public IReadOnlyList<int> Places => _places;

    /// <summary>
    /// Adds the row after the last one.
    /// </summary>
    /// <param name="start">Where it starts in the file.</param>
    /// <param name="place">Whether it is a place.</param>
    public void Add(long start, bool place)
    {
        if (place)
        {
            _places.Add(_starts.Count);
        }

        _starts.Add(start);
    }

    /// <summary>
    /// Reads rows.
    /// </summary>
    /// <param name="first">The first row's number, within the rows.</param>
    /// <param name="count">How many, no more than there are from there on.</param>
    /// <returns>Each a <see cref="LoggedLine"/> or a marker's place name.</returns>
    public List<object> Read(int first, int count)
    {
        var reader = new HistoryRecords.Reader(file);
        var rows = new List<object>(count);
        for (int row = first; row < first + count; row++)
        {
            rows.Add(HistoryRecords.RowOf(reader.At(_starts[row])));
        }

        return rows;
    }
}
