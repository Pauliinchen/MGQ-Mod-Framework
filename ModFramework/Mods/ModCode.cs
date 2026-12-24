//----------------------------------------------------------------
//  ModCode.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Kept what each script states until its length or write time changes
//                            - Told the stamp of a mod's scripts
//      Paulinchen  2026-11-18: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;
using MGQParadox.ModFramework.Runtime;

namespace MGQParadox.ModFramework.Mods;

/// <summary>
/// Reads the tag and the requirements a mod states in its own code, <c>MOD_TAG = :title</c> and
/// <c>MOD_REQUIRES = ["Mod_Framework"]</c>, as text, before the mod loads.
/// </summary>
/// <remarks>
/// The loader's Ruby reader in mods.rbx follows the same rules, so a game without the DLL loads each
/// mod at the same stage.
/// </remarks>
internal static class ModCode
{
    /// <summary>
    /// The line that states a mod's tag, and the value after its <c>=</c> up to a comment.
    /// </summary>
    private static readonly Regex TagLine = new(@"^[ \t]*MOD_TAG[ \t]*=[ \t]*(?<value>[^\r\n#]*)", RegexOptions.Multiline | RegexOptions.CultureInvariant);

    /// <summary>
    /// A tag's value: a symbol such as <c>:title</c>, or the name in quotes.
    /// </summary>
    private static readonly Regex TagValue = new(@"\A(?::(?<tag>\w+)|(?<quote>[""'])(?<tag>\w+)\k<quote>)\z", RegexOptions.CultureInvariant);

    /// <summary>
    /// The line that states a mod's requirements, and the list in brackets after its <c>=</c>, which
    /// may span lines.
    /// </summary>
    private static readonly Regex RequiresLine = new(@"^[ \t]*MOD_REQUIRES[ \t]*=[ \t]*(?<list>\[(?<items>[^\]]*)\])?", RegexOptions.Multiline | RegexOptions.CultureInvariant);

    /// <summary>
    /// A requirement in the list: a mod's name in quotes.
    /// </summary>
    private static readonly Regex RequiredName = new(@"\A(?<quote>[""'])(?<name>[^""'\\\r\n]+)\k<quote>\z", RegexOptions.CultureInvariant);

    /// <summary>
    /// A comment inside the list of requirements.
    /// </summary>
    private static readonly Regex Comment = new(@"#[^\r\n]*", RegexOptions.CultureInvariant);

    /// <summary>
    /// The scripts in a mod's folder the loader skips: the framework's entry file and the game's loader.
    /// </summary>
    private static readonly string[] Skipped = [PatchFolder.FrameworkEntry, PatchFolder.Name + PatchFolder.Script];

    /// <summary>
    /// The extension of a mod's scripts only the mod loads, as the loader's Ruby part names it too.
    /// </summary>
    private const string Part = ".rbx";

    /// <summary>
    /// The lines about a mod's code already logged, so each is logged once.
    /// </summary>
    private static readonly HashSet<string> Logged = new(StringComparer.Ordinal);

    /// <summary>
    /// Reads what a mod in Patch states: in its script at the top of Patch, else, for a folder mod,
    /// in the first of its folder's scripts that states it, in the order they load.
    /// </summary>
    /// <remarks>
    /// A value that cannot be read is logged once and counts as none, so the mod still loads, as Regular.
    /// </remarks>
    /// <param name="gameFolder">The game's folder.</param>
    /// <param name="name">The mod's name in Patch.</param>
    /// <param name="folders">The folders of the check it is part of; <see langword="null"/> for a check of its own.</param>
    /// <returns>Its tag and requirements, none for a mod that states neither, and the stamp of its scripts.</returns>
    public static ModDeclaration Read(string gameFolder, string name, FolderListing? folders = null)
    {
        folders ??= new FolderListing();
        var patch = PatchFolder.PathOf(gameFolder, folders);
        string? tag = null;
        IReadOnlyList<ModRequirement>? requires = null;

        foreach (var (file, code) in ScriptsOf(patch, name, folders))
        {
            tag ??= TagIn(code, file, name);
            requires ??= RequiresIn(code, file, name);

            if (tag != null && requires != null)
            {
                break;
            }
        }

        return new ModDeclaration(tag is { Length: > 0 } ? tag : null, requires ?? [], StampOf(patch, name, folders));
    }

