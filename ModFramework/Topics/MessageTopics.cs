//----------------------------------------------------------------
//  MessageTopics.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Read the message log by ranges of its rows and by its places, and gave a save its history beside its newest rows
//                            - Left reading a command of the scripts to the command itself, as the quests read them too
//      Paulinchen  2026-12-24: Restored the message log from the rows a save kept, in place of the topic that emptied it
//      Paulinchen  2026-12-23: Left out whether the game writes names as first rows, told of each message now, and the hero's name, the first actor's
//                            - Took how many Show Texts there are where a line is written
//                            - Added the topics that tell whether a message shows as a toast and what the toast shows
//                            - Took a page's Show Texts as its commands, grouped as those of the maps are
//                            - Asked for a speaker with the map the line's event started on, where each event stands, and the faces of each page's lines
//                            - Took the map of a figure the speaker list binds
//                            - Added the topic that parts the name row of the untranslated game from its message
//                            - Named the topic that picks a screen half for a speaker's bubble after the half, as the plate is gone
//      Paulinchen  2026-12-22: Found speakers by the speaker list and by the sheets the game's maps give them, which mods add to and the maps are read for
//                            - Bound common events' lines in the speaker list
//                            - Created
//
//----------------------------------------------------------------

using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Runtime;
using MGQParadox.ModFramework.Ui.Layout;
using MGQParadox.ModFramework.Ui.Messages;
using MGQParadox.ModFramework.Ui.Text;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topics of the story's messages: who speaks a line (<see cref="Speakers"/>), which messages
/// show as a toast (<see cref="MessageNotices"/>) and the message log (<see cref="MessageLog"/>), one log for each run of the game.
/// </summary>
internal static class MessageTopics
{
    /// <summary>
    /// The topic that finds a speaker (<see cref="Speakers.Find"/>): { "name" => the name box's
    /// text, "face" => the line's face file, "face_index", "map" => the id of the map shown, "members"
    /// => the battle members, each [name, shown], "party" => the names of all the members, "running"
    /// => the place of the event that runs the line or -1, "source" => where it is written, [map,
    /// event, page, common event] (<see cref="LineSource"/>), "text" => which Show Text there it is,
    /// "texts" => how many Show Texts there are, "player" => [x, y], "events" => the map's events,
    /// each [id, the Show Text commands of its page, each [code, parameters], or nil for those sent
    /// before (<see cref="SpeakerSources.Names"/>), sheet, index, tile, see-through, x, y] } in;
    /// { "name" => the plain name, "member" => the member's place, "event" => the event's place,
    /// -1 for none, "by" => what found them } out. Without "members" it only reads the plain name.
    /// </summary>
    public const string SpeakerTopic = "ui.messages.speaker";

    /// <summary>
    /// The topic that has the game's maps read for the sheets they give each speaker (<see
    /// cref="SpeakerSheets"/>), once, after <see cref="ActorsTopic"/>: { "maps" => the map files as the
    /// game names them } in, an empty list starting nothing; the number of speakers it knows sheets of
    /// so far, 0 until they are read, out.
    /// </summary>
    public const string MapsTopic = "ui.messages.maps";

    /// <summary>
    /// The topic that adds lines to the speaker list (<see cref="SpeakerList.Add"/>): { "map",
    /// "event", "page", "common" => where they are written (<see cref="LineSource"/>), "texts" =>
    /// their Show Texts or nil for all, "figure" => an event id, "player", "this_event" or "box",
    /// "figure_map" => the map that event is on or 0 for that of the lines } in; true, or why it was
    /// refused, out.
    /// </summary>
    public const string BindTopic = "ui.messages.bind";

    /// <summary>
    /// The topic that parts a name in the first row from a message without a name box (<see
    /// cref="Speakers.FirstRow"/>): the message in; [the plain name, the text after the row], or nil
    /// for a message whose first row is no name, out.
    /// </summary>
    public const string NameRowTopic = "ui.messages.name_row";

    /// <summary>
    /// The topic that tells whether the message an interpreter's command shows is a toast (<see
    /// cref="MessageNotices.Of"/>): the interpreter that runs, then the one that called its common
    /// event, and so on, each [its commands as Ruby's Marshal, the place of the one that runs], in;
    /// [whether it is a toast, why] out.
    /// </summary>
    public const string NoticeTopic = "ui.messages.notice";

