//----------------------------------------------------------------
//  SpeakerSheets.cs
//
//  Changelog:
//      Paulinchen  2026-12-23: Read a name in a message's first row in every game
//                            - Learned which actor a Japanese name is, by the affection beside it and by the hero's face
//                            - Read how many branches a command lies in, for the messages that show as toasts too
//                            - Grouped the Show Texts of the shown map's pages too, which the scripts did beside it
//                            - Read the maps anew where the cache holds a number it cannot read
//                            - Learned the sheets of each face too, and left out a sheet that mostly belongs to others
//                            - Read the name the untranslated game writes as a message's first row
//      Paulinchen  2026-12-22: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Mods;
using MGQParadox.ModFramework.Runtime;

namespace MGQParadox.ModFramework.Ui.Messages;

/// <summary>
/// The character sheets the game's own maps give each speaker and each face: an event page that
/// shows a figure and names only one speaker besides the hero shows that speaker's sheet, such as the
/// villager sheet that calls itself Hans on another map; and the names a half translated game still
/// writes in Japanese for its actors, so ルカ is Luka. Read from the installed game's maps, so the
/// names follow the game's language, and kept in the framework's cache until the maps change.
/// </summary>
internal sealed class SpeakerSheets
{
    /// <summary>
    /// The list before the maps are read.
    /// </summary>
    public static readonly SpeakerSheets Empty = new([], [], []);

    /// <summary>
    /// The cache file, in <see cref="ModCache.Folder"/>.
    /// </summary>
    private const string CacheFile = "speaker_sheets.json";

    /// <summary>
    /// The cache's field with the sheets of each speaker.
    /// </summary>
    private const string NamesField = "names";

    /// <summary>
    /// The cache's field with the sheets of each face.
    /// </summary>
    private const string FacesField = "faces";

    /// <summary>
    /// The cache's field with the actors' names of the Japanese ones.
    /// </summary>
    private const string ActorsField = "actors";

    /// <summary>
    /// The version of the rule that reads a page's speaker and sheet, part of the cache's stamp.
    /// </summary>
    /// <remarks>Raise it with every change to that rule, or the cache keeps the old rule's sheets.</remarks>
    private const int Rule = 3;

    /// <summary>
    /// The event command of a Show Text, whose first parameters are its face.
    /// </summary>
    internal const int ShowText = 101;

    /// <summary>
    /// The event command of a row of a Show Text.
    /// </summary>
    internal const int ShowTextRow = 401;

    /// <summary>
    /// The most names on a page that can be one speaker besides the hero, each by an actor's name and
    /// the Japanese one.
    /// </summary>
    private const int MostNames = 4;

    /// <summary>
    /// The least part of the pages a sheet shows on that name a speaker, or show a face, for it to be
    /// theirs, so a crowd's sheet that speaks once for someone who is not on the map stays the crowd's.
    /// </summary>
    private const double SheetShare = 0.25;

    /// <summary>
    /// The part of a speaker's pages that show a sheet from which it is theirs however many others
    /// show it, such as the guard's of a named guard, once at least <see cref="OwnPages"/> do.
    /// </summary>
    private const double OwnShare = 0.3;

    /// <summary>
    /// The least pages for <see cref="OwnShare"/>.
    /// </summary>
    private const int OwnPages = 2;

    /// <summary>
    /// The sheets of each speaker, by the plain name in lower case.
    /// </summary>
    private readonly Dictionary<string, CharacterSheet[]> _byName;

    /// <summary>
    /// The sheets of each face, by <see cref="FaceId"/>.
    /// </summary>
    private readonly Dictionary<string, CharacterSheet[]> _byFace;

    /// <summary>
    /// The names of the database's actors, by the Japanese name some messages still give them.
    /// </summary>
    private readonly Dictionary<string, string> _actorNames;

    /// <summary>
    /// Takes the sheets of each speaker and each face, and the actors' names.
    /// </summary>
    /// <param name="byName">The sheets, by the plain name in lower case.</param>
    /// <param name="byFace">The sheets, by <see cref="FaceId"/>.</param>
    /// <param name="actorNames">The actors' names, by the Japanese one.</param>
    private SpeakerSheets(Dictionary<string, CharacterSheet[]> byName, Dictionary<string, CharacterSheet[]> byFace, Dictionary<string, string> actorNames)
    {
        _actorNames = actorNames;
        _byName = byName;
        _byFace = byFace;
    }

