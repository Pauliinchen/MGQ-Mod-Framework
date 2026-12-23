//----------------------------------------------------------------
//  MessageTopics.cs
//
//  Changelog:
//      Paulinchen  2026-12-23: Named the topic that picks a screen half for a speaker's bubble after the half, as the plate is gone
//      Paulinchen  2026-12-22: Created
//
//----------------------------------------------------------------

using System.Collections.Generic;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Ui.Layout;
using MGQParadox.ModFramework.Ui.Messages;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topics of the story's messages: who speaks a line (<see cref="Speakers"/>) and the message
/// log (<see cref="MessageLog"/>), one log for each run of the game.
/// </summary>
internal static class MessageTopics
{
    /// <summary>
    /// The topic that finds a speaker (<see cref="Speakers.Find"/>): { "name" => the name box's
    /// text, "face" => the line's face file, "face_index", "members" => the party, each [name,
    /// shown], "running" => the place of the event that runs the line or -1, "events" => the map's
    /// events nearest the player first, each [own name, sheet, index, shows a character] } in;
    /// { "name" => the plain name, "member" => the member's place, "event" => the event's place,
    /// -1 for none } out. Without "members" it only reads the plain name.
    /// </summary>
    public const string SpeakerTopic = "ui.messages.speaker";

    /// <summary>
    /// The topic that hands over the database's actors once, each [name, face file, face index,
    /// character sheet, character index], whose sheets find a speaker's figure.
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
    /// The topic that lists the log's rows, oldest first: each ["line", name, picture, file, index,
    /// text] or ["place", name].
    /// </summary>
    public const string RowsTopic = "ui.message_log.rows";

    /// <summary>
    /// The topic that lists the newest lines: [count, skipped] in, rows as <see cref="RowsTopic"/>
    /// lists lines out.
    /// </summary>
    public const string LastTopic = "ui.message_log.last";

    /// <summary>
    /// The topic that forgets the log, as another game loads.
    /// </summary>
    public const string ClearTopic = "ui.message_log.clear";

    /// <summary>
    /// Registers the topics on a context, with a log of its own.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        var log = new MessageLog();
        var actors = new List<ActorSheet>();
        context.Register(ActorsTopic, (_, request) =>
        {
            actors.Clear();
            foreach (RubyValue each in request.AsArray())
            {
                RubyArray actor = each.AsArray();
                actors.Add(new ActorSheet(TextAt(actor, 0), TextAt(actor, 1), actor[2].AsInt(), TextAt(actor, 3), actor[4].AsInt()));
            }

            return RubyNil.Value;
        });
        context.Register(SpeakerTopic, (_, request) => Speaker(request.AsHash(), actors));
        context.Register(PictureTopic, (_, request) => Picture(request.AsHash()));
        context.Register(HalfSideTopic, (_, request) => HalfSide(request.AsArray()));
        context.Register(LineTopic, (_, request) => Line(log, request.AsHash()));
        context.Register(PlaceTopic, (_, request) =>
        {
            log.AddPlace(Speakers.PlainText(request.AsText()));
            return RubyNil.Value;
        });
        context.Register(RowsTopic, (_, _) => Rows(log.Rows()));
        context.Register(LastTopic, (_, request) => Rows(log.Last(request.AsArray()[0].AsInt(), request.AsArray()[1].AsInt())));
        context.Register(ClearTopic, (_, _) =>
        {
            log.Clear();
            return RubyNil.Value;
        });
    }

    /// <summary>
    /// Answers <see cref="SpeakerTopic"/>.
    /// </summary>
    /// <param name="fields">The request.</param>
    /// <param name="actors">The actors <see cref="ActorsTopic"/> handed over.</param>
    /// <returns>The plain name and the match.</returns>
    internal static RubyHash Speaker(RubyHash fields, IReadOnlyList<ActorSheet> actors)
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

            var events = new List<MapFigure>();
            foreach (RubyValue each in ListAt(fields, "events"))
            {
                RubyArray figure = each.AsArray();
                events.Add(new MapFigure(TextAt(figure, 0), TextAt(figure, 1), figure[2].AsInt(), figure[3] is RubyBool { Flag: true }));
            }

            int faceIndex = fields.TryGetValue("face_index", out RubyValue? index) && !index.IsNil ? index.AsInt() : 0;
            int running = fields.TryGetValue("running", out RubyValue? runner) && !runner.IsNil ? runner.AsInt() : -1;
            match = Speakers.Find(name, Text(fields, "face"), faceIndex, members, running, events, actors);
        }

        return new RubyHash { { "name", Speakers.PlainName(name) }, { "member", match.Member }, { "event", match.Event } };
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
                ? new RubyArray { "line", line.Name, line.Picture, line.File, line.Index, line.Text }
                : new RubyArray { "place", row?.ToString() ?? "" });
        }

        return answer;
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
    /// Reads a list field of a request.
    /// </summary>
    /// <param name="fields">The request.</param>
    /// <param name="key">The field.</param>
    /// <returns>Its items, none where it is missing or nil.</returns>
    private static RubyArray ListAt(RubyHash fields, string key) =>
        fields.TryGetValue(key, out RubyValue? value) && !value.IsNil ? value.AsArray() : new RubyArray();
}