    /// <summary>
    /// The topic that turns a message into what a toast shows: the message, its codes as the game's
    /// windows converted them, in; [its text without codes on one line, its first icon or nil] out.
    /// </summary>
    public const string NoticeTextTopic = "ui.messages.notice_text";

    /// <summary>
    /// The topic that hands over the database's actors once, each [name, face file, face index,
    /// character sheet, character index], in the order of their ids from 1, whose sheets find a speaker's figure.
    /// </summary>
    public const string ActorsTopic = "ui.messages.actors";

    /// <summary>
    /// The topic that reads the pictures shown: { "pictures" => file names, "face" => the line's
    /// face file } in; { "full_body" => whether one is a full-body picture, "pictured" => whether the
    /// face is of a character a full-body picture shows } out.
    /// </summary>
    public const string PictureTopic = "ui.messages.picture";

    /// <summary>
    /// The topic that picks a bubble's screen half: [left box, right box, sprite boxes, leader x, middle],
    /// each box [x, y, width, height], in; "left" or "right" out.
    /// </summary>
    public const string HalfSideTopic = "ui.messages.half_side";

    /// <summary>
    /// The topic that adds a line to the log: { "name", "picture", "file", "index", "text" }, the
    /// name and the text as the game's message converted them; answers the line's plain text.
    /// </summary>
    public const string LineTopic = "ui.message_log.line";

    /// <summary>
    /// The topic that notes a place in the log: the place's name.
    /// </summary>
    public const string PlaceTopic = "ui.message_log.place";

    /// <summary>
    /// The topic that reads rows of the log, oldest first: [first row, count] in; each ["line", name,
    /// picture, file, index, text] or ["place", name], fewer where the log has no more, out.
    /// </summary>
    public const string RowsTopic = "ui.message_log.rows";

    /// <summary>
    /// The topic that counts the log: [its rows, the lines among them] out.
    /// </summary>
    public const string SizeTopic = "ui.message_log.size";

    /// <summary>
    /// The topic that finds the places around a row: the row's number in; the row numbers of [the
    /// place it was said at, the place before that, the next place], each nil for none, out.
    /// </summary>
    public const string PlacesTopic = "ui.message_log.places";

    /// <summary>
    /// The topic that tells what a save keeps: [the newest rows as <see cref="RowsTopic"/> lists
    /// them, the history's id and position as a text or nil] out.
    /// </summary>
    public const string SavedTopic = "ui.message_log.saved";

    /// <summary>
    /// The topic that lists the newest lines: [count, skipped] in, rows as <see cref="RowsTopic"/>
    /// lists lines out.
    /// </summary>
    public const string LastTopic = "ui.message_log.last";

    /// <summary>
    /// The topic that starts the log anew: what <see cref="SavedTopic"/> told a save, or nil for a
    /// new game, in, a row of another shape left out; how many of the save's lines came back, out.
    /// </summary>
    public const string RestoreTopic = "ui.message_log.restore";

    /// <summary>
    /// What the row of a line starts with.
    /// </summary>
    private const string LineRow = "line";

    /// <summary>
    /// What the row of a place's marker starts with.
    /// </summary>
    private const string PlaceRow = "place";

