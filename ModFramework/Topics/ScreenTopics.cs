//----------------------------------------------------------------
//  ScreenTopics.cs
//
//  Changelog:
//      Paulinchen  2026-12-21: Kept the window's place through the engine's resize_screen
//                            - Added the topics of a transition through a picture above 640x480
//                            - Told the canvas of Fullscreen++'s window at the window's real pixels, up to the largest size offered
//                            - Measured for Fullscreen++ in unscaled pixels once the game takes real pixels
//                            - Showed a canvas in a larger inside and answered the tick with a new follow too
//                            - Told the canvas of Fullscreen++'s window without a largest size where none is asked
//      Paulinchen  2026-12-03: Told the canvas of fullscreen without a cap
//      Paulinchen  2026-12-02: Answered the tick with the window's borders alone
//                            - Took the engine's fullscreen command for the framework's fullscreen and dropped Fullscreen++'s
//      Paulinchen  2026-11-18: Created
//
//----------------------------------------------------------------

using System;
using System.Linq;
using MGQParadox.ModFramework.Bridge;
using MGQParadox.ModFramework.Bridge.Ruby;
using MGQParadox.ModFramework.Runtime;
using MGQParadox.ModFramework.Screen;

namespace MGQParadox.ModFramework.Topics;

/// <summary>
/// The topics of the screen size: the engine's limit of 640x480, the game's window above it and the
/// framework's fullscreen.
/// Sizes are [width, height]. Where the game's window cannot be sized, as on JoiPlay, and where a
/// topic fails, it answers its "cannot" value: false, nil or [].
/// </summary>
internal static class ScreenTopics
{
    /// <summary>
    /// The topic that tells whether RGSS301.dll is loaded and holds the bytes the canvas topic
    /// needs, unchanged or changed by it; reads only. Request nil, answer true or false.
    /// </summary>
    public const string EngineTopic = "screen.engine";

    /// <summary>
    /// The topic that sets the engine's drawing areas to a canvas, lifting its 640x480 limit for a
    /// canvas above it, and has the engine paint in strips as wide, see <see cref="EnginePatch.SetCanvas"/>.
    /// Request [width, height], answer whether the engine takes the canvas.
    /// </summary>
    public const string CanvasTopic = "screen.canvas";

    /// <summary>
    /// The topic that lists the sizes whose framed window fits the work area of the window's
    /// monitor. Request [[width, height], ...], answer those that fit in their order.
    /// </summary>
    public const string FittingTopic = "screen.fitting";

    /// <summary>
    /// The topic that tells the canvas of fullscreen on the window's monitor. Request nil, answer
    /// [width, height] or nil when it is not above 640x480.
    /// </summary>
    public const string FullCanvasTopic = "screen.full_canvas";

    /// <summary>
    /// The topic that tells the canvas of Fullscreen++'s window at 640x480 at the window's real
    /// pixels, see <see cref="ScreenWindow.FollowCanvas"/>. Request [width, height] Fullscreen++
    /// asks for, then the largest canvas offered [width, height] or nothing for none; answer [canvas
    /// width, canvas height, inside width, inside height] or nil when it is not above 640x480.
    /// </summary>
    public const string FollowCanvasTopic = "screen.follow_canvas";

    /// <summary>
    /// The topic that takes the window over and sizes it for a canvas. Request [width, height,
    /// fullscreen, Fullscreen++'s black window or 0], then the inside's [width, height] where the
    /// engine stretches the canvas over a larger one; answer whether the window shows it.
    /// </summary>
    public const string ShowTopic = "screen.show";

    /// <summary>
    /// The topic that hands the window back to Fullscreen++ as its window at 640x480. Request nil,
    /// answer nil.
    /// </summary>
    public const string ReleaseTopic = "screen.release";

    /// <summary>
    /// The topic that keeps the window's place through the engine's resize_screen, see
    /// <see cref="ScreenWindow.Hold"/>. Request true before it, false after it, answer nil.
    /// </summary>
    public const string HoldTopic = "screen.hold";

    /// <summary>
    /// The topic the scripts call every 10 frames. Request whether the canvas follows Fullscreen++'s
    /// window, answer true where it should follow the window anew, the window's borders for
    /// Fullscreen++ as [width, height] where they changed, else nil.
    /// </summary>
    public const string TickTopic = "screen.tick";

