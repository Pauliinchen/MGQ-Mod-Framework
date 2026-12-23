//----------------------------------------------------------------
//  LayoutModel.cs
//
//  Changelog:
//      Paulinchen  2026-12-23: Picked the place that covers the fewest others by all the boxes it lies in, each other counted once
//      Paulinchen  2026-12-22: Told where two places overlap
//                            - Picked the place that covers the fewest of some others
//      Paulinchen  2026-12-21: Left out the sizes of a box of a zone that would end less than its neighbor gap before a box of the next zone
//      Paulinchen  2026-12-14: Put a docked box that lands near a corner of its edge flush in that corner, kept there on a screen of
//                              another size
//                            - Started a drag only once the pointer left the click reach, so an Alt click or double click
//                              leaves a box where it lies
//      Paulinchen  2026-11-16: Snapped a resized box live to the nearest of the sizes its mod lists, and a kept size too
//                            - Moved a docked box along its edge and to another edge of its list whose sizes hold its size,
//                              and kept it as its edge, the offset of its middle along it and its size
//                            - Kept a box of a zone in its zone while the player only resized it, its sides toward the screen's edges
//                              fixed there
//      Paulinchen  2026-11-07: Used the bridge and the runtime under the framework's namespace
//      Paulinchen  2026-11-04: Kept a place as its zone and the offset from the zone's point, so it stays in its corner
//                              at another screen size, and turned an older place in pixels into one once
//                            - Kept the place of a box beside a part as the offset from that part
//                            - Kept the place of a box that stores nothing only while the game runs
//      Paulinchen  2026-10-28: Moved into the Mod Framework
//                            - Kept every box within a most size as well as a least size
//                            - Added boxes that resize in height alone and boxes that only resize
//                            - Read Alt, the left button and the pointer from the input model
//                            - Left unregistered boxes out of drags
//                            - Told the component tree where the player put a box
//      Paulinchen  2026-10-23: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Globalization;
using System.Linq;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Input;

namespace MGQParadox.ModFramework.Ui.Layout;

/// <summary>
/// A place on the screen: its left, top, width and height.
/// </summary>
/// <param name="X">The left.</param>
/// <param name="Y">The top.</param>
/// <param name="Width">The width.</param>
/// <param name="Height">The height.</param>
internal readonly record struct LayoutRect(int X, int Y, int Width, int Height)
{
    /// <summary>
    /// Tells whether a point lies inside.
    /// </summary>
    /// <param name="x">The point's left.</param>
    /// <param name="y">The point's top.</param>
    /// <returns>Whether it does.</returns>
    public bool Contains(int x, int y) => x >= X && x < X + Width && y >= Y && y < Y + Height;

    /// <summary>
    /// Tells where it and another place overlap.
    /// </summary>
    /// <param name="other">The other place.</param>
    /// <returns>The overlap, empty when they do not.</returns>
    public LayoutRect Overlap(LayoutRect other)
    {
        int left = Math.Max(X, other.X);
        int top = Math.Max(Y, other.Y);
        int right = Math.Min(X + Width, other.X + other.Width);
        int bottom = Math.Min(Y + Height, other.Y + other.Height);
        return new LayoutRect(left, top, Math.Max(right - left, 0), Math.Max(bottom - top, 0));
    }

    /// <summary>
    /// Writes the place as the scripts read it.
    /// </summary>
    /// <returns>[x, y, width, height].</returns>
    public RubyArray ToValue() => [X, Y, Width, Height];

    /// <summary>
    /// Reads a place as the scripts write it.
    /// </summary>
    /// <param name="place">[x, y, width, height].</param>
    /// <returns>The place.</returns>
    public static LayoutRect Of(RubyArray place) => new(place[0].AsInt(), place[1].AsInt(), place[2].AsInt(), place[3].AsInt());

    /// <summary>
    /// Picks the place that covers the fewest of some others, such as the side of a character a
    /// bubble covers the fewest other characters at: fewer of them first, then less of their area;
    /// on a tie the earlier place. A place may lie in several boxes, such as a bubble's body and
    /// its pin, and another under any of them counts once.
    /// </summary>
    /// <param name="places">The places, each its boxes, in the order a tie prefers them.</param>
    /// <param name="others">What they should keep clear of.</param>
    /// <returns>The index of the place, -1 for none.</returns>
    public static int LeastCovering(IReadOnlyList<IReadOnlyList<LayoutRect>> places, IReadOnlyList<LayoutRect> others)
    {
        int best = -1;
        (int Count, long Area) least = (int.MaxValue, long.MaxValue);
        for (int index = 0; index < places.Count; index++)
        {
            (int Count, long Area) covered = Covered(places[index], others);
            if (covered.Count < least.Count || (covered.Count == least.Count && covered.Area < least.Area))
            {
                best = index;
                least = covered;
            }
        }

        return best;
    }

    /// <summary>
    /// Counts the others some boxes cover, each once, and how much of them all the boxes cover.
    /// </summary>
    /// <param name="boxes">The boxes.</param>
    /// <param name="others">The others.</param>
    /// <returns>Their count and the area covered.</returns>
    private static (int Count, long Area) Covered(IReadOnlyList<LayoutRect> boxes, IReadOnlyList<LayoutRect> others)
    {
        int count = 0;
        long area = 0;
        foreach (LayoutRect other in others)
        {
            bool under = false;
            foreach (LayoutRect box in boxes)
            {
                LayoutRect covered = box.Overlap(other);
                if (covered.Width > 0 && covered.Height > 0)
                {
                    under = true;
                    area += (long)covered.Width * covered.Height;
                }
            }

            if (under)
            {
                count++;
            }
        }

        return (count, area);
    }
}

/// <summary>
/// Where the player left a box: the zone its middle lies in and the offset of its matching point
/// from the zone's point (its top left corner from the screen's top left corner, its middle from the
/// screen's middle, and so on), or for a box beside a part the offset of its top left corner from
/// the part's; and its size.
/// </summary>
/// <param name="Zone">One of <see cref="Docks.Names"/>, <see cref="LayoutModel.BesideZone"/>, <see cref="LayoutModel.KeptZone"/> for
/// a box of a zone that keeps its zone, or <see cref="LayoutModel.DockPrefix"/> and an edge for a docked box, whose
/// <paramref name="Dx"/> is the offset of its middle from the middle of its edge and whose <paramref name="Dy"/> names the
/// corner of its edge it lies flush in: -1 its start, 1 its end, 0 neither.</param>
/// <param name="Dx">The offset to the right.</param>
/// <param name="Dy">The offset downward.</param>
/// <param name="Width">The width.</param>
/// <param name="Height">The height.</param>
/// <param name="Name">The name of the listed size it was left at, null for none.</param>
internal readonly record struct StoredPlace(string Zone, int Dx, int Dy, int Width, int Height, string? Name = null);

/// <summary>
/// A size a box snaps to while the player resizes it, as its mod lists it.
/// </summary>
/// <param name="Width">The width, 0 for a plain height that leaves the width free.</param>
/// <param name="Height">The height, 0 for a plain width that leaves the height free.</param>
/// <param name="Name">Its name for the log and the settings, null for none.</param>
internal readonly record struct SizeStep(int Width, int Height, string? Name)
{
    /// <summary>
    /// Tells whether a size is this one: its listed sides equal.
    /// </summary>
    /// <param name="width">The width.</param>
    /// <param name="height">The height.</param>
    /// <returns>Whether it is.</returns>
    public bool Fits(int width, int height) => (Width == 0 || Width == width) && (Height == 0 || Height == height);
}

/// <summary>
/// How a box resizes: both ways, in width alone, in height alone, or not at all. A side that does
/// not resize follows what the box shows.
/// </summary>
internal enum LayoutResize
{
    /// <summary>Both ways.</summary>
    Both,

    /// <summary>In width alone.</summary>
    Width,

    /// <summary>In height alone.</summary>
    Height,

    /// <summary>Not at all.</summary>
    None,
}

/// <summary>
/// Where the floating boxes and windows of the mods lie and how large they are (Layout in the
/// scripts), which the player changes with the left Alt held: a drag inside a movable box moves it,
/// a drag on the edge or corner of a resizable one resizes it, a double click puts it back where it
/// starts. Each box keeps its place in the framework's settings, which the scripts read and write,
/// as its zone and the offset from it (<see cref="StoredPlace"/>), never smaller than its least size
/// and never larger than its most size or the screen.
/// </summary>
internal sealed class LayoutModel : IUiModel
{
    /// <summary>
    /// The model's name in the tick, whose input is the boxes shown in the frame before as
    /// [id, x, y, width, height, depth].
    /// </summary>
    public const string ModelName = "layout";

    /// <summary>
    /// Makes a box arrangeable: [id, name, least width, least height, most width, most height (0 for
    /// the screen), "both", "width", "height" or "none", whether it moves, its place in the settings
    /// or nil, and optionally the screen's width and height, whether its place goes into the
    /// settings and {"edge" => the edge it lies along, "edges" => the edges a docked box may be
    /// moved to, "zone" => the zone it stacks in, "gap" => its neighbor gap}], answering [whether the player moved or resized
    /// it, the place turned from pixels into its zone and offset for the settings or nil, the edge
    /// it lies along now or nil].
    /// </summary>
    public const string RegisterTopic = "ui.layout.register";

