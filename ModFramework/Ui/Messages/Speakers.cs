//----------------------------------------------------------------
//  Speakers.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Parted a message as its page holds it into its speaker and its text, for the quests too
//      Paulinchen  2026-12-23: Read a name in a message's first row in every game, where it has no name box code, its affection in either kind of brackets
//                            - Knew an actor by the Japanese name of the lines a translation has not reached yet
//                            - Handed each half's bubble to the pick of the place that covers fewest as a place of one box
//                            - Left a line to the actor who bears just a half's name, unless it shows a face of the pair's
//                            - Knew a party member who is a pair by each half of its name
//                            - Took the event that runs a line as a figure the speaker list names
//                            - Told the speaker list how many Show Texts there are where a line is written
//                            - Named no figure after a neighbor who is drawn as that speaker
//                            - Named a figure after the speaker of its page whose sheet it shows, not the first one its page names
//                            - Took the event that runs a line where it shows a sheet of the speaker, before a nearer twin
//                            - Told nobody where several figures fit a line and none stands alone near it
//                            - Knew a line by the map its event started on, so no event of another map runs it
//                            - Read the name the untranslated game writes as a message's first row
//                            - Named the pick of a screen half for a speaker's bubble after the half, as the plate is gone
//      Paulinchen  2026-12-22: Found a speaker by the speaker list first, by an event's own name past the party's lines, and by the sheets the game's maps give a name
//                            - Bound common events' lines in the speaker list
//                            - Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text.RegularExpressions;
using MGQParadox.ModFramework.Ui.Layout;
using MGQParadox.ModFramework.Ui.Text;

namespace MGQParadox.ModFramework.Ui.Messages;

/// <summary>
/// A party member as a line's speaker may be: their name, and whether the map shows them, as the
/// player or a visible follower.
/// </summary>
/// <param name="Name">The name.</param>
/// <param name="Shown">Whether the map shows them.</param>
internal readonly record struct ShownMember(string Name, bool Shown);

/// <summary>
/// A tile of the map.
/// </summary>
/// <param name="X">Its column.</param>
/// <param name="Y">Its row.</param>
internal readonly record struct MapTile(int X, int Y)
{
    /// <summary>
    /// Tells how many steps lie between two tiles.
    /// </summary>
    /// <param name="other">The other tile.</param>
    /// <returns>The steps.</returns>
    public int Steps(MapTile other) => Math.Abs(X - other.X) + Math.Abs(Y - other.Y);
}

/// <summary>
/// A name a party member speaks under: their own, or for a pair that of one half.
/// </summary>
/// <param name="Name">The name.</param>
/// <param name="Member">The member's own name.</param>
/// <param name="Sheets">The member's sheets.</param>
internal readonly record struct PartyName(string Name, string Member, List<CharacterSheet> Sheets);

/// <summary>
/// An event of the map as a line's speaker may be.
/// </summary>
/// <param name="Id">The event's id.</param>
/// <param name="Names">The speakers its page names.</param>
/// <param name="Sheet">The character sheet it shows now.</param>
/// <param name="Index">The character's place on the sheet.</param>
/// <param name="Figure">Whether it shows a character, see <see cref="Speakers.ShowsFigure"/>.</param>
/// <param name="At">Where it stands.</param>
internal readonly record struct MapFigure(int Id, IReadOnlyList<SpokenName> Names, string Sheet, int Index, bool Figure, MapTile At);

/// <summary>
/// A character on a character sheet.
/// </summary>
/// <param name="Sheet">The sheet's file name.</param>
/// <param name="Index">The character's place on the sheet.</param>
internal readonly record struct CharacterSheet(string Sheet, int Index);

/// <summary>
/// The line whose speaker is asked for.
/// </summary>
/// <param name="Name">The name box's text.</param>
/// <param name="Face">The line's face file, "" for none.</param>
/// <param name="FaceIndex">The face's place in its file.</param>
/// <param name="Source">Where it is written, for the speaker list.</param>
/// <param name="Text">Which Show Text there it is, from 1; 0 for a line no Show Text shows.</param>
/// <param name="Map">The id of the map shown.</param>
/// <param name="Running">The place among the map's events of the event that runs it, -1 for none.</param>
/// <param name="Player">Where the player stands.</param>
/// <param name="Texts">How many Show Texts there are where it is written, 0 where nobody told.</param>
internal readonly record struct SpeakerLine(string Name, string Face, int FaceIndex, LineSource Source, int Text, int Map, int Running, MapTile Player, int Texts = 0);