    /// <summary>
    /// The topic that places the window as Fullscreen++ sizes it at 640x480. Request [width, height,
    /// [border width, border height]], answer whether it was placed.
    /// </summary>
    public const string PlusPlaceTopic = "screen.plus_place";

    /// <summary>
    /// The topic that measures the window's monitor for Fullscreen++, see
    /// <see cref="ScreenWindow.PlusMeasure"/>. Request nil, answer
    /// [area width, area height, work x, work y, work width, work height, [border width, border
    /// height] or nil] or nil without a monitor.
    /// </summary>
    public const string PlusMeasureTopic = "screen.plus_measure";

    /// <summary>
    /// The topic that tells whether Game.ini keeps the game in fullscreen. Request nil, answer true
    /// or false.
    /// </summary>
    public const string FullRememberedTopic = "screen.full_remembered";

    /// <summary>
    /// The topic that tells whether the engine's own fullscreen is on. Request nil, answer true or
    /// false.
    /// </summary>
    public const string EngineFullTopic = "screen.engine_full";

    /// <summary>
    /// The topic that has the engine's fullscreen command, by Alt+Enter or the key it is moved to,
    /// switch the framework's fullscreen from now on, each as an event of
    /// <see cref="EngineSwitchTopic"/>. Request nil, answer true.
    /// </summary>
    public const string TakeFullscreenTopic = "screen.take_fullscreen";

    /// <summary>
    /// The event that asks the scripts to switch the framework's fullscreen in place of the
    /// engine's. Payload nil.
    /// </summary>
    public const string EngineSwitchTopic = "screen.engine_switch";

    /// <summary>
    /// The topic that starts a transition through a picture above 640x480, see
    /// <see cref="ScreenWipe"/>. Request [the picture's object_id * 2, its width, its height, the
    /// frozen picture's width, its height], answer whether it started; nil ends one cut short.
    /// </summary>
    public const string WipeStartTopic = "screen.wipe_start";

    /// <summary>
    /// The topic that sets the frozen picture of a transition through a picture for a frame. Request
    /// [the frozen picture's object_id * 2, the frames done, the transition's frames, its softness],
    /// answer whether the frozen picture took it.
    /// </summary>
    public const string WipeTopic = "screen.wipe";

    /// <summary>The patch of the loaded engine.</summary>
    private static readonly EnginePatch Engine = new(new ProcessMemory(), Log.Write);

