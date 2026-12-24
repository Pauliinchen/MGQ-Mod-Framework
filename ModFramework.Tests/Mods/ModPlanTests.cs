//----------------------------------------------------------------
//  ModPlanTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Read the installed mods from the scan, which tells how they stand too
//      Paulinchen  2026-11-18: Covered the tag and the requirements each mod states in its own code, a mod stating none as Regular
//      Paulinchen  2026-11-06: Covered the website as the only source of mods
//                            - Left out the retagged mark of Mods.ini lines, which no release wrote
//      Paulinchen  2026-11-04: Rewrote the checks as flow tests of a new install's order, the player's order and the warnings
//      Paulinchen  2026-11-01: Covered tags taken only from the authors, a tag the player gave before left out
//                            - Covered the copy of the website's tags in the DLL for a mod no source tags
//      Paulinchen  2026-10-30: Covered the tag a mod declares when no source tags it
//                            - Covered the order by the authors' load order hints, a new mod placed by them, a hint a
//                              requirement contradicts, hints in a circle, and the warnings of conflicts and of an order
//                              against a hint
//                            - Covered how each requirement stands and the mods that need a mod
//                            - Created
//
//----------------------------------------------------------------

using System.Collections.Generic;
using System.Linq;
using System.Text;
using MGQParadox.ModFramework.Mods;

namespace MGQParadox.ModFramework.Tests.Mods;

/// <summary>
/// Covers planning how the installed mods load: the order of a new install, the player's order kept
/// in Mods.ini, the tags and requirements the mods' code states, and the warnings of requirements, conflicts and hints.
/// </summary>
public sealed class ModPlanTests
{
    /// <summary>
    /// Asserts that without Mods.ini the mods load by tag, then by name, a requirement before the
    /// mods needing it and a load order hint before the name, that a hint a requirement contradicts
    /// is left out and hints in a circle leave the order to the names, and that Mods.ini takes a line
    /// per mod in that order.
    /// </summary>
    [Fact]
    public void Build_OrdersANewInstallByTagRequirementsAndHints()
    {
        var plan = ModPlan.Build(
            [Mod("Zulu"), Mod("Bravo", requires: ("zulu", "")), Mod("Alpha", requires: ("zulu", "")), Mod("Multiplayer") with { Tag = ModTag.Title }, Mod("core") with { Tag = ModTag.Framework }],
            Lines(),
            "0.1.0");

        Assert.Equal(["core", "Multiplayer", "Zulu", "Alpha", "Bravo"], plan.Mods.Select(mod => mod.Mod.Name));
        Assert.Equal(
            [("core", "on"), ("Multiplayer", "on"), ("Zulu", "on"), ("Alpha", "on"), ("Bravo", "on")],
            plan.Ini.Select(line => (line.Key, ModsIni.Format(line.Value))));
        Assert.All(plan.Mods, mod => Assert.Empty(mod.Warnings));

        var map = Mod("Map") with { Notes = VersionNotes.None with { LoadAfter = ["zulu"] } };
        Assert.Equal(["Alpha", "Zulu", "Map"], ModPlan.Build([Mod("Alpha"), map, Mod("Zulu")], Lines(), "0.1.0").Mods.Select(mod => mod.Mod.Name));

        var first = Mod("First") with { Notes = VersionNotes.None with { LoadAfter = ["second"] } };
        var second = Mod("Second", requires: ("first", ""));
        var charlie = Mod("Charlie") with { Notes = VersionNotes.None with { LoadAfter = ["delta"] } };
        var delta = Mod("Delta") with { Notes = VersionNotes.None with { LoadAfter = ["charlie"] } };
        Assert.Equal(["Charlie", "Delta", "First", "Second"], ModPlan.Build([second, first, delta, charlie], Lines(), "0.1.0").Mods.Select(mod => mod.Mod.Name));
    }

