//----------------------------------------------------------------
//  Quests.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using System.Text.RegularExpressions;
using MGQParadox.ModFramework.Ui.Messages;
using MGQParadox.ModFramework.Ui.Text;

namespace MGQParadox.ModFramework.Additions;

/// <summary>
/// A quest as the Quests window shows it.
/// </summary>
/// <param name="Name">What the quest is called before its teller, such as "Side quest 2".</param>
/// <param name="Label">What stands before its text in the list, "" for none.</param>
/// <param name="Speaker">Who tells it, "" for nobody named.</param>
/// <param name="Texts">Its messages as plain texts, at least one.</param>
/// <param name="Portrait">Whether its teller's picture stands beside its title, as a companion's does; Amira's stands in the head.</param>
internal sealed record Quest(string Name, string Label, string Speaker, IReadOnlyList<string> Texts, bool Portrait = false)
{
    /// <summary>
    /// What joins a quest's name and its teller in its title.
    /// </summary>
    private const string TitleJoin = " · ";

    /// <summary>
    /// Gets its title in the reading pane, such as "Side quest 2 · Amira".
    /// </summary>
    public string Title => Speaker.Length > 0 ? Name + TitleJoin + Speaker : Name;

    /// <summary>
    /// Gets the first sentence of its first message, its line in the list.
    /// </summary>
    public string First => Quests.FirstSentence(Texts[0]);
}

/// <summary>
/// A group of quests of the Quests window's list.
/// </summary>
/// <param name="Key">The group's key.</param>
/// <param name="Title">Its title.</param>
/// <param name="Entries">Its quests.</param>
internal sealed record QuestGroup(string Key, string Title, IReadOnlyList<Quest> Entries);

/// <summary>
/// The Quests window's page: the main quest at its top and the other quests in their groups.
/// </summary>
/// <param name="Main">The main quest, <see langword="null"/> while Amira tells none.</param>
/// <param name="Groups">The groups.</param>
internal sealed record QuestPage(Quest? Main, IReadOnlyList<QuestGroup> Groups);

/// <summary>
/// Lays the quests a walk found out for the Quests window, as plain texts with who tells them.
/// </summary>
internal static partial class Quests
{
    /// <summary>
    /// What the main quest is called.
    /// </summary>
    public const string MainName = "Main quest";

    /// <summary>
    /// What a side quest is called, its number put in.
    /// </summary>
    public const string SideName = "Side quest {0}";

    /// <summary>
    /// What a companion's request is called.
    /// </summary>
    public const string CompanionName = "Request";

    /// <summary>
    /// What stands before a side quest in the list, its number put in.
    /// </summary>
    public const string SideLabel = "{0}.";

    /// <summary>
    /// The key and the title of the group of Amira's side quests.
    /// </summary>
    public const string SideKey = "side", SideTitle = "Side quests";

    /// <summary>
    /// The key and the title of the group of the companions' requests.
    /// </summary>
    public const string CompanionKey = "companion", CompanionTitle = "Companion quests";

    /// <summary>
    /// What the page says where the game tells no quest.
    /// </summary>
    public const string None = "None right now.";

    /// <summary>
    /// The abbreviations whose full stop ends no sentence.
    /// </summary>
    private static readonly HashSet<string> Abbreviations = ["Mt", "Dr", "Mr", "Mrs", "Ms", "St"];

    /// <summary>
    /// Lays the page out.
    /// </summary>
    /// <param name="found">The quests the walk found.</param>
    /// <returns>The page.</returns>
    public static QuestPage Page(QuestMessages found)
    {
        List<Quest> sides = [.. found.Sides.Select(messages => Told(messages, true)).OfType<(string Speaker, IReadOnlyList<string> Texts)>()
            .Select((quest, index) => new Quest(Numbered(SideName, index + 1), Numbered(SideLabel, index + 1), quest.Speaker, quest.Texts))];
        List<Quest> companions = [.. found.Companions.Select(messages => Told(messages, true)).OfType<(string Speaker, IReadOnlyList<string> Texts)>()
            .Select(quest => new Quest(CompanionName, quest.Speaker, quest.Speaker, quest.Texts, true))];
        Quest? main = Told(found.Main, false) is { } told ? new Quest(MainName, "", told.Speaker, told.Texts) : null;
        return new QuestPage(main, [new QuestGroup(SideKey, SideTitle, sides), new QuestGroup(CompanionKey, CompanionTitle, companions)]);
    }

    /// <summary>
    /// Tells a text's first sentence, its closing quotes and brackets with it; a full stop after an
    /// abbreviation such as "Mt." ends none.
    /// </summary>
    /// <param name="text">The plain text.</param>
    /// <returns>The sentence, the whole text where none ends.</returns>
    public static string FirstSentence(string text)
    {
        for (Match end = SentenceEnd().Match(text); end.Success; end = end.NextMatch())
        {
            if (!Abbreviations.Contains(LastWord().Match(text[..end.Index]).Value))
            {
                return text[..(end.Index + end.Length)];
            }
        }

        return text;
    }

    /// <summary>
    /// Reads a quest from its messages: the teller of its first message that says anything, and the
    /// plain texts.
    /// </summary>
    /// <param name="messages">The messages.</param>
    /// <param name="oneTeller">Whether the messages others say are left out, such as a companion's answer to Amira.</param>
    /// <returns>The teller, "" for nobody named, and the texts; <see langword="null"/> for a quest that says nothing.</returns>
    private static (string Speaker, IReadOnlyList<string> Texts)? Told(IReadOnlyList<PageMessage> messages, bool oneTeller)
    {
        List<(string Name, string Text)> said = [.. messages.Select(message => Speakers.Parted(message.Text))
            .Select(parted => (parted.Name, Text: Plain(parted.Text))).Where(message => message.Text.Length > 0)];
        return said.Count == 0 ? null : (said[0].Name, [.. said.Where(message => !oneTeller || message.Name == said[0].Name).Select(message => message.Text)]);
    }

    /// <summary>
    /// Tells a message's text without its codes, on one line.
    /// </summary>
    /// <remarks>It names the plain space alone, as \s would make the full-width spaces of a Japanese text narrow.</remarks>
    /// <param name="text">The text with its <c>\e</c> codes.</param>
    /// <returns>The plain text.</returns>
    private static string Plain(string text) => Blanks().Replace(Escapes.Plain(text), " ").Trim(' ');

    /// <summary>
    /// Puts a number into a text.
    /// </summary>
    /// <param name="format">The text.</param>
    /// <param name="number">The number.</param>
    /// <returns>The text with it.</returns>
    private static string Numbered(string format, int number) => string.Format(CultureInfo.InvariantCulture, format, number);

    /// <summary>
    /// The end of a sentence with its closing quotes and brackets: before a space or the text's end in
    /// a language written with spaces, anywhere in Japanese.
    /// </summary>
    [GeneratedRegex(@"[.!?♪…]+[""'”’)」』）]*(?= |\z)|[。！？]+[」』）]*")]
    private static partial Regex SentenceEnd();

    /// <summary>
    /// The last word of a text.
    /// </summary>
    [GeneratedRegex(@"[^ ]+\z")]
    private static partial Regex LastWord();

    /// <summary>
    /// A run of spaces.
    /// </summary>
    [GeneratedRegex(" +")]
    private static partial Regex Blanks();
}