    /// <summary>
    /// The zone a box of a zone is kept in while the player only resized it: it stays in its zone,
    /// its size kept.
    /// </summary>
    public const string KeptZone = "zone";

    /// <summary>
    /// What starts the zone a docked box is kept in, followed by its edge, such as "dock_left".
    /// </summary>
    public const string DockPrefix = "dock_";

    /// <summary>
    /// Hands the sizes a box snaps to while the player resizes it: [id, {edge => [[width, height,
    /// name or nil], ...]} or nil for none], the edge "" for the list of a box along no edge; a
    /// width or a height of 0 leaves that side free. Answers nil.
    /// </summary>
    public const string SizesTopic = "ui.layout.sizes";

    /// <summary>
    /// Pixels by which another listed size must lie nearer the pointer before a drag leaves the size
    /// it shows, so the box does not flicker between two sizes at the half-way point; also how near a
    /// corner of its edge a docked box lands to lie flush in it.
    /// </summary>
    public const int SnapHold = 8;

    /// <summary>
    /// Tells where a box draws: [id, x, y, width, height of its default, the screen's width and
    /// height, its place in the settings or nil, or false when handed over before], answering
    /// [x, y, width, height, whether the player moved or resized it, the place turned from pixels
    /// into its zone and offset for the settings or nil].
    /// </summary>
    public const string RectTopic = "ui.layout.rect";

    /// <summary>
    /// Puts a box back where it starts: [id], answering where it draws then.
    /// </summary>
    public const string ResetTopic = "ui.layout.reset";

    /// <summary>
    /// Picks the place that covers the fewest of some others: [places, others], each place a list
    /// of its boxes and the others a list, each box [x, y, width, height], answering the place's
    /// index (<see cref="LayoutRect.LeastCovering"/>).
    /// </summary>
    public const string LeastCoveringTopic = "ui.layout.least_covering";

    /// <summary>
    /// The zone a box beside a part keeps its place in, as the offset from the part.
    /// </summary>
    public const string BesideZone = "beside";

    /// <summary>
    /// The layout's event: {"rects" => {id => [x, y, width, height]} of the boxes whose place
    /// changed, "store" => {id => "zone,dx,dy,width,height" or nil} for the settings, "edges" =>
    /// {id => the edge a docked box lies along now}, "dragging", "overlay" (the ids outlined while
    /// Alt is held, nil once it is let go), "hot", "log"}.
    /// </summary>
    public const string EventTopic = "ui.layout";

    /// <summary>
    /// Windows' code of the left Alt; the right Alt is AltGr, which types characters.
    /// </summary>
    public const int AltKey = 0xA4;

    /// <summary>
    /// Pixels inside a box's border on which a drag resizes it rather than moving it.
    /// </summary>
    public const int Grab = 8;

    /// <summary>
    /// Ticks within which a second click counts as a double click.
    /// </summary>
    public const int DoubleClickTicks = 24;

    /// <summary>
    /// Pixels the pointer may lie from where a click went down, along either axis, and still count
    /// as that click: a double click's second click lies within it, and a press becomes a drag only
    /// once the pointer leaves it.
    /// </summary>
    public const int ClickReach = 6;

    /// <summary>
    /// The host the layout posts on.
    /// </summary>
    private readonly UiHost _host;

    /// <summary>
    /// The input model, which reads Alt, the left button and the pointer of the tick.
    /// </summary>
    private readonly InputModel _input;

    /// <summary>
    /// The registered boxes by their ids.
    /// </summary>
    private readonly Dictionary<string, Box> _boxes = new(StringComparer.Ordinal);

    /// <summary>
    /// Where the player left each box, null for one at its default, by the boxes' ids.
    /// </summary>
    private readonly Dictionary<string, StoredPlace?> _stored = new(StringComparer.Ordinal);

    /// <summary>
    /// Where the part lies that each box beside a part lies beside, by the boxes' ids.
    /// </summary>
    private readonly Dictionary<string, LayoutRect> _anchors = new(StringComparer.Ordinal);

    /// <summary>
    /// Each box's last default, which its place is fitted against.
    /// </summary>
    private readonly Dictionary<string, LayoutRect> _defaults = new(StringComparer.Ordinal);

    /// <summary>
    /// The sizes each box snaps to, by the boxes' ids, then by the edge they apply on ("" along none).
    /// </summary>
    private readonly Dictionary<string, Dictionary<string, SizeStep[]>> _sizes = new(StringComparer.Ordinal);

    /// <summary>
    /// The names of the sizes the neighbor gap left out of each box when last logged, by the boxes' ids.
    /// </summary>
    private readonly Dictionary<string, string> _leftOut = new(StringComparer.Ordinal);

    /// <summary>
    /// The boxes shown in the frame before, which the neighbor gap keeps clear of.
    /// </summary>
    private List<Offer> _shown = [];

    /// <summary>
    /// Where each box with a neighbor gap was last shown, as tall as it was shown at its tallest,
    /// so its gap holds while it hides and does not follow the height its own narrowing gave it.
    /// </summary>
    private readonly Dictionary<string, LayoutRect> _lastSeen = new(StringComparer.Ordinal);

    /// <summary>
    /// The kept sizes already logged as snapped to a listed one, so each is logged once.
    /// </summary>
    private readonly HashSet<string> _snapsLogged = new(StringComparer.Ordinal);

    /// <summary>
    /// The screen's width.
    /// </summary>
    private int _screenWidth = 640;

    /// <summary>
    /// The screen's height.
    /// </summary>
    private int _screenHeight = 480;

    /// <summary>
    /// The drag under way, null for none.
    /// </summary>
    private Drag? _drag;

    /// <summary>
    /// The last click with Alt: its box, where and when, null after a double click or a drag kept.
    /// </summary>
    private (string Id, int X, int Y, long Tick)? _lastClick;

    /// <summary>
    /// What the last event said of the overlay, so an unchanged overlay posts nothing.
    /// </summary>
    private string? _overlay;

    /// <summary>
    /// Creates the layout and registers its topics.
    /// </summary>
    /// <remarks>
    /// The scripts put the input model first in each tick, so the layout reads the tick's own Alt,
    /// button and pointer.
    /// </remarks>
    /// <param name="host">The host of the interface's models.</param>
    /// <param name="input">The input model of the same host.</param>
    public LayoutModel(UiHost host, InputModel input)
    {
        ArgumentNullException.ThrowIfNull(host);
        ArgumentNullException.ThrowIfNull(input);
        _host = host;
        _input = input;
        BridgeContext context = host.Context;
        context.Register(RegisterTopic, (_, request) =>
        {
            RubyArray args = request.AsArray();
            string id = args[0].AsText();
            bool stores = args.Count <= 11 || args[11].AsBool();
            RubyHash extras = args.Count > 12 && !args[12].IsNil ? args[12].AsHash() : new RubyHash();
            string? edge = extras.TryGetValue("edge", out RubyValue? given) && !given.IsNil ? given.AsText() : null;
            string[]? edges = extras.TryGetValue("edges", out RubyValue? list) && !list.IsNil ? [.. list.AsArray().Select(each => each.AsText()).Where(Docks.Edges.Contains)] : null;
            string? zone = extras.TryGetValue("zone", out RubyValue? stacked) && !stacked.IsNil && Docks.Names.Contains(stacked.AsText()) ? stacked.AsText() : null;
            int gap = extras.TryGetValue("gap", out RubyValue? apart) && !apart.IsNil ? Math.Max(apart.AsInt(), 0) : 0;
            _boxes[id] = new Box(args[1].AsText(), args[2].AsInt(), args[3].AsInt(), args[4].AsInt(), args[5].AsInt(), ResizeOf(args[6].AsText()), args[7].AsBool(), stores, edge,
                                 edge is null ? null : edges, edge is null ? zone : null, gap);
            if (args.Count > 10)
            {
                (_screenWidth, _screenHeight) = (args[9].AsInt(), args[10].AsInt());
            }

            RubyValue turned = Keep(id, args[8]);
            return new RubyArray { Moved(id), turned, EdgeOf(id) };
        });
        context.Register(SizesTopic, (_, request) =>
        {
            RubyArray args = request.AsArray();
            string id = args[0].AsText();
            if (args[1].IsNil)
            {
                _sizes.Remove(id);
            }
            else
            {
                _sizes[id] = ListsOf(args[1].AsHash());
            }

            return RubyNil.Value;
        });
        context.Register(RectTopic, (_, request) =>
        {
            RubyArray args = request.AsArray();
            string id = args[0].AsText();
            _defaults[id] = new LayoutRect(args[1].AsInt(), args[2].AsInt(), args[3].AsInt(), args[4].AsInt());
            _screenWidth = args[5].AsInt();
            _screenHeight = args[6].AsInt();
            RubyValue turned = args[7] is RubyBool { Flag: false } ? RubyNil.Value : Keep(id, args[7]);
            RubyArray place = Place(id).ToValue();
            place.Add(Moved(id));
            place.Add(turned);
            return place;
        });
        context.Register(LeastCoveringTopic, (_, request) =>
        {
            RubyArray args = request.AsArray();
            RubyArray places = args[0].AsArray();
            var boxes = new List<IReadOnlyList<LayoutRect>>(places.Count);
            foreach (RubyValue place in places)
            {
                boxes.Add(PlacesOf(place.AsArray()));
            }

            return LayoutRect.LeastCovering(boxes, PlacesOf(args[1].AsArray()));
        });
        context.Register(ResetTopic, (_, request) =>
        {
            string id = request.AsArray()[0].AsText();
            _stored[id] = null;
            if (_drag?.Id == id)
            {
                _drag = null;
            }

            return Place(id).ToValue();
        });
    }