    /// <summary>
    /// Asserts that each mod in Patch loads with the tag its code states, a folder mod's too, and a
    /// mod stating none or a tag of no name as Regular, whatever its line of Mods.ini says, and that
    /// the requirements its code names are met by an installed mod and warned of when missing.
    /// </summary>
    [Fact]
    public void Build_TakesEachTagAndRequirementFromTheModsCode()
    {
        using var game = new TempFolder();
        game.Put("Patch/Now_Playing.rb", Code("module Now_Playing\n  MOD_TAG = :title\nend\n"));
        game.Put("Patch/Rarity.rb", Code("module Rarity\n  MOD_TAG = \"Data\" # loads after the Regular mods\nend\n"));
        game.Put("Patch/Plain.rb", Code("# MOD_TAG = :title, but only in a comment\nputs 1\n"));
        game.Put("Patch/Odd.rb", Code("module Odd\n  MOD_TAG = :sometimes\nend\n"));
        game.Put("Patch/Map_Display.rb", Code("module Map_Display\n  MOD_REQUIRES = [\"Mod_Framework\", 'Now_Playing']\nend\n"));
        game.Put("Patch/Lonely.rb", Code("module Lonely\n  MOD_REQUIRES = [\n    \"Gone_Mod\", # never installed\n  ]\nend\n"));
        game.Put("Patch/Online/core.rb", Code("module Online\n  MOD_TAG = :title\nend\n"));

        var plan = ModPlan.Build(InstalledMods.Scan(game.Path, []).Mods, Lines(("Plain", "on Title"), ("Rarity", "off Regular")), "0.1.0");

        Assert.Equal(
            [
                ("Now_Playing", ModTag.Title, TagSource.Code),
                ("Online", ModTag.Title, TagSource.Code),
                ("Plain", ModTag.Regular, TagSource.Default),
                ("Lonely", ModTag.Regular, TagSource.Default),
                ("Map_Display", ModTag.Regular, TagSource.Default),
                ("Odd", ModTag.Regular, TagSource.Default),
                ("Rarity", ModTag.Data, TagSource.Code),
            ],
            plan.Mods.Select(mod => (mod.Mod.Name, mod.Tag, mod.TagFrom)));
        Assert.Equal(["on", "on", "on", "on", "on", "on", "off"], plan.Ini.Select(line => ModsIni.Format(line.Value)));
        Assert.Empty(plan.Mods.Single(mod => mod.Mod.Name == "Map_Display").Warnings);
        Assert.Equal([new ModWarning(ModWarning.Missing, "Gone_Mod", string.Empty)], plan.Mods.Single(mod => mod.Mod.Name == "Lonely").Warnings);
        Assert.Equal(["Map_Display"], ModPlan.NeededBy(plan.Mods.Single(mod => mod.Mod.Name == "Now_Playing"), plan.Mods));
    }

    /// <summary>
    /// Asserts that the player's order stays, a new mod goes after the mod before it in the default
    /// order or right after the last mod its hints make it follow, and the line of a mod no longer
    /// installed is kept.
    /// </summary>
    [Fact]
    public void Build_KeepsThePlayersOrder()
    {
        var kept = ModPlan.Build(
            [Mod("Alpha"), Mod("Bravo"), Mod("Charlie")],
            Lines(("Charlie", "on Regular"), ("Alpha", "on Regular"), ("Gone", "off Regular")),
            "0.1.0");
        var map = Mod("Map") with { Notes = VersionNotes.None with { LoadAfter = ["zulu"] } };
        var placed = ModPlan.Build([Mod("Alpha"), map, Mod("Zulu"), Mod("Other")], Lines(("Alpha", "on Regular"), ("Zulu", "on Regular"), ("Other", "on Regular")), "0.1.0");
        Assert.Equal(["Charlie", "Alpha", "Bravo"], kept.Mods.Select(mod => mod.Mod.Name));
        Assert.Equal(["Charlie", "Alpha", "Bravo", "Gone"], kept.Ini.Select(line => line.Key));
        Assert.Equal(["Alpha", "Zulu", "Map", "Other"], placed.Mods.Select(mod => mod.Mod.Name));
    }