/// <summary>
/// What finds a speaker's figure besides the map: the database's actors, the speaker list and the
/// sheets the game's maps give each name.
/// </summary>
internal sealed class SpeakerSources
{
    /// <summary>
    /// The sheets of the database's actors, by the actor's plain name in any case.
    /// </summary>
    private Dictionary<string, List<CharacterSheet>> _actorSheets = new(StringComparer.OrdinalIgnoreCase);

    /// <summary>
    /// The sheets of the database's actors, by the actor's face file in any case and the face's
    /// place in it.
    /// </summary>
    private Dictionary<string, List<(int FaceIndex, CharacterSheet Sheet)>> _faceSheets = new(StringComparer.OrdinalIgnoreCase);

    /// <summary>
    /// Whose faces the database's actors show, each a <see cref="Speakers.FaceKey"/>, by the actor's
    /// plain name in any case.
    /// </summary>
    private Dictionary<string, HashSet<string>> _actorFaces = new(StringComparer.OrdinalIgnoreCase);

    /// <summary>
    /// The database's actors in the order of their ids, from 1, none before the scripts hand them over.
    /// </summary>
    public IReadOnlyList<ActorSheet> Actors { get; private set; } = [];

    /// <summary>
    /// Takes the database's actors, their sheets read by name and by face once, as every line asks
    /// for them.
    /// </summary>
    /// <param name="actors">The actors, in the order of their ids.</param>
    public void SetActors(IReadOnlyList<ActorSheet> actors)
    {
        Actors = actors;
        ActorSheet[] drawn = actors.Where(actor => actor.Sheet.Length > 0).ToArray();
        _actorSheets = drawn.GroupBy(actor => Speakers.PlainName(actor.Name), StringComparer.OrdinalIgnoreCase)
            .ToDictionary(named => named.Key, named => named.Select(actor => new CharacterSheet(actor.Sheet, actor.Index)).ToList(), StringComparer.OrdinalIgnoreCase);
        _faceSheets = drawn.Where(actor => actor.Face.Length > 0).GroupBy(actor => actor.Face, StringComparer.OrdinalIgnoreCase)
            .ToDictionary(faced => faced.Key, faced => faced.Select(actor => (actor.FaceIndex, new CharacterSheet(actor.Sheet, actor.Index))).ToList(), StringComparer.OrdinalIgnoreCase);
        _actorFaces = actors.GroupBy(actor => Speakers.PlainName(actor.Name), StringComparer.OrdinalIgnoreCase)
            .ToDictionary(named => named.Key, named => named.Select(actor => Speakers.FaceKey(actor.Face)).OfType<string>().ToHashSet(), StringComparer.OrdinalIgnoreCase);
    }

    /// <summary>
    /// Tells whether a line under a half of a pair's name is the pair's: no actor of the database
    /// bears just that name, or the line shows one of the pair's faces, as the game has a Lilith
    /// beside "Lilith &amp; Lilim".
    /// </summary>
    /// <param name="pair">The pair's plain name.</param>
    /// <param name="half">The half.</param>
    /// <param name="faces">The faces the half speaks with.</param>
    /// <returns>Whether it is.</returns>
    public bool IsHalf(string pair, string half, IEnumerable<LineFace> faces) =>
        !_actorFaces.ContainsKey(half) || (_actorFaces.TryGetValue(pair, out HashSet<string>? own) && faces.Any(face => Speakers.FaceKey(face.File) is string key && own.Contains(key)));

    /// <summary>
    /// Tells whether an actor of the database has a name and a sheet.
    /// </summary>
    /// <param name="wanted">The plain name.</param>
    /// <returns>Whether one does.</returns>
    public bool IsActor(string wanted) => _actorSheets.ContainsKey(wanted);

    /// <summary>
    /// Lists the sheets a speaker's name points to: those of the actors of that name, and those the
    /// game's maps give it (<see cref="SpeakerSheets"/>).
    /// </summary>
    /// <param name="wanted">The speaker's plain name.</param>
    /// <returns>The sheets, none for a name neither knows.</returns>
    public List<CharacterSheet> SheetsOfName(string wanted)
    {
        var sheets = new List<CharacterSheet>(Sheets.OfName(wanted));
        if (_actorSheets.TryGetValue(wanted, out List<CharacterSheet>? actors))
        {
            sheets.AddRange(actors);
        }

        return sheets;
    }

