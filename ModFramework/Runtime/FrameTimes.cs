//----------------------------------------------------------------
//  FrameTimes.cs
//
//  Changelog:
//      Paulinchen  2026-12-09: Created
//
//----------------------------------------------------------------

using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using System.Text;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;

namespace MGQParadox.ModFramework.Runtime;

/// <summary>
/// Sums where the game's ticks spend their time and writes one line of it to the log every
/// <see cref="WindowSeconds"/>: the update between two Graphics.update calls, the time inside the
/// game's Graphics.update, Ruby's collections and the time of each mod's hooks on the methods the
/// game calls once a tick.
/// </summary>
/// <remarks>
/// The scripts only tell who runs from now on (mf_time_owner) and when the game's Graphics.update
/// starts (mf_time_frame), so their side makes no text and no list per tick; every number is kept
/// here in buffers made once.
/// </remarks>
public sealed class FrameTimes
{
    /// <summary>
    /// The account of the code outside every timed hook: the game's own and what mods wrap without
    /// the framework's hooks; FrameTimes::OTHER in the scripts.
    /// </summary>
    public const int Other = 0;

    /// <summary>
    /// The account of the game's own Graphics.update; FrameTimes::ENGINE in the scripts.
    /// </summary>
    public const int Engine = 1;

    /// <summary>
    /// The most ids of accounts and scenes; a higher id counts as <see cref="Other"/>.
    /// </summary>
    public const int MostIds = 256;

    /// <summary>
    /// The most ticks of a line whose times are kept for the percentiles; more are still counted.
    /// </summary>
    public const int MostTicks = 1024;

    /// <summary>
    /// The seconds between two lines.
    /// </summary>
    public const double WindowSeconds = 5.0;

    /// <summary>
    /// The most owners a line names, the ones that took the most time.
    /// </summary>
    public const int NamedOwners = 5;

    /// <summary>
    /// The most maps a line names.
    /// </summary>
    public const int NamedMaps = 4;

    /// <summary>
    /// The topic that names the accounts and scenes: an Array of [id, name] pairs.
    /// </summary>
    public const string NamesTopic = "times.names";

    /// <summary>
    /// The percentile a line tells beside the median and the worst.
    /// </summary>
    private const double HighShare = 0.95;

    /// <summary>
    /// The milliseconds under which the game's Graphics.update showed no frame: the engine skips the
    /// drawing of a tick it falls behind on and returns at once.
    /// </summary>
    private const double SkippedMs = 2.0;

    /// <summary>
    /// The sums of the game, written into the framework's log.
    /// </summary>
    private static readonly FrameTimes Live = new(Stopwatch.Frequency, Log.Write);

    /// <summary>
    /// The clock's ticks a second.
    /// </summary>
    private readonly long _frequency;

    /// <summary>
    /// Where the lines go.
    /// </summary>
    private readonly Action<string> _write;

    /// <summary>
    /// The clock ticks each account took since the line began, by account.
    /// </summary>
    private readonly long[] _spent = new long[MostIds];

    /// <summary>
    /// The names of the accounts and scenes by id; null for an id not named yet.
    /// </summary>
    private readonly string?[] _names = new string?[MostIds];

    /// <summary>
    /// The ticks of each scene since the line began, by the scene's id.
    /// </summary>
    private readonly int[] _sceneTicks = new int[MostIds];

    /// <summary>
    /// The update of each tick kept, in clock ticks.
    /// </summary>
    private readonly long[] _updates = new long[MostTicks];

    /// <summary>
    /// The time inside Graphics.update of each tick kept, in clock ticks.
    /// </summary>
    private readonly long[] _draws = new long[MostTicks];

    /// <summary>
    /// Whether Ruby collected since the Graphics.update before each tick kept started: in that
    /// Graphics.update or in the tick's update.
    /// </summary>
    private readonly bool[] _collected = new bool[MostTicks];

