//----------------------------------------------------------------
//  FileMemo.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Concurrent;
using System.IO;

namespace MGQParadox.ModFramework.Mods;

/// <summary>
/// Keeps what was read from each file of the mods, by its full path, until its length or write time
/// changes.
/// </summary>
internal static class FileMemo
{
    /// <summary>
    /// How close to its read a file may have been written for a second write of the same length to
    /// share its write time, on the coarsest file systems, FAT and exFAT.
    /// </summary>
    private static readonly TimeSpan Resolution = TimeSpan.FromSeconds(2);

    /// <summary>
    /// What was read from each file, by its full path.
    /// </summary>
    private static readonly ConcurrentDictionary<string, KeptFile> Kept = new(StringComparer.OrdinalIgnoreCase);

    /// <summary>
    /// Tells what is known of a file.
    /// </summary>
    /// <param name="file">The file as its folder lists it now.</param>
    /// <returns>What was read from it; nothing yet for a file that is new or changed.</returns>
    public static KeptFile Of(FileInfo file) =>
        Kept.TryGetValue(file.FullName, out var kept) && kept.Length == file.Length && kept.Written == file.LastWriteTimeUtc
            ? kept
            : new KeptFile(file.Length, file.LastWriteTimeUtc);

    /// <summary>
    /// Keeps what was read from a file, but one written just now, which the next check reads again.
    /// </summary>
    /// <remarks>
    /// Git's index treats such a file the same way, since a second write in the same tick would go unseen.
    /// </remarks>
    /// <param name="file">The file as its folder listed it before the read.</param>
    /// <param name="read">What was read from it, made from <see cref="Of"/>.</param>
    public static void Keep(FileInfo file, KeptFile read)
    {
        if ((DateTime.UtcNow - read.Written).Duration() > Resolution)
        {
            Kept[file.FullName] = read;
        }
    }

    /// <summary>
    /// Forgets a file that is gone.
    /// </summary>
    /// <param name="full">Its full path.</param>
    public static void Forget(string full) => Kept.TryRemove(full, out _);
}

/// <summary>
/// What was read from a file as it was then.
/// </summary>
/// <param name="Length">Its length then.</param>
/// <param name="Written">Its write time then, in UTC.</param>
/// <param name="Hashes">Its hashes; <see langword="null"/> while <see cref="ModScan"/> did not read them.</param>
/// <param name="Code">What it states as a script; <see langword="null"/> while <see cref="ModCode"/> did not read it.</param>
internal sealed record KeptFile(long Length, DateTime Written, FileHashes? Hashes = null, ScriptCode? Code = null);
