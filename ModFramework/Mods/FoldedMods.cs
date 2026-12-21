//----------------------------------------------------------------
//  FoldedMods.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using MGQParadox.ModFramework.Runtime;

namespace MGQParadox.ModFramework.Mods;

/// <summary>
/// A mod that once shipped on its own and is now part of the framework, with the scripts of its
/// released versions.
/// </summary>
/// <param name="Name">Its name, its script's at the top of Patch, such as "Equipment_Window".</param>
/// <param name="Versions">The hashes of its released scripts (<see cref="ModHash.Of"/>) by version.</param>
internal sealed record FoldedMod(string Name, IReadOnlyDictionary<string, string> Versions);

/// <summary>
/// What became of the old script of a folded mod in Patch: removed as a released version, or kept
/// as a changed copy that never loads.
/// </summary>
/// <param name="File">The script, relative to the game folder, such as "Patch/Equipment_Window.rb".</param>
/// <param name="Removed">Whether it was removed.</param>
/// <param name="Version">The released version it was, empty for a changed copy.</param>
internal sealed record FoldedScript(string File, bool Removed, string Version);

/// <summary>
/// Holds the mods that are part of the framework now: their names count as the framework's, never
/// as a mod in Patch, and a released old script of theirs is removed.
/// </summary>
internal static class FoldedMods
{
    /// <summary>
    /// The folded mods.
    /// </summary>
    public static readonly IReadOnlyList<FoldedMod> All =
    [
        new FoldedMod("Equipment_Window", new Dictionary<string, string>
        {
            ["1.6.0"] = "ce5adafe82a516a63e34bd7da286404affb1b0967ef8d70d535225c73439870d",
            ["1.6.1"] = "8cc2a23405986e11f385d86ced7adc9ad9b80d008a180c01cad5c579effe6b62",
            ["1.6.1.1"] = "1657f777fc8bb6de75ab5c1eb958a8f86577730722588e82cb74b084c7f8db2c",
        }),
    ];

    /// <summary>
    /// Lists the folded mods' names.
    /// </summary>
    public static IEnumerable<string> Names => All.Select(mod => mod.Name);

    /// <summary>
    /// Tells whether a name is a folded mod's, however a requirement or a save spells it.
    /// </summary>
    /// <param name="name">The name, such as "Equipment Window".</param>
    /// <returns>Whether it is.</returns>
    public static bool IsFolded(string name) =>
        All.Any(mod => ModRequirement.KeyOf(mod.Name) == ModRequirement.KeyOf(name));

    /// <summary>
    /// Removes each folded mod's old script at the top of Patch that is one of its released
    /// versions and logs what became of each; a changed copy stays.
    /// </summary>
    /// <param name="gameFolder">The game's folder.</param>
    /// <param name="mods">The folded mods, <see cref="All"/>.</param>
    /// <returns>What became of each old script found.</returns>
    public static List<FoldedScript> Clear(string gameFolder, IReadOnlyList<FoldedMod> mods)
    {
        var found = new List<FoldedScript>();
        var patch = PatchFolder.PathOf(gameFolder);

        foreach (var mod in mods)
        {
            var script = mod.Name + PatchFolder.Script;
            var path = PatchFolder.Resolve(patch, script);
            var file = $"{PatchFolder.Name}/{Path.GetFileName(path)}";

            try
            {
                if (!File.Exists(path))
                {
                    continue;
                }

                var hashes = ModHash.Hashes(script, File.ReadAllBytes(path));
                var version = mod.Versions.FirstOrDefault(known => ModHash.Matches(hashes, known.Value)).Key;

                if (version == null)
                {
                    Log.Write($"{file} is a changed copy of a mod part of the framework now, kept but never loaded");
                    found.Add(new FoldedScript(file, false, string.Empty));
                    continue;
                }

                File.Delete(path);
                Log.Write($"{file} removed, version {version} of a mod part of the framework now");
                found.Add(new FoldedScript(file, true, version));
            }
            catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
            {
                Log.Write($"{file} of a mod part of the framework now could not be removed: {ex.GetType().Name}: {ex.Message}");
                found.Add(new FoldedScript(file, false, string.Empty));
            }
        }

        return found;
    }
}
