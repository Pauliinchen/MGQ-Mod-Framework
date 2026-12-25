//----------------------------------------------------------------
//  EngineBlend.cs
//
//  Changelog:
//      Paulinchen  2026-12-25: Blended four pixels at once, and in the engine's other ways
//      Paulinchen  2026-12-24: Created
//
//----------------------------------------------------------------

using System;
using System.Runtime.CompilerServices;
using System.Runtime.Intrinsics;

namespace MGQParadox.ModFramework.Ui.Pictures;

/// <summary>
/// One of the engine's ways to blend pixels over others.
/// </summary>
internal interface IEngineWay
{
    /// <summary>
    /// Blends four pixels over four others.
    /// </summary>
    /// <param name="below">The pixels below.</param>
    /// <param name="above">The pixels above.</param>
    /// <param name="alpha">The alphas they are drawn at.</param>
    /// <returns>The blended pixels.</returns>
    static abstract Vector128<uint> Blend(Vector128<uint> below, Vector128<uint> above, Vector128<uint> alpha);
}

/// <summary>
/// How the engine blends pixels over others at an opacity, to the last bit, for what the DLL draws in
/// its place.
/// </summary>
internal static unsafe class EngineBlend
{
    /// <summary>A pixel's whole alpha, and a whole opacity.</summary>
    internal const uint Whole = 255;

    /// <summary>The pixels blended at once.</summary>
    internal const int Group = 4;

    /// <summary>The bits of a pixel below its alpha.</summary>
    private const int AlphaAt = 24;

    /// <summary>The bits of a pixel's colors.</summary>
    private const uint ColorBits = 0xFFFFFF;

    /// <summary>The bits a share is counted in.</summary>
    private const int ShareBits = 8;

    /// <summary>
    /// How much of the pixel above shows in the colors, 0 to 255, by the alpha below times 256 and
    /// the alpha above.
    /// </summary>
    private static readonly Lazy<byte[]> Shares = new(MakeShares);

    /// <summary>
    /// Blends a pixel over another as Bitmap#blt does.
    /// </summary>
    /// <param name="below">The pixel below.</param>
    /// <param name="above">The pixel above.</param>
    /// <param name="opacity">How opaque it is drawn, 0 to 255.</param>
    /// <returns>The blended pixel.</returns>
    public static uint Over(uint below, uint above, uint opacity) => One<Picture>(below, above, opacity);

    /// <summary>
    /// Blends a row of pixels over another, one group after another from the left.
    /// </summary>
    /// <typeparam name="TWay">The way they blend.</typeparam>
    /// <param name="below">The row below, which takes the blended pixels.</param>
    /// <param name="above">The row above.</param>
    /// <param name="count">The pixels.</param>
    /// <param name="opacity">How opaque it is drawn, 0 to 255.</param>
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    public static void Row<TWay>(uint* below, uint* above, int count, uint opacity)
        where TWay : struct, IEngineWay
    {
        int at = 0;
        for (; at <= count - Group; at += Group)
        {
            Vector128<uint> pixels = Vector128.Load(above + at);
            TWay.Blend(Vector128.Load(below + at), pixels, Alphas(pixels, opacity)).Store(below + at);
        }

        for (; at < count; at++)
        {
            below[at] = One<TWay>(below[at], above[at], opacity);
        }
    }

    /// <summary>
    /// Blends one pixel over another.
    /// </summary>
    /// <typeparam name="TWay">The way they blend.</typeparam>
    /// <param name="below">The pixel below.</param>
    /// <param name="above">The pixel above.</param>
    /// <param name="opacity">How opaque it is drawn, 0 to 255.</param>
    /// <returns>The blended pixel.</returns>
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    private static uint One<TWay>(uint below, uint above, uint opacity)
        where TWay : struct, IEngineWay
    {
        Vector128<uint> pixel = Vector128.CreateScalar(above);
        return TWay.Blend(Vector128.CreateScalar(below), pixel, Alphas(pixel, opacity)).ToScalar();
    }

