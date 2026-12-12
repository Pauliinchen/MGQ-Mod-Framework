//----------------------------------------------------------------
//  ThemeEditTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-03: Walked the twelve parts with their shades, the looks as written and the colors an older window kept
//      Paulinchen  2026-12-02: Checked the colors shown before they are kept
//                            - Dropped the part of the game's window color
//                            - Created
//
//----------------------------------------------------------------

using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers the player's own colors of a look as the Theme window sets them: the twelve parts it
/// lists, a part's color with the shades worked out from it, the looks as written kept to the
/// color, a see-through outline the player colors, the colors shown before they are kept and the
/// button looks drawn in them, the colors an older window kept, and a theme made from them.
/// </summary>
public sealed class ThemeEditTests
{
    /// <summary>
    /// Asserts that the window lists twelve parts, Primary first; that Monarch and Legacy as written
    /// keep every color they set, a shade Legacy leaves out worked out from its own Primary; that a
    /// Primary picked for Monarch colors its window backs, boxes and fields in shades of it with
    /// their own alphas while Legacy keeps its own; that an Outline picked for Legacy's see-through
    /// one shows; that colors shown before they are kept work the look and a chip's fill out with
    /// them and keep nothing; that the colors an older window kept load without the roles no part
    /// sets; that a wrong part is refused; and that a theme made from the changed roles holds them.
    /// </summary>
    [Fact]
    public void Part_ColorsTheLookWithItsShades()
    {
        var ui = new UiContext();
        ThemeTopics.Register(ui.Context);
        Assert.True(ui.Value(ThemeTopics.PresetTopic, Preset("Monarch", null, ("primary", Rgba(200, 160, 80, 255)), ("back", Rgba(36, 10, 14, 235)),
            ("plate", Rgba(36, 10, 14, 200)), ("field", Rgba(20, 6, 8, 255)), ("own", Rgba(255, 225, 110, 255)), ("edge", Rgba(200, 164, 96, 230)),
            ("tab", Rgba(100, 78, 40, 235)), ("rim", Rgba(0, 0, 0, 255)), ("text", Rgba(255, 255, 255, 255)), ("dim", Rgba(176, 176, 176, 255)),
            ("info", Rgba(240, 204, 130, 255)))).IsNil);
        Assert.True(ui.Value(ThemeTopics.PresetTopic, Preset("Legacy", "Monarch", ("primary", Rgba(160, 200, 255, 255)), ("back", Rgba(0, 0, 0, 170)),
            ("plate", Rgba(0, 0, 0, 150)), ("field", Rgba(12, 16, 28, 255)), ("rim", Rgba(0, 0, 0, 0)))).IsNil);

        RubyArray parts = ui.Value(ThemeTopics.PartsTopic).AsArray();
        Assert.Equal(12, parts.Count);
        Assert.Equal(new RubyArray { "Accents", "Primary", "primary" }, new RubyArray { parts[0].AsArray()[0], parts[0].AsArray()[1], parts[0].AsArray()[2] });

        RubyHash monarch = Palette(ui, "Monarch");
        RubyHash legacy = Palette(ui, "Legacy");
        Assert.Equal([Rgba(36, 10, 14, 235), Rgba(100, 78, 40, 235), Rgba(176, 176, 176, 255), Rgba(255, 225, 110, 255)],
            new[] { monarch["back"], monarch["tab"], monarch["dim"], monarch["own"] });
        Assert.Equal([Rgba(0, 0, 0, 170), Rgba(12, 16, 28, 255), Rgba(176, 176, 176, 255), Rgba(195, 220, 255, 255)],
            new[] { legacy["back"], legacy["field"], legacy["dim"], legacy["own"] });

        RubyHash told = Edit(ui, ("part", "Primary"), ("color", "#C03040")).AsHash();
        Assert.Equal(new RubyHash { { "primary", "#C03040" } }, told["roles"]);
        Assert.Equal(new[] { "primary", "back", "plate", "field", "own" }, told["changed"].AsHash().Select(pair => pair.Key.AsText()));
        monarch = Palette(ui, "Monarch");
        Assert.Equal([Rgba(192, 48, 64, 255), Rgba(32, 7, 10, 235), Rgba(32, 7, 10, 200), Rgba(18, 4, 6, 255)],
            new[] { monarch["primary"], monarch["back"], monarch["plate"], monarch["field"] });
        Assert.Equal(Rgba(0, 0, 0, 170), Palette(ui, "Legacy")["back"]);

        Edit(ui, ("preset", "Legacy"), ("part", "Outline"), ("color", "#FF0000"));
        Assert.Equal(Rgba(255, 0, 0, 255), Palette(ui, "Legacy")["rim"]);

        RubyHash shown = Edit(ui, ("roles", new RubyHash { { "info", "#00FF00" } }), ("preview", true)).AsHash();
        Assert.Equal(Rgba(0, 255, 0, 255), shown["resolved"].AsHash()["palette"].AsHash()["info"]);
        RubyArray chip = new() { "Monarch", "filled", "info", RubyNil.Value };
        Assert.Equal(Rgba(240, 204, 130, 255), ui.Value(ThemeTopics.LookTopic, chip).AsHash()["fill"]);
        chip.Add(new RubyHash { { "info", "#00FF00" } });
        Assert.Equal(Rgba(0, 255, 0, 255), ui.Value(ThemeTopics.LookTopic, chip).AsHash()["fill"]);
        Assert.Equal(Rgba(240, 204, 130, 255), Palette(ui, "Monarch")["info"]);

        RubyHash kept = Edit(ui, ("roles", new RubyHash { { "back", "#102030" }, { "gold", "#FFFFFF" }, { "heading", "#FFFFFF" }, { "edge", "#FFFFFF" } })).AsHash();
        Assert.Equal(new RubyHash { { "edge", "#FFFFFF" } }, kept["roles"]);
        Assert.Equal(new[] { "edge", "tab" }, kept["changed"].AsHash().Select(pair => pair.Key.AsText()));
        Assert.Equal(Rgba(36, 10, 14, 235), Palette(ui, "Monarch")["back"]);

        Assert.Equal("Primery is no part; did you mean Primary?", Edit(ui, ("part", "Primery"), ("color", "#000000")).AsText());

        RubyHash mine = Preset("Dusk", "Monarch");
        mine["palette"] = kept["changed"];
        Assert.True(ui.Value(ThemeTopics.PresetTopic, mine).IsNil);
        Assert.Equal(Rgba(255, 255, 255, 230), Palette(ui, "Dusk")["edge"]);
    }

