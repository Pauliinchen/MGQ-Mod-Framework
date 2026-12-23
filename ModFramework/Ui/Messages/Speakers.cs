//----------------------------------------------------------------
//  Speakers.cs
//
//  Changelog:
//      Paulinchen  2026-12-23: Handed each half's bubble to the pick of the place that covers fewest as a place of one box
//                            - Named the pick of a screen half for a speaker's bubble after the half, as the plate is gone
//      Paulinchen  2026-12-22: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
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
/// An event of the map as a line's speaker may be.
/// </summary>
/// <param name="Name">The name of its page's first named line, "" for none.</param>
/// <param name="Sheet">The character sheet it shows now.</param>
/// <param name="Index">The character's place on the sheet.</param>
/// <param name="Figure">Whether it shows a character: a sheet that is no object sheet, no tile, not see-through.</param>
internal readonly record struct MapFigure(string Name, string Sheet, int Index, bool Figure);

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
internal readonly record struct SpeakerMatch(int Member, int Event);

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
    public static readonly SpeakerMatch Nobody = new(-1, -1);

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
    /// brackets with a colon, such as a companion's "(Affection:35)".
    /// </summary>
    /// <param name="name">The name the message's name box got.</param>
    /// <returns>The plain name.</returns>
    public static string PlainName(string name) => Remark().Replace(PlainText(name), "").Trim();

    /// <summary>
    /// Finds who speaks a line, the first of: a party member of the name the map shows; the event
    /// that runs the line, where its page names it the speaker and it shows a character; the event
    /// nearest the player that shows the sheet of an actor with the line's face, else of the
    /// speaker's name, unless it names itself someone else; the event nearest the player whose
    /// page names it the speaker and that shows a character; a party member of the name the map
    /// does not show, for the plate; else nobody, for the box.
    /// </summary>
    /// <param name="name">The name box's text.</param>
    /// <param name="face">The line's face file, "" for none.</param>
    /// <param name="faceIndex">The face's place in its file.</param>
    /// <param name="members">The party, in order.</param>
    /// <param name="running">The place among the events of the event that runs the line, -1 for none.</param>
    /// <param name="events">The map's events, nearest the player first.</param>
    /// <param name="actors">The database's actors.</param>
    /// <returns>The member or the event that speaks, or <see cref="Nobody"/>.</returns>
    public static SpeakerMatch Find(string name, string face, int faceIndex, IReadOnlyList<ShownMember> members, int running,
        IReadOnlyList<MapFigure> events, IReadOnlyList<ActorSheet> actors)
    {
        string wanted = PlainName(name);
        int member = -1;
        for (int place = 0; place < members.Count && member < 0 && wanted.Length > 0; place++)
        {
            member = Same(members[place].Name, wanted) ? place : -1;
        }

        if (member >= 0 && members[member].Shown)
        {
            return new SpeakerMatch(member, -1);
        }

        if (running >= 0 && running < events.Count && events[running].Figure && Same(events[running].Name, wanted))
        {
            return new SpeakerMatch(-1, running);
        }

        int drawn = DrawnAs(SheetsOf(face, faceIndex, wanted, actors), wanted, events);
        if (drawn >= 0)
        {
            return new SpeakerMatch(-1, drawn);
        }

        for (int place = 0; place < events.Count; place++)
        {
            if (events[place].Figure && Same(events[place].Name, wanted))
            {
                return new SpeakerMatch(-1, place);
            }
        }

        return member >= 0 ? new SpeakerMatch(member, -1) : Nobody;
    }

    /// <summary>
    /// Lists the sheets of the actors with a line's face, else of the speaker's name.
    /// </summary>
    /// <param name="face">The face file, "" for none.</param>
    /// <param name="faceIndex">The face's place in its file.</param>
    /// <param name="wanted">The speaker's plain name.</param>
    /// <param name="actors">The database's actors.</param>
    /// <returns>The actors whose sheets count.</returns>
    private static List<ActorSheet> SheetsOf(string face, int faceIndex, string wanted, IReadOnlyList<ActorSheet> actors)
    {
        var byFace = new List<ActorSheet>();
        var byName = new List<ActorSheet>();
        foreach (ActorSheet actor in actors)
        {
            if (actor.Sheet.Length == 0)
            {
                continue;
            }

            if (face.Length > 0 && string.Equals(actor.Face, face, StringComparison.OrdinalIgnoreCase) && actor.FaceIndex == faceIndex)
            {
                byFace.Add(actor);
            }
            else if (Same(actor.Name, wanted))
            {
                byName.Add(actor);
            }
        }

        return byFace.Count > 0 ? byFace : byName;
    }

    /// <summary>
    /// Finds the event nearest the player that shows one of some actors' sheets, leaving out those
    /// whose page names them someone else.
    /// </summary>
    /// <param name="sheets">The actors.</param>
    /// <param name="wanted">The speaker's plain name.</param>
    /// <param name="events">The map's events, nearest the player first.</param>
    /// <returns>The event's place, -1 for none.</returns>
    private static int DrawnAs(List<ActorSheet> sheets, string wanted, IReadOnlyList<MapFigure> events)
    {
        if (sheets.Count == 0)
        {
            return -1;
        }

        for (int place = 0; place < events.Count; place++)
        {
            MapFigure figure = events[place];
            if (figure.Figure && (figure.Name.Length == 0 || Same(figure.Name, wanted))
                && sheets.Exists(actor => actor.Index == figure.Index && string.Equals(actor.Sheet, figure.Sheet, StringComparison.OrdinalIgnoreCase)))
            {
                return place;
            }
        }

        return -1;
    }

    /// <summary>
    /// Tells whether a name is the speaker's, by plain names in any case.
    /// </summary>
    /// <param name="name">The name.</param>
    /// <param name="wanted">The speaker's plain name, "" for none, which no name is.</param>
    /// <returns>Whether it is.</returns>
    private static bool Same(string name, string wanted) =>
        wanted.Length > 0 && string.Equals(PlainName(name), wanted, StringComparison.OrdinalIgnoreCase);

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
    /// A run of white space.
    /// </summary>
    [GeneratedRegex(@"\s+")]
    private static partial Regex Spaces();

    /// <summary>
    /// A remark in brackets with a colon at a name's end.
    /// </summary>
    [GeneratedRegex(@"\s*\([^()]*:[^()]*\)\s*$")]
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
