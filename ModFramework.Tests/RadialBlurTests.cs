//----------------------------------------------------------------
//  RadialBlurTests.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Created
//
//----------------------------------------------------------------

using System;
using System.Linq;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Topics;

namespace MGQParadox.ModFramework.Tests;

/// <summary>
/// Covers the blur of a battle's background as the scripts ask for it: a small picture, in memory as
/// RGSS3 keeps a Bitmap, blurs to the pixels the engine's own Bitmap#radial_blur gives.
/// </summary>
public sealed class RadialBlurTests : IDisposable
{
    /// <summary>The picture's width.</summary>
    private const int Width = 8;

    /// <summary>Its height.</summary>
    private const int Height = 6;

    /// <summary>The angle the game blurs a battle's background by.</summary>
    private const int Angle = 120;

    /// <summary>The copies it blends.</summary>
    private const int Copies = 16;

    /// <summary>An opaque pixel's alpha.</summary>
    private const uint Opaque = 0xFF000000;

    /// <summary>
    /// The picture blurred by the engine inside the game, row by row from the top, red, green and blue; its
    /// alpha was not read there, so the test holds the blur of an opaque picture to staying opaque.
    /// </summary>
    private const string Engine =
        "46D487 32E099 29E573 28E65D 28E778 31E190 39DCA2 48D3AF 48D39F 46D582 40D84D 49D257 4BD271 51CE89 50CEA5 5DC6B5 " +
        "5DC6A5 5FC560 63C33A 6DBD54 64C36C 73B97E 73B99A 77B7B4 74B9A0 7DB447 83AF31 87AE45 8CAB64 91A883 94A696 96A5B2 " +
        "83B0AD 96A445 A49C2D A49C49 B4935C AA9873 B4928D AE96A9 93A6C0 A09F90 B89045 C6873E CD8457 CE8370 C8868D B790A3";

    /// <summary>The Bitmaps laid out, freed at the end.</summary>
    private readonly LaidBitmaps _bitmaps = new();

    /// <summary>
    /// Asserts that the blur gives the engine's colors and leaves an opaque picture opaque.
    /// </summary>
    [Fact]
    public void BattleBlur_GivesTheEnginesPixels()
    {
        var ui = new UiContext();
        PictureTopics.Register(ui.Context);
        nint picture = _bitmaps.Lay(Width, Height, Pixel);

        bool blurred = ui.Value(PictureTopics.RadialBlurTopic, new RubyArray { (long)picture, Width, Height, Angle, Copies }).AsBool();
        uint[,] result = LaidBitmaps.Read(picture, Width, Height);

        Assert.True(blurred);
        Assert.Equal(Engine.Split(' ').Select(color => "FF" + color), Enumerable.Range(0, Width * Height).Select(at => result[at % Width, at / Width].ToString("X8")));
    }

    /// <summary>
    /// Frees the laid-out Bitmaps.
    /// </summary>
    public void Dispose() => _bitmaps.Dispose();

    /// <summary>
    /// Tells the picture's pixel, whose red rises, green falls and blue wraps from pixel to pixel.
    /// </summary>
    /// <param name="x">The pixel's x.</param>
    /// <param name="y">The pixel's y.</param>
    /// <returns>The pixel, opaque.</returns>
    private static uint Pixel(int x, int y)
    {
        int at = (y * Width) + x;
        return Opaque | ((uint)(at * 5) << 16) | ((uint)(255 - (at * 3)) << 8) | (uint)(at * 31 % 256);
    }
}