    /// <inheritdoc />
    public string Name => ModelName;

    /// <summary>
    /// Tells where the player put a box: where it is being dragged, else where they left it.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <returns>The place as dragged or kept, null while the box sits where it starts.</returns>
    public LayoutRect? Arranged(string id) => Arranged(id, _screenWidth, _screenHeight);

    /// <summary>
    /// Tells where the player put a box on a screen of a size: where it is being dragged, else
    /// where they left it.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>The place as dragged or kept, null while the box sits where it starts or the part
    /// it was left beside does not show.</returns>
    public LayoutRect? Arranged(string id, int screenWidth, int screenHeight) =>
        _drag?.Id == id ? _drag.Rect
        : _stored.GetValueOrDefault(id) is { } place && Resolve(place, Target(id), screenWidth, screenHeight) is { } rect ? KeptSize(id, rect, place.Name, screenWidth, screenHeight)
        : null;

    /// <summary>
    /// Tells the edge of the screen a box lies along now, whose list of sizes it snaps to.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <returns>The edge, null for none.</returns>
    public string? EdgeOf(string id)
    {
        if (_drag is { } drag && drag.Id == id && drag.Edge is not null)
        {
            return drag.Edge;
        }

        string? kept = _stored.GetValueOrDefault(id)?.Zone;
        return kept is not null && kept.StartsWith(DockPrefix, StringComparison.Ordinal) ? kept[DockPrefix.Length..] : _boxes.TryGetValue(id, out Box? box) ? box.Edge : null;
    }

    /// <summary>
    /// Tells whether a box of a zone stays in its zone: while the player only resizes it there, and
    /// once they left it there at a size of their own.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <returns>Whether it does.</returns>
    public bool KeepsZone(string id) =>
        _drag is { } drag && drag.Id == id ? drag.InZone && drag.Sides.Any : _stored.GetValueOrDefault(id)?.Zone == KeptZone;

    /// <summary>
    /// Tells a box beside a part where that part lies, which its place counts from.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <param name="target">Where the part lies, null while it does not show.</param>
    public void Anchor(string id, LayoutRect? target)
    {
        if (target is { } rect)
        {
            _anchors[id] = rect;
        }
        else
        {
            _anchors.Remove(id);
        }
    }

    /// <summary>
    /// Turns a place on the screen into the zone it lies in and the offset from the zone's point,
    /// or into the offset from the part a box lies beside.
    /// </summary>
    /// <param name="rect">The place.</param>
    /// <param name="target">Where the part lies that the box lies beside, null for none.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>The stored place.</returns>
    public static StoredPlace StoredOf(LayoutRect rect, LayoutRect? target, int screenWidth, int screenHeight)
    {
        if (target is { } part)
        {
            return new StoredPlace(BesideZone, rect.X - part.X, rect.Y - part.Y, rect.Width, rect.Height);
        }

        string zone = Docks.ZoneOf(rect, screenWidth, screenHeight);
        (int column, int row) = Docks.Cell(zone);
        return new StoredPlace(zone, rect.X + column * rect.Width / 2 - column * screenWidth / 2, rect.Y + row * rect.Height / 2 - row * screenHeight / 2,
                               rect.Width, rect.Height);
    }

    /// <summary>
    /// Turns a stored place back into a place on a screen of a size.
    /// </summary>
    /// <param name="place">The stored place.</param>
    /// <param name="target">Where the part lies that the box lies beside, null for none.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>The place, null for a place beside a part that does not show.</returns>
    public static LayoutRect? Resolve(StoredPlace place, LayoutRect? target, int screenWidth, int screenHeight)
    {
        if (place.Zone == BesideZone)
        {
            return target is { } part ? new LayoutRect(part.X + place.Dx, part.Y + place.Dy, place.Width, place.Height) : null;
        }

        if (place.Zone == KeptZone)
        {
            return new LayoutRect(0, 0, place.Width, place.Height);
        }

        if (place.Zone.StartsWith(DockPrefix, StringComparison.Ordinal))
        {
            string edge = place.Zone[DockPrefix.Length..];
            int far = FarAlong(edge, place.Width, place.Height, screenWidth, screenHeight);
            int along = place.Dy < 0 ? 0 : place.Dy > 0 ? far : far / 2 + place.Dx;
            return OnEdge(edge, along, place.Width, place.Height, screenWidth, screenHeight);
        }

        (int column, int row) = Docks.Cell(place.Zone);
        return new LayoutRect(column * screenWidth / 2 + place.Dx - column * place.Width / 2, row * screenHeight / 2 + place.Dy - row * place.Height / 2,
                              place.Width, place.Height);
    }

    /// <summary>
    /// Writes a stored place as the settings keep it, the name of its listed size last.
    /// </summary>
    /// <param name="place">The place.</param>
    /// <returns>Such as "top_right,-8,8,200,120" or "bottom,0,-8,150,132,5x2 stacked".</returns>
    public static string TextOf(StoredPlace place) =>
        string.Create(CultureInfo.InvariantCulture, $"{place.Zone},{place.Dx},{place.Dy},{place.Width},{place.Height}{(place.Name is null ? string.Empty : "," + place.Name)}");

    /// <summary>
    /// Reads the place a setting keeps as its zone and offset: a zone's name and four whole numbers
    /// split by commas, and the name of its listed size if it has one.
    /// </summary>
    /// <param name="text">The text, such as "top_right,-8,8,200,120".</param>
    /// <returns>The place, null for a text that names none.</returns>
    public static StoredPlace? ParseStored(string? text)
    {
        string[] parts = Fields(text);
        if (parts.Length is not 5 and not 6)
        {
            return null;
        }

        string zone = parts[0].Trim();
        int[]? numbers = Wholes(parts[1..5]);
        bool named = zone == BesideZone || zone == KeptZone || Array.IndexOf(Docks.Names, zone) >= 0
                     || (zone.StartsWith(DockPrefix, StringComparison.Ordinal) && Array.IndexOf(Docks.Edges, zone[DockPrefix.Length..]) >= 0);
        string? size = parts.Length == 6 && parts[5].Trim().Length > 0 ? parts[5].Trim() : null;
        return numbers is not null && named ? new StoredPlace(zone, numbers[0], numbers[1], numbers[2], numbers[3], size) : null;
    }

    /// <summary>
    /// Reads the place an older setting keeps in pixels: four whole numbers split by commas.
    /// </summary>
    /// <param name="text">The text, such as "20,30,300,120".</param>
    /// <returns>The place, null for a text that names none.</returns>
    public static LayoutRect? Parse(string? text)
    {
        string[] parts = Fields(text);
        int[]? numbers = parts.Length == 4 ? Wholes(parts) : null;
        return numbers is null ? null : new LayoutRect(numbers[0], numbers[1], numbers[2], numbers[3]);
    }

    /// <summary>
    /// Splits a setting's text at its commas, dropping the empty fields at the end as Ruby's split
    /// does.
    /// </summary>
    /// <param name="text">The text.</param>
    /// <returns>The fields.</returns>
    private static string[] Fields(string? text)
    {
        string[] parts = (text ?? string.Empty).Split(',');
        int count = parts.Length;
        while (count > 0 && parts[count - 1].Length == 0)
        {
            count--;
        }

        return parts[..count];
    }

    /// <summary>
    /// Reads whole numbers, each with spaces around it allowed.
    /// </summary>
    /// <param name="parts">The fields.</param>
    /// <returns>The numbers, null when a field is no whole number.</returns>
    private static int[]? Wholes(string[] parts)
    {
        var numbers = new int[parts.Length];
        for (int index = 0; index < parts.Length; index++)
        {
            string part = parts[index].Trim(' ', '\t', '\n', '\v', '\f', '\r', '\0');
            bool whole = part.Length > 0 && part.TrimStart('-').Length > 0 && part.Skip(part[0] == '-' ? 1 : 0).All(char.IsAsciiDigit);
            if (!whole || !int.TryParse(part, NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture, out numbers[index]))
            {
                return null;
            }
        }

        return numbers;
    }

