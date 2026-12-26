//----------------------------------------------------------------
//  GameCut.cs
//
//  Changelog:
//      Paulinchen  2026-12-26: Ended the right of two lists side by side at the right edge of the window over them
//      Paulinchen  2026-12-12: Laid a box over the middle in the room the helps leave, so it never covers a help
//      Paulinchen  2026-12-11: Left out the gap under a band whose parts are joined to the part under them
//      Paulinchen  2026-12-02: Grew the arrangement under a part over the others flush with the bottom by its padding
//      Paulinchen  2026-11-20: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;

namespace MGQParadox.ModFramework.Ui.Tree;

/// <summary>
/// A window's place on the game's 640x480 screen, which a part of a game arrangement draws.
/// </summary>
/// <param name="X">Its left.</param>
/// <param name="Y">Its top.</param>
/// <param name="Width">Its width.</param>
/// <param name="Height">Its height.</param>
/// <param name="Over">Whether it lies over the other parts instead of among them.</param>
/// <param name="Joined">Whether it has no gap to the part under it.</param>
/// <param name="Help">Whether it is a help, which a part over the middle never covers.</param>
internal readonly record struct GamePlace(int X, int Y, int Width, int Height, bool Over, bool Joined = false, bool Help = false);

/// <summary>
/// Lays the parts of a game screen out as the game lays its windows out: their places on the
/// game's screen are cut along lines no window crosses, first across into bands one under another,
/// then down into columns side by side, again inside each band and column, and each part takes its
/// own size in its band or column, so a part that hides or draws smaller closes its gap; columns
/// the game ends at the right edge of the bands around them end there too, the room left shared out
/// between them, and each part of the last one ends there; a window laid over the top or the foot of
/// a larger one comes before or after it; a band whose parts are all joined has no gap under it. A
/// part that lies over the others keeps its place on the game's screen by how the game lines it up.
/// </summary>
internal static class GameCut
{
    /// <summary>
    /// The width of the game's screen the places lie on.
    /// </summary>
    public const int GameWidth = 640;

    /// <summary>
    /// The height of the game's screen the places lie on.
    /// </summary>
    public const int GameHeight = 480;

    /// <summary>
    /// The pixels two windows may overlap along a cut, a row, as the game lays some windows a row
    /// over the one before, such as Synthesis's commands over the top of its recipes.
    /// </summary>
    public const int Slack = 24;

    /// <summary>
    /// Lays out the parts that lie among the others.
    /// </summary>
    /// <remarks>
    /// Places that no line cuts keep their places to one another, the group's corner at its start.
    /// </remarks>
    /// <param name="places">Each part's place on the game's screen.</param>
    /// <param name="sizes">Each part's size.</param>
    /// <param name="gap">The pixels between two bands or two columns, none under a band of joined parts.</param>
    /// <param name="spots">Each part's offset from the arrangement's corner, written.</param>
    /// <returns>The size of all of them.</returns>
    public static (int Width, int Height) Lay(IReadOnlyList<GamePlace> places, IReadOnlyList<(int Width, int Height)> sizes, int gap, (int X, int Y)[] spots)
    {
        var all = new List<int>();
        for (int index = 0; index < places.Count; index++)
        {
            all.Add(index);
        }

        return all.Count == 0 ? (0, 0) : Group(all, Apart(places), sizes, gap, spots, 0, 0, Across(all, places));
    }

    /// <summary>
    /// Lays out the parts that lie over the others: each where OnArt puts it along both axes, a box
    /// over the middle in the room the helps leave (RoomDown), and one whose top
    /// lies on the foot of an earlier one beside it joined under that one, as the game joins its
    /// Equip Info's name to its page.
    /// </summary>
    /// <param name="places">Each part's place on the game's screen.</param>
    /// <param name="sizes">Each part's size.</param>
    /// <param name="room">The arrangement's size.</param>
    /// <param name="helps">The room the helps leave down the arrangement, see LeftByHelps.</param>
    /// <param name="spots">Each part's offset from the arrangement's corner, written.</param>
    public static void LayOver(IReadOnlyList<GamePlace> places, IReadOnlyList<(int Width, int Height)> sizes, (int Width, int Height) room, (int Top, int Height) helps,
                               (int X, int Y)[] spots)
    {
        for (int index = 0; index < places.Count; index++)
        {
            GamePlace place = places[index];
            (int top, int down) = RoomDown(place, helps, room.Height);
            int y = top + OnArt(place.Y, place.Height, GameHeight, sizes[index].Height, down);
            for (int above = 0; above < index; above++)
            {
                GamePlace other = places[above];
                if (other.Y + other.Height == place.Y && other.X < place.X + place.Width && place.X < other.X + other.Width)
                {
                    y = spots[above].Y + sizes[above].Height;
                    break;
                }
            }

            spots[index] = (OnArt(place.X, place.Width, GameWidth, sizes[index].Width, room.Width), y);
        }
    }