    /// <summary>
    /// Lists the sheets a face points to: those of the actors with that face, the face file itself
    /// as a sheet, as a villager's face may be a character sheet, and those the game's maps give it.
    /// </summary>
    /// <param name="face">The face.</param>
    /// <returns>The sheets, none for no face.</returns>
    public List<CharacterSheet> SheetsOfFace(LineFace face)
    {
        if (face.File.Length == 0)
        {
            return [];
        }

        var sheets = new List<CharacterSheet>(Sheets.OfFace(face)) { new(face.File, face.Index) };
        if (_faceSheets.TryGetValue(face.File, out List<(int FaceIndex, CharacterSheet Sheet)>? actors))
        {
            sheets.AddRange(actors.Where(actor => actor.FaceIndex == face.Index).Select(actor => actor.Sheet));
        }

        return sheets;
    }

    /// <summary>
    /// The speaker list.
    /// </summary>
    public SpeakerList List { get; } = SpeakerList.Shipped();

    /// <summary>
    /// The sheets the game's maps give each speaker, which a background thread hands over.
    /// </summary>
    private volatile SpeakerSheets _sheets = SpeakerSheets.Empty;

    /// <summary>
    /// The speakers each event's page names on the map shown, by the event's id, as the scripts sent
    /// them last.
    /// </summary>
    private readonly Dictionary<int, IReadOnlyList<SpokenName>> _names = [];

    /// <summary>
    /// The map <see cref="_names"/> holds the events of.
    /// </summary>
    private int _namesMap;

    /// <summary>
    /// The sheets the game's maps give each speaker, empty until they are read.
    /// </summary>
    public SpeakerSheets Sheets
    {
        get => _sheets;
        set => _sheets = value;
    }

    /// <summary>
    /// Tells the speakers an event's page names, whose Show Texts the scripts send only when the page
    /// is new to them, so a map's long pages cross the bridge and are read once.
    /// </summary>
    /// <param name="map">The map's id; another map forgets the names kept.</param>
    /// <param name="eventId">The event's id.</param>
    /// <param name="sent">The page's Show Texts sent now, null for those sent before.</param>
    /// <returns>The speakers, each under the name this game gives them (<see
    /// cref="SpeakerSheets.NameHere"/>), none where none were sent.</returns>
    public IReadOnlyList<SpokenName> Names(int map, int eventId, IEnumerable<PageMessage>? sent)
    {
        if (map != _namesMap)
        {
            _names.Clear();
            _namesMap = map;
        }

        if (sent != null)
        {
            _names[eventId] = SpokenName.Of(sent);
        }

        return _names.TryGetValue(eventId, out IReadOnlyList<SpokenName>? kept) ? Sheets.NamesHere(kept) : [];
    }
}

/// <summary>
/// An actor of the database with the face and the character sheet the game draws them with.
/// </summary>
/// <param name="Name">The name.</param>
/// <param name="Face">The face file.</param>
/// <param name="FaceIndex">The face's place in the file.</param>
/// <param name="Sheet">The character sheet.</param>
/// <param name="Index">The character's place on the sheet.</param>
internal readonly record struct ActorSheet(string Name, string Face, int FaceIndex, string Sheet, int Index);

/// <summary>
/// Who speaks a line: a party member or an event of the map, by their place in the lists asked.
/// </summary>
/// <param name="Member">The member's place, -1 for none.</param>
/// <param name="Event">The event's place, -1 for none.</param>
/// <param name="By">What found them, or why nobody was found, for the log, such as "the speaker list".</param>
internal readonly record struct SpeakerMatch(int Member, int Event, string By);

/// <summary>
/// The rules that tie a story line to who speaks it and where its box goes: a speaker's plain
/// name, the party member or the map's event that speaks it, whether a shown picture is a
/// full-body picture and of whom, and the half of the screen a bubble covers the fewest sprites in.
/// </summary>
internal static partial class Speakers
{
    /// <summary>
    /// No party member and no event.
    /// </summary>
    public static readonly SpeakerMatch Nobody = new(-1, -1, "nobody found: no figure on the map fits");

    /// <summary>
    /// The most steps between figures that talk with each other: where a line is said and the one
    /// figure of several that fit it which speaks it, or neighbors who share a page's names.
    /// </summary>
    private const int NearSteps = 3;

