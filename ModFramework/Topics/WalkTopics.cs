//----------------------------------------------------------------
//  WalkTopics.cs
//
//  Changelog:
//      Paulinchen  2026-11-18: Planned walks across the edge of a looping map
//      Paulinchen  2026-11-16: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Linq;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topics that place the window of the map a walk a mod starts is planned in and find the hero's
/// path over it.
/// </summary>
internal static class WalkTopics
{
    /// <summary>
    /// The topic that places a plan's window: [map_width, map_height, loops_horizontally,
    /// loops_vertically, [hero_x, hero_y], [[goal_x, goal_y], ...]] in tiles of the map answers
    /// [left, top, width, height, [start_x, start_y], [[goal_x, goal_y], ...]] with the start and the
    /// goals in tiles of the window, or why there is none, such as "too far (60 x 3 tiles)".
    /// </summary>
    /// <remarks>
    /// Across a looping edge the window reaches beyond the map; the scripts read those tiles wrapped,
    /// as the game's own steps cross that edge.
    /// </remarks>
    public const string WindowTopic = "game.walk_window";

    /// <summary>
    /// The topic that finds a path: [width, height, tiles, [start_x, start_y], [[goal_x, goal_y], ...]]
    /// in tiles of the window, with one byte a tile row by row, answers the game's directions (2, 4,
    /// 6, 8) of the shortest path from the start to any goal, of equal ones the one with the fewest
    /// turns; an empty list when the start is a goal, nil for none.
    /// </summary>
    public const string PathTopic = "game.walk_path";

    /// <summary>
    /// The bit of a tile that holds what blocks the hero: an event or a step the game refused.
    /// </summary>
    internal const byte Blocked = 16;

    /// <summary>
    /// The tiles a window reaches beyond the hero and the goals on every side.
    /// </summary>
    private const int Margin = 8;

    /// <summary>
    /// The most tiles a window spans each way; a farther goal is refused.
    /// </summary>
    private const int MostTiles = 48;

    /// <summary>
    /// The four directions: the game's number, the bit of a tile the hero may leave it by, the step
    /// on the map and the bit of the reverse direction.
    /// </summary>
    private static readonly (int Number, byte Bit, int Dx, int Dy, byte Reverse)[] Directions =
    [
        (2, 1, 0, 1, 8),
        (4, 2, -1, 0, 4),
        (6, 4, 1, 0, 2),
        (8, 8, 0, -1, 1),
    ];