    /// <summary>
    /// Tells the alphas pixels are drawn at, rounded to the nearest.
    /// </summary>
    /// <param name="pixels">The pixels.</param>
    /// <param name="opacity">How opaque they are drawn, 0 to 255.</param>
    /// <returns>The alphas, 0 to 255.</returns>
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    private static Vector128<uint> Alphas(Vector128<uint> pixels, uint opacity)
    {
        Vector128<uint> alphas = pixels >>> AlphaAt;
        if (opacity == Whole)
        {
            return alphas;
        }

        Vector128<uint> product = (alphas.AsUInt16() * Vector128.Create((ushort)opacity)).AsUInt32() + Vector128.Create(128u);
        return (product + (product >>> ShareBits)) >>> ShareBits;
    }

    /// <summary>
    /// Multiplies the four bytes of two pixels, or their differences, by a share of 0 to 256 a pixel.
    /// </summary>
    /// <remarks>The engine shifts the product's low 16 bits without its sign, which the last bit shows.</remarks>
    /// <param name="values">The bytes as 16-bit numbers.</param>
    /// <param name="shares">The shares, each twice in its 32 bits' halves, one pixel's in each two numbers.</param>
    /// <returns>The products' upper bytes.</returns>
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    private static Vector128<ushort> Share(Vector128<ushort> values, Vector128<uint> shares) => (values * shares.AsUInt16()) >>> ShareBits;

    /// <summary>
    /// Turns shares of 0 to 255 into ones of 0 to 256, each in both halves of its 32 bits.
    /// </summary>
    /// <param name="shares">The shares.</param>
    /// <returns>The shares, whole at 256.</returns>
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    private static Vector128<uint> Raised(Vector128<uint> shares)
    {
        Vector128<uint> raised = shares + Vector128<uint>.One + Vector128.Equals(shares, Vector128<uint>.Zero);
        return raised | (raised << 16);
    }

    /// <summary>
    /// Moves four pixels' colors toward others'; their alphas come out without a meaning.
    /// </summary>
    /// <param name="below">The pixels.</param>
    /// <param name="above">The others.</param>
    /// <param name="shares">How far, as <see cref="Raised"/> gives them.</param>
    /// <returns>The moved pixels.</returns>
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    private static Vector128<uint> Toward(Vector128<uint> below, Vector128<uint> above, Vector128<uint> shares)
    {
        Vector128<ushort> first = Vector128.WidenLower(above.AsByte()) - Vector128.WidenLower(below.AsByte());
        Vector128<ushort> second = Vector128.WidenUpper(above.AsByte()) - Vector128.WidenUpper(below.AsByte());
        return (below.AsByte() + Shared(first, second, shares)).AsUInt32();
    }

    /// <summary>
    /// Multiplies the bytes of four pixels by a share each.
    /// </summary>
    /// <param name="first">The first two pixels' bytes.</param>
    /// <param name="second">The other two's.</param>
    /// <param name="shares">The shares, as <see cref="Raised"/> gives them.</param>
    /// <returns>The bytes.</returns>
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    private static Vector128<byte> Shared(Vector128<ushort> first, Vector128<ushort> second, Vector128<uint> shares) =>
        Vector128.Narrow(Share(first, Vector128.Shuffle(shares, Vector128.Create(0u, 0, 1, 1))), Share(second, Vector128.Shuffle(shares, Vector128.Create(2u, 2, 3, 3))));

    /// <summary>
    /// Tells the colors four pixels add or take away at their alphas.
    /// </summary>
    /// <param name="above">The pixels.</param>
    /// <param name="alpha">Their alphas.</param>
    /// <returns>The colors, with no alpha.</returns>
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    private static Vector128<byte> Light(Vector128<uint> above, Vector128<uint> alpha) =>
        Shared(Vector128.WidenLower(above.AsByte()), Vector128.WidenUpper(above.AsByte()), Raised(alpha)) & Vector128.Create(ColorBits).AsByte();

    /// <summary>
    /// Looks up the shares of four pixels.
    /// </summary>
    /// <param name="alphaBelow">The alphas below.</param>
    /// <param name="alpha">The alphas above.</param>
    /// <returns>The shares, 0 to 255.</returns>
    private static Vector128<uint> Found(Vector128<uint> alphaBelow, Vector128<uint> alpha)
    {
        byte[] shares = Shares.Value;
        Vector128<uint> at = (alphaBelow << ShareBits) | alpha;
        return Vector128.Create(shares[at[0]], shares[at[1]], shares[at[2]], (uint)shares[at[3]]);
    }