    /// <summary>
    /// Follows a frame with the input model's Alt, left button and pointer of the same tick.
    /// </summary>
    /// <param name="input">The boxes shown, each [id, x, y, width, height, depth].</param>
    public void Tick(RubyValue input)
    {
        (int width, int height) = _input.ScreenSize;
        Arrange(_input.KeyDown(AltKey), _input.LeftDown, _input.LeftWentDown, _input.Pointer, width, height, input);
    }

    /// <summary>
    /// Follows a frame: starts a drag on Alt and a left press over a box, follows it, keeps the
    /// place once the button is let go, and outlines the boxes while Alt is held or a drag runs.
    /// </summary>
    /// <param name="alt">Whether the left Alt is held.</param>
    /// <param name="held">Whether the left button is held.</param>
    /// <param name="wentDown">Whether it went down in this frame.</param>
    /// <param name="position">Where the mouse points, null outside the game's screen.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <param name="shown">The boxes shown, each [id, x, y, width, height, depth].</param>
    internal void Arrange(bool alt, bool held, bool wentDown, (int X, int Y)? position, int screenWidth, int screenHeight, RubyValue shown)
    {
        List<Offer> offers = [.. shown.AsArray().Select(OfferOf)];
        if ((_screenWidth, _screenHeight) != (screenWidth, screenHeight))
        {
            _lastSeen.Clear();
        }

        _screenWidth = screenWidth;
        _screenHeight = screenHeight;
        _shown = offers;
        foreach (Offer offer in offers.Where(offer => _boxes.TryGetValue(offer.Id, out Box? box) && box.Gap > 0))
        {
            int tallest = _lastSeen.TryGetValue(offer.Id, out LayoutRect seen) && seen.Y == offer.Rect.Y ? Math.Max(seen.Height, offer.Rect.Height) : offer.Rect.Height;
            _lastSeen[offer.Id] = offer.Rect with { Height = tallest };
        }

        var change = new RubyHash();
        NoteLeftOut(change);
        if (_drag is not null)
        {
            FollowDrag(position, held, change);
        }
        else if (alt && wentDown && position is { } point)
        {
            StartDrag(offers, point, change);
        }

        ShowOverlay(alt || _drag is not null ? offers : [], position, change);
        if (change.Count > 0)
        {
            _host.Post(EventTopic, change);
        }
    }

    /// <summary>
    /// Fits a box's place: within its least and most size and the screen, wholly on the screen; a
    /// side that does not resize keeps its default's length, and a box that does not move its
    /// default's corner.
    /// </summary>
    /// <param name="box">The box.</param>
    /// <param name="rect">Its place.</param>
    /// <param name="fallback">Where it starts.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>The fitted place.</returns>
    internal static LayoutRect Fit(Box box, LayoutRect rect, LayoutRect fallback, int screenWidth, int screenHeight)
    {
        int width = box.ResizesWidth ? rect.Width : fallback.Width;
        int height = box.ResizesHeight ? rect.Height : fallback.Height;
        width = Within(width, box.MinWidth, Most(box.MaxWidth, screenWidth));
        height = Within(height, box.MinHeight, Most(box.MaxHeight, screenHeight));
        LayoutRect corner = box.Movable ? rect : fallback;
        return OnScreen(new LayoutRect(corner.X, corner.Y, width, height), screenWidth, screenHeight);
    }

    /// <summary>
    /// Keeps a place wholly on the screen, its size as it is.
    /// </summary>
    /// <param name="rect">The place.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>The place moved onto the screen.</returns>
    internal static LayoutRect OnScreen(LayoutRect rect, int screenWidth, int screenHeight)
    {
        int width = Math.Min(rect.Width, screenWidth);
        int height = Math.Min(rect.Height, screenHeight);
        return new LayoutRect(Within(rect.X, 0, screenWidth - width), Within(rect.Y, 0, screenHeight - height), width, height);
    }

    /// <summary>
    /// Keeps a value between two bounds, the upper winning, as the scripts' within does.
    /// </summary>
    /// <param name="value">The value.</param>
    /// <param name="low">The lower bound.</param>
    /// <param name="high">The upper bound.</param>
    /// <returns>The value, or the bound it passed.</returns>
    private static int Within(int value, int low, int high) => Math.Min(Math.Max(value, low), high);

    /// <summary>
    /// Tells how long a side may get: its most length, or the screen's when it names none or a
    /// longer one.
    /// </summary>
    /// <param name="most">The most length, 0 or less for none.</param>
    /// <param name="screen">The screen's length.</param>
    /// <returns>The length.</returns>
    private static int Most(int most, int screen) => most > 0 ? Math.Min(most, screen) : screen;

    /// <summary>
    /// Reads how a box resizes.
    /// </summary>
    /// <param name="text">"both", "width", "height" or "none"; anything else is both.</param>
    /// <returns>The way.</returns>
    private static LayoutResize ResizeOf(string text) => text switch
    {
        "width" => LayoutResize.Width,
        "height" => LayoutResize.Height,
        "none" => LayoutResize.None,
        _ => LayoutResize.Both,
    };

    /// <summary>
    /// Reads a box offered in a frame.
    /// </summary>
    /// <param name="value">[id, x, y, width, height, depth].</param>
    /// <returns>The offer.</returns>
    private static Offer OfferOf(RubyValue value)
    {
        RubyArray item = value.AsArray();
        return new Offer(item[0].AsText(), new LayoutRect(item[1].AsInt(), item[2].AsInt(), item[3].AsInt(), item[4].AsInt()), item[5].AsInt());
    }

    /// <summary>
    /// Finds the topmost box under a point.
    /// </summary>
    /// <param name="offers">The boxes shown.</param>
    /// <param name="x">The point's left.</param>
    /// <param name="y">The point's top.</param>
    /// <returns>The box, null for none.</returns>
    private static Offer? TopOffer(List<Offer> offers, int x, int y)
    {
        Offer? top = null;
        foreach (Offer offer in offers)
        {
            // The first of the deepest wins, as Ruby's max_by keeps.
            if (offer.Rect.Contains(x, y) && (top is null || offer.Z > top.Z))
            {
                top = offer;
            }
        }

        return top;
    }

    /// <summary>
    /// Moves one end of a span by a drag, keeping its length between its least and most and the span
    /// within 0..limit; the other end stays put.
    /// </summary>
    /// <param name="low">Its start.</param>
    /// <param name="high">Its end.</param>
    /// <param name="lowStep">How far its start moves.</param>
    /// <param name="highStep">How far its end moves.</param>
    /// <param name="least">Its least length.</param>
    /// <param name="most">Its most length, 0 or less for the screen's.</param>
    /// <param name="limit">Where the screen ends.</param>
    /// <returns>The new start and end.</returns>
    private static (int Low, int High) Span(int low, int high, int lowStep, int highStep, int least, int most, int limit)
    {
        most = Most(most, limit);
        least = Math.Min(least, most);
        if (lowStep != 0)
        {
            low = Within(low + lowStep, Math.Max(0, high - most), high - least);
        }
        else if (highStep != 0)
        {
            high = Within(high + highStep, low + least, Math.Min(limit, low + most));
        }

        return (low, high);
    }

    /// <summary>
    /// Finds which sides of a box a drag from a point resizes: those whose border within
    /// <see cref="Grab"/> the point lies on, as the box resizes; a box that does not move resizes
    /// only by its right and bottom sides. None moves the box.
    /// </summary>
    /// <param name="box">The box.</param>
    /// <param name="rect">Where it lies.</param>
    /// <param name="point">The point.</param>
    /// <returns>Left, top, right and bottom.</returns>
    private static Sides SidesAt(Box box, LayoutRect rect, (int X, int Y) point) => SidesAt(box, rect, point, null);

    /// <summary>
    /// Finds which sides of a box a drag from a point resizes, see the overload without an edge; a
    /// docked box never resizes by its side on the screen's edge it lies along, so its corners there
    /// act as their other side, and a box in its zone never by its sides toward the screen's edges
    /// the zone lies at.
    /// </summary>
    /// <param name="box">The box.</param>
    /// <param name="rect">Where it lies.</param>
    /// <param name="point">The point.</param>
    /// <param name="edge">The edge a docked box lies along, null for none.</param>
    /// <param name="zone">The zone a box in its zone lies in, null for none.</param>
    /// <returns>Left, top, right and bottom.</returns>
    private static Sides SidesAt(Box box, LayoutRect rect, (int X, int Y) point, string? edge, string? zone = null)
    {
        (int column, int row) = zone is null ? (1, 1) : Docks.Cell(zone);
        bool left = box.Movable && box.ResizesWidth && point.X < rect.X + Grab && edge != "left" && column != 0;
        bool right = box.ResizesWidth && point.X >= rect.X + rect.Width - Grab && edge != "right" && column != 2;
        bool top = box.Movable && box.ResizesHeight && point.Y < rect.Y + Grab && edge != "top" && row != 0;
        bool bottom = box.ResizesHeight && point.Y >= rect.Y + rect.Height - Grab && edge != "bottom" && row != 2;
        return new Sides(left, top, right && !left, bottom && !top);
    }

