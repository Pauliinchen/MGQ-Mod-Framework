//----------------------------------------------------------------
//  UnitFrameTopics.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Moved into the Mod Framework as the topic of its unit frame
//      Paulinchen  2026-11-16: Created
//
//----------------------------------------------------------------

using System;
using System.Linq;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Ui.Layout;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topic that tells what a unit frame draws at a width, see <see cref="UnitFrameSteps"/>.
/// </summary>
internal static class UnitFrameTopics
{
    /// <summary>
    /// The topic that tells what a unit frame draws: <c>width</c> (nil for the default width) and
    /// <c>look</c> ("auto", "small" or "large") in; <c>step</c>, <c>width</c>, <c>default</c>,
    /// <c>large</c>, the fonts <c>name</c>, <c>level</c> and <c>bar_text</c>, the heights
    /// <c>bar</c> and <c>level_bar</c>, the gaps <c>level_gap</c>, <c>picture_gap</c> and
    /// <c>row_gap</c>, <c>line</c> for the log and <c>steps</c> (each [width, 0, "step N"]) out.
    /// </summary>
    public const string LookTopic = "ui.unit_frame.look";

    /// <summary>
    /// Registers the topic on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        context.Register(LookTopic, (_, request) => Look(request.AsHash()));
    }

    /// <summary>
    /// Answers <see cref="LookTopic"/>.
    /// </summary>
    /// <param name="fields">The request.</param>
    /// <returns>What the frame draws.</returns>
    internal static RubyHash Look(RubyHash fields)
    {
        UnitFrameOption option = OptionOf(fields.TryGetValue("look", out RubyValue? look) ? look : RubyNil.Value);
        int fallback = UnitFrameSteps.DefaultWidth(option);
        UnitFrameStep step = UnitFrameSteps.StepOf(fields.TryGetValue("width", out RubyValue? width) && !width.IsNil ? width.AsInt() : fallback);
        UnitFrameLook shown = UnitFrameSteps.LookOf(step, option);
        var steps = new RubyArray(UnitFrameSteps.All.Select(each => (RubyValue)new RubyArray { each.Width, 0, "step " + each.Number }));
        return new RubyHash
        {
            { "step", step.Number }, { "width", step.Width }, { "default", fallback }, { "large", shown == UnitFrameLook.Large },
            { "name", step.NameFont }, { "level", step.LevelFont }, { "bar_text", step.BarFont }, { "bar", step.SmallBar },
            { "level_bar", step.LevelBar }, { "level_gap", step.LevelGap(shown) }, { "picture_gap", step.PictureGap },
            { "row_gap", step.RowGap }, { "line", UnitFrameSteps.Describe(step, option) }, { "steps", steps },
        };
    }

    /// <summary>
    /// Reads what a frame's look follows.
    /// </summary>
    /// <param name="value">"auto", "small" or "large", any case; anything else is Auto.</param>
    /// <returns>The option.</returns>
    private static UnitFrameOption OptionOf(RubyValue value) =>
        !value.IsNil && Enum.TryParse(value.AsText(), true, out UnitFrameOption option) ? option : UnitFrameOption.Auto;
}
