<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Your mod](README.md#your-mod)
<!-- /nav -->

# Screen

The player picks the game's size in *Options → Mods*: *Resolution* draws the game at 640x480 up to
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
  included, draws at the largest 4:3 size of the monitor up to 1280x960, and `Screen.factor` is
  that size's height over 480, while `Screen.size` keeps the window's size.
- `Screen.factor` tells how much bigger the game draws than 640x480, such as 1.5 at 960x720, and
  `Screen.ui_factor` how much bigger the windows draw: the factor times a half at *Small* and
  three quarters at *Medium*.
- Windows of the framework's parts lie in the UI's screen, larger at *Small* and *Medium*: place
  them with the parts' own placement, never by `Graphics.width` read outside a component.
- A mod that reads the screen's pixels directly, or draws with a library of its own into the
  game's pictures, may not work above 640x480.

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

← [Hooks](hooks.md) · [All components](README.md) · [Window](window.md) →
<!-- /nav -->
