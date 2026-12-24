//----------------------------------------------------------------
//  PictureRows.cs
//
//  Changelog:
//      Paulinchen  2026-12-24: Created
//
//----------------------------------------------------------------

using System;
using System.Threading.Tasks;

namespace MGQParadox.ModFramework.Ui.Pictures;

/// <summary>
/// Works the rows of a large picture on several cores.
/// </summary>
internal static class PictureRows
{
    /// <summary>The rows a core works at a time.</summary>
    private const int BandRows = 16;

    /// <summary>The most cores, so the sound and the DLL's own threads keep theirs.</summary>
    private const int MostCores = 4;

    /// <summary>
    /// Works every row once, in bands of neighbouring rows.
    /// </summary>
    /// <param name="height">The rows.</param>
    /// <param name="work">Works the rows from the first up to but not including the second.</param>
    public static void Each(int height, Action<int, int> work)
    {
        int bands = (height + BandRows - 1) / BandRows;
        var cores = new ParallelOptions { MaxDegreeOfParallelism = Math.Clamp(Environment.ProcessorCount, 1, MostCores) };
        Parallel.For(0, bands, cores, band => work(band * BandRows, Math.Min((band + 1) * BandRows, height)));
    }
}