    /// <summary>
    /// What the number of the variable that holds an actor's affection is more than the actor's id, as
    /// the game's ACTOR_REL_BASE.
    /// </summary>
    private const int AffectionVariables = 3000;

    /// <summary>
    /// Matches a remark in brackets with a colon, such as "(Affection:35)" or （好感度：35）.
    /// </summary>
    private const string RemarkPattern = @"[(（][^()（）\n]*[:：][^()（）\n]*[)）]";

    /// <summary>
    /// The half a bubble takes where both cover as many sprites as each other and the leader stands
    /// in the middle.
    /// </summary>
    public const string Left = "left";

    /// <summary>
    /// The other half.
    /// </summary>
    public const string Right = "right";

    /// <summary>
    /// Tells a text as it reads: the game's codes taken out (<see cref="Escapes.Plain"/>), every run
    /// of white space one space, the ends trimmed.
    /// </summary>
    /// <param name="text">The text as the game's message converted it.</param>
    /// <returns>The plain text.</returns>
    public static string PlainText(string text) =>
        Spaces().Replace(Escapes.Plain(text ?? ""), " ").Trim();

    /// <summary>
    /// Tells a speaker's name as it reads, without the codes and without a trailing remark in
    /// brackets with a colon, such as a companion's "(Affection:35)" or （好感度：35）.
    /// </summary>
    /// <param name="name">The name the message's name box got.</param>
    /// <returns>The plain name.</returns>
    public static string PlainName(string name) => Remark().Replace(PlainText(name), "").Trim();

    /// <summary>
    /// Lists the names a party member speaks under: their own, and for a pair, such as "Pina &amp; Pii",
    /// each half.
    /// </summary>
    /// <param name="member">The member's plain name.</param>
    /// <param name="sources">What tells the member's sheets.</param>
    /// <returns>The names, the member's own first.</returns>
    private static List<PartyName> NamesOf(string member, SpeakerSources sources)
    {
        List<CharacterSheet> sheets = sources.SheetsOfName(member);
        string[] halves = PairSign().Split(member);
        return [new PartyName(member, member, sheets), .. halves.Length > 1 ? halves.Select(half => new PartyName(half, member, sheets)) : []];
    }

    /// <summary>
    /// Tells whether a party member speaks a line or a page's lines under one of their names; under a
    /// half of a pair's only where <see cref="SpeakerSources.IsHalf"/> says so.
    /// </summary>
    /// <param name="own">The member's name.</param>
    /// <param name="speaker">The speaker's plain name.</param>
    /// <param name="faces">The faces the speaker shows.</param>
    /// <param name="sources">What tells whose a half's name is.</param>
    /// <returns>Whether they do.</returns>
    private static bool SpeaksAs(PartyName own, string speaker, IEnumerable<LineFace> faces, SpeakerSources sources) =>
        Same(own.Name, speaker) && (Same(own.Name, own.Member) || sources.IsHalf(own.Member, own.Name, faces));

    /// <summary>
    /// Tells the speaker a message names: in its name box code, such as \n&lt;Hans&gt;, else in its
    /// first row (<see cref="FirstRow"/>), as the untranslated game writes every name and a
    /// translation the names of the messages it has not reached yet.
    /// </summary>
    /// <param name="message">The message's rows as the page holds them, their codes written with a backslash.</param>
    /// <returns>The plain name, "" for a message that names none.</returns>
    public static string NamedIn(string message) => Parted(message).Name;

    /// <summary>
    /// Parts a message into the speaker it names, see <see cref="NamedIn"/>, and its text without that name.
    /// </summary>
    /// <param name="message">The message's rows as the page holds them, their codes written with a backslash.</param>
    /// <returns>The plain name, "" for a message that names none, and the text with its codes as <c>\e</c> codes.</returns>
    public static (string Name, string Text) Parted(string message)
    {
        string text = message.Replace('\\', (char)Escapes.EscapePoint);
        Match named = Named().Match(text);
        return named.Success ? (PlainName(named.Groups[1].Value), text.Remove(named.Index, named.Length)) : FirstRow(text);
    }

    /// <summary>
    /// Parts a message into the name its first row holds, such as 【ハンス】, 【アリス】（好感度：35） or
    /// a translation's 【アリス】(Affection:35), and the text after it. A row with nothing after it stays
    /// the text.
    /// </summary>
    /// <param name="message">The message, its codes as the game's message converted them.</param>
    /// <returns>The plain name, "" for a message whose first row is no name, and the text.</returns>
    public static (string Name, string Text) FirstRow(string message)
    {
        Match row = NameRow().Match(message);
        return row.Success ? (PlainName(row.Groups[1].Value), message[row.Length..]) : ("", message);
    }

