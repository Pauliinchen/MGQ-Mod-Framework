//----------------------------------------------------------------
//  SpeakerList.cs
//
//  Changelog:
//      Paulinchen  2026-12-23: Took the event that runs a line as a figure
//                            - Skipped an entry whose page holds other Show Texts or whose line shows another face than when it was written
//                            - Knew an entry's figure by its map too, so it binds no event of another map
//      Paulinchen  2026-12-22: Bound the lines of common events too
//                            - Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text.Json;
using MGQParadox.ModFramework.Runtime;

namespace MGQParadox.ModFramework.Ui.Messages;

/// <summary>
/// Where a line is written: on a page of a map's event, or in a common event, there on any map or
/// on one alone.
/// </summary>
/// <param name="Map">The id of the map the event started on, or of the one a common event's line shows on, 0 there for any map.</param>
/// <param name="Event">The event's id, 0 for a common event.</param>
/// <param name="Page">The event's page as the editor numbers it, 0 for a common event.</param>
/// <param name="Common">The common event's id, 0 for an event's page.</param>
internal readonly record struct LineSource(int Map, int Event, int Page, int Common);

/// <summary>
/// The figure an entry of the speaker list binds its lines to.
/// </summary>
/// <param name="Figure">The event's id, <see cref="SpeakerList.Player"/> or <see cref="SpeakerList.Box"/>.</param>
/// <param name="Map">The map the event is on, which another map's event of that id is not.</param>
internal readonly record struct BoundFigure(int Figure, int Map);

/// <summary>
/// What an entry of the speaker list keeps of the lines it was written for, so an update of the
/// game or a translation that changed them switches the entry off instead of pointing at a wrong
/// figure.
/// </summary>
/// <param name="Texts">How many Show Texts the page or the common event held, 0 for any number.</param>
/// <param name="Faces">The faces of the entry's lines, none for any face.</param>
internal sealed record WrittenFor(int Texts, IReadOnlyList<LineFace> Faces)
{
    /// <summary>
    /// An entry that keeps nothing and binds its lines whatever they became.
    /// </summary>
    public static readonly WrittenFor Anything = new(0, []);

    /// <summary>
    /// Tells how a line differs from those the entry was written for.
    /// </summary>
    /// <param name="line">The line.</param>
    /// <returns>The difference, null for none.</returns>
    public string? Difference(SpeakerLine line)
    {
        if (Texts > 0 && line.Texts != Texts)
        {
            return $"there are {line.Texts} Show Texts there now, {Texts} when it was written";
        }

        bool Shown(LineFace face) =>
            string.Equals(face.File, line.Face, StringComparison.OrdinalIgnoreCase) && (face.File.Length == 0 || face.Index == line.FaceIndex);
        return Faces.Count == 0 || Faces.Any(Shown) ? null : $"the line shows the face \"{line.Face}\" {line.FaceIndex}, which none of its lines showed when it was written";
    }
}

/// <summary>
/// The speaker list: lines bound by hand to the figure that speaks them, as other engines bind each
/// line to its event. A line is known by where it is written (<see cref="LineSource"/>) and which
/// Show Text there it is, from 1; an entry without Show Texts binds every named line there no party
/// member speaks. It wins over every guess of <see cref="Speakers.Find"/>. The framework ships its
/// entries in speakers.json; mods add theirs through the topic.
/// </summary>
/// <remarks>
/// The key holds no name and no command index, as a translation renames the speakers and wraps the
/// text into more or fewer lines, which moves the commands but keeps the Show Texts in order.
/// </remarks>
internal sealed class SpeakerList
{
    /// <summary>
    /// The figure that is the player, "player" in the file.
    /// </summary>
    public const int Player = -1;

    /// <summary>
    /// The event that runs the line, "this_event" in the file: for a common event several events run.
    /// </summary>
    public const int ThisEvent = -2;

    /// <summary>
    /// No figure, for the box, "box" in the file.
    /// </summary>
    public const int Box = 0;

    /// <summary>
    /// The file built into the library with the framework's own entries.
    /// </summary>
    private const string ShippedFile = "speakers.json";

    /// <summary>
    /// The Show Text an entry for a whole page is kept under.
    /// </summary>
    private const int WholePage = 0;