    /// <summary>
    /// Finds the lines of a script that state a tag and requirements.
    /// </summary>
    /// <param name="text">The script.</param>
    /// <returns>What they state, unread.</returns>
    private static ScriptCode CodeIn(string text)
    {
        var tag = TagLine.Match(text);
        var requires = RequiresLine.Match(text);
        return new ScriptCode(tag.Success ? tag.Groups["value"].Value.Trim() : null, requires.Success, requires.Groups["list"].Success ? requires.Groups["items"].Value : null);
    }

    /// <summary>
    /// Reads the tag a script states.
    /// </summary>
    /// <param name="code">What the script states.</param>
    /// <param name="file">Its path in Patch, for the log.</param>
    /// <param name="name">The mod's name, for the log.</param>
    /// <returns>The tag as spelled in <see cref="ModTag"/>; empty for one that cannot be read; <see langword="null"/> when the script states none.</returns>
    private static string? TagIn(ScriptCode code, string file, string name)
    {
        if (code.Tag is not { } value)
        {
            return null;
        }

        var tag = TagValue.Match(value) is { Success: true } read ? ModTag.Parse(read.Groups["tag"].Value) : null;

        if (tag == null)
        {
            LogOnce($"{file}: MOD_TAG = {value} names no tag (:framework, :title, :regular or :data), so {name} loads as Regular");
        }

        return tag ?? string.Empty;
    }

    /// <summary>
    /// Reads the requirements a script states.
    /// </summary>
    /// <param name="code">What the script states.</param>
    /// <param name="file">Its path in Patch, for the log.</param>
    /// <param name="name">The mod's name, for the log.</param>
    /// <returns>The requirements, each a mod's name without a version; none for a list that cannot be read; <see langword="null"/> when the script states none.</returns>
    private static IReadOnlyList<ModRequirement>? RequiresIn(ScriptCode code, string file, string name)
    {
        if (!code.Requires)
        {
            return null;
        }

        var names = code.Required is { } items
            ? Comment.Replace(items, string.Empty).Split(',').Select(item => item.Trim()).Where(item => item.Length > 0).Select(item => RequiredName.Match(item)).ToList()
            : null;

        if (names == null || !names.TrueForAll(match => match.Success))
        {
            LogOnce($"{file}: MOD_REQUIRES is no list of mod names in quotes, such as [\"Mod_Framework\"], so {name} needs no mod");
            return [];
        }

        return names.Select(match => new ModRequirement(match.Groups["name"].Value.Trim(), string.Empty)).ToList();
    }

    /// <summary>
    /// Reads the scripts a mod's tag and requirements are read from, one by one, each again only when
    /// it is new or its length or write time changed.
    /// </summary>
    /// <param name="patch">The Patch folder's full path.</param>
    /// <param name="name">The mod's name in Patch.</param>
    /// <param name="folders">The folders of the check.</param>
    /// <returns>Each script's path in Patch with forward slashes and what it states; none that cannot be read.</returns>
    private static IEnumerable<(string File, ScriptCode Code)> ScriptsOf(string patch, string name, FolderListing folders)
    {
        foreach (var file in FilesOf(patch, name, folders))
        {
            var kept = FileMemo.Of(file);

            if (kept.Code == null)
            {
                try
                {
                    kept = kept with { Code = CodeIn(File.ReadAllText(file.FullName)) };
                    FileMemo.Keep(file, kept);
                }
                catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
                {
                    LogOnce($"could not read {Relative(patch, file)} for its tag and requirements: {ex.Message}");
                    continue;
                }
            }

            yield return (Relative(patch, file), kept.Code);
        }
    }

