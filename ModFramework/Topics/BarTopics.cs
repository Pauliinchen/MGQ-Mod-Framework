//----------------------------------------------------------------
//  BarTopics.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Moved into the Mod Framework's UI Additions
//                            - Answered the measures the scripts draw the groups with and the quickslots' grid width
//      Paulinchen  2026-11-16: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Ui.Layout;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topic of the Bar's shapes, see <see cref="BarShapes"/>, which additions_bar.rbx asks.
/// </summary>
internal static class BarTopics
{
    /// <summary>
    /// Lists the Bar's shapes: <c>slots</c> (the quickslots), <c>icons</c> (each window icon's cell
    /// width in the order they joined), <c>frames</c> (the party frame cells), <c>screen</c> ([width,
    /// height]) and <c>message</c> (the least message, [width, height]) in; <c>edges</c> (by "top",
    /// "bottom", "left" and "right", each shape's [width, height, name], smallest first),
    /// <c>shapes</c> (by name, each one's <c>size</c>, <c>slots</c> [across, rows, width], <c>icons</c>
    /// and <c>frames</c> [width, rows], <c>stacked</c> and <c>beside</c>), <c>default</c> ([width,
    /// height, name]) and <c>measures</c> (by name, the pixels the scripts draw the groups with) out.
    /// </summary>
    public const string Shapes = "ui.bar.shapes";

    /// <summary>
    /// Registers the topic on a context, over shapes of the context's own.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        ArgumentNullException.ThrowIfNull(context);
        var shapes = new BarShapes(context.Log.Write);
        context.Register(Shapes, (_, request) => ShapesOf(shapes, request.AsHash()));
    }

    /// <summary>
    /// Answers <see cref="Shapes"/>.
    /// </summary>
    /// <param name="shapes">The Bar's shapes, which log their list.</param>
    /// <param name="request">The request.</param>
    /// <returns>The shapes of each edge, each shape's layout and the default.</returns>
    private static RubyHash ShapesOf(BarShapes shapes, RubyHash request)
    {
        RubyArray screen = request["screen"].AsArray();
        RubyArray message = request["message"].AsArray();
        var content = new BarContent(request["slots"].AsInt(), [.. request["icons"].AsArray().Select(width => width.AsInt())], request["frames"].AsInt());
        BarOffer offer = shapes.Offered(content, (screen[0].AsInt(), screen[1].AsInt()), (message[0].AsInt(), message[1].AsInt()));
        var edges = new RubyHash();
        var layouts = new RubyHash();
        foreach ((BarEdge edge, IReadOnlyList<BarShape> list) in offer.Edges)
        {
            edges[edge.ToString().ToLowerInvariant()] = new RubyArray(list.Select(shape => (RubyValue)SizeOf(shape)));
            foreach (BarShape shape in list)
            {
                layouts[shape.Name] = LayoutOf(shape);
            }
        }

        layouts[offer.Default.Name] = LayoutOf(offer.Default);
        return new RubyHash { { "edges", edges }, { "shapes", layouts }, { "default", SizeOf(offer.Default) }, { "measures", Measures() } };
    }

    /// <summary>
    /// Writes the measures the scripts draw the Bar's groups with, so they lie where the shapes
    /// counted them.
    /// </summary>
    /// <returns><c>slot</c>, <c>line</c>, <c>frame</c>, <c>cell_gap</c>, <c>border</c>, <c>first_gap</c>,
    /// <c>second_gap</c> and <c>flat_gap</c>.</returns>
    private static RubyHash Measures() => new()
    {
        { "slot", BarShapes.Slot }, { "line", BarShapes.Line }, { "frame", BarShapes.Frame }, { "cell_gap", BarShapes.CellGap },
        { "border", BarShapes.Border }, { "first_gap", BarShapes.FirstGap }, { "second_gap", BarShapes.SecondGap }, { "flat_gap", BarShapes.FlatGap },
    };

    /// <summary>
    /// Writes a shape's size as the framework's sizes: list takes it.
    /// </summary>
    /// <param name="shape">The shape.</param>
    /// <returns>[width, height, name].</returns>
    private static RubyArray SizeOf(BarShape shape) => [shape.Width, shape.Height, shape.Name];

    /// <summary>
    /// Writes how a shape lays the Bar's groups out.
    /// </summary>
    /// <param name="shape">The shape.</param>
    /// <returns><c>size</c>, <c>slots</c> with the grid's width, <c>icons</c>, <c>frames</c>, <c>stacked</c> and <c>beside</c>.</returns>
    private static RubyHash LayoutOf(BarShape shape) => new()
    {
        { "size", new RubyArray { shape.Width, shape.Height } }, { "slots", new RubyArray { shape.SlotColumns, shape.SlotRows, BarShapes.SlotsAcross(shape.SlotColumns) } },
        { "icons", new RubyArray { shape.Icons.Width, shape.Icons.Rows } }, { "frames", new RubyArray { shape.Frames.Width, shape.Frames.Rows } },
        { "stacked", shape.Stacked }, { "beside", shape.Beside },
    };
}