    /// <summary>
    /// Tells the room down the arrangement a part over the others lies in: for a box over the
    /// middle (OverMiddle), the room the helps leave, else the arrangement's whole height.
    /// </summary>
    /// <param name="place">Its place on the game's screen.</param>
    /// <param name="helps">The room the helps leave, see LeftByHelps.</param>
    /// <param name="height">The arrangement's height.</param>
    /// <returns>The room's top and its height.</returns>
    public static (int Top, int Height) RoomDown(GamePlace place, (int Top, int Height) helps, int height) =>
        OverMiddle(place) ? helps : (0, height);

    /// <summary>
    /// Tells whether a part is a box over the middle: over the others and in the middle of the
    /// game's screen down, which a box as high as that screen is too.
    /// </summary>
    /// <remarks>
    /// The game sizes "Who will equip this?" for a large party to the whole height of its screen.
    /// </remarks>
    /// <param name="place">Its place on the game's screen.</param>
    /// <returns>Whether it is one.</returns>
    public static bool OverMiddle(GamePlace place) =>
        place.Over && InMiddle(place.Y, place.Height, GameHeight);

    /// <summary>
    /// Tells the room the helps among the others leave down the arrangement: under those in the
    /// upper half of the game's screen and over those in its lower half, a gap apart from them.
    /// </summary>
    /// <param name="among">Each part among the others: its place, and its top and height in the arrangement.</param>
    /// <param name="gap">The pixels between two bands.</param>
    /// <param name="height">The arrangement's height.</param>
    /// <returns>The room's top and its height.</returns>
    public static (int Top, int Height) LeftByHelps(IReadOnlyList<(GamePlace Place, int Top, int Height)> among, int gap, int height)
    {
        int top = 0;
        int bottom = height;
        foreach ((GamePlace place, int laidTop, int laidHeight) in among)
        {
            if (!place.Help)
            {
                continue;
            }

            if (place.Y * 2 + place.Height < GameHeight)
            {
                top = Math.Max(top, laidTop + laidHeight + (place.Joined ? 0 : gap));
            }
            else
            {
                bottom = Math.Min(bottom, laidTop - gap);
            }
        }

        return (top, Math.Max(bottom - top, 0));
    }

    /// <summary>
    /// Tells the size a box over the middle takes: its own, no larger than its room, so it never
    /// reaches past the window it lies in.
    /// </summary>
    /// <param name="size">Its own size.</param>
    /// <param name="room">The room it lies in.</param>
    /// <returns>The size.</returns>
    public static (int Width, int Height) Within((int Width, int Height) size, (int Width, int Height) room) =>
        (Math.Min(size.Width, room.Width), Math.Min(size.Height, room.Height));

    /// <summary>
    /// Tells how far the arrangement grows under the parts among the others for a part that lies over
    /// them flush with the game's screen's bottom edge only: by its padding, so what it holds ends
    /// where theirs does, as the game lines them up, and its frame keeps clear of their lowest rows.
    /// </summary>
    /// <remarks>
    /// The parts among the others draw their windows without the padding the game's box covers.
    /// </remarks>
    /// <param name="place">Its place on the game's screen.</param>
    /// <param name="padding">Its padding at its foot.</param>
    /// <returns>The pixels, 0 for a part not flush with the bottom alone.</returns>
    public static int GrowthUnder(GamePlace place, int padding)
    {
        return !InMiddle(place.Y, place.Height, GameHeight) && place.Y > 0 && place.Y + place.Height >= GameHeight ? padding : 0;
    }

    /// <summary>
    /// Tells whether a place stays in the middle along one axis: flush with both edges of the game's
    /// screen or in its middle.
    /// </summary>
    /// <param name="start">Its start on the game's screen.</param>
    /// <param name="length">Its length there.</param>
    /// <param name="game">The game's screen's length.</param>
    /// <returns>Whether it does.</returns>
    private static bool InMiddle(int start, int length, int game) => (start <= 0 && start + length >= game) || Math.Abs(start * 2 + length - game) <= 1;

