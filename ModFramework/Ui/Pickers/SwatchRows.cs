//----------------------------------------------------------------
//  SwatchRows.cs
//
//  Changelog:
//      Paulinchen  2026-12-03: Kept a color picked from Recent at its place there
//      Paulinchen  2026-12-02: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Ui.Theme;

namespace MGQParadox.ModFramework.Ui.Pickers;

/// <summary>
/// The Recent and Saved rows that every color picker shares: Recent holds the colors picked last,
/// newest first, as Office's Recent Colors, a color picked again staying where it is; Saved holds
/// the player's own colors, oldest first, and a 12th drops the oldest. Each color is "#RRGGBB".
/// </summary>
internal sealed class SwatchRows
{
    /// <summary>
    /// The most colors each row holds.
    /// </summary>
    public const int Most = 11;

    /// <summary>
    /// The colors picked last, newest first.
    /// </summary>
    private readonly List<string> _recent = [];

    /// <summary>
    /// The colors saved, oldest first.
    /// </summary>
    private readonly List<string> _saved = [];

    /// <summary>
    /// Gets the colors picked last, newest first.
    /// </summary>
    public IReadOnlyList<string> Recent => _recent;

    /// <summary>
    /// Gets the colors saved, oldest first.
    /// </summary>
    public IReadOnlyList<string> Saved => _saved;

    /// <summary>
    /// Takes the rows as the settings kept them, leaving out what is no color, a color twice and
    /// what lies past the most a row holds.
    /// </summary>
    /// <param name="recent">The colors picked last, newest first.</param>
    /// <param name="saved">The colors saved, oldest first.</param>
    public void Restore(IEnumerable<string> recent, IEnumerable<string> saved)
    {
        Fill(_recent, recent);
        Fill(_saved, saved);
    }

    /// <summary>
    /// Puts a color picked at the front of Recent unless it is there already, where it stays; the
    /// oldest falls off past the most.
    /// </summary>
    /// <param name="color">The color.</param>
    /// <returns>Null once taken, else why not.</returns>
    public string? Use(string color)
    {
        if (Normal(color) is not { } hex)
        {
            return $"{color} is no color; give \"#RRGGBB\".";
        }

        if (_recent.Contains(hex))
        {
            return null;
        }

        _recent.Insert(0, hex);
        if (_recent.Count > Most)
        {
            _recent.RemoveAt(_recent.Count - 1);
        }

        return null;
    }

    /// <summary>
    /// Saves a color at the end of Saved, once; a 12th drops the oldest.
    /// </summary>
    /// <param name="color">The color.</param>
    /// <returns>Null once taken or saved already, else why not.</returns>
    public string? Save(string color)
    {
        if (Normal(color) is not { } hex)
        {
            return $"{color} is no color; give \"#RRGGBB\".";
        }

        if (_saved.Contains(hex))
        {
            return null;
        }

        _saved.Add(hex);
        if (_saved.Count > Most)
        {
            _saved.RemoveAt(0);
        }

        return null;
    }

    /// <summary>
    /// Fills a row with the colors kept.
    /// </summary>
    /// <param name="row">The row.</param>
    /// <param name="colors">The colors.</param>
    private static void Fill(List<string> row, IEnumerable<string> colors)
    {
        row.Clear();
        row.AddRange(colors.Select(Normal).OfType<string>().Distinct(StringComparer.Ordinal).Take(Most));
    }

    /// <summary>
    /// Writes a color as "#RRGGBB" in capitals.
    /// </summary>
    /// <param name="color">The color as given.</param>
    /// <returns>The color, null for none.</returns>
    private static string? Normal(string color) =>
        Rgba.Read(color, null) is { } read ? $"#{read.Red:X2}{read.Green:X2}{read.Blue:X2}" : null;
}