    /// <summary>
    /// Room to sort the times of the ticks kept for their percentiles.
    /// </summary>
    private readonly long[] _sorted = new long[MostTicks];

    /// <summary>
    /// The maps of the line, in the order they were first seen.
    /// </summary>
    private readonly int[] _maps = new int[NamedMaps];

    /// <summary>
    /// The account that runs now.
    /// </summary>
    private int _current = Other;

    /// <summary>
    /// When the account that runs now started, on the clock.
    /// </summary>
    private long _since;

    /// <summary>
    /// When the last Graphics.update ended, on the clock; -1 before the first.
    /// </summary>
    private long _updateFrom = -1;

    /// <summary>
    /// When the running Graphics.update started, on the clock.
    /// </summary>
    private long _drawFrom;

    /// <summary>
    /// Whether a Graphics.update started that no other account ended yet, so a hook that runs inside
    /// the game's Graphics.update and gives it back ends no second tick.
    /// </summary>
    private bool _drawing;

    /// <summary>
    /// The update of the running tick, in clock ticks.
    /// </summary>
    private long _update;

    /// <summary>
    /// When the line began, on the clock.
    /// </summary>
    private long _lineFrom;

    /// <summary>
    /// The ticks since the line began.
    /// </summary>
    private int _ticks;

    /// <summary>
    /// Ruby's collections since the line began.
    /// </summary>
    private int _collections;

    /// <summary>
    /// Ruby's count of collections as the last Graphics.update started; -1 before the first.
    /// </summary>
    private int _collectionCount = -1;

    /// <summary>
    /// Whether Ruby collected since the Graphics.update before the running tick started.
    /// </summary>
    private bool _collecting;

    /// <summary>
    /// The scene of the running tick.
    /// </summary>
    private int _scene;

    /// <summary>
    /// The maps of the line kept in <see cref="_maps"/>.
    /// </summary>
    private int _mapCount;

    /// <summary>
    /// Makes empty sums.
    /// </summary>
    /// <param name="frequency">The clock's ticks a second.</param>
    /// <param name="write">Where the lines go.</param>
    internal FrameTimes(long frequency, Action<string> write)
    {
        _frequency = frequency;
        _write = write;
    }