    /// <summary>
    /// Works out the shares as the engine does at its start, in its order of divisions.
    /// </summary>
    /// <returns>The shares.</returns>
    private static byte[] MakeShares()
    {
        const double Full = Whole;
        var shares = new byte[(Whole + 1) << ShareBits];
        for (uint below = 0; below <= Whole; below++)
        {
            for (uint above = 0; above <= Whole; above++)
            {
                double ratio = above / Full / (below / Full);
                uint share = below == 0 ? Whole : Math.Min((uint)(ratio / (ratio + (1 - (above / Full))) * Full), Whole);
                shares[(below << ShareBits) | above] = (byte)share;
            }
        }

        return shares;
    }

    /// <summary>Over a picture that has alphas of its own, as Bitmap#blt draws.</summary>
    internal readonly struct Picture : IEngineWay
    {
        /// <inheritdoc />
        [MethodImpl(MethodImplOptions.AggressiveInlining)]
        public static Vector128<uint> Blend(Vector128<uint> below, Vector128<uint> above, Vector128<uint> alpha)
        {
            Vector128<uint> whole = Vector128.Create(Whole);
            Vector128<uint> alphaBelow = below >>> AlphaAt;
            Vector128<uint> clearBelow = Vector128.Equals(alphaBelow, Vector128<uint>.Zero);
            Vector128<uint> copied = clearBelow | Vector128.Equals(alpha, whole);
            Vector128<uint> placed = (above & Vector128.Create(ColorBits)) | (alpha << AlphaAt);
            if (Vector128.EqualsAll(copied, Vector128<uint>.AllBitsSet))
            {
                return placed;
            }

            Vector128<uint> kept = Vector128.Equals(alpha, Vector128<uint>.Zero);
            if (Vector128.EqualsAll(kept | clearBelow, Vector128<uint>.AllBitsSet))
            {
                return Vector128.ConditionalSelect(copied, placed, below);
            }

            Vector128<uint> shares = Vector128.EqualsAll(copied | kept | Vector128.Equals(alphaBelow, whole), Vector128<uint>.AllBitsSet) ? alpha : Found(alphaBelow, alpha);
            // The alpha below shows by what the one above leaves of it, cut to the whole number below.
            Vector128<uint> left = ((whole - alpha).AsUInt16() * alphaBelow.AsUInt16()).AsUInt32();
            left = (left + Vector128<uint>.One + (left >>> ShareBits)) >>> ShareBits;
            Vector128<uint> blended = (Toward(below, above, Raised(shares)) & Vector128.Create(ColorBits)) | ((alpha + left) << AlphaAt);
            return Vector128.ConditionalSelect(copied, placed, blended);
        }
    }

    /// <summary>Over the screen, whose alphas stay as they are.</summary>
    internal readonly struct Screen : IEngineWay
    {
        /// <inheritdoc />
        [MethodImpl(MethodImplOptions.AggressiveInlining)]
        public static Vector128<uint> Blend(Vector128<uint> below, Vector128<uint> above, Vector128<uint> alpha)
        {
            Vector128<uint> colors = Vector128.Create(ColorBits);
            if (Vector128.EqualsAll(alpha, Vector128.Create(Whole)))
            {
                return Vector128.ConditionalSelect(colors, above, below);
            }

            return Vector128.EqualsAll(alpha, Vector128<uint>.Zero) ? below : Vector128.ConditionalSelect(colors, Toward(below, above, Raised(alpha)), below);
        }
    }

    /// <summary>Added to the screen.</summary>
    internal readonly struct Added : IEngineWay
    {
        /// <inheritdoc />
        [MethodImpl(MethodImplOptions.AggressiveInlining)]
        public static Vector128<uint> Blend(Vector128<uint> below, Vector128<uint> above, Vector128<uint> alpha) =>
            Vector128.AddSaturate(below.AsByte(), Light(above, alpha)).AsUInt32();
    }

    /// <summary>Taken away from the screen.</summary>
    internal readonly struct Taken : IEngineWay
    {
        /// <inheritdoc />
        [MethodImpl(MethodImplOptions.AggressiveInlining)]
        public static Vector128<uint> Blend(Vector128<uint> below, Vector128<uint> above, Vector128<uint> alpha) =>
            Vector128.SubtractSaturate(below.AsByte(), Light(above, alpha)).AsUInt32();
    }
}
