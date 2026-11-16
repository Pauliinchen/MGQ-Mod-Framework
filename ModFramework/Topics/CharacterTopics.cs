//----------------------------------------------------------------
//  CharacterTopics.cs
//
//  Changelog:
//      Paulinchen  2026-11-14: Created
//
//----------------------------------------------------------------

using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topic that finds the map character a click hits among those the mods listed.
/// </summary>
internal static class CharacterTopics
{
    /// <summary>
    /// The topic that picks the character under the pointer: [x, y, [[left, top, right, bottom,
    /// screen_z, screen_y], ...]] in the order the mods listed them answers the place of the frame
    /// that holds the point and is drawn in front, nil for none.
    /// </summary>
    public const string HitTopic = "game.character_hit";

    /// <summary>
    /// Registers the topic on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        context.Register(HitTopic, (_, request) => Hit(request.AsArray()));
    }

    /// <summary>
    /// Picks the frame a point hits: of the frames that hold it, the one with the higher screen_z,
    /// then the higher screen_y, then the later in the list, as the game draws the later one over.
    /// </summary>
    /// <param name="request">The point and the frames.</param>
    /// <returns>The frame's place, nil for none.</returns>
    internal static RubyValue Hit(RubyArray request)
    {
        int x = request[0].AsInt(), y = request[1].AsInt();
        RubyArray frames = request[2].AsArray();
        int best = -1;
        (int Z, int Y) front = (int.MinValue, int.MinValue);
        for (int place = 0; place < frames.Count; place++)
        {
            RubyArray frame = frames[place].AsArray();
            if (x < frame[0].AsInt() || x >= frame[2].AsInt() || y < frame[1].AsInt() || y >= frame[3].AsInt())
            {
                continue;
            }

            (int Z, int Y) depth = (frame[4].AsInt(), frame[5].AsInt());
            if (depth.Z > front.Z || (depth.Z == front.Z && depth.Y >= front.Y))
            {
                (best, front) = (place, depth);
            }
        }

        return best < 0 ? RubyNil.Value : best;
    }
}