    /// <summary>
    /// Places a box against an edge of the screen at a spot along it, kept on the screen.
    /// </summary>
    /// <param name="edge">The edge, one of <see cref="Docks.Edges"/>.</param>
    /// <param name="along">Where it starts along the edge: its left at the top or bottom, its top at the left or right.</param>
    /// <param name="width">Its width.</param>
    /// <param name="height">Its height.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>The place.</returns>
    private static LayoutRect OnEdge(string edge, int along, int width, int height, int screenWidth, int screenHeight)
    {
        width = Math.Min(width, screenWidth);
        height = Math.Min(height, screenHeight);
        return edge switch
        {
            "top" => new LayoutRect(Within(along, 0, screenWidth - width), 0, width, height),
            "bottom" => new LayoutRect(Within(along, 0, screenWidth - width), screenHeight - height, width, height),
            "left" => new LayoutRect(0, Within(along, 0, screenHeight - height), width, height),
            _ => new LayoutRect(screenWidth - width, Within(along, 0, screenHeight - height), width, height),
        };
    }

    /// <summary>
    /// Tells how far a point lies from an edge of the screen.
    /// </summary>
    /// <param name="point">The point.</param>
    /// <param name="edge">The edge.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>The pixels.</returns>
    private static int Distance((int X, int Y) point, string edge, int screenWidth, int screenHeight) => edge switch
    {
        "top" => point.Y,
        "bottom" => screenHeight - 1 - point.Y,
        "left" => point.X,
        _ => screenWidth - 1 - point.X,
    };

    /// <summary>
    /// Keeps the place a setting names for a box; an older place in pixels is turned into its zone
    /// and offset on the screen of now.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <param name="text">The text, nil for none.</param>
    /// <returns>The turned place's text for the settings, nil when nothing was turned.</returns>
    private RubyValue Keep(string id, RubyValue text)
    {
        string? given = text.IsNil ? null : text.AsText();
        _stored[id] = ParseStored(given);
        if (_stored[id] is not null || Parse(given) is not { } pixels)
        {
            return RubyNil.Value;
        }

        StoredPlace turned = StoredOf(pixels, null, _screenWidth, _screenHeight);
        _stored[id] = turned;
        return TextOf(turned);
    }

    /// <summary>
    /// Tells where the part lies that a box lies beside.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <returns>The part's place, null for a box beside nothing or a part that does not show.</returns>
    private LayoutRect? Target(string id) => _anchors.TryGetValue(id, out LayoutRect rect) ? rect : null;

    /// <summary>
    /// Finds the box of an id; one that never registered moves, has no least or most size and
    /// resizes as asked.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <param name="resize">How an unregistered box resizes.</param>
    /// <returns>The box.</returns>
    private Box BoxOf(string id, LayoutResize resize) => _boxes.TryGetValue(id, out Box? box) ? box : new Box(id, 0, 0, 0, 0, resize, true, true);

    /// <summary>
    /// Tells whether the player moved or resized a box from its default.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <returns>Whether they did.</returns>
    private bool Moved(string id) => _stored.GetValueOrDefault(id) is not null;

    /// <summary>
    /// Tells where a box draws: where it is being dragged, else where the player left it, else its
    /// default, fitted to its sizes and the screen.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <returns>The place.</returns>
    private LayoutRect Place(string id)
    {
        if (_drag?.Id == id)
        {
            return _drag.Rect;
        }

        LayoutRect fallback = _defaults.TryGetValue(id, out LayoutRect given) ? given : default;
        StoredPlace? stored = _stored.GetValueOrDefault(id);
        LayoutRect? kept = stored is { } place ? Resolve(place, Target(id), _screenWidth, _screenHeight) : null;
        LayoutRect fitted = Fit(BoxOf(id, LayoutResize.Both), kept ?? fallback, fallback, _screenWidth, _screenHeight);
        return kept is null ? fitted : KeptSize(id, fitted, stored!.Value.Name, _screenWidth, _screenHeight);
    }

    /// <summary>
    /// Starts a drag on the topmost box under the mouse, or puts it back on a double click; a box
    /// that never registered stays where it is.
    /// </summary>
    /// <param name="offers">The boxes shown.</param>
    /// <param name="point">Where the mouse went down.</param>
    /// <param name="change">The frame's event.</param>
    private void StartDrag(List<Offer> offers, (int X, int Y) point, RubyHash change)
    {
        if (TopOffer(offers, point.X, point.Y) is not { } offer || !_boxes.TryGetValue(offer.Id, out Box? box))
        {
            return;
        }

        if (_lastClick is { } last && last.Id == offer.Id && _host.Now - last.Tick <= DoubleClickTicks && InClickReach(point, (last.X, last.Y)))
        {
            _lastClick = null;
            _stored[offer.Id] = null;
            Changed(change, "store", offer.Id, RubyNil.Value);
            Changed(change, "rects", offer.Id, Place(offer.Id).ToValue());
            if (box.Edges is not null)
            {
                Changed(change, "edges", offer.Id, box.Edge);
            }
            Logged(change, $"put {NameOf(offer.Id)} back (a double click with Alt)");
            return;
        }

        _lastClick = (offer.Id, point.X, point.Y, _host.Now);
        string? edge = box.Edges is null ? null : EdgeOf(offer.Id);
        bool inZone = box.Zone is not null && _stored.GetValueOrDefault(offer.Id)?.Zone is null or KeptZone;
        Sides sides = SidesAt(box, offer.Rect, point, edge, inZone ? box.Zone : null);
        if (!box.Movable && !sides.Any)
        {
            return;
        }

        _drag = new Drag(offer.Id, point, offer.Rect, sides) { Rect = offer.Rect, Edge = edge, InZone = inZone };
        change["dragging"] = true;
    }

    /// <summary>
    /// Follows the mouse once it left the <see cref="ClickReach"/> of where the button went down, and
    /// keeps the box's place once the button is let go.
    /// </summary>
    /// <param name="position">Where the mouse points, null outside the window.</param>
    /// <param name="held">Whether the left button is still held.</param>
    /// <param name="change">The frame's event.</param>
    private void FollowDrag((int X, int Y)? position, bool held, RubyHash change)
    {
        Drag drag = _drag!;
        if (position is { } point && (drag.Started || !InClickReach(point, drag.Start)))
        {
            drag.Started = true;
            string? edge = drag.Edge;
            LayoutRect moved = Dragged(BoxOf(drag.Id, LayoutResize.None), drag, point, change);
            if (moved != drag.Rect)
            {
                drag.Rect = moved;
                Changed(change, "rects", drag.Id, moved.ToValue());
            }

            if (drag.Edge != edge)
            {
                Changed(change, "edges", drag.Id, drag.Edge);
            }
        }

        if (!held)
        {
            Finish(drag, change);
        }
    }

    /// <summary>
    /// Tells whether a point lies within the <see cref="ClickReach"/> of where a click went down.
    /// </summary>
    /// <param name="point">The point.</param>
    /// <param name="click">Where the click went down.</param>
    /// <returns>Whether it does.</returns>
    private static bool InClickReach((int X, int Y) point, (int X, int Y) click) =>
        Math.Abs(point.X - click.X) <= ClickReach && Math.Abs(point.Y - click.Y) <= ClickReach;

    /// <summary>
    /// Finds a dragged box's place: moved by how far the mouse went, or its sides that follow the
    /// mouse moved, never below its least size, never above its most size and never off the screen.
    /// </summary>
    /// <param name="box">The box.</param>
    /// <param name="drag">The drag.</param>
    /// <param name="point">Where the mouse points.</param>
    /// <param name="change">The frame's event, which a refused edge is logged in.</param>
    /// <returns>The place.</returns>
    private LayoutRect Dragged(Box box, Drag drag, (int X, int Y) point, RubyHash change)
    {
        int dx = point.X - drag.Start.X;
        int dy = point.Y - drag.Start.Y;
        LayoutRect origin = drag.Origin;
        Sides sides = drag.Sides;
        if (!sides.Any && box.Edges is not null && drag.Edge is not null)
        {
            return DockMoved(box, drag, point, change);
        }

        if (!sides.Any)
        {
            return OnScreen(origin with { X = origin.X + dx, Y = origin.Y + dy }, _screenWidth, _screenHeight);
        }

        if (StepsOf(drag.Id, _screenWidth, _screenHeight) is { Length: > 0 } steps)
        {
            int freeWidth = sides.Left ? origin.Width - dx : sides.Right ? origin.Width + dx : origin.Width;
            int freeHeight = sides.Top ? origin.Height - dy : sides.Bottom ? origin.Height + dy : origin.Height;
            return Sized(origin, Nearest(steps, freeWidth, freeHeight, sides, drag.Rect), sides, _screenWidth, _screenHeight);
        }

        (int x1, int x2) = Span(origin.X, origin.X + origin.Width, sides.Left ? dx : 0, sides.Right ? dx : 0, box.MinWidth, box.MaxWidth, _screenWidth);
        (int y1, int y2) = Span(origin.Y, origin.Y + origin.Height, sides.Top ? dy : 0, sides.Bottom ? dy : 0, box.MinHeight, box.MaxHeight, _screenHeight);
        return new LayoutRect(x1, y1, x2 - x1, y2 - y1);
    }