    /// <summary>
    /// Registers the topics on a context, with a log of its own.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    /// <param name="gameFolder">The game's folder, which holds the log's histories.</param>
    public static void Register(BridgeContext context, string gameFolder)
    {
        var history = new MessageHistory(gameFolder, context.Log);
        var log = new MessageLog(history);
        context.OnClose(history.Close);
        var sources = new SpeakerSources();
        bool mapsAsked = false;
        context.Register(ActorsTopic, (_, request) =>
        {
            var actors = new List<ActorSheet>();
            foreach (RubyValue each in request.AsArray())
            {
                RubyArray actor = each.AsArray();
                actors.Add(new ActorSheet(TextAt(actor, 0), TextAt(actor, 1), actor[2].AsInt(), TextAt(actor, 3), actor[4].AsInt()));
            }

            sources.SetActors(actors);

            return RubyNil.Value;
        });
        context.Register(MapsTopic, (_, request) =>
        {
            RubyHash fields = request.AsHash();
            List<string> maps = ListAt(fields, "maps").Select(map => map.AsText()).ToList();
            if (!mapsAsked && maps.Count > 0)
            {
                mapsAsked = SpeakerSheets.ReadInBackground(ModFolder.GameRoot, maps, sources.Actors, read => sources.Sheets = read);
            }

            return sources.Sheets.Count;
        });
        context.Register(BindTopic, (_, request) =>
        {
            RubyHash entry = request.AsHash();
            var source = new LineSource(NumberOr(entry, "map", 0), NumberOr(entry, "event", 0), NumberOr(entry, "page", 0), NumberOr(entry, "common", 0));
            List<int> texts = ListAt(entry, "texts").Select(text => text is RubyInteger ? text.AsInt() : 0).ToList();
            string? refusal = sources.List.Add(source, texts, entry.TryGetValue("figure", out RubyValue? figure) ? FigureText(figure) : "", NumberOr(entry, "figure_map", 0));
            return refusal is null ? RubyBool.True : refusal;
        });
        context.Register(SpeakerTopic, (_, request) => Speaker(request.AsHash(), sources));
        context.Register(NameRowTopic, (_, request) =>
        {
            (string name, string text) = Speakers.FirstRow(request.AsText());
            return name.Length > 0 ? new RubyArray { name, text } : RubyNil.Value;
        });
        context.Register(NoticeTopic, (_, request) => Notice(request.AsArray()));
        context.Register(NoticeTextTopic, (_, request) => new RubyArray
        {
            Speakers.PlainText(request.AsText()),
            Escapes.FirstIcon(request.AsText()) is int icon ? icon : RubyNil.Value,
        });
        context.Register(PictureTopic, (_, request) => Picture(request.AsHash()));
        context.Register(HalfSideTopic, (_, request) => HalfSide(request.AsArray()));
        context.Register(LineTopic, (_, request) => Line(log, request.AsHash()));
        context.Register(PlaceTopic, (_, request) =>
        {
            log.AddPlace(Speakers.PlainText(request.AsText()));
            return RubyNil.Value;
        });
        context.Register(RowsTopic, (_, request) => Rows(log.Read(request.AsArray()[0].AsInt(), request.AsArray()[1].AsInt())));
        context.Register(SizeTopic, (_, _) =>
        {
            (int rows, int lines) = log.Size();
            return new RubyArray { rows, lines };
        });
        context.Register(PlacesTopic, (_, request) =>
        {
            (int? at, int? before, int? after) = log.PlacesAround(request.AsInt());
            return new RubyArray { RowOrNil(at), RowOrNil(before), RowOrNil(after) };
        });
        context.Register(SavedTopic, (_, _) => new RubyArray { Rows(log.Newest), log.History });
        context.Register(LastTopic, (_, request) => Rows(log.Last(request.AsArray()[0].AsInt(), request.AsArray()[1].AsInt())));
        context.Register(RestoreTopic, (_, request) =>
        {
            RubyArray saved = request as RubyArray ?? [];
            log.Restore(SavedRows(saved.FirstOrDefault()), (saved.ElementAtOrDefault(1) as RubyString)?.Text);
            return log.Lines;
        });
    }