    /// <summary>
    /// Asks what a look holds.
    /// </summary>
    /// <param name="ui">The context.</param>
    /// <param name="look">The look's name.</param>
    /// <returns>Its palette.</returns>
    private static RubyHash Palette(UiContext ui, string look) => ui.Value(ThemeTopics.ResolveTopic, look).AsHash()["palette"].AsHash();

    /// <summary>
    /// Asks the edit topic, about Monarch unless the fields name a preset.
    /// </summary>
    /// <param name="ui">The context.</param>
    /// <param name="fields">The request's fields.</param>
    /// <returns>The answer.</returns>
    private static RubyValue Edit(UiContext ui, params (string Name, RubyValue Value)[] fields)
    {
        var request = new RubyHash { { "preset", "Monarch" } };
        foreach ((string name, RubyValue value) in fields)
        {
            request[name] = value;
        }

        return ui.Value(ThemeTopics.EditTopic, request);
    }

    /// <summary>
    /// Writes a color as the scripts send one.
    /// </summary>
    /// <param name="red">Its red.</param>
    /// <param name="green">Its green.</param>
    /// <param name="blue">Its blue.</param>
    /// <param name="alpha">Its alpha.</param>
    /// <returns>[r, g, b, a].</returns>
    private static RubyArray Rgba(int red, int green, int blue, int alpha) => new() { red, green, blue, alpha };

    /// <summary>
    /// Writes a preset as the scripts send one.
    /// </summary>
    /// <param name="name">Its name.</param>
    /// <param name="from">The preset it starts from.</param>
    /// <param name="roles">The roles it sets.</param>
    /// <returns>The request.</returns>
    private static RubyHash Preset(string name, string? from, params (string Role, RubyValue Color)[] roles)
    {
        var palette = new RubyHash();
        foreach ((string role, RubyValue color) in roles)
        {
            palette.Add(role, color);
        }

        return new RubyHash { { "name", name }, { "from", from }, { "palette", palette }, { "mod", "Mod Framework" } };
    }
}