    /// <summary>
    /// Registers the topic that names the accounts and scenes.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        ArgumentNullException.ThrowIfNull(context);
        context.Register(NamesTopic, (_, request) =>
        {
            Live.Name(request.AsArray());
            return null;
        });
    }

    /// <summary>
    /// Lets an account run from now on (mf_time_owner, 'l').
    /// </summary>
    /// <param name="account">The account, such as a mod's id or <see cref="Other"/>.</param>
    /// <returns>Always 0.</returns>
    [UnmanagedCallersOnly(EntryPoint = "mf_time_owner", CallConvs = [typeof(CallConvStdcall)])]
    public static int OwnerExport(int account)
    {
        try
        {
            Live.Owner(account, Stopwatch.GetTimestamp());
        }
        catch (Exception e)
        {
            ExportFaults.Note("mf_time_owner", e);
        }

        return 0;
    }

    /// <summary>
    /// Notes that the game's Graphics.update starts, which ends the tick's update (mf_time_frame, 'lll').
    /// </summary>
    /// <param name="collections">Ruby's count of collections, GC.count.</param>
    /// <param name="map">The map's id, 0 for none.</param>
    /// <param name="scene">The scene's id, named through <see cref="NamesTopic"/>.</param>
    /// <returns>Always 0.</returns>
    [UnmanagedCallersOnly(EntryPoint = "mf_time_frame", CallConvs = [typeof(CallConvStdcall)])]
    public static int FrameExport(int collections, int map, int scene)
    {
        try
        {
            Live.Frame(collections, map, scene, Stopwatch.GetTimestamp());
        }
        catch (Exception e)
        {
            ExportFaults.Note("mf_time_frame", e);
        }

        return 0;
    }

    /// <summary>
    /// Names accounts and scenes.
    /// </summary>
    /// <param name="pairs">Each [id, name].</param>
    internal void Name(RubyArray pairs)
    {
        foreach (RubyValue entry in pairs)
        {
            RubyArray pair = entry.AsArray();
            int id = pair[0].AsInt();
            if (id is >= 0 and < MostIds)
            {
                _names[id] = pair[1].AsText();
            }
        }
    }

    /// <summary>
    /// Lets an account run from now on; leaving <see cref="Engine"/> ends the tick.
    /// </summary>
    /// <param name="account">The account.</param>
    /// <param name="now">The clock now.</param>
    internal void Owner(int account, long now)
    {
        account = account is >= 0 and < MostIds ? account : Other;
        Charge(now);
        if (_drawing && account != Engine)
        {
            _drawing = false;
            EndTick(now);
        }

        _current = account;
    }

    /// <summary>
    /// Notes that the game's Graphics.update starts, which <see cref="Engine"/> runs until another
    /// account takes over.
    /// </summary>
    /// <param name="collections">Ruby's count of collections.</param>
    /// <param name="map">The map's id.</param>
    /// <param name="scene">The scene's id.</param>
    /// <param name="now">The clock now.</param>
    internal void Frame(int collections, int map, int scene, long now)
    {
        Charge(now);
        _update = _updateFrom < 0 ? 0 : now - _updateFrom;
        _drawFrom = now;
        _drawing = true;
        _current = Engine;
        _collecting = _collectionCount >= 0 && collections != _collectionCount;
        _collections += _collecting ? Math.Max(1, collections - _collectionCount) : 0;
        _collectionCount = collections;
        _scene = scene is >= 0 and < MostIds ? scene : Other;
        NoteMap(map);
    }

    /// <summary>
    /// Adds the time since the last change to the account that ran.
    /// </summary>
    /// <param name="now">The clock now.</param>
    private void Charge(long now)
    {
        _spent[_current] += now - _since;
        _since = now;
    }

    /// <summary>
    /// Keeps a tick as Graphics.update ends, and writes the line once it is due; the first tick only
    /// starts the line.
    /// </summary>
    /// <param name="now">The clock now.</param>
    private void EndTick(long now)
    {
        if (_updateFrom < 0)
        {
            _updateFrom = now;
            StartLine(now);
            return;
        }

        if (_ticks < MostTicks)
        {
            _updates[_ticks] = _update;
            _draws[_ticks] = now - _drawFrom;
            _collected[_ticks] = _collecting;
        }

        _ticks++;
        _sceneTicks[_scene]++;
        _updateFrom = now;
        if (now - _lineFrom >= WindowSeconds * _frequency)
        {
            _write(Describe(now));
            StartLine(now);
        }
    }

    /// <summary>
    /// Starts the sums of a line.
    /// </summary>
    /// <param name="now">The clock now.</param>
    private void StartLine(long now)
    {
        Array.Clear(_spent);
        Array.Clear(_sceneTicks);
        _lineFrom = now;
        _ticks = 0;
        _collections = 0;
        _mapCount = 0;
    }

    /// <summary>
    /// Keeps a map of the line, the first <see cref="NamedMaps"/> only.
    /// </summary>
    /// <param name="map">The map's id.</param>
    private void NoteMap(int map)
    {
        if (_mapCount > 0 && _maps[_mapCount - 1] == map)
        {
            return;
        }

        if (Array.IndexOf(_maps, map, 0, _mapCount) < 0 && _mapCount < NamedMaps)
        {
            _maps[_mapCount++] = map;
        }
    }

    /// <summary>
    /// Describes the sums of the line.
    /// </summary>
    /// <param name="now">The clock now.</param>
    /// <returns>Such as "Frame times over 5.0 s on Scene_Map, map 7: 299 ticks, 59.8 a second; ...".</returns>
    private string Describe(long now)
    {
        int kept = Math.Min(_ticks, MostTicks);
        double seconds = (double)(now - _lineFrom) / _frequency;
        var line = new StringBuilder();
        line.Append(CultureInfo.InvariantCulture, $"Frame times over {seconds:0.0} s on {Scenes()}{Maps()}: {_ticks} ticks, {_ticks / seconds:0.0} a second, {Skipped(kept)} not drawn; ");
        line.Append(CultureInfo.InvariantCulture, $"update {Spread(_updates, kept)}; Graphics.update {Spread(_draws, kept)}; ");
        line.Append(Collections(kept));
        line.Append(CultureInfo.InvariantCulture, $"; each tick on average: {Owners()}other code {Milliseconds(_spent[Other] / (double)_ticks):0.00} ms");
        return line.ToString();
    }

    /// <summary>
    /// Names the scenes of the line, with their ticks when there were several.
    /// </summary>
    /// <returns>Such as "Scene_Map" or "Scene_Map 200 ticks, Scene_Menu 99 ticks".</returns>
    private string Scenes()
    {
        var scenes = new List<int>();
        for (int id = 0; id < MostIds; id++)
        {
            if (_sceneTicks[id] > 0)
            {
                scenes.Add(id);
            }
        }

        if (scenes.Count == 1)
        {
            return NameOf(scenes[0]);
        }

        scenes.Sort((one, other) => _sceneTicks[other].CompareTo(_sceneTicks[one]));
        return string.Join(", ", scenes.ConvertAll(id => string.Create(CultureInfo.InvariantCulture, $"{NameOf(id)} {_sceneTicks[id]} ticks")));
    }

    /// <summary>
    /// Names the maps of the line.
    /// </summary>
    /// <returns>Such as ", map 7" or ", maps 7, 12"; empty without a map.</returns>
    private string Maps()
    {
        var maps = new List<string>();
        for (int index = 0; index < _mapCount; index++)
        {
            if (_maps[index] > 0)
            {
                maps.Add(_maps[index].ToString(CultureInfo.InvariantCulture));
            }
        }

        return maps.Count switch
        {
            0 => "",
            1 => $", map {maps[0]}",
            _ => $", maps {string.Join(", ", maps)}",
        };
    }

    /// <summary>
    /// Tells the median, the average, the 95th percentile and the worst of the times kept.
    /// </summary>
    /// <param name="times">The times in clock ticks.</param>
    /// <param name="kept">How many are kept.</param>
    /// <returns>Such as "12.10 ms median, 12.50 average, 15.00 at the 95th percentile, 31.20 worst".</returns>
    private string Spread(long[] times, int kept)
    {
        if (kept == 0)
        {
            return "none";
        }

        SortKept(times, kept);
        long sum = 0;
        for (int index = 0; index < kept; index++)
        {
            sum += _sorted[index];
        }

        return string.Create(
            CultureInfo.InvariantCulture,
            $"{Milliseconds(Percentile(0.5, kept)):0.00} ms median, {Milliseconds(sum / (double)kept):0.00} average, {Milliseconds(Percentile(HighShare, kept)):0.00} at the 95th percentile, {Milliseconds(_sorted[kept - 1]):0.00} worst");
    }

    /// <summary>
    /// Counts the ticks kept whose Graphics.update returned within <see cref="SkippedMs"/>.
    /// </summary>
    /// <param name="kept">How many ticks are kept.</param>
    /// <returns>The ticks.</returns>
    private int Skipped(int kept)
    {
        int skipped = 0;
        for (int index = 0; index < kept; index++)
        {
            skipped += Milliseconds(_draws[index]) < SkippedMs ? 1 : 0;
        }

        return skipped;
    }

    /// <summary>
    /// Tells the median of the times kept.
    /// </summary>
    /// <param name="times">The times in clock ticks.</param>
    /// <param name="kept">How many are kept.</param>
    /// <returns>The median in clock ticks, 0 for none.</returns>
    private long Median(long[] times, int kept)
    {
        if (kept == 0)
        {
            return 0;
        }

        SortKept(times, kept);
        return Percentile(0.5, kept);
    }

    /// <summary>
    /// Sorts a copy of the times kept into the room for sorting.
    /// </summary>
    /// <param name="times">The times in clock ticks.</param>
    /// <param name="kept">How many are kept.</param>
    private void SortKept(long[] times, int kept)
    {
        Array.Copy(times, _sorted, kept);
        Array.Sort(_sorted, 0, kept);
    }

    /// <summary>
    /// Tells a percentile of the sorted times by the nearest rank.
    /// </summary>
    /// <param name="share">The share, such as 0.95.</param>
    /// <param name="kept">How many are sorted.</param>
    /// <returns>The time in clock ticks.</returns>
    private long Percentile(double share, int kept) => _sorted[Math.Clamp((int)Math.Ceiling(share * kept) - 1, 0, kept - 1)];

    /// <summary>
    /// Tells Ruby's collections of the line and about how long they stopped the game: the time from
    /// the start of the Graphics.update before the tick a collection was seen in to the end of that
    /// tick's update, less the medians of both.
    /// </summary>
    /// <remarks>
    /// The game's scripts inside Graphics.update make objects too, so a collection falls in either
    /// part. GC::Profiler counts the whole process's processor time in steps of 15.6 ms, so the
    /// ticks' own times are the closer measure.
    /// </remarks>
    /// <param name="kept">How many ticks are kept.</param>
    /// <returns>Such as "1 Ruby collection, about 95 ms" or "no Ruby collection".</returns>
    private string Collections(int kept)
    {
        if (_collections == 0)
        {
            return "no Ruby collection";
        }

        long update = Median(_updates, kept);
        long draw = Median(_draws, kept);
        long stopped = 0;
        for (int index = 0; index < kept; index++)
        {
            long drawBefore = index > 0 ? _draws[index - 1] : draw;
            stopped += _collected[index] ? Math.Max(0, drawBefore + _updates[index] - draw - update) : 0;
        }

        return string.Create(CultureInfo.InvariantCulture, $"{_collections} Ruby collection{(_collections == 1 ? "" : "s")}, about {Milliseconds(stopped):0} ms");
    }

    /// <summary>
    /// Names the owners of the line by the time they took, the most first.
    /// </summary>
    /// <returns>Such as "Mod Framework 1.32 ms, Weather 2.71 ms, " ; empty when none took time.</returns>
    private string Owners()
    {
        var owners = new List<int>();
        for (int id = Engine + 1; id < MostIds; id++)
        {
            if (_spent[id] > 0)
            {
                owners.Add(id);
            }
        }

        owners.Sort((one, other) => _spent[other].CompareTo(_spent[one]));
        var named = new StringBuilder();
        long rest = 0;
        for (int index = 0; index < owners.Count; index++)
        {
            if (index < NamedOwners)
            {
                named.Append(CultureInfo.InvariantCulture, $"{NameOf(owners[index])} {Milliseconds(_spent[owners[index]] / (double)_ticks):0.00} ms, ");
            }
            else
            {
                rest += _spent[owners[index]];
            }
        }

        if (owners.Count > NamedOwners)
        {
            named.Append(CultureInfo.InvariantCulture, $"{owners.Count - NamedOwners} more {Milliseconds(rest / (double)_ticks):0.00} ms, ");
        }

        return named.ToString();
    }

    /// <summary>
    /// Names an account or a scene.
    /// </summary>
    /// <param name="id">The id.</param>
    /// <returns>Its name, or "#id" when none came.</returns>
    private string NameOf(int id) => _names[id] ?? string.Create(CultureInfo.InvariantCulture, $"#{id}");

    /// <summary>
    /// Turns clock ticks into milliseconds.
    /// </summary>
    /// <param name="ticks">The clock ticks.</param>
    /// <returns>The milliseconds.</returns>
    private double Milliseconds(double ticks) => ticks * 1000.0 / _frequency;
}