    /// <summary>
    /// Tells where a part that lies over the others starts along one axis: one flush with both
    /// edges of the game's screen or in its middle stays in the middle, one flush with an edge stays
    /// flush with it, any other keeps the place of its start, always inside the room.
    /// </summary>
    /// <param name="start">Its start on the game's screen.</param>
    /// <param name="length">Its length there.</param>
    /// <param name="game">The game's screen's length.</param>
    /// <param name="size">Its own length.</param>
    /// <param name="room">The arrangement's length.</param>
    /// <returns>Its offset.</returns>
    public static int OnArt(int start, int length, int game, int size, int room)
    {
        int end = start + length;
        int offset = InMiddle(start, length, game) ? (room - size) / 2
                   : start <= 0 ? 0
                   : end >= game ? room - size
                   : (int)Math.Round((double)start * room / game, MidpointRounding.AwayFromZero);
        return Math.Max(Math.Min(offset, room - size), 0);
    }

    /// <summary>
    /// Moves the larger of two places that overlap off the smaller one lying at its top or its foot,
    /// so the smaller comes before or after it, as the game lays a row of commands over the top of
    /// a list.
    /// </summary>
    /// <param name="places">The places.</param>
    /// <returns>The places moved apart.</returns>
    private static GamePlace[] Apart(IReadOnlyList<GamePlace> places)
    {
        var apart = new GamePlace[places.Count];
        for (int index = 0; index < places.Count; index++)
        {
            apart[index] = places[index];
        }

        for (int one = 0; one < apart.Length; one++)
        {
            for (int other = one + 1; other < apart.Length; other++)
            {
                bool smaller = apart[one].Width * apart[one].Height <= apart[other].Width * apart[other].Height;
                int small = smaller ? one : other;
                int large = smaller ? other : one;
                apart[large] = OffOf(apart[small], apart[large]);
            }
        }

        return apart;
    }

    /// <summary>
    /// Moves a place off a smaller one that overlaps it by more than Slack both ways at its top or
    /// its foot.
    /// </summary>
    /// <param name="small">The smaller place.</param>
    /// <param name="large">The larger place.</param>
    /// <returns>The larger place, moved where it has to.</returns>
    private static GamePlace OffOf(GamePlace small, GamePlace large)
    {
        int across = Math.Min(small.X + small.Width, large.X + large.Width) - Math.Max(small.X, large.X);
        int down = Math.Min(small.Y + small.Height, large.Y + large.Height) - Math.Max(small.Y, large.Y);
        int smallFoot = small.Y + small.Height;
        int largeFoot = large.Y + large.Height;
        if (across <= Slack || down <= Slack)
        {
            return large;
        }

        if (small.Y <= large.Y + Slack && smallFoot < largeFoot)
        {
            return large with { Y = smallFoot, Height = largeFoot - smallFoot };
        }

        return smallFoot >= largeFoot - Slack && small.Y > large.Y ? large with { Height = small.Y - large.Y } : large;
    }

    /// <summary>
    /// Lays out a group of parts at a corner: in bands, else in columns, else as the game places them.
    /// </summary>
    /// <param name="group">The parts by their index.</param>
    /// <param name="places">Each part's place on the game's screen.</param>
    /// <param name="sizes">Each part's size.</param>
    /// <param name="gap">The pixels between two bands or two columns.</param>
    /// <param name="spots">Each part's offset, written.</param>
    /// <param name="x">The group's left.</param>
    /// <param name="y">The group's top.</param>
    /// <param name="edges">Where the arrangement starts and ends across on the game's screen.</param>
    /// <returns>The group's size.</returns>
    private static (int Width, int Height) Group(List<int> group, IReadOnlyList<GamePlace> places, IReadOnlyList<(int Width, int Height)> sizes, int gap,
                                                 (int X, int Y)[] spots, int x, int y, (int Left, int Right) edges)
    {
        if (group.Count == 1)
        {
            spots[group[0]] = (x, y);
            return sizes[group[0]];
        }

        List<List<int>> bands = Cut(group, index => places[index].Y, index => places[index].Y + places[index].Height);
        bool across = bands.Count > 1;
        List<List<int>> parts = across ? bands : Columns(group, places);
        if (parts.Count == 1)
        {
            return AsPlaced(group, places, sizes, spots, x, y);
        }

        int along = 0;
        int breadth = 0;
        var widths = new int[parts.Count];
        for (int index = 0; index < parts.Count; index++)
        {
            List<int> part = parts[index];
            (int width, int height) = across ? Group(part, places, sizes, gap, spots, x, y + along, edges)
                                                 : Group(part, places, sizes, gap, spots, x + along, y, edges);
            widths[index] = width;
            breadth = Math.Max(breadth, across ? width : height);
            along += across ? height : width;
            if (index < parts.Count - 1 && !(across && part.TrueForAll(each => places[each].Joined)))
            {
                along += gap;
            }
        }

        if (!across)
        {
            return (along, breadth);
        }

        int end = Across(group, places).Right;
        for (int index = 0; index < parts.Count; index++)
        {
            (int left, int right) = Across(parts[index], places);
            if (widths[index] < breadth && right == end)
            {
                EndAtRight(parts[index], places, spots, breadth - widths[index], left > edges.Left && right == edges.Right);
            }
        }

        return (breadth, along);
    }