    /// <summary>
    /// How many speakers it knows a sheet of.
    /// </summary>
    public int Count => _byName.Count;

    /// <summary>
    /// Tells the sheets a speaker shows on the game's maps.
    /// </summary>
    /// <param name="wanted">The speaker's plain name.</param>
    /// <returns>The sheets, none for a name it does not know.</returns>
    public IReadOnlyList<CharacterSheet> OfName(string wanted) =>
        _byName.TryGetValue(wanted.ToLowerInvariant(), out CharacterSheet[]? sheets) ? sheets : [];

    /// <summary>
    /// Tells the sheets shown on the game's maps by those who speak with a face.
    /// </summary>
    /// <param name="face">The face.</param>
    /// <returns>The sheets, none for a face it does not know.</returns>
    public IReadOnlyList<CharacterSheet> OfFace(LineFace face) =>
        _byFace.TryGetValue(FaceId(face), out CharacterSheet[]? sheets) ? sheets : [];

    /// <summary>
    /// Tells the name the game's database gives a speaker whom a message its translation has not
    /// reached yet names in Japanese.
    /// </summary>
    /// <param name="name">The speaker's plain name.</param>
    /// <returns>The actor's name, else the name as it is.</returns>
    public string NameHere(string name) => _actorNames.GetValueOrDefault(name, name);

    /// <summary>
    /// Tells the speakers of a page by the names the game's database gives them (<see
    /// cref="NameHere"/>), one speaker for both names of an actor.
    /// </summary>
    /// <param name="names">The speakers.</param>
    /// <returns>The speakers.</returns>
    public IReadOnlyList<SpokenName> NamesHere(IReadOnlyList<SpokenName> names) =>
        names.Any(spoken => _actorNames.ContainsKey(spoken.Name)) ? SpokenName.Joined(names.Select(spoken => (NameHere(spoken.Name), spoken.Faces))) : names;

    /// <summary>
    /// Tells what a face is known by: its file and its place there, as some files hold several people.
    /// </summary>
    /// <param name="face">The face.</param>
    /// <returns>The key.</returns>
    private static string FaceId(LineFace face) => $"{face.File}/{face.Index}".ToLowerInvariant();

    /// <summary>
    /// Reads the sheets from maps as <see cref="RubyMarshal.ReadGameData"/> reads their files, one
    /// map at a time, so only one map's data is held at once.
    /// </summary>
    /// <param name="maps">The maps.</param>
    /// <param name="actors">The database's actors in the order of their ids, the first the hero, whose
    /// lines every page may hold.</param>
    /// <returns>The sheets.</returns>
    public static SpeakerSheets FromMaps(IEnumerable<RubyValue> maps, IReadOnlyList<ActorSheet> actors)
    {
        var pages = new List<FigurePage>();
        var actorsOf = new Dictionary<(string Name, int Actor), int>();
        foreach (PageMessages page in maps.SelectMany(PagesOf))
        {
            CountActors(actorsOf, page.Messages, actors);
            if (page.Sheet is CharacterSheet sheet && SpokenName.Of(page.Messages) is { Count: > 0 and <= MostNames } names)
            {
                pages.Add(new FigurePage(sheet, names));
            }
        }

        var named = new SpeakerSheets([], [], ActorNames(actorsOf, actors));
        var counts = new PageCounts();
        string hero = actors.Count > 0 ? Speakers.PlainName(actors[0].Name) : "";
        foreach (FigurePage page in pages)
        {
            List<SpokenName> names = named.NamesHere(page.Names).Where(spoken => !string.Equals(spoken.Name, hero, StringComparison.OrdinalIgnoreCase)).ToList();
            if (names.Count == 1)
            {
                counts.Add(names[0].Name.ToLowerInvariant(), names[0].Faces.Select(FaceId).Distinct(), page.Sheet);
            }
        }

        return new SpeakerSheets(
            Kept(counts.ByName, (name, sheet, pages) => pages >= SheetShare * counts.BySheet[sheet] || (pages >= OwnPages && pages >= OwnShare * counts.OfName[name])),
            Kept(counts.ByFace, (_, sheet, pages) => pages >= SheetShare * counts.BySheet[sheet]),
            named._actorNames);
    }

