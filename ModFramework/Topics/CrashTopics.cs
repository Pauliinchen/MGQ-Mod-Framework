//----------------------------------------------------------------
//  CrashTopics.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Runtime;
using MGQParadox.ModFramework.Windows;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topics of the watch for errors of the game's own program, see <see cref="CrashWatch"/>.
/// </summary>
internal static class CrashTopics
{
    /// <summary>
    /// The topic that starts the watch with the words of its report and message: {"folder",
    /// "report_title", "title", "closes", "came_in", "little_memory", "report"}, see <see cref="CrashWords"/>.
    /// </summary>
    public const string WatchTopic = "crash.watch";

    /// <summary>
    /// The topic that hands over the versions a report lists, as one text of lines.
    /// </summary>
    public const string AboutTopic = "crash.about";

    /// <summary>
    /// Registers the topics on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        context.Register(WatchTopic, (_, request) =>
        {
            CrashWatch.Start(Words(request.AsHash()));
            return null;
        });
        context.Register(AboutTopic, (_, request) =>
        {
            CrashWatch.About(ScriptLog.TextOf(request));
            return null;
        });
    }

    /// <summary>
    /// Reads the words.
    /// </summary>
    /// <param name="words">The Hash of <see cref="WatchTopic"/>.</param>
    /// <returns>The words.</returns>
    internal static CrashWords Words(RubyHash words) =>
        new(words["folder"].AsText(), words["report_title"].AsText(), words["title"].AsText(), words["closes"].AsText(),
            words["came_in"].AsText(), words["little_memory"].AsText(), words["report"].AsText());
}
