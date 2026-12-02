//----------------------------------------------------------------
//  PickerTopics.cs
//
//  Changelog:
//      Paulinchen  2026-12-02: Told the most colors a row holds with the rows, which the rows size their squares by
//                            - Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Ui.Pickers;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topics of the color picker: the hexagons of its hive and the Recent and Saved rows every
/// picker shares.
/// </summary>
internal static class PickerTopics
{
    /// <summary>
    /// The topic that lays a hive out in a room: [rings, width, height] in pixels answers {"size" =>
    /// [width, height] of the hive with its greys in thousandths of a hexagon's height, "side" =>
    /// a hexagon's middle to a corner, "cells" => [[left, top, hue, light, grey], ...]}, each place
    /// and the side in thousandths of a pixel from the room's top left, the hexagons in the order
    /// <see cref="HiveModel.Cells"/> holds them.
    /// </summary>
    public const string HiveTopic = "ui.picker.hive";

    /// <summary>
    /// The topic of the Recent and Saved rows: nil, {"restore" => [recent, saved]}, {"use" =>
    /// "#RRGGBB"} or {"save" => "#RRGGBB"} answers [recent, saved, the most colors a row holds]
    /// after it, or why not.
    /// </summary>
    public const string RowsTopic = "ui.picker.rows";

    /// <summary>
    /// Thousandths in a pixel, which the hive's places cross in as whole numbers.
    /// </summary>
    private const int Milli = 1000;

    /// <summary>
    /// Registers the topics on a context, with rows of their own.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        var rows = new SwatchRows();
        context.Register(HiveTopic, (_, request) => Hive(request.AsArray()));
        context.Register(RowsTopic, (_, request) => Rows(rows, request));
    }

    /// <summary>
    /// Lays a hive out in a room.
    /// </summary>
    /// <param name="request">[rings, width, height].</param>
    /// <returns>The side and the hexagons.</returns>
    private static RubyHash Hive(RubyArray request)
    {
        HiveModel hive = HiveModel.Of(request[0].AsInt());
        int width = request[1].AsInt();
        int height = request[2].AsInt();
        double unit = hive.CellHeight(width, height);
        double left = hive.LeftIn(width, height);
        var cells = new RubyArray();
        foreach (HiveCell cell in hive.Cells)
        {
            cells.Add(new RubyArray { Whole(left + (cell.X * unit)), Whole(cell.Y * unit), cell.Hue, cell.Light, cell.Grey });
        }

        return new RubyHash
        {
            { "size", new RubyArray { Whole(hive.Width), Whole(hive.Height) } },
            { "side", Whole(HiveModel.Side * unit) },
            { "cells", cells },
        };
    }

    /// <summary>
    /// Takes a change of the Recent and Saved rows.
    /// </summary>
    /// <param name="rows">The rows.</param>
    /// <param name="request">The change, nil for none.</param>
    /// <returns>The rows after it with the most colors a row holds, or why not.</returns>
    private static RubyValue Rows(SwatchRows rows, RubyValue request)
    {
        string? refusal = null;
        if (request is RubyHash change)
        {
            if (change["restore"] is RubyArray kept)
            {
                rows.Restore(Texts(kept[0]), Texts(kept[1]));
            }
            else if (!change["use"].IsNil)
            {
                refusal = rows.Use(change["use"].AsText());
            }
            else if (!change["save"].IsNil)
            {
                refusal = rows.Save(change["save"].AsText());
            }
        }

        if (refusal is not null)
        {
            return refusal;
        }

        var recent = new RubyArray();
        foreach (string color in rows.Recent)
        {
            recent.Add(color);
        }

        var saved = new RubyArray();
        foreach (string color in rows.Saved)
        {
            saved.Add(color);
        }

        return new RubyArray { recent, saved, SwatchRows.Most };
    }

    /// <summary>
    /// Reads texts, leaving out what is none.
    /// </summary>
    /// <param name="value">An Array of texts, or nil.</param>
    /// <returns>The texts.</returns>
    private static IEnumerable<string> Texts(RubyValue value)
    {
        if (value is not RubyArray texts)
        {
            yield break;
        }

        foreach (RubyValue text in texts)
        {
            if (text is RubyString)
            {
                yield return text.AsText();
            }
        }
    }

    /// <summary>
    /// Writes pixels as whole thousandths of a pixel.
    /// </summary>
    /// <param name="pixels">The pixels.</param>
    /// <returns>The thousandths.</returns>
    private static long Whole(double pixels) => (long)Math.Round(Milli * pixels);
}