    /// <summary>
    /// Moves a docked box: along its edge by how far the pointer went, and to another edge of its
    /// list once the pointer lies more than <see cref="SnapHold"/> nearer that edge and that edge's
    /// list of sizes holds the box's size, where it lies at the pointer's place along the edge, flush
    /// in a corner it lands near (<see cref="Cornered"/>); it never leaves an edge. An edge the size keeps it from is logged once per drag.
    /// </summary>
    /// <param name="box">The box.</param>
    /// <param name="drag">The drag.</param>
    /// <param name="point">Where the mouse points.</param>
    /// <param name="change">The frame's event.</param>
    /// <returns>The place.</returns>
    private LayoutRect DockMoved(Box box, Drag drag, (int X, int Y) point, RubyHash change)
    {
        LayoutRect origin = drag.Origin;
        string now = drag.Edge!;
        string nearest = box.Edges!.Append(now).Distinct().OrderBy(edge => Distance(point, edge, _screenWidth, _screenHeight)).First();
        if (nearest != now && Distance(point, nearest, _screenWidth, _screenHeight) + SnapHold < Distance(point, now, _screenWidth, _screenHeight))
        {
            if (Holds(drag.Id, nearest, origin.Width, origin.Height))
            {
                drag.Edge = now = nearest;
            }
            else if (!drag.Refused)
            {
                drag.Refused = true;
                Logged(change, string.Create(CultureInfo.InvariantCulture, $"kept {NameOf(drag.Id)} on the {now} edge: the {nearest} edge lists no size {origin.Width}x{origin.Height}"));
            }
        }

        bool across = now is "top" or "bottom";
        bool home = now == drag.StartEdge;
        int along = across ? (home ? origin.X + point.X - drag.Start.X : point.X - (origin.Width / 2))
                           : (home ? origin.Y + point.Y - drag.Start.Y : point.Y - (origin.Height / 2));
        return OnEdge(now, Cornered(along, FarAlong(now, origin.Width, origin.Height, _screenWidth, _screenHeight)), origin.Width, origin.Height,
                      _screenWidth, _screenHeight);
    }

    /// <summary>
    /// Tells where a docked box starts along its edge in the far corner of that edge.
    /// </summary>
    /// <param name="edge">The edge.</param>
    /// <param name="width">The box's width.</param>
    /// <param name="height">Its height.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>Its left at the top or the bottom, its top at the left or the right.</returns>
    private static int FarAlong(string edge, int width, int height, int screenWidth, int screenHeight) =>
        edge is "top" or "bottom" ? screenWidth - width : screenHeight - height;

    /// <summary>
    /// Puts a docked box that lands within <see cref="SnapHold"/> of a corner of its edge flush in
    /// that corner, where a pixel short left a line of the map beside it.
    /// </summary>
    /// <param name="along">Where it starts along its edge.</param>
    /// <param name="far">Where it starts in the far corner of its edge.</param>
    /// <returns>Where it starts, in a corner when it landed near one.</returns>
    private static int Cornered(int along, int far) => along <= SnapHold ? 0 : along >= far - SnapHold ? far : along;

    /// <summary>
    /// Tells whether an edge's list of sizes of a box holds a size; a box whose mod lists no sizes
    /// takes every edge.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <param name="edge">The edge.</param>
    /// <param name="width">The width.</param>
    /// <param name="height">The height.</param>
    /// <returns>Whether it does.</returns>
    private bool Holds(string id, string edge, int width, int height) =>
        StepsOf(id, edge, _screenWidth, _screenHeight) is not { } steps || steps.Any(step => step.Fits(width, height));

    /// <summary>
    /// Finds the listed size a drag shows: the one nearest the size the pointer would give, by the
    /// length on the dragged side's axis for a side alone (of two equally near, the one nearer the
    /// size shown on the other axis) or by the sum of both differences for a corner; the size shown
    /// stays until another lies nearer by more than <see cref="SnapHold"/>.
    /// </summary>
    /// <param name="steps">The sizes listed, none larger than the screen.</param>
    /// <param name="freeWidth">The width the pointer would give.</param>
    /// <param name="freeHeight">The height the pointer would give.</param>
    /// <param name="sides">The sides the drag moves.</param>
    /// <param name="shown">The place the box shows now.</param>
    /// <returns>The size.</returns>
    private static SizeStep Nearest(SizeStep[] steps, int freeWidth, int freeHeight, Sides sides, LayoutRect shown)
    {
        bool across = sides.Left || sides.Right;
        bool down = sides.Top || sides.Bottom;
        int Distance(SizeStep step) => (across && step.Width > 0 ? Math.Abs(step.Width - freeWidth) : 0) + (down && step.Height > 0 ? Math.Abs(step.Height - freeHeight) : 0);
        int Aside(SizeStep step) => (!across && step.Width > 0 ? Math.Abs(step.Width - shown.Width) : 0) + (!down && step.Height > 0 ? Math.Abs(step.Height - shown.Height) : 0);
        SizeStep best = steps.OrderBy(Distance).ThenBy(Aside).First();
        SizeStep? now = steps.Cast<SizeStep?>().FirstOrDefault(step => step!.Value.Fits(shown.Width, shown.Height));
        return now is { } kept && Distance(kept) - Distance(best) <= SnapHold ? kept : best;
    }

    /// <summary>
    /// Gives a place a listed size: the side across from a dragged side stays, and on an axis no
    /// dragged side lies on the middle stays, unless a side lies on the screen's edge, which stays
    /// there; the place is then kept on the screen.
    /// </summary>
    /// <param name="origin">The place before.</param>
    /// <param name="step">The size; a side of 0 keeps the place's.</param>
    /// <param name="sides">The sides dragged.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>The place at that size.</returns>
    private static LayoutRect Sized(LayoutRect origin, SizeStep step, Sides sides, int screenWidth, int screenHeight)
    {
        int width = step.Width > 0 ? step.Width : origin.Width;
        int height = step.Height > 0 ? step.Height : origin.Height;
        int x = Along(origin.X, origin.Width, width, sides.Left, sides.Right, screenWidth);
        int y = Along(origin.Y, origin.Height, height, sides.Top, sides.Bottom, screenHeight);
        return OnScreen(new LayoutRect(x, y, width, height), screenWidth, screenHeight);
    }

    /// <summary>
    /// Tells where a span of a new length starts: its end stays while its start is dragged, its start
    /// while its end is, else a start or an end on the screen's edge stays there and otherwise the
    /// middle stays.
    /// </summary>
    /// <param name="start">Where the span started.</param>
    /// <param name="length">Its length before.</param>
    /// <param name="size">Its new length.</param>
    /// <param name="startDragged">Whether its start is dragged.</param>
    /// <param name="endDragged">Whether its end is dragged.</param>
    /// <param name="limit">Where the screen ends.</param>
    /// <returns>Where it starts.</returns>
    private static int Along(int start, int length, int size, bool startDragged, bool endDragged, int limit) =>
        startDragged ? start + length - size
        : endDragged ? start
        : start <= 0 ? 0
        : start + length >= limit ? limit - size
        : start + ((length - size) / 2);

    /// <summary>
    /// Lists the sizes a box snaps to on the edge it lies along, or its list for no edge, those
    /// larger than the screen left out.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>The sizes, null when its mod lists none.</returns>
    private SizeStep[]? StepsOf(string id, int screenWidth, int screenHeight) => StepsOf(id, EdgeOf(id), screenWidth, screenHeight);

    /// <summary>
    /// Lists the sizes a box snaps to on an edge, or its list for no edge, those larger than the
    /// screen left out.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <param name="edge">The edge, null for none.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>The sizes, null when its mod lists none.</returns>
    private SizeStep[]? StepsOf(string id, string? edge, int screenWidth, int screenHeight)
    {
        if (!_sizes.TryGetValue(id, out Dictionary<string, SizeStep[]>? lists))
        {
            return null;
        }

        SizeStep[]? steps = lists.GetValueOrDefault(edge ?? string.Empty) ?? lists.GetValueOrDefault(string.Empty);
        SizeStep[]? fitting = steps?.Where(step => step.Width <= screenWidth && step.Height <= screenHeight).ToArray();
        return fitting is null || edge is not null ? fitting : Offered(id, fitting);
    }

    /// <summary>
    /// Leaves out the sizes of a box of a zone with a neighbor gap that would end less than the gap
    /// before a box shown in another zone of its row, while both lie in their zones; the first size
    /// always stays, and a width-free size too.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <param name="steps">Its sizes.</param>
    /// <returns>The sizes offered.</returns>
    private SizeStep[] Offered(string id, SizeStep[] steps)
    {
        if (steps.Length < 2 || Neighbors(id) is not { } beside)
        {
            return steps;
        }

        (string zone, LayoutRect rect, int gap, List<(string Zone, LayoutRect Rect, string Id)> others) = beside;
        var places = others.ConvertAll(other => (other.Zone, other.Rect));
        return [.. steps.Where((step, index) => index == 0 || step.Width == 0 || Docks.Clears(zone, rect, step.Width, places, gap))];
    }