    /// <summary>
    /// Counts which actor each name in a message's first row is: the one whose affection it shows,
    /// or the hero, who has none, by his face.
    /// </summary>
    /// <param name="counts">The messages counted so far, by the name and the actor's id.</param>
    /// <param name="messages">The messages of a page.</param>
    /// <param name="actors">The database's actors.</param>
    private static void CountActors(Dictionary<(string Name, int Actor), int> counts, IEnumerable<PageMessage> messages, IReadOnlyList<ActorSheet> actors)
    {
        string? hero = actors.Count > 0 ? Speakers.FaceKey(actors[0].Face) : null;
        foreach (PageMessage message in messages)
        {
            string name = Speakers.FirstRow(message.Text).Name;
            if (name.Length == 0)
            {
                continue;
            }

            int actor = Speakers.AffectionIn(message.Text);
            actor = actor == 0 && hero != null && Speakers.FaceKey(message.Face.File) == hero ? 1 : actor;
            if (actor > 0 && actor <= actors.Count && Speakers.IsJapaneseFor(name, actors[actor - 1].Name))
            {
                counts[(name, actor)] = counts.GetValueOrDefault((name, actor)) + 1;
            }
        }
    }

    /// <summary>
    /// Picks the actor each Japanese name most often is.
    /// </summary>
    /// <param name="counts">How many messages name each actor so.</param>
    /// <param name="actors">The database's actors.</param>
    /// <returns>The actors' names, by the Japanese one.</returns>
    private static Dictionary<string, string> ActorNames(Dictionary<(string Name, int Actor), int> counts, IReadOnlyList<ActorSheet> actors) =>
        counts.GroupBy(each => each.Key.Name).Select(named => named.MaxBy(each => each.Value).Key)
            .Select(named => (named.Name, Actor: Speakers.PlainName(actors[named.Actor - 1].Name))).Where(named => named.Actor.Length > 0)
            .ToDictionary(named => named.Name, named => named.Actor);

    /// <summary>
    /// Groups the sheets kept for each speaker or each face.
    /// </summary>
    /// <param name="counts">How many pages show each speaker or face with each sheet.</param>
    /// <param name="keep">Tells whether a speaker or face keeps a sheet shown on that many pages.</param>
    /// <returns>The sheets, by the speaker or the face.</returns>
    private static Dictionary<string, CharacterSheet[]> Kept(Dictionary<(string Key, CharacterSheet Sheet), int> counts, Func<string, CharacterSheet, int, bool> keep) =>
        counts.Where(each => keep(each.Key.Key, each.Key.Sheet, each.Value))
            .GroupBy(each => each.Key.Key, each => each.Key.Sheet)
            .ToDictionary(kept => kept.Key, kept => kept.ToArray());

    /// <summary>
    /// Reads the sheets on a background thread and hands them over: from the cache while the maps
    /// and the actors are as they were, else from the map files, which a file the game does not hold
    /// loose, such as one packed in its archive, is left out of. A read that left out a map it could
    /// not read is not kept, so the next start reads them again.
    /// </summary>
    /// <param name="gameFolder">The game's folder.</param>
    /// <param name="files">The map files, relative to the game's folder.</param>
    /// <param name="actors">The database's actors in the order of their ids, the first the hero.</param>
    /// <param name="done">Takes the sheets.</param>
    /// <returns>Whether the thread started.</returns>
    public static bool ReadInBackground(string gameFolder, IReadOnlyList<string> files, IReadOnlyList<ActorSheet> actors, Action<SpeakerSheets> done) =>
        Threads.TryStart("speaker sheets", () => done(Read(gameFolder, files, actors)));