    /// <summary>
    /// The figure of each line and what its entry was written for, by where the line is written and
    /// its Show Text, <see cref="WholePage"/> for all.
    /// </summary>
    private readonly Dictionary<(LineSource Source, int Text), (BoundFigure Figure, WrittenFor Lines)> _figures = [];

    /// <summary>
    /// How many lines it binds.
    /// </summary>
    public int Count => _figures.Count;

    /// <summary>
    /// Reads the framework's own entries from <see cref="ShippedFile"/>.
    /// </summary>
    /// <returns>The list.</returns>
    public static SpeakerList Shipped()
    {
        var list = new SpeakerList();
        using Stream? stream = typeof(SpeakerList).Assembly.GetManifestResourceStream(ShippedFile);
        if (stream is null)
        {
            Log.Write($"speaker list: {ShippedFile} is not built into the library, so the list starts empty");
            return list;
        }

        using JsonDocument document = JsonDocument.Parse(stream);
        foreach (JsonElement entry in document.RootElement.EnumerateArray())
        {
            var source = new LineSource(Number(entry, "map"), Number(entry, "event"), Number(entry, "page"), Number(entry, "common"));
            string? refusal = list.Add(source, Texts(entry), FigureText(entry), Number(entry, "figure_map"), new WrittenFor(Number(entry, "show_texts"), Faces(entry)));
            if (refusal != null)
            {
                Log.Write($"speaker list: {ShippedFile} has an entry it leaves out, for {Text(entry, "speaker")}: {refusal}");
            }
        }

        Log.Write($"speaker list: {list.Count} lines, pages and common events bound by {ShippedFile}");
        return list;
    }

    /// <summary>
    /// Binds Show Texts of an event's page or of a common event to a figure, replacing an entry of
    /// the same lines.
    /// </summary>
    /// <param name="source">Where the lines are written.</param>
    /// <param name="texts">Which Show Texts there, from 1; none for every named line there.</param>
    /// <param name="figure">The id of the event that shows the figure, "player",
    /// "this_event" or "box"; an event id only with a map.</param>
    /// <param name="figureMap">The map that event is on, for lines shown after the page moved the
    /// party there; 0 for the map of the lines.</param>
    /// <param name="lines">What the entry was written for, null for anything.</param>
    /// <returns>Why the entry is refused, null where it was added.</returns>
    public string? Add(LineSource source, IReadOnlyList<int> texts, string figure, int figureMap = 0, WrittenFor? lines = null)
    {
        int? bound = FigureOf(figure);
        int shownOn = figureMap == 0 ? source.Map : figureMap;
        bool page = source.Common == 0 && source.Map > 0 && source.Event > 0 && source.Page > 0;
        bool common = source.Common > 0 && source.Event == 0 && source.Page == 0 && source.Map >= 0 && (bound <= 0 || shownOn > 0);
        if (!(page || common) || texts.Any(text => text <= 0) || bound is null || figureMap < 0)
        {
            return $"map {source.Map}, event {source.Event}, page {source.Page}, common event {source.Common}, Show Texts [{string.Join(", ", texts)}], " +
                   $"figure \"{figure}\", figure map {figureMap} (a map, an event and a page, or a common event and, for an event id as the figure, a map; " +
                   "Show Texts from 1; a figure: an event id, player, this_event or box)";
        }

        IReadOnlyList<int> keys = texts.Count == 0 ? [WholePage] : texts;
        foreach (int text in keys)
        {
            _figures[(source, text)] = (new BoundFigure(bound.Value, shownOn), lines ?? WrittenFor.Anything);
        }

        return null;
    }

