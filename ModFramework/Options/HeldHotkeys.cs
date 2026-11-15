//----------------------------------------------------------------
//  HeldHotkeys.cs
//
//  Changelog:
//      Paulinchen  2026-11-15: Held the loss of a key for every row that holds it once the warning is confirmed, in place of lasting clashes
//                            - Judged a key put back on its default against the rows that hold it, and a later key against it
//                            - Created
//
//----------------------------------------------------------------

using System.Collections.Generic;
using System.Linq;

namespace MGQParadox.ModFramework.Options;

/// <summary>
/// The keys the player gave rows of the Hotkeys page that are not saved yet, in the order given, and
/// the keys rows lost to them.
/// </summary>
/// <remarks>The changes live here rather than in the page, so they outlast the page's part when the
/// title's Mod Configuration shows another entry before the save question is answered.</remarks>
internal sealed class HeldHotkeys
{
    /// <summary>
    /// What <see cref="Claim.Bound"/> is named by in the topics.
    /// </summary>
    public const string BoundName = "bound";

    /// <summary>
    /// What <see cref="Claim.Default"/> is named by in the topics.
    /// </summary>
    public const string DefaultName = "default";

    /// <summary>
    /// What <see cref="Claim.None"/> is named by in the topics.
    /// </summary>
    public const string NoneName = "none";

    /// <summary>
    /// The changes in the order the player made them.
    /// </summary>
    private readonly List<Change> _changes = [];

    /// <summary>
    /// How a row holds its key.
    /// </summary>
    /// <remarks>It follows the holder rule of the hotkeys: a bound key beats a default, and two
    /// defaults share a key.</remarks>
    public enum Claim
    {
        /// <summary>
        /// It holds no key, as a game hotkey that follows its buttons.
        /// </summary>
        None,

        /// <summary>
        /// It holds its default key, which a bound key takes.
        /// </summary>
        Default,

        /// <summary>
        /// It holds a key the player bound.
        /// </summary>
        Bound,
    }

    /// <summary>
    /// Gets how many changes are held.
    /// </summary>
    public int Count => _changes.Count;

    /// <summary>
    /// Gets the changes in the order made.
    /// </summary>
    public IReadOnlyList<Change> Changes => _changes;

    /// <summary>
    /// Reads a claim by its name in the topics.
    /// </summary>
    /// <param name="name">The name, such as <see cref="BoundName"/>.</param>
    /// <returns>The claim; <see cref="Claim.None"/> for a name it does not know.</returns>
    public static Claim ClaimOf(string name) => name switch
    {
        BoundName => Claim.Bound,
        DefaultName => Claim.Default,
        _ => Claim.None,
    };

    /// <summary>
    /// Names a claim in the topics.
    /// </summary>
    /// <param name="claim">The claim.</param>
    /// <returns>Its name, such as <see cref="BoundName"/>.</returns>
    public static string NameOf(Claim claim) => claim switch
    {
        Claim.Bound => BoundName,
        Claim.Default => DefaultName,
        _ => NoneName,
    };

    /// <summary>
    /// Holds a key for a row in the place of what the row held before; no key drops the row's change.
    /// </summary>
    /// <remarks>A change made again goes last, so a later change of one row is saved after the others.</remarks>
    /// <param name="id">The row's key.</param>
    /// <param name="code">Windows' code of the key, 0 to drop the change.</param>
    /// <param name="claim">How the change holds its key: as a bound key, as the row's own default, or not at all.</param>
    public void Hold(string id, int code, Claim claim)
    {
        _changes.RemoveAll(change => change.Id == id);
        if (code > 0)
        {
            _changes.Add(new Change(id, code, claim, null));
        }
    }