    /// <summary>
    /// Answers <see cref="SpeakerTopic"/>.
    /// </summary>
    /// <param name="fields">The request.</param>
    /// <param name="sources">The actors, the speaker list and the sheets of the maps.</param>
    /// <returns>The plain name and the match.</returns>
    internal static RubyHash Speaker(RubyHash fields, SpeakerSources sources)
    {
        string name = Text(fields, "name");
        SpeakerMatch match = Speakers.Nobody;
        if (fields.TryGetValue("members", out RubyValue? party) && !party.IsNil)
        {
            var members = new List<ShownMember>();
            foreach (RubyValue each in party.AsArray())
            {
                RubyArray member = each.AsArray();
                members.Add(new ShownMember(TextAt(member, 0), member[1] is RubyBool { Flag: true }));
            }

            int map = NumberOr(fields, "map", 0);
            var events = new List<MapFigure>();
            foreach (RubyValue each in ListAt(fields, "events"))
            {
                RubyArray figure = each.AsArray();
                string sheet = TextAt(figure, 2);
                IEnumerable<PageMessage>? sent = figure[1].IsNil ? null : SpeakerSheets.Messages(figure[1].AsArray().Select(command => PageCommand.Of(command.AsArray())));
                events.Add(new MapFigure(figure[0].AsInt(), sources.Names(map, figure[0].AsInt(), sent), sheet, figure[3].AsInt(),
                    Speakers.ShowsFigure(sheet, figure[4].AsInt(), figure[5] is RubyBool { Flag: true }), new MapTile(figure[6].AsInt(), figure[7].AsInt())));
            }

            var names = ListAt(fields, "party").Select(member => Speakers.PlainName(member.AsText())).ToList();
            RubyArray at = ListAt(fields, "source");
            RubyArray player = ListAt(fields, "player");
            var line = new SpeakerLine(name, Text(fields, "face"), NumberOr(fields, "face_index", 0),
                new LineSource(at[0].AsInt(), at[1].AsInt(), at[2].AsInt(), at[3].AsInt()), NumberOr(fields, "text", 0), map,
                NumberOr(fields, "running", -1), new MapTile(player[0].AsInt(), player[1].AsInt()), NumberOr(fields, "texts", 0));
            match = Speakers.Find(line, members, names, events, sources);
        }

        return new RubyHash { { "name", Speakers.PlainName(name) }, { "member", match.Member }, { "event", match.Event }, { "by", match.By } };
    }

    /// <summary>
    /// Answers <see cref="NoticeTopic"/>.
    /// </summary>
    /// <param name="running">The request.</param>
    /// <returns>Whether the message is a toast, and why.</returns>
    private static RubyArray Notice(RubyArray running)
    {
        List<RunningCommands> interpreters = running.Select(each => each.AsArray())
            .Select(each => new RunningCommands(SpeakerSheets.Commands(RubyMarshal.ReadGameData(each[0].AsBytes().Span).AsArray()).ToList(), each[1].AsInt())).ToList();
        NoticeAnswer answer = MessageNotices.Of(interpreters);
        return new RubyArray { answer.Toast, answer.Why };
    }

    /// <summary>
    /// Answers <see cref="PictureTopic"/>.
    /// </summary>
    /// <param name="fields">The request.</param>
    /// <returns>Whether a full-body picture shows and whether it shows the face's character.</returns>
    internal static RubyHash Picture(RubyHash fields)
    {
        string? face = Speakers.FaceKey(Text(fields, "face"));
        bool fullBody = false;
        bool pictured = false;
        if (fields.TryGetValue("pictures", out RubyValue? list) && !list.IsNil)
        {
            foreach (RubyValue each in list.AsArray())
            {
                string? key = each.IsNil ? null : Speakers.PictureKey(each.AsText());
                fullBody |= key != null;
                pictured |= key != null && key == face;
            }
        }

        return new RubyHash { { "full_body", fullBody }, { "pictured", pictured } };
    }

    /// <summary>
    /// Answers <see cref="HalfSideTopic"/>.
    /// </summary>
    /// <param name="request">The request.</param>
    /// <returns>"left" or "right".</returns>
    internal static RubyValue HalfSide(RubyArray request)
    {
        var sprites = new List<LayoutRect>();
        foreach (RubyValue each in request[2].AsArray())
        {
            sprites.Add(LayoutRect.Of(each.AsArray()));
        }

        return Speakers.HalfSide(LayoutRect.Of(request[0].AsArray()), LayoutRect.Of(request[1].AsArray()), sprites, request[3].AsInt(), request[4].AsInt());
    }

    /// <summary>
    /// Answers <see cref="LineTopic"/>.
    /// </summary>
    /// <param name="log">The log.</param>
    /// <param name="fields">The request.</param>
    /// <returns>The line's plain text.</returns>
    internal static RubyValue Line(MessageLog log, RubyHash fields)
    {
        string text = Speakers.PlainText(Text(fields, "text"));
        if (text.Length == 0)
        {
            return text;
        }

        int index = fields.TryGetValue("index", out RubyValue? found) && !found.IsNil ? found.AsInt() : 0;
        log.AddLine(new LoggedLine(Speakers.PlainName(Text(fields, "name")), Text(fields, "picture"), Text(fields, "file"), index, text));
        return text;
    }

