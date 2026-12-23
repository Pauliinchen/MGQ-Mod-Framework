<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Your mod](README.md#your-mod)
<!-- /nav -->

# Screen

The player picks the game's size on the *Display* tab of *Settings*: *Resolution* draws the game at 640x480 up to
1280x960, and *UI Size* draws every window smaller in a screen as much larger. Your mod keeps
working in 640x480: `Graphics.width` and `height`, a sprite's place, a bitmap's size and every
window answer the game's pixels, and the framework draws them at the real size, text sharp.
`Mod_Framework::Screen` tells the size and runs your blocks when it changes;
`Mod_Framework::MapZoom` turns the mouse wheel's map zoom off on your maps.

## Examples

### The size changed

A part of the framework draws itself anew at the new size by itself. Pictures your mod made and
keeps, such as a map overlay drawn once, are made anew in an `on_change` block:

```ruby
module Camp_Overlay
  # Writes a line into the framework's log.
  def self.log(message)
    Mod_Framework.log("Camp Overlay: #{message}")
  end

  # Forgets the overlay drawn at the old size, so the next frame draws it anew.
  def self.forget
    @overlay.dispose if @overlay && !@overlay.disposed?
    @overlay = nil
  end

  Mod_Framework::Screen.on_change("Camp Overlay", Camp_Overlay) do
    Camp_Overlay.forget
    Camp_Overlay.log("drew anew at #{Mod_Framework::Screen.size}, UI Size #{Mod_Framework::Screen.ui_size}")
  end
end
```

- `Screen.on_change(tag, log) { }` runs the block after every change of *Resolution* or *UI Size*,
  once the framework drew its own parts anew. A second block with the same tag replaces the
  first; `log` is where a failing block is logged, such as your mod's module.
- `Screen.size` tells the size of the game's window, such as `"960x720"`; `Screen.ui_size` tells
  *Small*, *Medium* or *Large*.
- The blocks run as fullscreen goes on or off too: fullscreen, at every *Resolution* and 640x480
  included, draws at the largest 4:3 size of the monitor, such as 1920x1440 on a 2560x1440
  monitor, and `Screen.factor` is
  that size's height over 480, while `Screen.size` keeps the window's size.
- `Screen.factor` tells how much bigger the game draws than 640x480, such as 1.5 at 960x720, and
  `Screen.ui_factor` how much bigger the windows draw: the factor times a half at *Small* and
  three quarters at *Medium*.
- Windows of the framework's parts lie in the UI's screen, larger at *Small* and *Medium*: place
  them with the parts' own placement, never by `Graphics.width` read outside a component.
- `Screen::Layer.share` tells the share the framework's UI draws at, `Screen::Layer.game_share` the
  share the game's own screens draw at, see [Scale to fit](#scale-to-fit).
- At *Resolution* 640x480 with *HD Text* on, the game draws at the real size of a window that
  **F6** or the monitor's scaling made bigger, up to 1280x960, which a bigger window shows
  enlarged, so `Screen.factor` is above 1 there too, at most 2, while `Screen.size` stays
  `"640x480"`. With *HD Text Limit* *Window* it draws at the window's whole real size, so
  `Screen.factor` can pass 2 and need not be a whole number, as in fullscreen. With *HD Text*
  off, the windows' contents and the framework's texts and icons keep 640x480's pixels at every
  size and are enlarged with the rest.
- A picture of pixel art your mod loads, such as an icon sheet of its own, enlarges as pixel art
  once marked with `bitmap.mf_sharp!`, as the game's iconset does: by whole pixels at every size,
  each pixel taking its nearest. Each part drawn bigger is copied once per size and kept, up to
  8 MB of copies.
- With *HD Text* off, a bitmap a script makes with `Bitmap.new` and sets as a window's `contents`
  is copied into one at 640x480's pixels and freed: draw through `contents` after setting it.
- A mod that reads the screen's pixels directly, or draws with a library of its own into the
  game's pictures, may not work above 640x480.

### Screen transitions

The engine's `Graphics.freeze` and `Graphics.transition`, such as a battle start's burst, work only
inside 640x480 pixels. Above 640x480 the framework runs them itself over the whole canvas, as it
draws the screen's brightness and fades: `freeze` keeps a picture of the screen in a sprite over
everything, and `transition` fades it out, or wipes it away through its picture stretched over the
canvas, the darkest pixels first. A mod calls both as always. A mod that draws over the game's
frames itself, such as one that lights the screen, keeps out of such a transition:

```ruby
module Night_Glow
  # Lights the frame unless the framework shows a frozen picture of the screen, which is lit already.
  def self.light_frame?
    !Mod_Framework::Screen::Transition.frozen?
  end

  # Tells whether a transition about to run is the framework's, which blends itself.
  def self.framework_blends?
    Mod_Framework::Screen::Transition.own?
  end
end
```

- `Screen::Transition.own?` tells whether the framework freezes the screen and runs its
  transitions now: at every size above 640x480, fullscreen included. At 640x480 the engine runs
  its own.
- `Screen::Transition.frozen?` is true from a `Graphics.freeze` the framework took until its
  transition ended; a transition without a freeze fades in from black. `Screen::Transition.picture`
  is the frozen picture then, a bitmap of the canvas' real pixels: a mod may draw into it right
  after the freeze, such as its own look of that frame, and the transition takes that picture away.
  Where no picture of the screen could be taken, it is one black pixel zoomed over the canvas.
- `Screen::Transition.running?` is true while the framework draws a transition or a fade, whose
  frames run without the game's input: the fullscreen and window size keybinds and the buttons'
  keybinds do nothing then, and a size change waits until it ended.
- `Graphics.snap_to_bitmap` leaves the frozen picture out, as the engine's leaves its frozen screen
  out.

### Scale to fit

The screens the framework draws in place of the game's, such as the menu, Item and the Equipment
Window, keep the game's full layout at every size. Where the UI's screen at the *UI Size* picked
would not hold the largest of them whole, as at *Large*, whose screen is the game's 640x480, all of
the framework's UI draws at the largest share that holds it: one share for every window at a
*Resolution* and *UI Size*, so text has the same size in each. Mods declare their window's largest
size with `size:` of [Redraw scene](redraw_scene.md#a-window-that-fits-every-screen) and
[Replace scene](replace_scene.md).

- Texts draw at their real pixels in a font of the size they show at, so they stay sharp. Below the
  game's font sizes, such as at 640x480, each letter stays whole: a font smaller than the framework's
  normal text (`:normal`) takes the size times the share, rounded, so 12 px text draws at
  11 px at 640x480; normal text and larger take that size or the size below whose letters are no
  wider than the game's times the share. A text too wide for its box steps down further.
- At 640x480 the framework draws its UI this way too; the game's own screens, its messages and its
  battles keep their size.
- Under *New Look* the menu screens, the battle, Poker, Slot and the novel run as on the game's
  640x480 screen, so their windows keep the game's sizes and places to one another; the framework
  draws them at the shared scale (see [Game windows](game_windows.md)), the menu screens in one
  window each, the battle's windows in that screen laid at the bottom middle of its own, while the
  art keeps the resolution's size. Under *Old Look* their windows spread over the *UI Size*'s
  screen as before. The pointer, moving a window with Alt, the places it keeps, `cover:` and the
  dialogs over it work as everywhere.
- A menu screen already open keeps its share until it closes; the title and the map open anew at
  the new size and share once the window the change was picked in closed. The share changes with the
  *Resolution* and *UI Size*, never while playing.
- Where the framework cannot scale, on JoiPlay, with an engine file it cannot change or without its
  DLL, a screen whose declared size is larger than 640x480 stays the game's own; the others are
  drawn by the framework.

### Map zoom

The wheel zooms every map from 50% to 200%. A map whose look a zoom breaks, such as one drawn
as a single picture, turns it off:

```ruby
module Camp_Zoom
  # The camp's map, a single picture of the screen's size.
  CAMP_MAP = 3

  Mod_Framework::MapZoom.allow(CAMP_MAP, false)
end
```

- `MapZoom.allow(map_id, false)` turns the wheel's zoom off on a map, and a map shown zoomed goes
  back to 100%; `MapZoom.allow(map_id)` turns it on again. `MapZoom.allowed?(map_id)` tells
  whether the wheel zooms it now: never on JoiPlay, without the framework's DLL, or where the
  engine file is one the framework cannot change.
- `MapZoom.zoom` tells the map's zoom now: 1 at 100%, 0.5 to 2.
- The wheel zooms while the pointer lies on the map, on no window, and no event runs; a list under
  the pointer keeps the wheel. Each map entry and each loaded save starts at 100%, and a save keeps
  the view of 100%.
- The map's tiles, characters, balloons, animations, weather and parallax zoom; pictures, messages
  and windows keep their size. A map smaller than the view shows in its middle.
- What a part places on the map, such as a [marker](marker.md), a [bubble](bubble.md) or a root
  that follows a character, follows the zoom, and a click on a map character reaches it at every
  zoom.

<!-- nav -->
---

← [Hooks](hooks.md) · [All components](README.md) · [Pictures](pictures.md) →
<!-- /nav -->