    /// <summary>
    /// Tells the actor whose affection a message's first row shows behind the name, such as actor 5
    /// of 【アリス】（好感度：\V[3005]）, which is the same in every language.
    /// </summary>
    /// <param name="message">The message's rows as the page holds them.</param>
    /// <returns>The actor's id, 0 for a message that shows none.</returns>
    public static int AffectionIn(string message)
    {
        Match row = AffectionRow().Match(message);
        return row.Success ? int.Parse(row.Groups[1].Value, CultureInfo.InvariantCulture) - AffectionVariables : 0;
    }

    /// <summary>
    /// Tells whether a name is written in Japanese while another of the same person is not.
    /// </summary>
    /// <param name="name">The name.</param>
    /// <param name="other">The other name.</param>
    /// <returns>Whether it is.</returns>
    public static bool IsJapaneseFor(string name, string other) => Japanese().IsMatch(name) && !Japanese().IsMatch(other);

    /// <summary>
    /// Tells an event's own name: of the speakers its page names, party members left out, the first
    /// it is drawn as, else one who is no actor of the database, whose sheets would be known (see
    /// <see cref="StrangerName"/>). A page often opens with another's line, as neighbors share one
    /// conversation.
    /// </summary>
    /// <param name="figure">The event.</param>
    /// <param name="party">The names of the party's members; a member the event is drawn as may still
    /// name it, as a companion's figure speaks for itself until the page has them join.</param>
    /// <param name="events">The map's events.</param>
    /// <param name="sources">What tells a speaker's sheets.</param>
    /// <returns>The name, "" for none.</returns>
    public static string OwnName(MapFigure figure, IReadOnlyList<PartyName> party, IReadOnlyList<MapFigure> events, SpeakerSources sources)
    {
        var strangers = new List<SpokenName>();
        foreach (SpokenName spoken in figure.Names)
        {
            if (party.Any(member => SpeaksAs(member, spoken.Name, spoken.Faces, sources) && !Shows(figure, member.Sheets)))
            {
                continue;
            }

            if (DrawnAs(figure, spoken, sources))
            {
                return spoken.Name;
            }

            if (!sources.IsActor(spoken.Name))
            {
                strangers.Add(spoken);
            }
        }

        return strangers.Count > 1 ? StrangerName(figure, strangers, events, sources) : strangers.FirstOrDefault()?.Name ?? "";
    }

    /// <summary>
    /// Tells which of several strangers its page names an event is: the first, unless an event near it
    /// is drawn as them; then the only one whom no event near is drawn as, unless another event near
    /// may be them as well.
    /// </summary>
    /// <param name="figure">The event.</param>
    /// <param name="strangers">The speakers its page names who are no actors, none of whom it is drawn as.</param>
    /// <param name="events">The map's events.</param>
    /// <param name="sources">What tells a speaker's sheets.</param>
    /// <returns>The name, "" where nothing tells which.</returns>
    private static string StrangerName(MapFigure figure, List<SpokenName> strangers, IReadOnlyList<MapFigure> events, SpeakerSources sources)
    {
        List<MapFigure> near = events.Where(other => other.Figure && other.Id != figure.Id && other.At.Steps(figure.At) <= NearSteps).ToList();
        List<SpokenName> left = strangers.FindAll(spoken => !near.Exists(other => DrawnAs(other, spoken, sources)));
        if (left.Count > 0 && ReferenceEquals(left[0], strangers[0]))
        {
            return strangers[0].Name;
        }

        bool MayBe(MapFigure other, string name) =>
            other.Names.Any(spoken => Same(spoken.Name, name)) && !other.Names.Any(spoken => DrawnAs(other, spoken, sources));
        return left.Count == 1 && !near.Exists(other => MayBe(other, left[0].Name)) ? left[0].Name : "";
    }

    /// <summary>
    /// Tells whether an event shows a sheet of a speaker's name or of a face they speak with.
    /// </summary>
    /// <param name="figure">The event.</param>
    /// <param name="spoken">The speaker.</param>
    /// <param name="sources">What tells a speaker's sheets.</param>
    /// <returns>Whether it does.</returns>
    private static bool DrawnAs(MapFigure figure, SpokenName spoken, SpeakerSources sources) =>
        Shows(figure, sources.SheetsOfName(spoken.Name)) || spoken.Faces.Any(face => Shows(figure, sources.SheetsOfFace(face)));