    /// <summary>
    /// Names every row that holds a key a row wants, as the page shows the rows: a row's change, else
    /// its saved key, as long as one of the two holds it as a bound key; two rows of different menu
    /// screens never hold a key against each other.
    /// </summary>
    /// <param name="id">The key of the row that wants the key.</param>
    /// <param name="code">Windows' code of the key.</param>
    /// <param name="claim">How the row would hold it.</param>
    /// <param name="rows">The page's key rows in their order.</param>
    /// <returns>The holders' keys in the rows' order, none for a free key.</returns>
    public List<string> Holders(string id, int code, Claim claim, IReadOnlyList<Row> rows)
    {
        string? screen = rows.FirstOrDefault(row => row.Id == id).Screen;
        var holders = new List<string>();
        foreach (Row row in rows)
        {
            Change? change = ChangeOf(row.Id);
            int shown = change?.Code ?? row.Saved;
            Claim held = change?.Claim ?? (row.Bound ? Claim.Bound : Claim.Default);
            if (row.Id != id && code > 0 && shown == code && Takes(claim, held) && !Share(screen, row.Screen))
            {
                holders.Add(row.Id);
            }
        }

        return holders;
    }

    /// <summary>
    /// Takes a key for a row from every row that holds it, as the player confirms the warning: each
    /// holder's loss is held before the row's own change, so Save takes the key before it binds it; a
    /// holder that held the key only as a change and has no key saved just drops its change.
    /// </summary>
    /// <param name="id">The key of the row that takes the key.</param>
    /// <param name="code">Windows' code of the key.</param>
    /// <param name="claim">How the row holds it.</param>
    /// <param name="back">Whether the key puts the row back as it is saved, which drops its change.</param>
    /// <param name="rows">The page's key rows in their order.</param>
    /// <returns>The holders' keys.</returns>
    public List<string> Take(string id, int code, Claim claim, bool back, IReadOnlyList<Row> rows)
    {
        List<string> holders = Holders(id, code, claim, rows);
        foreach (string holder in holders)
        {
            _changes.RemoveAll(change => change.Id == holder);
            if (rows.First(row => row.Id == holder).Saved > 0)
            {
                _changes.Add(new Change(holder, 0, Claim.None, id));
            }
        }

        Hold(id, back ? 0 : code, claim);
        return holders;
    }

    /// <summary>
    /// Drops every change.
    /// </summary>
    /// <returns>How many there were.</returns>
    public int Drop()
    {
        int count = _changes.Count;
        _changes.Clear();
        return count;
    }

    /// <summary>
    /// Finds a row's change.
    /// </summary>
    /// <param name="id">The row's key.</param>
    /// <returns>The change, null for none.</returns>
    private Change? ChangeOf(string id)
    {
        int at = _changes.FindIndex(change => change.Id == id);
        return at < 0 ? null : _changes[at];
    }

    /// <summary>
    /// Tells whether a row that wants a key takes it from another row that holds it: unless one of
    /// the two holds no key, or both hold it only as their default.
    /// </summary>
    /// <param name="taker">How the row that wants the key holds it.</param>
    /// <param name="holder">How the other row holds it.</param>
    /// <returns>Whether it takes the key.</returns>
    private static bool Takes(Claim taker, Claim holder) =>
        taker != Claim.None && holder != Claim.None && (taker == Claim.Bound || holder == Claim.Bound);

    /// <summary>
    /// Tells whether two rows may share a key: game hotkeys of two different menu screens, as two menu
    /// screens never show at once.
    /// </summary>
    /// <param name="one">The one row's menu screen, null for none.</param>
    /// <param name="other">The other's.</param>
    /// <returns>Whether they may.</returns>
    private static bool Share(string? one, string? other) => one is not null && other is not null && one != other;

    /// <summary>
    /// A key the player gave a row, or the loss of its key to another row.
    /// </summary>
    /// <param name="Id">The row's key.</param>
    /// <param name="Code">Windows' code of the key, 0 for a row that lost its key.</param>
    /// <param name="Claim">How it holds the key.</param>
    /// <param name="Taker">The key of the row that took the key, null for a key the player gave.</param>
    public readonly record struct Change(string Id, int Code, Claim Claim, string? Taker);

    /// <summary>
    /// A key row of the page as it is saved.
    /// </summary>
    /// <param name="Id">The row's key.</param>
    /// <param name="Saved">Windows' code of the key it holds saved, 0 for none.</param>
    /// <param name="Screen">The menu screen of a game hotkey, null for any other row.</param>
    /// <param name="Bound">Whether the player bound its saved key, false while it is the row's default.</param>
    public readonly record struct Row(string Id, int Saved, string? Screen, bool Bound);
}