    /// <summary>
    /// Lists the scripts a mod's tag and requirements are read from: its script at the top of Patch,
    /// else its folder's scripts sorted by path, as the loader loads a folder mod.
    /// </summary>
    /// <remarks>
    /// The framework's entry file in the folder of a mod that embeds the framework states the
    /// Framework tag, which is not the mod's, so it is skipped as the loader skips it.
    /// </remarks>
    /// <param name="patch">The Patch folder's full path.</param>
    /// <param name="name">The mod's name in Patch.</param>
    /// <param name="folders">The folders of the check.</param>
    /// <returns>The scripts.</returns>
    private static IEnumerable<FileInfo> FilesOf(string patch, string name, FolderListing folders) =>
        folders.FileAt(folders.Resolve(patch, name + PatchFolder.Script)) is { } script
            ? [script]
            : folders.FilesBelow(folders.Resolve(patch, name))
                .Where(file => file.Name.EndsWith(PatchFolder.Script, StringComparison.OrdinalIgnoreCase) && !Skipped.Contains(file.Name, StringComparer.OrdinalIgnoreCase))
                .OrderBy(file => Relative(patch, file), StringComparer.Ordinal);

    /// <summary>
    /// Stamps a mod's scripts, its parts too, by their lengths and write times.
    /// </summary>
    /// <param name="patch">The Patch folder's full path.</param>
    /// <param name="name">The mod's name in Patch.</param>
    /// <param name="folders">The folders of the check.</param>
    /// <returns>A text that changes as a script of the mod comes, goes or changes.</returns>
    private static string StampOf(string patch, string name, FolderListing folders)
    {
        var below = folders.FilesBelow(folders.Resolve(patch, name))
            .Where(file => file.Name.EndsWith(PatchFolder.Script, StringComparison.OrdinalIgnoreCase) || file.Name.EndsWith(Part, StringComparison.OrdinalIgnoreCase))
            .OrderBy(file => file.FullName, StringComparer.Ordinal);
        IEnumerable<FileInfo> files = folders.FileAt(folders.Resolve(patch, name + PatchFolder.Script)) is { } script ? below.Prepend(script) : below;
        return string.Join('|', files.Select(file => $"{file.Name}:{file.Length}:{file.LastWriteTimeUtc.Ticks}"));
    }

    /// <summary>
    /// Names a file by its path in Patch.
    /// </summary>
    /// <param name="patch">The Patch folder's full path.</param>
    /// <param name="file">The file.</param>
    /// <returns>Such as <c>Patch/Camp_Notes/notes.rb</c>.</returns>
    private static string Relative(string patch, FileInfo file) =>
        PatchFolder.Name + "/" + Path.GetRelativePath(patch, file.FullName).Replace('\\', '/');

    /// <summary>
    /// Logs a line once per game session.
    /// </summary>
    /// <param name="line">The line.</param>
    private static void LogOnce(string line)
    {
        lock (Logged)
        {
            if (!Logged.Add(line))
            {
                return;
            }
        }

        Log.Write(line);
    }
}

/// <summary>
/// What a mod states in its own code.
/// </summary>
/// <param name="Tag">Its tag, see <see cref="ModTag"/>; <see langword="null"/> for none, which makes it Regular.</param>
/// <param name="Requires">The mods it needs, each by name without a version.</param>
/// <param name="Scripts">The stamp of its scripts, which changes as one of them comes, goes or changes.</param>
internal sealed record ModDeclaration(string? Tag, IReadOnlyList<ModRequirement> Requires, string Scripts = "");

/// <summary>
/// What a script states in its lines, unread.
/// </summary>
/// <param name="Tag">The value of its tag; <see langword="null"/> when it states none.</param>
/// <param name="Requires">Whether it states requirements.</param>
/// <param name="Required">The items of their list; <see langword="null"/> when they are no list.</param>
internal sealed record ScriptCode(string? Tag, bool Requires, string? Required);
