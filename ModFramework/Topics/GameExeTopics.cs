//----------------------------------------------------------------
//  GameExeTopics.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Answered how setting 4 GB ended, for the question and the message at the title
//      Paulinchen  2026-11-09: Logged a thread that cannot start
//                            - Created
//
//----------------------------------------------------------------

using System;
using System.Text.Json;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Runtime;
using MGQParadox.ModFramework.Windows;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topics of the game's own program.
/// </summary>
internal static class GameExeTopics
{
    /// <summary>
    /// The topic the scripts call once as the game starts, which lets the game's program use up to
    /// 4 GB from its next start, see <see cref="GameExe"/>: {"outcome", "error"}, the outcome one of
    /// "set", "already_set", "smart_app_control", "unknown_program" and "failed", the error the reason
    /// of a failure; nil on JoiPlay and for a second call in the same start.
    /// </summary>
    public const string LargeAddressTopic = "game_exe.large_address";

    /// <summary>
    /// Registers the topics on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context) =>
        context.Register(LargeAddressTopic, (_, _) => GameExe.AtBoot(ModFolder.GameRoot) is { } tried ? Answer(tried.Outcome, tried.Error) : (RubyValue)RubyNil.Value);

    /// <summary>
    /// Writes how the try ended for the scripts.
    /// </summary>
    /// <param name="outcome">How it ended.</param>
    /// <param name="error">What failed.</param>
    /// <returns>{"outcome", "error"}.</returns>
    private static RubyHash Answer(GameExe.Outcome outcome, Exception? error) => new()
    {
        { "outcome", JsonNamingPolicy.SnakeCaseLower.ConvertName(outcome.ToString()) },
        { "error", error?.Message },
    };
}