    /// <summary>
    /// Asserts a warning for a requirement missing, off, too old, loading later and a framework too
    /// old, none for a mod that is off, a warning of a conflict on both mods whichever names the
    /// other and of a player's order against an author's hint, and that each requirement tells how
    /// it stands while only mods that are on count as needing a mod.
    /// </summary>
    [Fact]
    public void Build_WarnsOfRequirementsConflictsAndHintsNotMet()
    {
        var needy = Mod("Needy", requires: [("missing-mod", "1.0"), ("off-mod", ""), ("old-mod", "2.0"), ("Later", ""), ("mod-framework", "9.0")]);
        var plan = ModPlan.Build(
            [needy, Mod("Later"), Mod("Off_Mod", requires: ("nothing-here", "")), Mod("Old_Mod", "1.5"), Mod("Quiet", requires: ("old-mod", ""))],
            Lines(("Needy", "on Regular"), ("Later", "on Regular"), ("Off_Mod", "off Regular"), ("Old_Mod", "on Regular"), ("Quiet", "off Regular")),
            "0.1.0-dev");
        var planned = plan.Mods.Single(mod => mod.Mod.Name == "Needy");

        Assert.Equal(
            [
                new ModWarning(ModWarning.Missing, "missing-mod", "1.0"),
                new ModWarning(ModWarning.Off, "Off_Mod", string.Empty),
                new ModWarning(ModWarning.OlderVersion, "Old_Mod", "2.0"),
                new ModWarning(ModWarning.LoadsLater, "Later", string.Empty),
                new ModWarning(ModWarning.OlderVersion, ModPlan.FrameworkName, "9.0"),
            ],
            planned.Warnings);
        Assert.Empty(plan.Mods.Single(mod => mod.Mod.Name == "Off_Mod").Warnings);
        Assert.Equal(
            [
                new ModNeed("missing-mod", "1.0", ModNeed.Missing, string.Empty, string.Empty),
                new ModNeed("Off_Mod", string.Empty, ModNeed.Off, InstalledMod.Unknown, "Off_Mod"),
                new ModNeed("Old_Mod", "2.0", ModNeed.OlderVersion, "1.5", "Old_Mod"),
                new ModNeed("Later", string.Empty, ModNeed.Met, InstalledMod.Unknown, "Later"),
                new ModNeed(ModPlan.FrameworkTitle, "9.0", ModNeed.OlderVersion, "0.1.0", string.Empty),
            ],
            ModPlan.NeedsOf(planned, plan.Mods, "0.1.0-dev"));
        Assert.Equal(["Needy"], ModPlan.NeededBy(plan.Mods.Single(mod => mod.Mod.Name == "Old_Mod"), plan.Mods));

        // Conflicts and hints, in an order the player chose.
        var map = Mod("Map") with { Notes = VersionNotes.None with { LoadAfter = ["level-cap"], Conflicts = [new SiteConflict("old-map", "Both draw the map.")] } };
        var conflicts = ModPlan.Build([map, Mod("Level_Cap"), Mod("Old_Map")], Lines(("Map", "on Regular"), ("Level_Cap", "on Regular"), ("Old_Map", "on Regular")), "0.1.0");
        var mapped = conflicts.Mods.Single(mod => mod.Mod.Name == "Map");

        Assert.Equal(
            [new ModWarning(ModWarning.Conflict, "Old_Map", string.Empty, "Both draw the map."), new ModWarning(ModWarning.LoadsBeforeHint, "Level_Cap", string.Empty)],
            mapped.Warnings.OrderBy(warning => warning.Kind));
        Assert.Equal([new ModWarning(ModWarning.Conflict, "Map", string.Empty, "Both draw the map.")], conflicts.Mods.Single(mod => mod.Mod.Name == "Old_Map").Warnings);
        Assert.Equal([(ModHint.After, "Level_Cap", false)], ModPlan.HintsOf(mapped, conflicts.Mods).Select(hint => (hint.Way, hint.Other.Mod.Name, hint.Kept)));
    }

    /// <summary>
    /// Makes an installed mod.
    /// </summary>
    /// <param name="name">Its name.</param>
    /// <param name="version">Its version.</param>
    /// <param name="known">The mod of a source it is.</param>
    /// <param name="requires">What it needs, each as a name and a version.</param>
    /// <returns>The mod.</returns>
    internal static InstalledMod Mod(string name, string version = InstalledMod.Unknown, BrowsedMod? known = null, params (string Name, string Version)[] requires) =>
        new(name, known, version, requires.Select(requirement => new ModRequirement(requirement.Name, requirement.Version)).ToList());

    /// <summary>
    /// Makes a mod's script.
    /// </summary>
    /// <param name="text">Its code.</param>
    /// <returns>Its bytes.</returns>
    private static byte[] Code(string text) => Encoding.UTF8.GetBytes(text);

    /// <summary>
    /// Makes lines of Mods.ini.
    /// </summary>
    /// <param name="lines">Each line's name and value.</param>
    /// <returns>The lines.</returns>
    private static List<KeyValuePair<string, ModsIniEntry>> Lines(params (string Name, string Value)[] lines) =>
        lines.Select(line => new KeyValuePair<string, ModsIniEntry>(line.Name, ModsIni.Parse(line.Value))).ToList();
}