    /// <summary>
    /// Tells where some parts start and end across on the game's screen.
    /// </summary>
    /// <param name="group">The parts by their index.</param>
    /// <param name="places">Each part's place on the game's screen.</param>
    /// <returns>The left of the left-most and the right of the right-most.</returns>
    private static (int Left, int Right) Across(List<int> group, IReadOnlyList<GamePlace> places)
    {
        int left = int.MaxValue;
        int right = int.MinValue;
        foreach (int index in group)
        {
            left = Math.Min(left, places[index].X);
            right = Math.Max(right, places[index].X + places[index].Width);
        }

        return (left, right);
    }

    /// <summary>
    /// Moves a band narrower than the others to end at the right edge with them: room left beside
    /// its columns is shared out between them; a band of one column moves whole where the game puts it
    /// at the right edge alone, else it stays.
    /// </summary>
    /// <remarks>
    /// Two windows side by side lose the padding between them, which one window across keeps, and
    /// windows one under another may differ in their padding, as Party Formation's sort line and list.
    /// </remarks>
    /// <param name="band">The band's parts by their index.</param>
    /// <param name="places">Each part's place on the game's screen.</param>
    /// <param name="spots">Each part's offset, moved.</param>
    /// <param name="room">The pixels left beside them.</param>
    /// <param name="atRight">Whether it lies at the arrangement's right edge and not at its left.</param>
    private static void EndAtRight(List<int> band, IReadOnlyList<GamePlace> places, (int X, int Y)[] spots, int room, bool atRight)
    {
        List<List<int>> columns = Columns(band, places);
        int last = columns.Count - 1;
        for (int index = 0; index <= last; index++)
        {
            int move = last > 0 ? room * index / last : atRight ? room : 0;
            foreach (int part in columns[index])
            {
                spots[part].X += move;
            }
        }
    }

    /// <summary>
    /// Cuts a group down into columns side by side.
    /// </summary>
    /// <param name="group">The parts by their index.</param>
    /// <param name="places">Each part's place on the game's screen.</param>
    /// <returns>The columns from the left.</returns>
    private static List<List<int>> Columns(List<int> group, IReadOnlyList<GamePlace> places) =>
        Cut(group, index => places[index].X, index => places[index].X + places[index].Width);

    /// <summary>
    /// Cuts a group along one axis where no part reaches over from before the line.
    /// </summary>
    /// <param name="group">The parts by their index.</param>
    /// <param name="start">A part's start on the axis.</param>
    /// <param name="end">A part's end on the axis.</param>
    /// <returns>The pieces in order.</returns>
    private static List<List<int>> Cut(List<int> group, Func<int, int> start, Func<int, int> end)
    {
        var sorted = new List<int>(group);
        sorted.Sort((one, other) => start(one) != start(other) ? start(one).CompareTo(start(other)) : one.CompareTo(other));
        var pieces = new List<List<int>> { new() };
        int reach = int.MinValue;
        foreach (int index in sorted)
        {
            if (pieces[^1].Count > 0 && start(index) >= reach - Slack)
            {
                pieces.Add([]);
            }

            pieces[^1].Add(index);
            reach = Math.Max(reach, end(index));
        }

        return pieces;
    }

    /// <summary>
    /// Lays out parts no line cuts as the game places them, each at its offset from the group's
    /// corner on the game's screen.
    /// </summary>
    /// <param name="group">The parts by their index.</param>
    /// <param name="places">Each part's place on the game's screen.</param>
    /// <param name="sizes">Each part's size.</param>
    /// <param name="spots">Each part's offset, written.</param>
    /// <param name="x">The group's left.</param>
    /// <param name="y">The group's top.</param>
    /// <returns>The group's size.</returns>
    private static (int Width, int Height) AsPlaced(List<int> group, IReadOnlyList<GamePlace> places, IReadOnlyList<(int Width, int Height)> sizes,
                                                    (int X, int Y)[] spots, int x, int y)
    {
        int left = int.MaxValue;
        int top = int.MaxValue;
        foreach (int index in group)
        {
            left = Math.Min(left, places[index].X);
            top = Math.Min(top, places[index].Y);
        }

        int width = 0;
        int height = 0;
        foreach (int index in group)
        {
            int dx = places[index].X - left;
            int dy = places[index].Y - top;
            spots[index] = (x + dx, y + dy);
            width = Math.Max(width, dx + sizes[index].Width);
            height = Math.Max(height, dy + sizes[index].Height);
        }

        return (width, height);
    }
}