    /// <summary>
    /// Tells whether an event's graphic shows a character: a sheet that is no object sheet (its name
    /// starting with ! or $!), no tile, not see-through.
    /// </summary>
    /// <param name="sheet">The character sheet, "" for none.</param>
    /// <param name="tile">The tile it shows, 0 for none.</param>
    /// <param name="transparent">Whether it is see-through.</param>
    /// <returns>Whether it does.</returns>
    public static bool ShowsFigure(string sheet, int tile, bool transparent) =>
        sheet.Length > 0 && !ObjectSheet().IsMatch(sheet) && tile == 0 && !transparent;

    /// <summary>
    /// Finds who speaks a line, the first of: the figure the speaker list binds it to; a party member
    /// of the name (see <see cref="NamesOf"/>) the map shows; the event that runs the line, where its own name is the speaker or
    /// it shows one of their sheets, unless it names itself someone else and the speaker names another
    /// event; of the events that name themselves nobody else, the one that
    /// shows a sheet of the line's face, else a sheet of the speaker's name; the event whose own name
    /// is the speaker; a party member of the name the map does not show, for a bubble in a screen
    /// half; else nobody. Where several events fit a step, see <see cref="OneOf"/>.
    /// </summary>
    /// <param name="line">The line.</param>
    /// <param name="members">The party's battle members, in order, the leader first.</param>
    /// <param name="party">The plain names of all the party's members, for the events' own names.</param>
    /// <param name="events">The map's events.</param>
    /// <param name="sources">The actors, the speaker list and the sheets of the maps.</param>
    /// <returns>The member or the event that speaks, or nobody with the reason.</returns>
    public static SpeakerMatch Find(SpeakerLine line, IReadOnlyList<ShownMember> members, IReadOnlyList<string> party,
        IReadOnlyList<MapFigure> events, SpeakerSources sources)
    {
        string wanted = sources.Sheets.NameHere(PlainName(line.Name));
        LineFace[] faces = [new LineFace(line.Face, line.FaceIndex)];
        List<PartyName> partyNames = party.SelectMany(name => NamesOf(name, sources)).ToList();
        bool storyFigure = wanted.Length > 0 && !partyNames.Exists(own => SpeaksAs(own, wanted, faces, sources));
        if (sources.List.Find(line, storyFigure) is BoundFigure bound)
        {
            return Bound(bound, line, members, events);
        }

        if (wanted.Length == 0)
        {
            return Nobody with { By = "nobody: the line names no speaker" };
        }

        // A half's line is the pair's even where the actor of just that name is in the party too.
        List<List<PartyName>> memberNames = members.Select(each => NamesOf(PlainName(each.Name), sources)).ToList();
        int member = memberNames.FindIndex(names => names.Skip(1).Any(half => SpeaksAs(half, wanted, faces, sources)));
        if (member < 0)
        {
            member = memberNames.FindIndex(names => Same(names[0].Name, wanted));
        }

        if (member >= 0 && members[member].Shown)
        {
            return new SpeakerMatch(member, -1, "the party member shown");
        }

        string[] own = events.Select(figure => figure.Figure ? OwnName(figure, partyNames, events, sources) : "").ToArray();
        List<CharacterSheet> faceSheets = sources.SheetsOfFace(faces[0]);
        List<CharacterSheet> nameSheets = sources.SheetsOfName(wanted);
        MapFigure? running = line.Running >= 0 && line.Running < events.Count && events[line.Running].Figure ? events[line.Running] : null;
        if (running is MapFigure runs)
        {
            if (Same(own[line.Running], wanted))
            {
                return new SpeakerMatch(-1, line.Running, "the event's own name");
            }

            bool elsewhere = own[line.Running].Length > 0 && own.Any(name => Same(name, wanted));
            if (!elsewhere && (Shows(runs, faceSheets) || Shows(runs, nameSheets)))
            {
                return new SpeakerMatch(-1, line.Running, "the event's own sheet");
            }
        }

        MapTile at = running?.At ?? line.Player;
        bool Named(int place) => Same(own[place], wanted);
        bool Free(int place) => own[place].Length == 0 || Named(place);
        return OneOf(place => Free(place) && Shows(events[place], faceSheets), Named, "the face's sheet", events, at)
            ?? OneOf(place => Free(place) && Shows(events[place], nameSheets), Named, "the name's sheet", events, at)
            ?? OneOf(Named, Named, "an event's own name", events, at)
            ?? (member >= 0 ? new SpeakerMatch(member, -1, "the party member not shown") : Nobody);
    }

