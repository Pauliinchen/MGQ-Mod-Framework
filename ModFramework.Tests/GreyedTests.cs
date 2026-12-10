//----------------------------------------------------------------
//  GreyedTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-10: Created
//
//----------------------------------------------------------------

using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;
using MGQParadox.ModFramework.Ui.Theme;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers the look of a part that takes no input: its colors, texts and pixels greyed on a dark and
/// a light window's back, the numbers the scripts made before the formula moved into C#.
/// </summary>
public sealed class GreyedTests
{
    /// <summary>
    /// Asserts that a red and a light blue on Monarch's dark back grey halfway to the back's grey and
    /// their texts lighten to the grey that reads, and on a light back a red's text darkens while a
    /// grey dark enough already keeps its own, as the scripts answered them.
    /// </summary>
    [Fact]
    public void Colors_GreyTowardTheBackAndTextsStayReadable()
    {
        RubyArray dark = Greys([32, 32, 40], [255, 0, 0], [90, 200, 250]);
        RubyArray light = Greys([236, 236, 236], [255, 0, 0], [30, 30, 30]);

        Assert.Equal([[55, 107], [103, 107]], Numbers(dark));
        Assert.Equal([[156, 136], [133, 133]], Numbers(light));
    }

    /// <summary>
    /// Asserts that a picture's pixels grey as the colors do, each keeping its alpha, and that a wholly
    /// see-through pixel keeps the color it hides.
    /// </summary>
    [Fact]
    public void Pixels_GreyAsColorsDoAndKeepTheirAlpha()
    {
        var greyed = new Greyed(new Rgba(32, 32, 40, 255));
        uint[] pixels = [0xFFFF0000, 0x805AC8FA, 0x00FF0000];

        greyed.Pixels(pixels);

        Assert.Equal([0xFF373737u, 0x80676767u, 0x00FF0000u], pixels);
    }

    /// <summary>
    /// Asks the topic for the greys of colors on a back.
    /// </summary>
    /// <param name="back">The back.</param>
    /// <param name="colors">The colors.</param>
    /// <returns>The answer.</returns>
    private static RubyArray Greys(int[] back, params int[][] colors)
    {
        var ui = new UiContext();
        ThemeTopics.Register(ui.Context);
        var given = new RubyArray();
        foreach (int[] color in colors)
        {
            given.Add(Color(color));
        }

        return ui.Value(ThemeTopics.GreysTopic, new RubyHash { { "back", Color(back) }, { "colors", given } }).AsArray();
    }

    /// <summary>
    /// Writes a color as the scripts send one.
    /// </summary>
    /// <param name="parts">Red, green and blue.</param>
    /// <returns>[r, g, b].</returns>
    private static RubyArray Color(int[] parts) => new() { parts[0], parts[1], parts[2] };

    /// <summary>
    /// Reads the answer's pairs.
    /// </summary>
    /// <param name="answer">[[grey, text grey], ...].</param>
    /// <returns>The pairs as numbers.</returns>
    private static int[][] Numbers(RubyArray answer)
    {
        var pairs = new int[answer.Count][];
        for (int at = 0; at < answer.Count; at++)
        {
            pairs[at] = [answer[at].AsArray()[0].AsInt(), answer[at].AsArray()[1].AsInt()];
        }

        return pairs;
    }
}
