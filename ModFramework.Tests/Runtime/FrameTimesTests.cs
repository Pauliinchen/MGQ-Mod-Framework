//----------------------------------------------------------------
//  FrameTimesTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-09: Created
//
//----------------------------------------------------------------

using System.Collections.Generic;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Runtime;

namespace MGQParadox.ModFramework.Tests.Runtime;

/// <summary>
/// Covers the line the frame times write: the ticks of a few seconds on the map as the scripts tell
/// them, with the framework's and a mod's hooks, a Ruby collection in a tick's update and one inside
/// a Graphics.update, and a tick the engine did not draw.
/// </summary>
public sealed class FrameTimesTests
{
    /// <summary>
    /// The framework's account, as the scripts number it.
    /// </summary>
    private const int Framework = 2;

    /// <summary>
    /// A mod's account.
    /// </summary>
    private const int Mod = 3;

    /// <summary>
    /// The map scene's id.
    /// </summary>
    private const int MapScene = 4;

    /// <summary>
    /// The map's id.
    /// </summary>
    private const int Map = 7;

    /// <summary>
    /// The tick in whose update Ruby collects.
    /// </summary>
    private const int CollectingTick = 10;

    /// <summary>
    /// The tick in whose Graphics.update Ruby collects, which the next tick's start tells.
    /// </summary>
    private const int CollectingDrawTick = 20;

    /// <summary>
    /// The tick whose Graphics.update returns at once, as the engine's does when it skips the drawing.
    /// </summary>
    private const int SkippedTick = 30;

    /// <summary>
    /// Asserts that one line comes once five seconds of ticks passed, with the update and the time
    /// inside Graphics.update spread out, each collection's stop told from the part it fell in, and
    /// each tick's time by its owners, the most first, and the tick not drawn counted.
    /// </summary>
    [Fact]
    public void Ticks_OfFiveSeconds_WriteOneLine()
    {
        var lines = new List<string>();
        var times = new FrameTimes(1000, lines.Add);
        times.Name([new RubyArray { Framework, "Mod Framework" }, new RubyArray { Mod, "Camp_Notes" }, new RubyArray { MapScene, "Scene_Map" }]);

        long now = 0;
        int collections = 5;
        for (int tick = 0; tick <= 250; tick++)
        {
            times.Owner(Framework, now);
            times.Owner(FrameTimes.Other, now + 2);
            now += tick == CollectingTick ? 112 : 12;
            collections += tick is CollectingTick or CollectingDrawTick + 1 ? 1 : 0;
            times.Owner(Mod, now);
            times.Frame(collections, Map, MapScene, now + 3);
            now += tick == CollectingDrawTick ? 108 : tick == SkippedTick ? 4 : 8;
            times.Owner(FrameTimes.Other, now);
        }

        Assert.Equal(
            ["Frame times over 5.0 s on Scene_Map, map 7: 241 ticks, 48.0 a second, 1 not drawn; "
             + "update 15.00 ms median, 15.41 average, 15.00 at the 95th percentile, 115.00 worst; "
             + "Graphics.update 5.00 ms median, 5.40 average, 5.00 at the 95th percentile, 105.00 worst; "
             + "2 Ruby collections, about 200 ms; each tick on average: Camp_Notes 3.00 ms, Mod Framework 2.00 ms, other code 10.41 ms"],
            lines);
    }
}