    /// <summary>
    /// Finds the figure a line is bound to: that of its own Show Text, else that of where it is
    /// written; for a common event's line, those of its map before those of any map. An entry written
    /// for other lines than there are now is skipped, which the log tells.
    /// </summary>
    /// <param name="line">The line; one of an event's page with no event or page and one no Show Text
    /// shows are bound to nothing.</param>
    /// <param name="wholePage">Whether an entry for all the lines there binds it: a named line no party
    /// member speaks.</param>
    /// <returns>The figure, null for a line it does not bind.</returns>
    public BoundFigure? Find(SpeakerLine line, bool wholePage)
    {
        LineSource source = line.Source;
        if (line.Text <= 0 || (source.Common == 0 && (source.Event <= 0 || source.Page <= 0)))
        {
            return null;
        }

        LineSource[] places = source.Common > 0 ? [source, source with { Map = 0 }] : [source];
        foreach (LineSource place in places)
        {
            if (!_figures.TryGetValue((place, line.Text), out (BoundFigure Figure, WrittenFor Lines) entry) &&
                !(wholePage && _figures.TryGetValue((place, WholePage), out entry)))
            {
                continue;
            }

            string? difference = entry.Lines.Difference(line);
            if (difference is null)
            {
                return entry.Figure;
            }

            Log.Write($"speaker list: skipped the entry for Show Text {line.Text} of map {place.Map}, event {place.Event}, page {place.Page}, common event {place.Common}: {difference}");
        }

        return null;
    }

    /// <summary>
    /// Reads a figure as the file and the topic write it.
    /// </summary>
    /// <param name="figure">An event id, "player", "this_event" or "box".</param>
    /// <returns>The figure, null for none of these.</returns>
    private static int? FigureOf(string figure) => figure switch
    {
        "player" => Player,
        "this_event" => ThisEvent,
        "box" => Box,
        _ => int.TryParse(figure, NumberStyles.None, CultureInfo.InvariantCulture, out int id) && id > 0 ? id : null,
    };

    /// <summary>
    /// Reads a number of an entry of the file.
    /// </summary>
    /// <param name="entry">The entry.</param>
    /// <param name="name">The field's name.</param>
    /// <returns>The number, 0 where it has none.</returns>
    private static int Number(JsonElement entry, string name) =>
        entry.TryGetProperty(name, out JsonElement value) && value.ValueKind == JsonValueKind.Number && value.TryGetInt32(out int number) ? number : 0;

    /// <summary>
    /// Reads the Show Texts of an entry of the file.
    /// </summary>
    /// <param name="entry">The entry.</param>
    /// <returns>The numbers, none where it has none; a value that is no number as 0, which is refused.</returns>
    private static List<int> Texts(JsonElement entry) =>
        entry.TryGetProperty("texts", out JsonElement value) && value.ValueKind == JsonValueKind.Array
            ? value.EnumerateArray().Select(each => each.ValueKind == JsonValueKind.Number && each.TryGetInt32(out int number) ? number : 0).ToList()
            : [];

    /// <summary>
    /// Reads the faces of an entry of the file, each as "slime_fc1/2", the face file and the face's
    /// place in it, "" for a line without a face.
    /// </summary>
    /// <param name="entry">The entry.</param>
    /// <returns>The faces, none where it has none.</returns>
    private static List<LineFace> Faces(JsonElement entry)
    {
        var faces = new List<LineFace>();
        if (entry.TryGetProperty("faces", out JsonElement value) && value.ValueKind == JsonValueKind.Array)
        {
            foreach (string face in value.EnumerateArray().Select(each => each.ToString()))
            {
                int cut = face.LastIndexOf('/');
                bool placed = int.TryParse(face.AsSpan(cut + 1), NumberStyles.None, CultureInfo.InvariantCulture, out int index);
                faces.Add(placed && cut > 0 ? new LineFace(face[..cut], index) : new LineFace(face, 0));
            }
        }

        return faces;
    }

    /// <summary>
    /// Reads a text of an entry of the file.
    /// </summary>
    /// <param name="entry">The entry.</param>
    /// <param name="name">The field's name.</param>
    /// <returns>The text, "" where it has none.</returns>
    private static string Text(JsonElement entry, string name) =>
        entry.TryGetProperty(name, out JsonElement value) && value.ValueKind == JsonValueKind.String ? value.GetString() ?? "" : "";

    /// <summary>
    /// Reads an entry's figure, a number or a text, as text.
    /// </summary>
    /// <param name="entry">The entry.</param>
    /// <returns>The figure as text, "" where it has none.</returns>
    private static string FigureText(JsonElement entry) =>
        entry.TryGetProperty("figure", out JsonElement value) && value.ValueKind == JsonValueKind.Number
            ? value.GetRawText()
            : Text(entry, "figure");
}
