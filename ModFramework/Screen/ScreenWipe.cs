//----------------------------------------------------------------
//  ScreenWipe.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Stretched the picture with each column's place worked out once, its rows on several cores
//      Paulinchen  2026-12-21: Created
//
//----------------------------------------------------------------

using System;
using MGQParadox.ModFramework.Ui.Pictures;

namespace MGQParadox.ModFramework.Screen;

/// <summary>
/// A screen transition through a picture above 640x480, which the scripts draw as a frozen picture of
/// the screen over the next one: the picture, stretched over the frozen one, tells by its grey where
/// the next screen shows first, black first and white last, and each frame sets the frozen picture's
/// alpha from it, as the engine's own transition does inside its 640x480 pixels.
/// </summary>
internal static unsafe class ScreenWipe
{
    /// <summary>The softness the engine takes for a transition, at least.</summary>
    public const int LeastVague = 1;

    /// <summary>The softness the engine takes for a transition, at most.</summary>
    public const int MostVague = 256;

    /// <summary>The highest grey and alpha.</summary>
    private const int Full = 255;

    /// <summary>The bits a pixel's alpha lies above.</summary>
    private const int AlphaShift = 24;

    /// <summary>The bits of a pixel's blue, green and red.</summary>
    private const uint ColorBits = 0x00FFFFFF;

    /// <summary>The fraction bits of the stretch's places.</summary>
    private const int FractionBits = 8;

    /// <summary>One in the stretch's places.</summary>
    private const int One = 1 << FractionBits;

    /// <summary>
    /// The picture's grey at each pixel of the frozen picture, in the order the engine keeps the
    /// frozen picture's pixels, kept for the next transition of the same size.
    /// </summary>
    private static byte[] greys = [];

    /// <summary>Whether a transition through a picture runs.</summary>
    private static bool running;

    /// <summary>The frozen picture's size the greys were stretched to.</summary>
    private static ScreenSize stretched;

    /// <summary>
    /// Starts a transition through a picture: keeps the picture's grey stretched over the frozen
    /// picture, blended between its pixels.
    /// </summary>
    /// <param name="picture">The picture's Bitmap: its object_id * 2.</param>
    /// <param name="size">The picture's pixels.</param>
    /// <param name="frozen">The frozen picture's pixels.</param>
    /// <returns>Whether it started; false where the picture's pixels were not found.</returns>
    public static bool Start(nuint picture, ScreenSize size, ScreenSize frozen)
    {
        running = false;
        uint* pixels = GamePictures.Pixels(picture, size.Width, size.Height, false);
        if (pixels == null || frozen.Empty)
        {
            return false;
        }

        int count = checked(frozen.Width * frozen.Height);
        if (greys.Length != count)
        {
            greys = new byte[count];
        }

        Stretch(pixels, size, frozen, greys);
        stretched = frozen;
        running = true;
        return true;
    }

    /// <summary>
    /// Sets the frozen picture's alpha for a frame of the transition: a pixel whose grey the
    /// transition passed shows the next screen, a pixel the softness away from it the frozen one,
    /// those between both. The last frame ends the transition.
    /// </summary>
    /// <param name="frozen">The frozen picture's Bitmap: its object_id * 2.</param>
    /// <param name="done">The frames done with this one, 1 to <paramref name="frames"/>.</param>
    /// <param name="frames">The transition's frames.</param>
    /// <param name="vague">The softness, in steps of grey; the engine's limits hold.</param>
    /// <returns>Whether the frozen picture took the frame; false without a transition or its pixels.</returns>
    public static bool Step(nuint frozen, int done, int frames, int vague)
    {
        if (!running)
        {
            return false;
        }

        if (done >= frames)
        {
            running = false;
        }

        byte[] kept = greys;

        uint* pixels = GamePictures.Pixels(frozen, stretched.Width, stretched.Height, true);
        if (pixels == null)
        {
            return false;
        }

        Span<uint> alphas = stackalloc uint[Full + 1];
        Alphas(alphas, done, frames, vague);
        var picture = new Span<uint>(pixels, kept.Length);
        for (int at = 0; at < kept.Length; at++)
        {
            picture[at] = (picture[at] & ColorBits) | alphas[kept[at]];
        }

        return true;
    }

