<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Your mod](README.md#your-mod)
<!-- /nav -->

# Pictures

The framework greys what a part that takes no input draws by itself: its colors, icons, faces and
pictures. `UI::Pictures.grey` greys a picture your mod draws on its own the same way, such as a
badge it keeps for a closed shop. The framework's DLL works the picture's pixels in one pass where
the game keeps them, so a picture greys in well under a millisecond, where a script that reads and
writes each pixel takes milliseconds for a single icon.

## Examples

### A badge greyed while the shop is closed

```ruby
module Camp_Shop
  UI = Mod_Framework::UI

  # The back of the window the badge lies on.
  BACK = Color.new(32, 32, 40)

  # Draws the shop's badge from an icon of the game's iconset, greyed while the shop is closed.
  def self.badge(open)
    badge = Bitmap.new(UI::ICON_SIZE, UI::ICON_SIZE)
    badge.blt(0, 0, Cache.system("Iconset"), UI.icon_rect(270))
    UI::Pictures.grey(badge, BACK) unless open
    badge
  end
end
```

- `UI::Pictures.grey(bitmap, back)` greys `bitmap` in place: each pixel turns to its grey, moved
  halfway toward the grey of `back`, the window's back it lies on, and keeps its alpha; a pixel
  that is wholly see-through stays as it is. It answers whether it greyed: `false` for a disposed
  picture and without the framework's DLL, which leaves the picture as it was.
- Grey a copy, never a picture the game's `Cache` shares, such as `Cache.system("Iconset")`, or
  every window that draws from it greys too.
- Above 640x480 the framework draws a picture your mod made larger than its size; `grey` then greys
  each of the game's pixels as `get_pixel` reads it and `set_pixel` writes it, as a script would.
- On JoiPlay the engine keeps its pixels where the DLL cannot find them, so `grey` reads them with
  the engine's `get_pixel`, greys them in one call of the DLL and writes them back with
  `set_pixel`: a script's call per pixel, as before.

### The pixels from a DLL of your own

A mod with a DLL of its own reads and writes a picture's pixels through the framework's DLL
instead of a reader of its own: `mf_picture_pixels(bitmap, width, height, written)` of
`ModFramework.dll` (stdcall, four 32-bit numbers) answers the address of the first pixel, or 0.

- `bitmap` is the picture's `object_id * 2`, as your scripts hand it to your DLL; `width` and
  `height` are the pixels it holds, `bitmap.mf_native_width` and `mf_native_height` where the
  framework draws it larger; `written` is 1 when your DLL writes to them, else 0.
- The engine paints a picture whose `object_id` a script asked for also while it is empty, since a DLL
  may draw on it at any time; every other empty picture on a sprite or a plane costs no time.
- The pixels are 4 bytes each, blue, green, red and alpha, the rows from the bottom up.
- It answers 0 on JoiPlay, for a disposed picture and when the memory may not be read, or written
  where asked; every step on the way is checked before it is read.
- The address holds while the picture lives and keeps its size; ask again after the game may have
  freed it.

<!-- nav -->
---

← [Screen](screen.md) · [All components](README.md) · [Loading](loading.md) →
<!-- /nav -->