    /// <summary>
    /// Picks the one event that fits a step: the only one; else, of those near where the line is said,
    /// at the event that runs it or at the player, or of all where none is near, the only one, or the
    /// only one whose own name is the speaker. Several others look alike, and a pointer at the wrong
    /// one is worse than none.
    /// </summary>
    /// <param name="fits">Tells whether the event at a place fits.</param>
    /// <param name="named">Tells whether the own name of the event at a place is the speaker.</param>
    /// <param name="by">What the step goes by, for the log.</param>
    /// <param name="events">The map's events.</param>
    /// <param name="at">Where the line is said.</param>
    /// <returns>The event, nobody where several fit, null where none does.</returns>
    private static SpeakerMatch? OneOf(Func<int, bool> fits, Func<int, bool> named, string by, IReadOnlyList<MapFigure> events, MapTile at)
    {
        List<int> found = Enumerable.Range(0, events.Count).Where(place => events[place].Figure && fits(place)).ToList();
        if (found.Count == 0)
        {
            return null;
        }

        if (found.Count == 1)
        {
            return new SpeakerMatch(-1, found[0], by);
        }

        List<int> near = found.FindAll(place => events[place].At.Steps(at) <= NearSteps);
        if (near.Count == 1)
        {
            return new SpeakerMatch(-1, near[0], $"{by}, the only one near of {found.Count}");
        }

        List<int> left = near.Count > 0 ? near : found;
        List<int> namesakes = left.FindAll(place => named(place));
        return namesakes.Count == 1
            ? new SpeakerMatch(-1, namesakes[0], $"{by}, the only one of that name of {left.Count}")
            : Nobody with { By = $"nobody: {by} fits the events {string.Join(", ", left.Select(place => events[place].Id))}" };
    }

    /// <summary>
    /// Tells who speaks for a figure the speaker list names: the leader for the player, the event that
    /// runs the line, the event of that id while its map is the one shown, else nobody.
    /// </summary>
    /// <param name="bound">The figure.</param>
    /// <param name="line">The line.</param>
    /// <param name="members">The party's battle members, the leader first.</param>
    /// <param name="events">The map's events.</param>
    /// <returns>The match.</returns>
    private static SpeakerMatch Bound(BoundFigure bound, SpeakerLine line, IReadOnlyList<ShownMember> members, IReadOnlyList<MapFigure> events)
    {
        const string By = "the speaker list";
        if (bound.Figure == SpeakerList.Player && members.Count > 0)
        {
            return new SpeakerMatch(0, -1, By);
        }

        if (bound.Figure == SpeakerList.ThisEvent && line.Running >= 0)
        {
            return new SpeakerMatch(-1, line.Running, By);
        }

        if (bound.Figure > 0 && bound.Map != line.Map)
        {
            return Nobody with { By = $"nobody: {By} binds event {bound.Figure} of map {bound.Map}, and map {line.Map} shows" };
        }

        for (int place = 0; place < events.Count && bound.Figure > 0; place++)
        {
            if (events[place].Id == bound.Figure)
            {
                return new SpeakerMatch(-1, place, By);
            }
        }

        return Nobody with { By = $"nobody: {By}" };
    }

    /// <summary>
    /// Tells whether an event shows one of some sheets.
    /// </summary>
    /// <param name="figure">The event.</param>
    /// <param name="sheets">The sheets.</param>
    /// <returns>Whether it does.</returns>
    private static bool Shows(MapFigure figure, List<CharacterSheet> sheets) =>
        sheets.Exists(sheet => sheet.Index == figure.Index && string.Equals(sheet.Sheet, figure.Sheet, StringComparison.OrdinalIgnoreCase));

    /// <summary>
    /// Tells whether two plain names are the same, in any case.
    /// </summary>
    /// <param name="name">A name.</param>
    /// <param name="other">Another.</param>
    /// <returns>Whether they are.</returns>
    private static bool Same(string name, string other) => string.Equals(name, other, StringComparison.OrdinalIgnoreCase);

