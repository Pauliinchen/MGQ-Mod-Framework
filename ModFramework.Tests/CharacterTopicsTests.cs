//----------------------------------------------------------------
//  CharacterTopicsTests.cs
//
//  Changelog:
//      Paulinchen  2026-11-14: Created
//
//----------------------------------------------------------------

using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers the pick of the map character a click hits, as the scripts call it.
/// </summary>
public sealed class CharacterTopicsTests
{
    /// <summary>
    /// Asserts that a click picks the frame drawn in front where frames overlap: the higher
    /// screen_z first, then the lower character on the screen, then the later in the list; and that
    /// a click beside every frame picks none.
    /// </summary>
    [Fact]
    public void Hit_PicksTheFrameDrawnInFront()
    {
        var ui = new UiContext();
        CharacterTopics.Register(ui.Context);
        RubyArray Frame(int left, int top, int z, int screenY) => new() { left, top, left + 32, top + 48, z, screenY };
        RubyValue Hit(int x, int y, params RubyArray[] frames) => ui.Value(CharacterTopics.HitTopic, new RubyArray { x, y, new RubyArray(frames) });

        Assert.Equal((RubyValue)0, Hit(10, 10, Frame(0, 0, 200, 48), Frame(0, 0, 100, 60)));
        Assert.Equal((RubyValue)1, Hit(10, 10, Frame(0, 0, 100, 48), Frame(0, 0, 100, 60)));
        Assert.Equal((RubyValue)1, Hit(10, 10, Frame(0, 0, 100, 48), Frame(0, 0, 100, 48)));
        Assert.True(Hit(40, 10, Frame(0, 0, 100, 48)).IsNil);
    }
}