    /// <summary>
    /// Reads the sheets, see <see cref="ReadInBackground"/>.
    /// </summary>
    /// <param name="gameFolder">The game's folder.</param>
    /// <param name="files">The map files, relative to the game's folder.</param>
    /// <param name="actors">The database's actors in the order of their ids, the first the hero.</param>
    /// <returns>The sheets.</returns>
    internal static SpeakerSheets Read(string gameFolder, IReadOnlyList<string> files, IReadOnlyList<ActorSheet> actors)
    {
        var clock = Stopwatch.StartNew();
        string[] paths = files.Select(file => Path.Combine(gameFolder, file)).Where(File.Exists).ToArray();
        string stamp = Stamp(paths, actors);
        if (Cached(gameFolder, stamp) is SpeakerSheets kept)
        {
            Log.Write($"speaker sheets: {kept.Count} speakers from the cache, {paths.Length} of {files.Count} maps unchanged, in {clock.ElapsedMilliseconds} ms");
            return kept;
        }

        int unread = 0;
        SpeakerSheets read = FromMaps(paths.Select(path =>
        {
            RubyValue map = ReadMap(path);
            unread += map.IsNil ? 1 : 0;
            return map;
        }), actors);
        if (unread == 0)
        {
            ModCache.Store(gameFolder, CacheFile, ToJson(read, stamp));
        }

        Log.Write($"speaker sheets: {read.Count} speakers read from {paths.Length - unread} of {files.Count} maps ({files.Count - paths.Length} not loose" +
                  $"{(unread > 0 ? $", {unread} unreadable, so not kept" : "")}), in {clock.ElapsedMilliseconds} ms");
        return read;
    }

    /// <summary>
    /// Lists the pages of one map's events.
    /// </summary>
    /// <param name="map">The map.</param>
    /// <returns>The pages.</returns>
    private static IEnumerable<PageMessages> PagesOf(RubyValue map)
    {
        if (map is not RubyHash fields || !fields.TryGetValue("@events", out RubyValue? events) || events is not RubyHash byId)
        {
            yield break;
        }

        foreach (KeyValuePair<RubyValue, RubyValue> each in byId)
        {
            foreach (RubyValue page in each.Value is RubyHash mapEvent && mapEvent["@pages"] is RubyArray pages ? pages : [])
            {
                if (page is RubyHash shown && shown["@graphic"] is RubyHash graphic && shown["@list"] is RubyArray list)
                {
                    yield return new PageMessages(SheetOf(graphic), Messages(Commands(list)).ToList());
                }
            }
        }
    }

    /// <summary>
    /// Tells the sheet a page's figure shows.
    /// </summary>
    /// <param name="graphic">The page's graphic.</param>
    /// <returns>The sheet, null for a page that shows no figure.</returns>
    private static CharacterSheet? SheetOf(RubyHash graphic)
    {
        string sheet = TextOf(graphic["@character_name"]);
        return Speakers.ShowsFigure(sheet, IntOf(graphic["@tile_id"]), false) ? new CharacterSheet(sheet.ToLowerInvariant(), IntOf(graphic["@character_index"])) : null;
    }

    /// <summary>
    /// Reads the commands of a page or a common event.
    /// </summary>
    /// <param name="list">The commands as <see cref="RubyMarshal.ReadGameData"/> reads them.</param>
    /// <returns>The commands, in order.</returns>
    public static IEnumerable<PageCommand> Commands(RubyArray list)
    {
        foreach (RubyValue each in list)
        {
            if (each is RubyHash command && command["@parameters"] is RubyArray parameters)
            {
                yield return new PageCommand(IntOf(command["@code"]), parameters, IntOf(command["@indent"]));
            }
        }
    }

    /// <summary>
    /// Groups a page's commands into its Show Texts, for the maps' pages and those the scripts send.
    /// </summary>
    /// <param name="commands">The commands, those of Show Texts at the least.</param>
    /// <returns>The Show Texts, in order.</returns>
    public static IEnumerable<PageMessage> Messages(IEnumerable<PageCommand> commands)
    {
        LineFace? shown = null;
        var rows = new List<string>();
        foreach (PageCommand command in commands)
        {
            RubyArray parameters = command.Parameters;
            if (command.Code == ShowTextRow && parameters.Count > 0)
            {
                rows.Add(TextOf(parameters[0]));
            }
            else if (command.Code == ShowText && parameters.Count > 1)
            {
                if (shown is LineFace before)
                {
                    yield return new PageMessage(before, string.Join('\n', rows));
                }

                shown = new LineFace(TextOf(parameters[0]), IntOf(parameters[1]));
                rows.Clear();
            }
        }

        if (shown is LineFace last)
        {
            yield return new PageMessage(last, string.Join('\n', rows));
        }
    }