    /// <summary>
    /// Registers the topics on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        context.Register(WindowTopic, (_, request) => Window(request.AsArray()));
        context.Register(PathTopic, (_, request) => Path(request.AsArray()));
    }

    /// <summary>
    /// Places the window a request asks for, see <see cref="WindowTopic"/>: around the hero and the
    /// copy of each goal nearest to it, with up to <see cref="Margin"/> tiles more on every side.
    /// </summary>
    /// <param name="request">The map's size, whether it loops each way, the hero and the goals.</param>
    /// <returns>The window, or why there is none.</returns>
    internal static RubyValue Window(RubyArray request)
    {
        int mapWidth = request[0].AsInt(), mapHeight = request[1].AsInt();
        bool loopsHorizontally = request[2].AsBool(), loopsVertically = request[3].AsBool();
        RubyArray hero = request[4].AsArray();
        int heroX = hero[0].AsInt(), heroY = hero[1].AsInt();
        var goals = new List<(int X, int Y)>();
        foreach (RubyValue goal in request[5].AsArray())
        {
            RubyArray tile = goal.AsArray();
            goals.Add((Nearest(tile[0].AsInt(), heroX, mapWidth, loopsHorizontally), Nearest(tile[1].AsInt(), heroY, mapHeight, loopsVertically)));
        }

        int[] xs = [.. goals.Select(goal => goal.X), heroX], ys = [.. goals.Select(goal => goal.Y), heroY];
        int spanX = xs.Max() - xs.Min() + 1, spanY = ys.Max() - ys.Min() + 1;
        if (spanX > MostTiles || spanY > MostTiles)
        {
            return $"too far ({spanX} x {spanY} tiles)";
        }

        int marginX = Math.Min(Margin, (MostTiles - spanX) / 2), marginY = Math.Min(Margin, (MostTiles - spanY) / 2);
        int left = xs.Min() - marginX, top = ys.Min() - marginY;
        return new RubyArray
        {
            left,
            top,
            spanX + 2 * marginX,
            spanY + 2 * marginY,
            new RubyArray { heroX - left, heroY - top },
            new RubyArray(goals.Select(goal => (RubyValue)new RubyArray { goal.X - left, goal.Y - top })),
        };
    }

    /// <summary>
    /// Moves a goal's place on one axis to its copy nearest the hero on a map that loops that way, as
    /// the game's delta_x and delta_y measure the distance.
    /// </summary>
    /// <param name="place">The goal's x or y on the map.</param>
    /// <param name="hero">The hero's x or y on the map.</param>
    /// <param name="size">The map's width or height.</param>
    /// <param name="loops">Whether the map loops that way.</param>
    /// <returns>The place, beyond the map's edge where the copy across it is nearer.</returns>
    private static int Nearest(int place, int hero, int size, bool loops)
    {
        int delta = place - hero;
        if (loops && Math.Abs(delta) > size / 2)
        {
            delta += delta < 0 ? size : -size;
        }

        return hero + delta;
    }

    /// <summary>
    /// Finds the path a request asks for, see <see cref="PathTopic"/>.
    /// </summary>
    /// <param name="request">The window, its tiles, the start and the goals.</param>
    /// <returns>The directions, nil for no path.</returns>
    internal static RubyValue Path(RubyArray request)
    {
        int width = request[0].AsInt(), height = request[1].AsInt();
        ReadOnlySpan<byte> tiles = request[2].AsBytes().Span;
        if (tiles.Length != width * height)
        {
            throw new ArgumentException($"{width} x {height} tiles need {width * height} bytes, not {tiles.Length}");
        }

        RubyArray start = request[3].AsArray();
        var goals = new HashSet<int>();
        foreach (RubyValue goal in request[4].AsArray())
        {
            RubyArray tile = goal.AsArray();
            int x = tile[0].AsInt(), y = tile[1].AsInt();
            if (x >= 0 && x < width && y >= 0 && y < height)
            {
                goals.Add(y * width + x);
            }
        }

        int[]? path = Find(width, height, tiles, start[1].AsInt() * width + start[0].AsInt(), goals);
        return path is null ? RubyNil.Value : new RubyArray(path.Select(number => (RubyValue)number));
    }

    /// <summary>
    /// Finds the shortest path in four directions from a tile to any of the goals, of equal ones the
    /// one with the fewest turns: a step from one tile to the next needs the first tile's bit of the
    /// direction, the next tile's bit of the reverse direction and the next tile not blocked, as the
    /// game's passable? asks.
    /// </summary>
    /// <param name="width">The window's width in tiles.</param>
    /// <param name="height">The window's height in tiles.</param>
    /// <param name="tiles">One byte a tile, row by row.</param>
    /// <param name="start">The start's place in the tiles.</param>
    /// <param name="goals">The goals' places in the tiles.</param>
    /// <returns>The game's directions of the steps, empty when the start is a goal, null for none.</returns>
    internal static int[]? Find(int width, int height, ReadOnlySpan<byte> tiles, int start, IReadOnlySet<int> goals)
    {
        if (goals.Contains(start))
        {
            return [];
        }

        // A state is a tile and the direction of the step that reached it, so a turn costs only
        // where the direction changes.
        int states = width * height * Directions.Length;
        var best = new (int Steps, int Turns)[states];
        Array.Fill(best, (int.MaxValue, int.MaxValue));
        var from = new int[states];
        var queue = new PriorityQueue<int, (int Steps, int Turns)>();
        Reach(width, height, tiles, start, -1, (0, 0), best, from, queue);
        while (queue.TryDequeue(out int state, out (int Steps, int Turns) cost))
        {
            if (cost != best[state])
            {
                continue;
            }

            int tile = state / Directions.Length;
            if (goals.Contains(tile))
            {
                return Steps(state, from);
            }

            Reach(width, height, tiles, tile, state, cost, best, from, queue);
        }

        return null;
    }

    /// <summary>
    /// Queues every tile a step from a tile reaches more cheaply than before.
    /// </summary>
    /// <param name="width">The window's width in tiles.</param>
    /// <param name="height">The window's height in tiles.</param>
    /// <param name="tiles">One byte a tile, row by row.</param>
    /// <param name="tile">The tile the step starts on.</param>
    /// <param name="state">The state the tile was reached in, -1 for the start.</param>
    /// <param name="cost">The steps and turns to the tile.</param>
    /// <param name="best">The cheapest cost of each state so far.</param>
    /// <param name="from">The state each state was reached from.</param>
    /// <param name="queue">The states to go on from, cheapest first.</param>
    private static void Reach(int width, int height, ReadOnlySpan<byte> tiles, int tile, int state, (int Steps, int Turns) cost,
        (int Steps, int Turns)[] best, int[] from, PriorityQueue<int, (int Steps, int Turns)> queue)
    {
        int x = tile % width, y = tile / width;
        for (int direction = 0; direction < Directions.Length; direction++)
        {
            var (_, bit, dx, dy, reverse) = Directions[direction];
            int nextX = x + dx, nextY = y + dy;
            if (nextX < 0 || nextX >= width || nextY < 0 || nextY >= height || (tiles[tile] & bit) == 0)
            {
                continue;
            }

            int next = nextY * width + nextX;
            if ((tiles[next] & reverse) == 0 || (tiles[next] & Blocked) != 0)
            {
                continue;
            }

            int turned = state >= 0 && state % Directions.Length != direction ? 1 : 0;
            (int Steps, int Turns) reached = (cost.Steps + 1, cost.Turns + turned);
            int nextState = next * Directions.Length + direction;
            if (reached.CompareTo(best[nextState]) < 0)
            {
                best[nextState] = reached;
                from[nextState] = state;
                queue.Enqueue(nextState, reached);
            }
        }
    }

    /// <summary>
    /// Reads the directions of the steps back from a goal's state to the start.
    /// </summary>
    /// <param name="state">The goal's state.</param>
    /// <param name="from">The state each state was reached from, -1 for the start.</param>
    /// <returns>The game's directions, from the start on.</returns>
    private static int[] Steps(int state, int[] from)
    {
        var steps = new List<int>();
        for (int at = state; at >= 0; at = from[at])
        {
            steps.Add(Directions[at % Directions.Length].Number);
        }

        steps.Reverse();
        return [.. steps];
    }
}
