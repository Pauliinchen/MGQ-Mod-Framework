//----------------------------------------------------------------
//  FolderListing.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using MGQParadox.ModFramework.Runtime;

namespace MGQParadox.ModFramework.Mods;

/// <summary>
/// The folders of one check of the mods' files, each listed once: it finds a path as the folders
/// spell it and tells each file's length and write time without asking the disk for the file again.
/// </summary>
/// <remarks>
/// A listing serves one check only, since it never sees a file changed after its folder was listed.
/// </remarks>
internal sealed class FolderListing
{
    /// <summary>
    /// What a listing of the files below a folder leaves out.
    /// </summary>
    private const FileAttributes Hidden = FileAttributes.Hidden | FileAttributes.System;

    /// <summary>
    /// The folders listed, by their full paths.
    /// </summary>
    private readonly Dictionary<string, Entries> _folders = new(StringComparer.Ordinal);

    /// <summary>
    /// Builds the full path of a path inside a folder, each part spelled as the folder spells it
    /// already, ignoring case; a part not there yet keeps its own spelling.
    /// </summary>
    /// <param name="folder">The folder's full path.</param>
    /// <param name="relative">The path inside it, with either slash.</param>
    /// <returns>The full path.</returns>
    public string Resolve(string folder, string relative)
    {
        var path = folder;

        foreach (var part in relative.Split('/', '\\').Where(part => part.Length > 0))
        {
            path = Path.Combine(path, In(path).Find(part)?.Name ?? part);
        }

        return path;
    }

    /// <summary>
    /// Finds a file.
    /// </summary>
    /// <param name="full">Its full path, spelled as the folder spells it, see <see cref="Resolve"/>.</param>
    /// <returns>The file as its folder lists it; <see langword="null"/> when there is none.</returns>
    public FileInfo? FileAt(string full) => Path.GetDirectoryName(full) is { } folder ? In(folder).Find(Path.GetFileName(full)) as FileInfo : null;

    /// <summary>
    /// Lists the files right inside a folder.
    /// </summary>
    /// <param name="folder">The folder's full path.</param>
    /// <returns>The files; none for a folder that is missing or cannot be listed.</returns>
    public IEnumerable<FileInfo> FilesIn(string folder) => In(folder).All.OfType<FileInfo>();

    /// <summary>
    /// Lists the folders right inside a folder.
    /// </summary>
    /// <param name="folder">The folder's full path.</param>
    /// <returns>The folders; none for a folder that is missing or cannot be listed.</returns>
    public IEnumerable<DirectoryInfo> FoldersIn(string folder) => In(folder).All.OfType<DirectoryInfo>();

    /// <summary>
    /// Lists the files in a folder and below, but hidden ones and those of hidden folders.
    /// </summary>
    /// <param name="folder">The folder's full path.</param>
    /// <returns>The files; none for a folder that is missing or cannot be listed.</returns>
    public IEnumerable<FileInfo> FilesBelow(string folder) =>
        FilesIn(folder).Where(IsShown).Concat(FoldersIn(folder).Where(IsShown).SelectMany(below => FilesBelow(below.FullName)));

    /// <summary>
    /// Tells whether a file or folder is not hidden.
    /// </summary>
    /// <param name="entry">The file or folder.</param>
    /// <returns>Whether it is neither hidden nor the system's.</returns>
    private static bool IsShown(FileSystemInfo entry) => (entry.Attributes & Hidden) == 0;

    /// <summary>
    /// Hands out the entries of a folder, listed the first time.
    /// </summary>
    /// <param name="folder">The folder's full path.</param>
    /// <returns>Its entries; none for a folder that is missing or cannot be listed, which is logged.</returns>
    private Entries In(string folder)
    {
        if (_folders.TryGetValue(folder, out var listed))
        {
            return listed;
        }

        try
        {
            var info = new DirectoryInfo(folder);
            listed = new Entries(info.Exists ? info.GetFileSystemInfos() : []);
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException)
        {
            Log.Write($"could not list {folder}: {ex.Message}");
            listed = new Entries([]);
        }

        return _folders[folder] = listed;
    }

    /// <summary>
    /// The entries of a folder.
    /// </summary>
    /// <param name="all">The files and folders right inside it.</param>
    private sealed class Entries(FileSystemInfo[] all)
    {
        /// <summary>
        /// The entries by their names, those that differ only in case under one name.
        /// </summary>
        private readonly ILookup<string, FileSystemInfo> _byName = all.ToLookup(entry => entry.Name, StringComparer.OrdinalIgnoreCase);

        /// <summary>
        /// Gets the files and folders right inside it.
        /// </summary>
        public IReadOnlyList<FileSystemInfo> All => all;

        /// <summary>
        /// Finds an entry, ignoring case.
        /// </summary>
        /// <param name="name">Its name.</param>
        /// <returns>The entry of exactly that name, else the first that differs only in case; <see langword="null"/> for none.</returns>
        public FileSystemInfo? Find(string name) => _byName[name].FirstOrDefault(entry => entry.Name == name) ?? _byName[name].FirstOrDefault();
    }
}