    /// <summary>
    /// Finds what the neighbor gap of a box weighs: its zone, where it was last shown, its gap and
    /// the boxes shown in the other zones, while it has a gap and lies in its zone. A box of the other
    /// zones with a gap of its own counts at the width the player kept, before its own gap narrowed
    /// it, so two such boxes facing each other do not take turns.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <returns>Them, null while the gap does not apply.</returns>
    private (string Zone, LayoutRect Rect, int Gap, List<(string Zone, LayoutRect Rect, string Id)> Others)? Neighbors(string id)
    {
        if (!_boxes.TryGetValue(id, out Box? box) || box.Gap <= 0 || box.Zone is not { } zone || !InZone(id) || !_lastSeen.TryGetValue(id, out LayoutRect own))
        {
            return null;
        }

        List<(string Zone, LayoutRect Rect, string Id)> others = [.. _shown.Where(offer => offer.Id != id && InZone(offer.Id) && _boxes.TryGetValue(offer.Id, out Box? other) && other.Zone is not null)
                                                                           .Select(offer => (_boxes[offer.Id].Zone!, Unnarrowed(offer), offer.Id))];
        return (zone, own, box.Gap, others);
    }

    /// <summary>
    /// Tells where a box shown lies at the width the player kept for it while it has a neighbor gap,
    /// its side toward the screen's edge staying; any other box as it lies.
    /// </summary>
    /// <param name="offer">The box shown.</param>
    /// <returns>The place.</returns>
    private LayoutRect Unnarrowed(Offer offer)
    {
        Box box = _boxes[offer.Id];
        if (box.Gap <= 0 || _stored.GetValueOrDefault(offer.Id) is not { Width: > 0 } kept || kept.Width == offer.Rect.Width)
        {
            return offer.Rect;
        }

        int column = Docks.Cell(box.Zone!).Column;
        int x = column switch
        {
            0 => offer.Rect.X,
            1 => offer.Rect.X + (offer.Rect.Width - kept.Width) / 2,
            _ => offer.Rect.X + offer.Rect.Width - kept.Width,
        };
        return offer.Rect with { X = x, Width = kept.Width };
    }

    /// <summary>
    /// Tells whether a box of a zone lies in its zone: at its default, or where the player only
    /// resized it.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <returns>Whether it does.</returns>
    private bool InZone(string id) => _stored.GetValueOrDefault(id)?.Zone is null or KeptZone;

    /// <summary>
    /// Logs the sizes the neighbor gap leaves out of each box once they change: which, beside which
    /// boxes and the size it shows for the one kept.
    /// </summary>
    /// <param name="change">The frame's event.</param>
    private void NoteLeftOut(RubyHash change)
    {
        foreach ((string id, Box box) in _boxes)
        {
            if (box.Gap <= 0 || !_shown.Exists(offer => offer.Id == id) || !_sizes.TryGetValue(id, out Dictionary<string, SizeStep[]>? lists)
                || lists.GetValueOrDefault(string.Empty) is not { Length: > 1 } all)
            {
                continue;
            }

            SizeStep[] offered = Offered(id, all);
            string key = string.Join(",", all.Where(step => !offered.Contains(step)).Select(NamedStep));
            if (key == _leftOut.GetValueOrDefault(id, string.Empty))
            {
                continue;
            }

            _leftOut[id] = key;
            Logged(change, key.Length > 0 ? LeftOutLine(id, box, all, [.. all.Where(step => !offered.Contains(step))]) : $"every size of {box.Name} offered again");
        }
    }

    /// <summary>
    /// Writes the line that tells the sizes the neighbor gap leaves out of a box.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <param name="box">What it registered.</param>
    /// <param name="all">Its sizes.</param>
    /// <param name="dropped">Those left out.</param>
    /// <returns>Such as "step 5 and step 6 of Leader HUD left out beside Party Box, showing step 4 for kept step 6".</returns>
    private string LeftOutLine(string id, Box box, SizeStep[] all, SizeStep[] dropped)
    {
        (string zone, LayoutRect rect, int gap, List<(string Zone, LayoutRect Rect, string Id)> others) = Neighbors(id)!.Value;
        SizeStep widest = dropped[^1];
        string[] beside = [.. others.Where(other => !Docks.Clears(zone, rect, widest.Width, [(other.Zone, other.Rect)], gap)).Select(other => NameOf(other.Id))];
        string names = dropped.Length == 1 ? NamedStep(dropped[0]) : string.Join(", ", dropped[..^1].Select(NamedStep)) + " and " + NamedStep(dropped[^1]);
        string line = $"{names} of {box.Name} left out beside {string.Join(" and ", beside)}";
        if (_stored.GetValueOrDefault(id) is not { } kept || Arranged(id) is not { } shown)
        {
            return line;
        }

        SizeStep? keptStep = all.Cast<SizeStep?>().FirstOrDefault(step => step!.Value.Fits(kept.Width, kept.Height));
        SizeStep? shownStep = all.Cast<SizeStep?>().FirstOrDefault(step => step!.Value.Fits(shown.Width, shown.Height));
        return keptStep is { } held && shownStep is { } now && held != now ? $"{line}, showing {NamedStep(now)} for kept {NamedStep(held)}" : line;
    }

    /// <summary>
    /// Names a size for the log: its name, else its sides.
    /// </summary>
    /// <param name="step">The size.</param>
    /// <returns>Such as "step 4" or "288x0".</returns>
    private static string NamedStep(SizeStep step) => step.Name ?? string.Create(CultureInfo.InvariantCulture, $"{step.Width}x{step.Height}");

    /// <summary>
    /// Snaps a kept size to the list of sizes its box snaps to: the size of the kept name while the
    /// list still holds it, else the size itself while listed, else the nearest by the sum of the
    /// differences of its listed sides; the first snap of each kept size is logged.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <param name="rect">Its kept place.</param>
    /// <param name="name">The name of the listed size it was left at, null for none.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>The place at the size it shows.</returns>
    private LayoutRect KeptSize(string id, LayoutRect rect, string? name, int screenWidth, int screenHeight)
    {
        if (StepsOf(id, screenWidth, screenHeight) is not { Length: > 0 } steps)
        {
            return rect;
        }

        SizeStep step = steps.Cast<SizeStep?>().FirstOrDefault(each => name is not null && each!.Value.Name == name)
                        ?? steps.Cast<SizeStep?>().FirstOrDefault(each => each!.Value.Fits(rect.Width, rect.Height))
                        ?? steps.OrderBy(each => (each.Width > 0 ? Math.Abs(each.Width - rect.Width) : 0) + (each.Height > 0 ? Math.Abs(each.Height - rect.Height) : 0)).First();
        LayoutRect sized = OnScreen(rect with { Width = step.Width > 0 ? step.Width : rect.Width, Height = step.Height > 0 ? step.Height : rect.Height }, screenWidth, screenHeight);
        if (sized.Width != rect.Width || sized.Height != rect.Height)
        {
            string from = name is null ? string.Empty : " (" + name + ")";
            string to = step.Name is null ? string.Empty : " (" + step.Name + ")";
            string line = string.Create(CultureInfo.InvariantCulture, $"kept size of {NameOf(id)} {rect.Width}x{rect.Height}{from} is not listed, showing {sized.Width}x{sized.Height}{to}");
            if (_snapsLogged.Add(id + "|" + line))
            {
                _host.Post(EventTopic, new RubyHash { { "log", new RubyArray { line } } });
            }
        }

        return sized;
    }

    /// <summary>
    /// Reads places as the scripts write them.
    /// </summary>
    /// <param name="places">Each [x, y, width, height].</param>
    /// <returns>The places.</returns>
    private static List<LayoutRect> PlacesOf(RubyArray places)
    {
        var read = new List<LayoutRect>(places.Count);
        foreach (RubyValue place in places)
        {
            read.Add(LayoutRect.Of(place.AsArray()));
        }

        return read;
    }

    /// <summary>
    /// Reads the lists of sizes a mod hands over.
    /// </summary>
    /// <param name="lists">{edge => [[width, height, name or nil], ...]}.</param>
    /// <returns>The lists by edge.</returns>
    private static Dictionary<string, SizeStep[]> ListsOf(RubyHash lists)
    {
        var read = new Dictionary<string, SizeStep[]>(StringComparer.Ordinal);
        foreach (KeyValuePair<RubyValue, RubyValue> pair in lists)
        {
            read[pair.Key.IsNil ? string.Empty : pair.Key.AsText()] = [.. pair.Value.AsArray().Select(item => item.AsArray()).Select(item =>
                new SizeStep(Math.Max(item[0].AsInt(), 0), Math.Max(item[1].AsInt(), 0), item.Count > 2 && !item[2].IsNil ? item[2].AsText() : null))];
        }

        return read;
    }