    /// <summary>
    /// Registers the topics on a context.
    /// </summary>
    /// <param name="context">The context the handshake opened.</param>
    public static void Register(BridgeContext context)
    {
        Add(context, EngineTopic, RubyBool.False, _ => Engine.Known());
        Add(context, CanvasTopic, RubyBool.False, request =>
        {
            ScreenSize canvas = SizeOf(request);
            return Engine.SetCanvas(canvas.Width, canvas.Height);
        });
        Add(context, FittingTopic, new RubyArray(), request =>
            new RubyArray(ScreenWindow.Fitting([.. request.AsArray().Select(SizeOf)]).Select(ValueOf)));
        Add(context, FullCanvasTopic, RubyNil.Value, _ => ScreenWindow.FullCanvas() is ScreenSize canvas ? ValueOf(canvas) : RubyNil.Value);
        Add(context, FollowCanvasTopic, RubyNil.Value, request =>
        {
            RubyArray values = request.AsArray();
            ScreenSize? largest = values.Count > 2 ? new ScreenSize(values[2].AsInt(), values[3].AsInt()) : null;
            return ScreenWindow.FollowCanvas(new ScreenSize(values[0].AsInt(), values[1].AsInt()), largest)
                is (ScreenSize canvas, ScreenSize inside)
                ? new RubyArray { canvas.Width, canvas.Height, inside.Width, inside.Height }
                : RubyNil.Value;
        });
        Add(context, ShowTopic, RubyBool.False, request =>
        {
            RubyArray values = request.AsArray();
            ScreenSize? inside = values.Count > 4 ? new ScreenSize(values[4].AsInt(), values[5].AsInt()) : null;
            return ScreenWindow.Show(new ScreenSize(values[0].AsInt(), values[1].AsInt()), values[2].AsBool(), (nint)values[3].AsLong(), inside);
        });
        Add(context, ReleaseTopic, RubyNil.Value, _ =>
        {
            ScreenWindow.Release();
            return RubyNil.Value;
        });
        Add(context, HoldTopic, RubyNil.Value, request =>
        {
            ScreenWindow.Hold(request.AsBool());
            return RubyNil.Value;
        });
        Add(context, TickTopic, RubyNil.Value, request => ScreenWindow.Tick(request.AsBool()) switch
        {
            (_, true) => RubyBool.True,
            (ScreenSize borders, _) => ValueOf(borders),
            _ => RubyNil.Value,
        });
        Add(context, PlusPlaceTopic, RubyBool.False, request =>
        {
            RubyArray values = request.AsArray();
            return ScreenWindow.PlusPlace(new ScreenSize(values[0].AsInt(), values[1].AsInt()), SizeOf(values[2]));
        });
        Add(context, PlusMeasureTopic, RubyNil.Value, _ => ScreenWindow.PlusMeasure() is (MonitorSeen found, var borders)
            ? new RubyArray
            {
                found.Area.Width, found.Area.Height, found.Work.X, found.Work.Y, found.Work.Width, found.Work.Height,
                borders is ScreenSize frame ? ValueOf(frame) : RubyNil.Value,
            }
            : RubyNil.Value);
        Add(context, FullRememberedTopic, RubyBool.False, _ => ScreenWindow.FullRemembered());
        Add(context, EngineFullTopic, RubyBool.False, _ => ScreenWindow.EngineFull());
        Add(context, WipeStartTopic, RubyBool.False, request =>
        {
            if (request.IsNil)
            {
                ScreenWipe.End();
                return RubyNil.Value;
            }

            RubyArray values = request.AsArray();
            return ScreenWipe.Start((nuint)(uint)values[0].AsLong(), new ScreenSize(values[1].AsInt(), values[2].AsInt()), new ScreenSize(values[3].AsInt(), values[4].AsInt()));
        });
        Add(context, WipeTopic, RubyBool.False, request =>
        {
            RubyArray values = request.AsArray();
            return ScreenWipe.Step((nuint)(uint)values[0].AsLong(), values[1].AsInt(), values[2].AsInt(), values[3].AsInt());
        });
        Add(context, TakeFullscreenTopic, RubyBool.False, _ =>
        {
            ScreenWindow.TakeFullscreen(() => context.Events.Post(EngineSwitchTopic, RubyNil.Value));
            return true;
        });
    }

    /// <summary>
    /// Registers a topic that answers its "cannot" value where the window cannot be sized and where
    /// it fails, which it logs.
    /// </summary>
    /// <remarks>
    /// The scripts take an error reply as a failure of the bridge, so a refusal of Windows answers
    /// the value that leaves the game as it is.
    /// </remarks>
    /// <param name="context">The context.</param>
    /// <param name="topic">The topic.</param>
    /// <param name="cannot">The value it answers where it cannot work.</param>
    /// <param name="work">What it does with the request.</param>
    private static void Add(BridgeContext context, string topic, RubyValue cannot, Func<RubyValue, RubyValue> work) =>
        context.Register(topic, (_, request) =>
        {
            if (!ScreenWindow.OnWindows)
            {
                return cannot;
            }

            try
            {
                return work(request);
            }
            catch (Exception ex)
            {
                Log.Write($"screen: {topic} failed and answered {cannot}: {ex.GetType().Name}: {ex.Message}");
                return cannot;
            }
        });

    /// <summary>
    /// Reads a size the scripts send.
    /// </summary>
    /// <param name="value">[width, height].</param>
    /// <returns>The size.</returns>
    private static ScreenSize SizeOf(RubyValue value)
    {
        RubyArray size = value.AsArray();
        return new ScreenSize(size[0].AsInt(), size[1].AsInt());
    }

    /// <summary>
    /// Writes a size for the scripts.
    /// </summary>
    /// <param name="size">The size.</param>
    /// <returns>[width, height].</returns>
    private static RubyArray ValueOf(ScreenSize size) => [size.Width, size.Height];
}