    /// <summary>
    /// Tells whose full-body picture a picture file is: the game names those "NN_name_stNN", such
    /// as "80_alice_st01".
    /// </summary>
    /// <param name="picture">The picture's file name.</param>
    /// <returns>The character's key, such as "alice"; null for any other picture.</returns>
    public static string? PictureKey(string picture)
    {
        Match found = FullBody().Match(picture ?? "");
        return found.Success ? found.Groups[1].Value.ToLowerInvariant() : null;
    }

    /// <summary>
    /// Tells whose face a face file is: the game names those "name_fcN", such as "alice_fc5".
    /// </summary>
    /// <param name="face">The face's file name.</param>
    /// <returns>The character's key, such as "alice"; null for a file of another name.</returns>
    public static string? FaceKey(string face)
    {
        Match found = FaceFile().Match(face ?? "");
        return found.Success ? found.Groups[1].Value.ToLowerInvariant() : null;
    }

    /// <summary>
    /// Picks the half of the screen whose bubble covers the fewest sprites (<see
    /// cref="LayoutRect.LeastCovering"/>); on a tie the half away from the leader, the left one
    /// where the leader stands at the middle.
    /// </summary>
    /// <param name="left">The bubble in the middle of the left half.</param>
    /// <param name="right">The bubble in the middle of the right half.</param>
    /// <param name="sprites">The sprites that matter, such as the party's and the events' on the screen.</param>
    /// <param name="leaderX">The leader's middle on the screen.</param>
    /// <param name="middle">Where the halves part.</param>
    /// <returns><see cref="Left"/> or <see cref="Right"/>.</returns>
    public static string HalfSide(LayoutRect left, LayoutRect right, IReadOnlyList<LayoutRect> sprites, int leaderX, int middle)
    {
        bool rightFirst = leaderX < middle;
        int least = LayoutRect.LeastCovering(rightFirst ? [[right], [left]] : [[left], [right]], sprites);
        return (least == 0) == rightFirst ? Right : Left;
    }

    /// <summary>
    /// The name box code of a message, such as \n&lt;Hans&gt; or \nc&lt;Hans&gt;.
    /// </summary>
    [GeneratedRegex(@"\en[1-5cr]?<(.+?)>", RegexOptions.IgnoreCase)]
    private static partial Regex Named();

    /// <summary>
    /// A first row that is a name in lenticular brackets, with or without a remark after it, and
    /// has text after it.
    /// </summary>
    [GeneratedRegex(@"\A\s*【([^【】\n]+)】[ \u3000]*(?:" + RemarkPattern + @"[ \u3000]*)?\n(?=\s*\S)")]
    private static partial Regex NameRow();

    /// <summary>
    /// A first row that is a name with the variable of an actor's affection after it.
    /// </summary>
    [GeneratedRegex(@"\A\s*【[^【】\n]+】[ \u3000]*[(（][^()（）\n]*[:：]\\V\[([0-9]{1,6})\]", RegexOptions.IgnoreCase)]
    private static partial Regex AffectionRow();

    /// <summary>
    /// A letter of the Japanese script.
    /// </summary>
    [GeneratedRegex(@"[\p{IsHiragana}\p{IsKatakana}\p{IsCJKUnifiedIdeographs}]")]
    private static partial Regex Japanese();

    /// <summary>
    /// An object sheet's name, as the game reads it: starting with ! or $!.
    /// </summary>
    [GeneratedRegex(@"^\$?!")]
    private static partial Regex ObjectSheet();

    /// <summary>
    /// What joins the two names of a pair: an ampersand, or the word for "and" in the Russian translation.
    /// </summary>
    [GeneratedRegex(@"\s*[&＆]\s*|\s+и\s+")]
    private static partial Regex PairSign();

    /// <summary>
    /// A run of white space.
    /// </summary>
    [GeneratedRegex(@"\s+")]
    private static partial Regex Spaces();

    /// <summary>
    /// A remark in brackets with a colon at a name's end.
    /// </summary>
    [GeneratedRegex(@"\s*" + RemarkPattern + @"\s*$")]
    private static partial Regex Remark();

    /// <summary>
    /// A full-body picture's file name.
    /// </summary>
    [GeneratedRegex(@"^(?:\d+_)?(.+?)_st\d+.*$", RegexOptions.IgnoreCase)]
    private static partial Regex FullBody();

    /// <summary>
    /// A face file's name.
    /// </summary>
    [GeneratedRegex(@"^(.+?)_fc\d*$", RegexOptions.IgnoreCase)]
    private static partial Regex FaceFile();
}