    /// <summary>
    /// Ends a transition cut short.
    /// </summary>
    public static void End() => running = false;

    /// <summary>
    /// Tells the frozen picture's alpha for each grey at a frame, shifted to its place in a pixel.
    /// </summary>
    /// <param name="alphas">The alphas, one for each grey from 0 to 255.</param>
    /// <param name="done">The frames done.</param>
    /// <param name="frames">The transition's frames.</param>
    /// <param name="vague">The softness.</param>
    internal static void Alphas(Span<uint> alphas, int done, int frames, int vague)
    {
        int softness = Math.Clamp(vague, LeastVague, MostVague);
        long passed = (long)Full * done;
        for (int grey = 0; grey <= Full; grey++)
        {
            long ahead = ((long)grey * frames) - passed;
            long alpha = Math.Clamp(ahead * Full / ((long)softness * Math.Max(frames, 1)), 0, Full);
            alphas[grey] = (uint)alpha << AlphaShift;
        }
    }

    /// <summary>
    /// Stretches a picture's grey over a size, each pixel blended from the four it lies between.
    /// </summary>
    /// <param name="pixels">The picture's first pixel, its rows from the bottom up.</param>
    /// <param name="size">The picture's pixels.</param>
    /// <param name="target">The size it is stretched to.</param>
    /// <param name="result">The greys, one for each pixel of that size, its rows from the bottom up too.</param>
    private static void Stretch(uint* pixels, ScreenSize size, ScreenSize target, byte[] result)
    {
        var columns = new (int First, int Second, int Toward)[target.Width];
        for (int x = 0; x < columns.Length; x++)
        {
            columns[x] = Between(x, size.Width, target.Width);
        }

        PictureRows.Each(target.Height, (first, end) =>
        {
            for (int y = first; y < end; y++)
            {
                (int top, int bottom, int down) = Between(y, size.Height, target.Height);
                uint* upper = GamePictures.Row(pixels, size.Width, size.Height, top);
                uint* lower = GamePictures.Row(pixels, size.Width, size.Height, bottom);
                int row = (target.Height - 1 - y) * target.Width;
                for (int x = 0; x < columns.Length; x++)
                {
                    (int left, int right, int across) = columns[x];
                    int above = Blend(Grey(upper[left]), Grey(upper[right]), across);
                    int below = Blend(Grey(lower[left]), Grey(lower[right]), across);
                    result[row + x] = (byte)Blend(above, below, down);
                }
            }
        });
    }

    /// <summary>
    /// Tells the two pixels of a side a stretched pixel's middle lies between, as a smooth picture
    /// scales, and how far toward the second.
    /// </summary>
    /// <param name="at">The stretched pixel.</param>
    /// <param name="length">The side's pixels in the picture.</param>
    /// <param name="stretchedLength">The side's pixels stretched.</param>
    /// <returns>The first pixel, the second and the share of the second in 1/256.</returns>
    private static (int First, int Second, int Toward) Between(int at, int length, int stretchedLength)
    {
        (int first, int second, double past) = PictureScale.Between(at, length, stretchedLength);
        return (first, second, (int)(past * One));
    }

    /// <summary>
    /// Blends two greys.
    /// </summary>
    /// <param name="first">The first.</param>
    /// <param name="second">The second.</param>
    /// <param name="toward">The share of the second in 1/256.</param>
    /// <returns>The blend.</returns>
    private static int Blend(int first, int second, int toward) => ((first * (One - toward)) + (second * toward) + (One / 2)) >> FractionBits;

    /// <summary>
    /// Tells a pixel's grey, the mean of its red, green and blue.
    /// </summary>
    /// <param name="pixel">The pixel: blue, green, red and alpha from the lowest byte up.</param>
    /// <returns>The grey.</returns>
    private static int Grey(uint pixel) => ((int)(pixel & 0xFF) + (int)((pixel >> 8) & 0xFF) + (int)((pixel >> 16) & 0xFF)) / 3;
}
