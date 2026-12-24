//----------------------------------------------------------------
//  PictureTopics.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Added the topic of the engine's radial blur
//      Paulinchen  2026-12-10: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Ui.Pictures;
using MGQParadox.ModFramework.Ui.Theme;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topics of the game's pictures, see <see cref="GamePictures"/>.
/// </summary>
internal static class PictureTopics
{
    /// <summary>
    /// The topic that greys a picture as a part that takes no input draws it, see
    /// <see cref="Greyed"/>. {"bitmap" => object_id * 2, "size" => [width, height] of the pixels it
    /// holds, "back" => [r, g, b] the window's back, "across" and "down" => [read, first, count, ...]
    /// the game's pixels along each side as get_pixel and set_pixel see them, or nil for its own}
    /// greys the Bitmap in place and answers whether it found its pixels. On JoiPlay {"pixels" =>
    /// a binary String, 4 bytes a pixel (blue, green, red, alpha), "back"} answers the pixels greyed.
    /// </summary>
    public const string GreyTopic = "pictures.grey";

    /// <summary>
    /// The topic that blurs a picture around its middle as the engine does, see
    /// <see cref="RadialBlur"/>. Request [object_id * 2, width, height of the pixels it holds, the
    /// angle in degrees, the copies blended], answer whether it found its pixels.
    /// </summary>
    public const string RadialBlurTopic = "pictures.radial_blur";

    /// <summary>
    /// Registers the topics on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        context.Register(GreyTopic, (_, request) => Grey(request.AsHash()));
        context.Register(RadialBlurTopic, (_, request) =>
        {
            RubyArray values = request.AsArray();
            return RadialBlur.Blur((uint)values[0].AsLong(), values[1].AsInt(), values[2].AsInt(), values[3].AsInt(), values[4].AsInt());
        });
    }

    /// <summary>
    /// Greys a picture, see <see cref="GreyTopic"/>.
    /// </summary>
    /// <param name="request">The request.</param>
    /// <returns>Whether the Bitmap greyed, or the pixels greyed.</returns>
    /// <exception cref="BridgeRequestException">The back is no color, or the pixels are no whole pixels.</exception>
    internal static RubyValue Grey(RubyHash request)
    {
        var greyed = new Greyed(ThemeTopics.ColorNamed(request["back"]));
        if (request["pixels"] is RubyString given)
        {
            byte[] pixels = given.Bytes.ToArray();
            if (pixels.Length % sizeof(uint) != 0)
            {
                throw new BridgeRequestException($"{pixels.Length} bytes are no whole pixels.");
            }

            greyed.Pixels(MemoryMarshal.Cast<byte, uint>(pixels.AsSpan()));
            return RubyString.Binary(pixels);
        }

        RubyArray size = request["size"].AsArray();
        return GamePictures.Grey((uint)request["bitmap"].AsLong(), size[0].AsInt(), size[1].AsInt(), greyed, Side(request["across"]), Side(request["down"]));
    }

    /// <summary>
    /// Reads the game's pixels along a side.
    /// </summary>
    /// <param name="value">[read, first, count, ...], or nil.</param>
    /// <returns>The pixels, null for nil.</returns>
    /// <exception cref="BridgeRequestException">The numbers do not come in threes.</exception>
    private static List<GamePixel>? Side(RubyValue value)
    {
        if (value.IsNil)
        {
            return null;
        }

        RubyArray numbers = value.AsArray();
        if (numbers.Count % 3 != 0)
        {
            throw new BridgeRequestException($"{numbers.Count} numbers are no pixels of three numbers each.");
        }

        var side = new List<GamePixel>(numbers.Count / 3);
        for (int at = 0; at < numbers.Count; at += 3)
        {
            side.Add(new GamePixel(numbers[at].AsInt(), numbers[at + 1].AsInt(), numbers[at + 2].AsInt()));
        }

        return side;
    }
}