    /// <summary>
    /// Ends a drag, keeping the box's place for the settings unless it never changed.
    /// </summary>
    /// <param name="drag">The drag.</param>
    /// <param name="change">The frame's event.</param>
    private void Finish(Drag drag, RubyHash change)
    {
        _drag = null;
        change["dragging"] = false;
        if (drag.Rect == drag.Origin)
        {
            return;
        }

        LayoutRect rect = drag.Rect;
        string? size = StepsOf(drag.Id, drag.Edge, _screenWidth, _screenHeight)?.Cast<SizeStep?>().FirstOrDefault(step => step!.Value.Fits(rect.Width, rect.Height))?.Name;
        StoredPlace place = (drag.Edge is { } docked ? DockedOf(rect, docked, _screenWidth, _screenHeight)
                             : drag.InZone && drag.Sides.Any ? new StoredPlace(KeptZone, 0, 0, rect.Width, rect.Height)
                             : StoredOf(rect, Target(drag.Id), _screenWidth, _screenHeight)) with { Name = size };
        _stored[drag.Id] = place;
        _lastClick = null;
        if (BoxOf(drag.Id, LayoutResize.None).Stores)
        {
            Changed(change, "store", drag.Id, TextOf(place));
        }

        Changed(change, "rects", drag.Id, Place(drag.Id).ToValue());
        string named = size is null ? string.Empty : " (" + size + ")";
        string edge = EdgeOf(drag.Id) is { } along ? " on the " + along + " edge" : string.Empty;
        Logged(change, string.Create(CultureInfo.InvariantCulture, $"{(drag.Sides.Any ? "resized" : "moved")} {NameOf(drag.Id)} to {rect.X},{rect.Y} at {rect.Width}x{rect.Height}{named}{edge}"));
        if (drag.Edge is not null)
        {
            Changed(change, "edges", drag.Id, drag.Edge);
        }
    }

    /// <summary>
    /// Turns the place of a docked box into its edge, the offset of its middle from the middle of
    /// that edge and the corner of the edge it lies flush in, which it keeps on a screen of another
    /// size.
    /// </summary>
    /// <param name="rect">The place.</param>
    /// <param name="edge">The edge it lies along.</param>
    /// <param name="screenWidth">The screen's width.</param>
    /// <param name="screenHeight">The screen's height.</param>
    /// <returns>The stored place.</returns>
    private static StoredPlace DockedOf(LayoutRect rect, string edge, int screenWidth, int screenHeight)
    {
        int along = edge is "top" or "bottom" ? rect.X : rect.Y;
        int far = FarAlong(edge, rect.Width, rect.Height, screenWidth, screenHeight);
        int corner = along <= 0 ? -1 : along >= far ? 1 : 0;
        return new StoredPlace(DockPrefix + edge, along - (far / 2), corner, rect.Width, rect.Height);
    }

    /// <summary>
    /// Says which boxes the overlay outlines and which one it washes, once that changed.
    /// </summary>
    /// <param name="offers">The boxes to outline, none while Alt is let go.</param>
    /// <param name="position">Where the mouse points.</param>
    /// <param name="change">The frame's event.</param>
    private void ShowOverlay(List<Offer> offers, (int X, int Y)? position, RubyHash change)
    {
        string? hot = _drag?.Id ?? (position is { } point ? TopOffer(offers, point.X, point.Y)?.Id : null);
        string? shown = offers.Count == 0 ? null : string.Join(",", offers.Select(offer => offer.Id).Order(StringComparer.Ordinal)) + "|" + hot;
        if (shown == _overlay)
        {
            return;
        }

        _overlay = shown;
        var ids = new RubyArray();
        foreach (Offer offer in offers)
        {
            ids.Add(offer.Id);
        }

        change["overlay"] = shown is null ? RubyNil.Value : ids;
        change["hot"] = hot;
    }

    /// <summary>
    /// Names a box for the log.
    /// </summary>
    /// <param name="id">The box.</param>
    /// <returns>Its name.</returns>
    private string NameOf(string id) => _boxes.TryGetValue(id, out Box? box) ? box.Name : id;

    /// <summary>
    /// Adds a box's change to the frame's event.
    /// </summary>
    /// <param name="change">The event.</param>
    /// <param name="kind">"rects" or "store".</param>
    /// <param name="id">The box.</param>
    /// <param name="value">What changed.</param>
    private static void Changed(RubyHash change, string kind, string id, RubyValue value)
    {
        if (!change.TryGetValue(kind, out RubyValue? group))
        {
            group = new RubyHash();
            change[kind] = group;
        }

        group.AsHash()[id] = value;
    }

    /// <summary>
    /// Adds a line for the log to the frame's event.
    /// </summary>
    /// <param name="change">The event.</param>
    /// <param name="line">The line.</param>
    private static void Logged(RubyHash change, string line)
    {
        if (!change.TryGetValue("log", out RubyValue? lines))
        {
            lines = new RubyArray();
            change["log"] = lines;
        }

        lines.AsArray().Add(line);
    }

    /// <summary>
    /// A box the player can arrange: its name, its least and most size, how it resizes, whether it
    /// moves and whether its place goes into the settings.
    /// </summary>
    /// <param name="Name">Its name for the log.</param>
    /// <param name="MinWidth">The narrowest it gets.</param>
    /// <param name="MinHeight">The lowest it gets.</param>
    /// <param name="MaxWidth">The widest it gets, 0 or less for the screen's width.</param>
    /// <param name="MaxHeight">The highest it gets, 0 or less for the screen's height.</param>
    /// <param name="Resize">How it resizes.</param>
    /// <param name="Movable">Whether a drag inside it moves it.</param>
    /// <param name="Stores">Whether its place goes into the settings rather than lasting only while the game runs.</param>
    /// <param name="Edge">The edge of the screen it lies along, one of <see cref="Docks.Edges"/>; null for none.</param>
    /// <param name="Edges">The edges a docked box shorter than its edge may be moved to, null for a box that is none.</param>
    /// <param name="Zone">The zone it stacks in at its default, one of <see cref="Docks.Names"/>; null for none.</param>
    /// <param name="Gap">The least pixels its listed sizes keep from a box of another zone in its row, 0 for no such rule.</param>
    internal sealed record Box(string Name, int MinWidth, int MinHeight, int MaxWidth, int MaxHeight, LayoutResize Resize, bool Movable, bool Stores, string? Edge = null,
                               string[]? Edges = null, string? Zone = null, int Gap = 0)
    {
        /// <summary>Gets whether a drag changes its width.</summary>
        public bool ResizesWidth => Resize is LayoutResize.Both or LayoutResize.Width;

        /// <summary>Gets whether a drag changes its height.</summary>
        public bool ResizesHeight => Resize is LayoutResize.Both or LayoutResize.Height;
    }

    /// <summary>
    /// Where a box drew in a frame, its depth deciding which of two overlapping boxes a click takes.
    /// </summary>
    /// <param name="Id">The box.</param>
    /// <param name="Rect">Where.</param>
    /// <param name="Z">Its depth.</param>
    private sealed record Offer(string Id, LayoutRect Rect, int Z);

    /// <summary>
    /// The sides of a box a drag resizes.
    /// </summary>
    /// <param name="Left">Whether its left side follows the mouse.</param>
    /// <param name="Top">Whether its top side does.</param>
    /// <param name="Right">Whether its right side does.</param>
    /// <param name="Bottom">Whether its bottom side does.</param>
    private readonly record struct Sides(bool Left, bool Top, bool Right, bool Bottom)
    {
        /// <summary>Gets whether any side follows, so the drag resizes rather than moves.</summary>
        public bool Any => Left || Top || Right || Bottom;
    }

    /// <summary>
    /// A drag under way: its box, where the mouse went down, the box's place then and which sides
    /// follow the mouse (none to move it), and the place it has now.
    /// </summary>
    /// <param name="Id">The box.</param>
    /// <param name="Start">Where the mouse went down.</param>
    /// <param name="Origin">The box's place then.</param>
    /// <param name="Sides">The sides that follow the mouse.</param>
    private sealed record Drag(string Id, (int X, int Y) Start, LayoutRect Origin, Sides Sides)
    {
        /// <summary>Gets or sets the place the box has now.</summary>
        public LayoutRect Rect { get; set; }

        /// <summary>Gets or sets the edge a docked box lies along now, null for a box that is none.</summary>
        public string? Edge
        {
            get;
            set
            {
                StartEdge ??= value;
                field = value;
            }
        }

        /// <summary>Gets the edge a docked box lay along as the drag started.</summary>
        public string? StartEdge { get; private set; }

        /// <summary>Gets or sets whether the pointer left the click reach, so the press became a drag.</summary>
        public bool Started { get; set; }

        /// <summary>Gets or sets whether an edge its size kept it from was logged in this drag.</summary>
        public bool Refused { get; set; }

        /// <summary>Gets or sets whether the box of a zone lay in its zone as the drag started.</summary>
        public bool InZone { get; set; }
    }
}