    /// <summary>
    /// Turns a row's number into the scripts' number.
    /// </summary>
    /// <param name="row">The number, null for none.</param>
    /// <returns>The number or nil.</returns>
    private static RubyValue RowOrNil(int? row) => row is int number ? number : RubyNil.Value;

    /// <summary>
    /// Turns the log's rows into the scripts' rows.
    /// </summary>
    /// <param name="rows">Each a <see cref="LoggedLine"/> or a place's name.</param>
    /// <returns>The rows, see <see cref="RowsTopic"/>.</returns>
    private static RubyArray Rows<T>(List<T> rows)
    {
        var answer = new RubyArray();
        foreach (T row in rows)
        {
            answer.Add(row is LoggedLine line
                ? new RubyArray { LineRow, line.Name, line.Picture, line.File, line.Index, line.Text }
                : new RubyArray { PlaceRow, row?.ToString() ?? "" });
        }

        return answer;
    }

    /// <summary>
    /// Reads the rows a save kept.
    /// </summary>
    /// <remarks>A save may hold anything under the log's key, and a row it broke must not cost the others.</remarks>
    /// <param name="saved">The rows as <see cref="RowsTopic"/> lists them.</param>
    /// <returns>Each row of that shape, a <see cref="LoggedLine"/> or a marker's place name.</returns>
    private static IEnumerable<object> SavedRows(RubyValue? saved)
    {
        foreach (RubyValue row in saved as RubyArray ?? [])
        {
            if (SavedRow(row) is object read)
            {
                yield return read;
            }
        }
    }

    /// <summary>
    /// Reads a row a save kept.
    /// </summary>
    /// <param name="saved">The row.</param>
    /// <returns>The <see cref="LoggedLine"/> or the marker's place name, null for a row of another shape.</returns>
    private static object? SavedRow(RubyValue saved)
    {
        try
        {
            RubyArray row = saved.AsArray();
            return row.Count == 0 ? null : (row[0].AsText(), row.Count) switch
            {
                (LineRow, 6) => new LoggedLine(row[1].AsText(), row[2].AsText(), row[3].AsText(), row[4].AsInt(), row[5].AsText()),
                (PlaceRow, 2) => row[1].AsText(),
                _ => null,
            };
        }
        catch (RubyValueException)
        {
            return null;
        }
    }

    /// <summary>
    /// Reads a text field of a request.
    /// </summary>
    /// <param name="fields">The request.</param>
    /// <param name="key">The field.</param>
    /// <returns>Its text, "" where it is missing or nil.</returns>
    private static string Text(RubyHash fields, string key) =>
        fields.TryGetValue(key, out RubyValue? value) && !value.IsNil ? value.AsText() : "";

    /// <summary>
    /// Reads a text of a row.
    /// </summary>
    /// <param name="row">The row.</param>
    /// <param name="place">The text's place.</param>
    /// <returns>Its text, "" where it is nil.</returns>
    private static string TextAt(RubyArray row, int place) => row[place].IsNil ? "" : row[place].AsText();

    /// <summary>
    /// Reads a number field of a request.
    /// </summary>
    /// <param name="fields">The request.</param>
    /// <param name="key">The field.</param>
    /// <param name="missing">The number where it is missing or nil.</param>
    /// <returns>Its number.</returns>
    private static int NumberOr(RubyHash fields, string key, int missing) =>
        fields.TryGetValue(key, out RubyValue? value) && !value.IsNil ? value.AsInt() : missing;

    /// <summary>
    /// Reads a figure of the speaker list as text: an event id or a word.
    /// </summary>
    /// <param name="figure">The figure as the scripts give it, a number or a text.</param>
    /// <returns>The text.</returns>
    private static string FigureText(RubyValue figure) =>
        figure is RubyInteger ? figure.AsInt().ToString(CultureInfo.InvariantCulture) : figure.IsNil ? "" : figure.AsText();

    /// <summary>
    /// Reads a list field of a request.
    /// </summary>
    /// <param name="fields">The request.</param>
    /// <param name="key">The field.</param>
    /// <returns>Its items, none where it is missing or nil.</returns>
    private static RubyArray ListAt(RubyHash fields, string key) =>
        fields.TryGetValue(key, out RubyValue? value) && !value.IsNil ? value.AsArray() : new RubyArray();
}
