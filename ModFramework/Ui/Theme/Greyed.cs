//----------------------------------------------------------------
//  Greyed.cs
//
//  Changelog:
//      Paulinchen  2026-12-10: Created
//
//----------------------------------------------------------------

using System;

namespace MGQParadox.ModFramework.Ui.Theme;

/// <summary>
/// The look of a part that takes no input on a window's back: each color turned to its grey and
/// moved toward the grey of the back, a text's grey kept at <see cref="TextContrast"/> from the back.
/// Colors, icons and pictures all grey through it.
/// </summary>
internal readonly struct Greyed
{
    /// <summary>
    /// How strongly red counts towards a color's grey.
    /// </summary>
    private const double RedWeight = 0.299;

    /// <summary>
    /// How strongly green counts towards a color's grey.
    /// </summary>
    private const double GreenWeight = 0.587;

    /// <summary>
    /// How strongly blue counts towards a color's grey.
    /// </summary>
    private const double BlueWeight = 0.114;

    /// <summary>
    /// The share of its distance from the back's grey that a grey keeps.
    /// </summary>
    private const double Dimmed = 0.5;

    /// <summary>
    /// The least contrast of a greyed text against the back, as WCAG measures it.
    /// </summary>
    private const double TextContrast = 3.0;

    /// <summary>
    /// The window's back.
    /// </summary>
    private readonly Rgba _back;

    /// <summary>
    /// The back's grey, unrounded.
    /// </summary>
    private readonly double _backGrey;

    /// <summary>
    /// Greys on a window's back.
    /// </summary>
    /// <param name="back">The back; its alpha is left out.</param>
    public Greyed(Rgba back)
    {
        _back = back;
        _backGrey = PlainGrey(back.Red, back.Green, back.Blue);
    }

    /// <summary>
    /// Tells a color's grey, moved toward the back's.
    /// </summary>
    /// <param name="red">Its red, 0 to 255.</param>
    /// <param name="green">Its green.</param>
    /// <param name="blue">Its blue.</param>
    /// <returns>The grey, 0 to 255.</returns>
    public int Grey(int red, int green, int blue) =>
        Math.Clamp((int)Math.Round(_backGrey + (PlainGrey(red, green, blue) - _backGrey) * Dimmed, MidpointRounding.AwayFromZero), 0, 255);

    /// <summary>
    /// Moves a grey away from the back until it contrasts <see cref="TextContrast"/> with it, lighter
    /// on a dark back and darker on a light one, as far as white or black.
    /// </summary>
    /// <param name="grey">The grey, 0 to 255.</param>
    /// <returns>The grey a text draws in.</returns>
    public int Readable(int grey)
    {
        int step = ContrastOf(255) > ContrastOf(0) ? 1 : -1;
        while (ContrastOf(grey) < TextContrast && grey + step is >= 0 and <= 255)
        {
            grey += step;
        }

        return grey;
    }

    /// <summary>
    /// Greys one pixel as the game keeps it; a wholly see-through pixel stays as it is.
    /// </summary>
    /// <param name="pixel">The pixel: blue, green, red and alpha from the lowest byte up.</param>
    /// <returns>The pixel greyed, its alpha kept.</returns>
    public uint Pixel(uint pixel)
    {
        uint alpha = pixel & 0xFF000000;
        if (alpha == 0)
        {
            return pixel;
        }

        uint grey = (uint)Grey((int)(pixel >> 16) & 0xFF, (int)(pixel >> 8) & 0xFF, (int)pixel & 0xFF);
        return alpha | (grey << 16) | (grey << 8) | grey;
    }

    /// <summary>
    /// Greys every pixel of a picture in place.
    /// </summary>
    /// <param name="pixels">The pixels, each as <see cref="Pixel"/> takes it.</param>
    public void Pixels(Span<uint> pixels)
    {
        for (int at = 0; at < pixels.Length; at++)
        {
            pixels[at] = Pixel(pixels[at]);
        }
    }

    /// <summary>
    /// Tells a color's grey as it is.
    /// </summary>
    /// <param name="red">Its red, 0 to 255.</param>
    /// <param name="green">Its green.</param>
    /// <param name="blue">Its blue.</param>
    /// <returns>The grey, unrounded.</returns>
    private static double PlainGrey(double red, double green, double blue) => RedWeight * red + GreenWeight * green + BlueWeight * blue;

    /// <summary>
    /// Tells the contrast of a grey with the back.
    /// </summary>
    /// <param name="grey">The grey, 0 to 255.</param>
    /// <returns>The WCAG contrast ratio, 1 to 21.</returns>
    private double ContrastOf(int grey) => new Rgba(grey, grey, grey, 255).ContrastWith(_back);
}
