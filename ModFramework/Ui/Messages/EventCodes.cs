//----------------------------------------------------------------
//  EventCodes.cs
//
//  Changelog:
//      Paulinchen  2026-12-27: Created
//
//----------------------------------------------------------------

namespace MGQParadox.ModFramework.Ui.Messages;

/// <summary>
/// The codes of the event commands more than one reader of the game's events knows, as RPG Maker
/// numbers them; those of a Show Text belong to <see cref="SpeakerSheets"/>.
/// </summary>
internal static class EventCodes
{
    /// <summary>
    /// The event command of the choices of a question.
    /// </summary>
    public const int ShowChoices = 102;

    /// <summary>
    /// The event command that starts what an answer of a question runs.
    /// </summary>
    public const int ChoiceBranch = 402;

    /// <summary>
    /// The event command that starts what a cancelled question runs.
    /// </summary>
    public const int CancelBranch = 403;

    /// <summary>
    /// The event command of a Conditional Branch.
    /// </summary>
    public const int Branch = 111;

    /// <summary>
    /// The event command that starts what a Conditional Branch that fails runs.
    /// </summary>
    public const int Else = 411;

    /// <summary>
    /// The event command that runs a common event.
    /// </summary>
    public const int CallCommonEvent = 117;

    /// <summary>
    /// The event command of a label, its name the first parameter.
    /// </summary>
    public const int Label = 118;

    /// <summary>
    /// The event command that goes on at a label.
    /// </summary>
    public const int JumpToLabel = 119;

    /// <summary>
    /// The event command that sets variables: the first and the last of them, the operator, the kind of value and the value.
    /// </summary>
    public const int ControlVariables = 122;
}
