//----------------------------------------------------------------
//  WindowTopics.cs
//
//  Changelog:
//      Paulinchen  2026-11-14: Registered the topic of the engine's moved keys
//      Paulinchen  2026-11-07: Used the bridge and the runtime under the framework's namespace
//      Paulinchen  2026-10-28: Created
//
//----------------------------------------------------------------

using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Windows;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topics of the game's window.
/// </summary>
internal static class WindowTopics
{
    /// <summary>
    /// The topic that keeps the game running while another application is active (true) or lets it
    /// pause there again (false), answering whether it keeps running now.
    /// </summary>
    public const string KeepRunningTopic = "window.keep_running";

    /// <summary>
    /// The topic that tells the keys the engine's keys are moved to: [F1's, F2's, F12's, Alt+Enter's
    /// (each 0 while not moved), whether they are quiet now], answering whether every moved key
    /// reaches the engine's key checks too.
    /// </summary>
    public const string EngineKeysTopic = "window.engine_keys";

    /// <summary>
    /// Registers the topics on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        context.Register(KeepRunningTopic, (_, request) => GameWindow.KeepRunning(request.AsBool()));
        context.Register(EngineKeysTopic, (_, request) => EngineKeys.Set(MovesOf(request.AsArray())));
    }

    /// <summary>
    /// Reads the engine's moved keys as the scripts tell them.
    /// </summary>
    /// <param name="request">[F1's, F2's, F12's, Alt+Enter's key, quiet].</param>
    /// <returns>The moved keys.</returns>
    internal static EngineKeys.Moves MovesOf(RubyArray request) =>
        new(request[0].AsInt(), request[1].AsInt(), request[2].AsInt(), request[3].AsInt(), request[4].AsBool());
}