    /// <summary>
    /// Reads a map file, nil for one it cannot read.
    /// </summary>
    /// <param name="path">The file's full path.</param>
    /// <returns>The map.</returns>
    private static RubyValue ReadMap(string path)
    {
        try
        {
            return RubyMarshal.ReadGameData(File.ReadAllBytes(path));
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or RubyValueException)
        {
            Log.Write($"speaker sheets: {Path.GetFileName(path)} is left out: {ex.Message}");
            return RubyNil.Value;
        }
    }

    /// <summary>
    /// Tells what the cache is kept for: the rule, the actors' names, the hero's face and each map file's
    /// path, size and time.
    /// </summary>
    /// <param name="paths">The map files.</param>
    /// <param name="actors">The database's actors in the order of their ids, the first the hero.</param>
    /// <returns>A hash of them.</returns>
    private static string Stamp(IEnumerable<string> paths, IReadOnlyList<ActorSheet> actors)
    {
        var text = new StringBuilder().Append(Rule).Append('\n').AppendJoin('|', actors.Select(actor => actor.Name)).Append('\n').Append(actors.FirstOrDefault().Face).Append('\n');
        foreach (string path in paths)
        {
            var file = new FileInfo(path);
            text.Append(path).Append('|').Append(file.Length).Append('|').Append(file.LastWriteTimeUtc.Ticks).Append('\n');
        }

        return Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(text.ToString())));
    }

    /// <summary>
    /// Reads the sheets kept in the cache for a stamp.
    /// </summary>
    /// <param name="gameFolder">The game's folder.</param>
    /// <param name="stamp">The stamp of the maps now.</param>
    /// <returns>The sheets, null where none are kept for this stamp.</returns>
    private static SpeakerSheets? Cached(string gameFolder, string stamp)
    {
        if (ModCache.ReadFile(gameFolder, CacheFile) is not { } bytes)
        {
            return null;
        }

        try
        {
            using JsonDocument document = JsonDocument.Parse(bytes);
            JsonElement root = document.RootElement;
            if (root.GetProperty("stamp").GetString() != stamp)
            {
                return null;
            }

            return new SpeakerSheets(SheetsIn(root.GetProperty(NamesField)), SheetsIn(root.GetProperty(FacesField)),
                root.GetProperty(ActorsField).EnumerateObject().ToDictionary(each => each.Name, each => each.Value.GetString() ?? ""));
        }
        catch (Exception ex) when (ex is JsonException or KeyNotFoundException or InvalidOperationException or IndexOutOfRangeException or FormatException)
        {
            Log.Write($"speaker sheets: the cache is read anew from the maps: {ex.Message}");
            return null;
        }
    }

    /// <summary>
    /// Writes the sheets for the cache.
    /// </summary>
    /// <param name="sheets">The sheets.</param>
    /// <param name="stamp">The stamp of the maps they were read from.</param>
    /// <returns>The file's bytes.</returns>
    private static byte[] ToJson(SpeakerSheets sheets, string stamp)
    {
        using var output = new MemoryStream();
        using (var json = new Utf8JsonWriter(output))
        {
            json.WriteStartObject();
            json.WriteString("stamp", stamp);
            WriteSheets(json, NamesField, sheets._byName);
            WriteSheets(json, FacesField, sheets._byFace);
            json.WriteStartObject(ActorsField);
            foreach (KeyValuePair<string, string> each in sheets._actorNames)
            {
                json.WriteString(each.Key, each.Value);
            }

            json.WriteEndObject();
            json.WriteEndObject();
        }

        return output.ToArray();
    }

    /// <summary>
    /// Reads the sheets of each speaker or face from the cache.
    /// </summary>
    /// <param name="kept">The field that holds them.</param>
    /// <returns>The sheets.</returns>
    private static Dictionary<string, CharacterSheet[]> SheetsIn(JsonElement kept) => kept.EnumerateObject().ToDictionary(
        each => each.Name,
        each => each.Value.EnumerateArray().Select(sheet => new CharacterSheet(sheet[0].GetString() ?? "", sheet[1].GetInt32())).ToArray());

    /// <summary>
    /// Writes the sheets of each speaker or face for the cache.
    /// </summary>
    /// <param name="json">The file.</param>
    /// <param name="field">The field that holds them.</param>
    /// <param name="sheets">The sheets.</param>
    private static void WriteSheets(Utf8JsonWriter json, string field, Dictionary<string, CharacterSheet[]> sheets)
    {
        json.WriteStartObject(field);
        foreach (KeyValuePair<string, CharacterSheet[]> each in sheets)
        {
            json.WriteStartArray(each.Key);
            foreach (CharacterSheet sheet in each.Value)
            {
                json.WriteStartArray();
                json.WriteStringValue(sheet.Sheet);
                json.WriteNumberValue(sheet.Index);
                json.WriteEndArray();
            }

            json.WriteEndArray();
        }

        json.WriteEndObject();
    }

    /// <summary>
    /// Reads a text of a map, "" for none.
    /// </summary>
    /// <param name="value">The value.</param>
    /// <returns>The text.</returns>
    internal static string TextOf(RubyValue value) => value is RubyString text ? text.Text : "";

    /// <summary>
    /// Reads a number of a map, 0 for none.
    /// </summary>
    /// <param name="value">The value.</param>
    /// <returns>The number.</returns>
    internal static int IntOf(RubyValue value) => value is RubyInteger ? value.AsInt() : 0;

    /// <summary>
    /// An event's page as its map holds it.
    /// </summary>
    /// <param name="Sheet">The sheet of the figure it shows, null for none.</param>
    /// <param name="Messages">Its Show Texts.</param>
    private readonly record struct PageMessages(CharacterSheet? Sheet, IReadOnlyList<PageMessage> Messages);

    /// <summary>
    /// A page that shows a figure and names speakers.
    /// </summary>
    /// <param name="Sheet">The figure's sheet.</param>
    /// <param name="Names">The speakers.</param>
    private readonly record struct FigurePage(CharacterSheet Sheet, IReadOnlyList<SpokenName> Names);

    /// <summary>
    /// How many of the game's event pages that show a figure and name one speaker show each sheet, and
    /// with whom.
    /// </summary>
    private sealed class PageCounts
    {
        /// <summary>
        /// The pages of each speaker with each sheet, by the plain name in lower case.
        /// </summary>
        public Dictionary<(string Name, CharacterSheet Sheet), int> ByName { get; } = [];

        /// <summary>
        /// The pages of each face with each sheet, by <see cref="FaceId"/>.
        /// </summary>
        public Dictionary<(string Face, CharacterSheet Sheet), int> ByFace { get; } = [];

        /// <summary>
        /// The pages of each speaker.
        /// </summary>
        public Dictionary<string, int> OfName { get; } = [];

        /// <summary>
        /// The pages of each sheet.
        /// </summary>
        public Dictionary<CharacterSheet, int> BySheet { get; } = [];

        /// <summary>
        /// Counts a page.
        /// </summary>
        /// <param name="name">The speaker it names.</param>
        /// <param name="faces">The faces they speak with, each once.</param>
        /// <param name="sheet">The sheet it shows.</param>
        public void Add(string name, IEnumerable<string> faces, CharacterSheet sheet)
        {
            CountOn(ByName, (name, sheet));
            CountOn(OfName, name);
            CountOn(BySheet, sheet);
            foreach (string face in faces)
            {
                CountOn(ByFace, (face, sheet));
            }
        }

        /// <summary>
        /// Counts one more.
        /// </summary>
        /// <param name="counts">The counts.</param>
        /// <param name="key">What to count.</param>
        private static void CountOn<T>(Dictionary<T, int> counts, T key) where T : notnull =>
            counts[key] = counts.GetValueOrDefault(key) + 1;
    }
}
