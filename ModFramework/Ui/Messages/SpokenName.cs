//----------------------------------------------------------------
//  SpokenName.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Read a command as the scripts send it here, for the quests too
//      Paulinchen  2026-12-23: Read a name in a message's first row in every game, where it has no name box code
//                            - Joined the speakers a page names in two languages
//                            - Told how many branches a page's command lies in
//                            - Took a page's commands as the map files and the scripts both hand them over
//                            - Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;

namespace MGQParadox.ModFramework.Ui.Messages;

/// <summary>
/// A face a Show Text shows.
/// </summary>
/// <param name="File">The face file, "" for none.</param>
/// <param name="Index">The face's place in its file.</param>
internal readonly record struct LineFace(string File, int Index);

/// <summary>
/// A command of an event's page.
/// </summary>
/// <param name="Code">Its code, as the editor numbers them.</param>
/// <param name="Parameters">Its parameters.</param>
/// <param name="Indent">How many branches it lies in.</param>
internal readonly record struct PageCommand(int Code, RubyArray Parameters, int Indent = 0)
{
    /// <summary>
    /// Reads a command as the scripts send it.
    /// </summary>
    /// <param name="command">[code, parameters], and how many branches it lies in where a topic asks for it.</param>
    /// <returns>The command.</returns>
    public static PageCommand Of(RubyArray command) => new(command[0].AsInt(), command[1].AsArray(), command.Count > 2 ? command[2].AsInt() : 0);

    /// <summary>
    /// Reads a parameter that is a text.
    /// </summary>
    /// <param name="place">Its place.</param>
    /// <returns>The text, "" for none.</returns>
    public string Text(int place) => place < Parameters.Count ? SpeakerSheets.TextOf(Parameters[place]) : "";

    /// <summary>
    /// Reads a parameter that is a number.
    /// </summary>
    /// <param name="place">Its place.</param>
    /// <returns>The number, 0 for none.</returns>
    public int Number(int place) => place < Parameters.Count ? SpeakerSheets.IntOf(Parameters[place]) : 0;
}

/// <summary>
/// A Show Text as its page holds it.
/// </summary>
/// <param name="Face">Its face.</param>
/// <param name="Text">Its rows, a line break between them, their codes written with a backslash.</param>
internal readonly record struct PageMessage(LineFace Face, string Text);

/// <summary>
/// A speaker a page names, with the faces their lines there show.
/// </summary>
/// <param name="Name">The plain name.</param>
/// <param name="Faces">The faces.</param>
internal sealed record SpokenName(string Name, IReadOnlyCollection<LineFace> Faces)
{
    /// <summary>
    /// Lists the speakers a page names.
    /// </summary>
    /// <param name="messages">The page's Show Texts.</param>
    /// <returns>Each speaker once, in the order they first speak.</returns>
    public static IReadOnlyList<SpokenName> Of(IEnumerable<PageMessage> messages) =>
        Joined(messages.Select(message => (Speakers.NamedIn(message.Text), message.Face.File.Length > 0 ? [message.Face] : (IReadOnlyCollection<LineFace>)[])));

    /// <summary>
    /// Joins the faces of each speaker, in any case.
    /// </summary>
    /// <param name="spoken">The names spoken under and the faces shown with each, "" for no name.</param>
    /// <returns>Each speaker once, in the order they first come.</returns>
    public static IReadOnlyList<SpokenName> Joined(IEnumerable<(string Name, IReadOnlyCollection<LineFace> Faces)> spoken)
    {
        var names = new List<SpokenName>();
        var faces = new Dictionary<string, HashSet<LineFace>>(StringComparer.OrdinalIgnoreCase);
        foreach ((string name, IReadOnlyCollection<LineFace> shown) in spoken)
        {
            if (name.Length == 0)
            {
                continue;
            }

            if (!faces.TryGetValue(name, out HashSet<LineFace>? all))
            {
                faces[name] = all = [];
                names.Add(new SpokenName(name, all));
            }

            all.UnionWith(shown);
        }

        return names;
    }
}
