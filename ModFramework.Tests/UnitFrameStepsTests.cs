//----------------------------------------------------------------
//  UnitFrameStepsTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Created
//
//----------------------------------------------------------------

using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers what a unit frame draws as a hud that holds one is resized through its steps, asked as
/// the scripts ask it.
/// </summary>
public sealed class UnitFrameStepsTests
{
    /// <summary>
    /// Asserts that a frame without a width starts at step 3 in the Large look, or at step 1 when its
    /// look is Small; that Auto shows the Small look below 240 px and the Large look from it, with
    /// the fonts growing at each step; that a width between two steps takes the narrower; and that
    /// a frame kept Small or Large keeps its look at every step.
    /// </summary>
    [Fact]
    public void Look_FollowsTheWidthUnlessOneLookIsKept()
    {
        RubyHash start = Ask(RubyNil.Value, "auto");
        RubyHash small = Ask(RubyNil.Value, "small");
        RubyHash narrow = Ask(170, "auto");
        RubyHash between = Ask(222, "auto");
        RubyHash widest = Ask(384, "auto");
        RubyHash keptSmall = Ask(384, "small");
        RubyHash keptLarge = Ask(170, "Large");

        Assert.Equal((3, 240, true, 16), (start["step"].AsInt(), start["default"].AsInt(), start["large"].AsBool(), start["name"].AsInt()));
        Assert.Equal((1, 170, false), (small["step"].AsInt(), small["default"].AsInt(), small["large"].AsBool()));
        Assert.Equal((1, false, 14, 8), (narrow["step"].AsInt(), narrow["large"].AsBool(), narrow["name"].AsInt(), narrow["bar"].AsInt()));
        Assert.Equal(2, between["step"].AsInt());
        Assert.Equal((6, true, 24, 20, 4), (widest["step"].AsInt(), widest["large"].AsBool(), widest["name"].AsInt(), widest["bar_text"].AsInt(), widest["level_gap"].AsInt()));
        Assert.Equal((false, 24, 18, 2, "step 6 (384 px), Small (Small)"),
                     (keptSmall["large"].AsBool(), keptSmall["name"].AsInt(), keptSmall["bar"].AsInt(), keptSmall["level_gap"].AsInt(), keptSmall["line"].AsText()));
        Assert.True(keptLarge["large"].AsBool());
        Assert.Equal(["170,step 1", "204,step 2", "240,step 3", "288,step 4", "336,step 5", "384,step 6"],
                     start["steps"].AsArray().Select(step => step.AsArray()[0].AsInt() + "," + step.AsArray()[2].AsText()));
    }

    /// <summary>
    /// Asks what a frame draws.
    /// </summary>
    /// <param name="width">Its width, nil for none.</param>
    /// <param name="look">What its look follows.</param>
    /// <returns>The answer.</returns>
    private static RubyHash Ask(RubyValue width, string look) => UnitFrameTopics.Look(new RubyHash { { "width", width }, { "look", look } });
}
