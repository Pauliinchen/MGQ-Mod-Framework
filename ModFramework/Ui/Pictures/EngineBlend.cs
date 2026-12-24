//----------------------------------------------------------------
//  EngineBlend.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Created
//
//----------------------------------------------------------------

using System;

namespace MGQParadox.ModFramework.Ui.Pictures;

/// <summary>
/// How the engine's Bitmap#blt blends a pixel over another at an opacity, to the last bit, for the
/// copies the DLL makes in its place.
/// </summary>
internal static class EngineBlend
{
    /// <summary>A pixel's whole alpha, and a whole opacity.</summary>
    internal const uint Whole = 255;

    /// <summary>The bits of a pixel below its alpha.</summary>
    private const int AlphaAt = 24;

    /// <summary>The bits the engine keeps of a color times a share.</summary>
    private const uint ProductBits = 0xFFFF;

    /// <summary>The bits a share is counted in.</summary>
    private const int ShareBits = 8;

    /// <summary>
    /// How much of the pixel above shows in the colors, 0 to 256, by the alpha below times 256 and
    /// the alpha above.
    /// </summary>
    private static readonly Lazy<ushort[]> Shares = new(MakeShares);

    /// <summary>
    /// Blends a pixel over another.
    /// </summary>
    /// <param name="below">The pixel below.</param>
    /// <param name="above">The pixel above.</param>
    /// <param name="opacity">How opaque it is drawn, 0 to 255.</param>
    /// <returns>The blended pixel.</returns>
    public static uint Over(uint below, uint above, uint opacity)
    {
        uint alphaBelow = below >> AlphaAt;
        uint alpha = (((above >> AlphaAt) * opacity) + (Whole / 2)) / Whole;
        uint share = alphaBelow == Whole ? Raised(alpha) : Shares.Value[(alphaBelow << ShareBits) | alpha];
        return Color(below, above, share, 0) | Color(below, above, share, 8) | Color(below, above, share, 16) |
               ((alpha + ((Whole - alpha) * alphaBelow / Whole)) << AlphaAt);
    }

    /// <summary>
    /// Blends one color of a pixel over another's.
    /// </summary>
    /// <remarks>The engine shifts the product's low 16 bits without its sign, which the last bit shows.</remarks>
    /// <param name="below">The pixel below.</param>
    /// <param name="above">The pixel above.</param>
    /// <param name="share">How much of the pixel above shows.</param>
    /// <param name="at">The color's lowest bit.</param>
    /// <returns>The blended color at its bits.</returns>
    private static uint Color(uint below, uint above, uint share, int at)
    {
        uint from = (below >> at) & Whole;
        uint moved = (((((above >> at) & Whole) - from) * share) & ProductBits) >> ShareBits;
        return ((from + moved) & Whole) << at;
    }

    /// <summary>
    /// Turns a share of 0 to 255 into one of 0 to 256.
    /// </summary>
    /// <param name="share">The share.</param>
    /// <returns>The share, whole at 256.</returns>
    private static uint Raised(uint share) => share == 0 ? 0 : share + 1;

    /// <summary>
    /// Works out the shares as the engine does at its start, in its order of divisions.
    /// </summary>
    /// <returns>The shares.</returns>
    private static ushort[] MakeShares()
    {
        const double Full = Whole;
        var shares = new ushort[(Whole + 1) << ShareBits];
        for (uint below = 0; below <= Whole; below++)
        {
            for (uint above = 0; above <= Whole; above++)
            {
                double ratio = above / Full / (below / Full);
                uint share = below == 0 ? Whole : Math.Min((uint)(ratio / (ratio + (1 - (above / Full))) * Full), Whole);
                shares[(below << ShareBits) | above] = (ushort)Raised(share);
            }
        }

        return shares;
    }
}
