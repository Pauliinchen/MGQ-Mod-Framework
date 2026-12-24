<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Roots](README.md#roots)
<!-- /nav -->

# Dialog

`dialog` is a window over whatever opened it, such as a choice over your mod's window. The windows
under it keep their look but take no input while it is open, and it closes with the window that
opened it.

## Examples

### Over the window that opened it

<!-- example: dialog-over -->
```ruby
dialog "Give gold", width: 300 do
  text "Give 100 gold to Alice?"
  stack row: true, justify: :end do
    button "No", on_click: :close
    button "Give", variant: :filled, on_click: -> { give; close }
  end
end
```
![A dialog over a window](images/dialog-over.gif)

### In a corner

<!-- example: dialog-corner -->
```ruby
dialog "Saved", anchor: :bottom_right do
  text "Your options are saved."
end
```
![A dialog in the bottom right corner](images/dialog-corner.png)

### Beside a place on the screen

```ruby
bar_x, bar_y, _width, bar_height = UI.place(:camp_bar)
dialog "Slot 3", beside: [bar_x + 64, bar_y, 32, bar_height], side: :top, start: true do
  list skills, on_submit: ->(skill) { put_in_slot(3, skill) }
end
```

`beside:` takes a place `[x, y, width, height]` as well as another window's `#id` or a game
window's class name, such as the place of a bar your mod docks, which `UI.place` tells. Here the
list of slot 3 opens above the bar, its left at the slot's left. `side:` names the side it opens
on; where that side has no room it opens on the other one, and it always stays on the screen.
`start: true` lines it up with the place's left, or its top beside it, instead of its middle. A
place given anew as the dialog renders moves it there, so a dialog whose place follows a state
moves with that state.

### Standing in for its window

With `cover: true` a dialog takes the place of the window whose handler opened it and hides that
window until it closes, so a dialog as large as its window does not show it through, as the
Equipment Window's item dialog does over its window. Given a game window or its class
name, such as `cover: "Window_Config"`, it lies exactly over that game window instead, as a
[window](window.md#over-a-part-of-another-window-in-its-place) does.

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: dialog -->
A window over whatever opened it; the windows under it keep their look but take no input while it is open.

Written `dialog title, ...` with a `do ... end` block of markup.
Opened by `UI.open`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `at:` | [x, y] |  | yes | an exact spot [x, y] on the screen instead of its zone, rarely needed; a lambda is read every frame, and it jumps to a new spot the frame the answer changes |
| `movable:` | true, false | `true` |  | false keeps the player from moving it with Alt |
| `save_place:` | true, false | `true` |  | false keeps the place the player moved it to only until it opens again, never in the settings, such as a box that finds its own place for each line |
| `shown_in:` | scene classes or patterns of their names |  |  | the only scenes it shows in; elsewhere it fades out without closing and keeps its place |
| `place_name:` | a text |  |  | the name the player sees for its stored place |
| `if:` | a lambda answering true or why not, or :map_free |  |  | asked every frame; anything but true closes it, the answer its reason |
| `z:` | a whole number |  |  | which root lies above which within the band of its layer, 0 by default |
| `anchor:` | `:top_left`, `:top`, `:top_right`, `:left`, `:center`, `:right`, `:bottom_left`, `:bottom`, `:bottom_right` | `:center` |  | the zone of the screen it sits in; a dialog without one sits over the window that opened it |
| `dock:` | `:left`, `:right`, `:top`, `:bottom` |  |  | the edge of the screen it takes the whole length of, such as a full-height side window |
| `beside:` | a selector, such as "#gear_compare_score", a game window's class name, such as "Window_Gold", a place [x, y, width, height] on the screen, or a map character, such as an event |  |  | what it sits next to: a game window's class name, another window's #id, a place on the screen, such as a bar of your mod's by UI.place(:camp_bar)[0, 4], or a map character, such as an event, whose sprite it follows as the map scrolls, hidden while the sprite does not show and closed once the character left the map; a place given anew as it renders moves it there |
| `side:` | `:top`, `:bottom`, `:left`, `:right`, `:over` | `:right` |  | the side of beside: it sits on, the other side where that has no room; :over centers it on what it sits next to, such as a window drawn in the place of a game window |
| `start:` | true, false | `false` |  | with beside:, lines it up with the left or the top of what it sits next to instead of its middle |
| `hotkey:` | the name of a keybind of Mod_Framework::Hotkeys |  |  | a keybind of Mod_Framework::Hotkeys that closes it again, with the reason :hotkey; by default the keybind its component class declares with hotkey :name, which opens it too |
| `shoulders:` | `:tabs_or_page`, `:tabs` | `:tabs_or_page` |  | what a gamepad's shoulders do: :tabs_or_page steps the tabs in view, else on_page, else the focused list's page; :tabs only steps the tabs |
| `title:` | a text |  | yes | the title bar's text |
| `closable:` | true, false | `true` |  | the game's cancel key and Numpad 0 close it |
| `cancel_home:` | true, false | `false` |  | true: cancel anywhere else in it moves the focus back to the part it opened on, and closes it only there, such as a window of several areas |
| `resizable:` | `false`, `true`, `:width`, `:height` | `false` |  | the player resizes it with Alt |
| `sizes:` | an Array of sizes, each [width, height] or [width, height, :name], plain widths or heights, or a lambda answering them, taking the edge with dock: |  |  | with resizable:, the only sizes the player's Alt drag shows, each [width, height] or [width, height, :name], or plain widths with resizable: :width and heights with :height; the drag jumps live to the one nearest the pointer, and a kept size snaps to them as the list changes; a lambda is read at each render, and with dock: and edges: it is asked once for each edge, which it takes |
| `close_outside:` | true, false | `false` |  | a click outside closes it |
| `opaque:` | true, false | `false` |  | true draws its back whole in the theme's color, so no text behind it reads through, such as a dialog over a list; by default as see-through as its theme |
| `captures:` | `true`, `false`, `:typing` | `true` |  | it holds the game's buttons while open; :typing only while a text field inside it types, such as a chat whose log stays on the screen while the player walks |
| `menu:` | true, false | `false` |  | opened outside the game's menu, it opens in a menu scene of its own over the blurred map, which waits behind it, and the game goes back as it closes; opened in a menu it opens in place |
| `on_button:` | { z: -> { ... } }: a lambda or a method name, or nil, for each of the game's buttons :a, :x, :y and :z it takes |  |  | what the game's buttons :a, :x, :y and :z (Shift, A, S and D on the keyboard) do while the focus is on it or inside it, such as { z: -> { open_filter } }; where a screen mirrors the game's own, a key may be a Game Hotkey that mirrors the button, such as { game_show_only_favorites: -> { open_filter } }, so a moved use's key presses it in place of the button's keyboard key, a gamepad's button still counting |
| `button_help:` | { z: "Filter" }: what each button of on_button: does, for the key help |  |  | what each button of on_button: does, which the key help names, such as { z: "Filter" }; nil leaves a button out, such as on a row it does nothing on |
| `page_hotkeys:` | [:game_previous_page, :game_next_page]: the Game Hotkeys that step on_page |  |  | the Game Hotkeys whose keys step on_page, [the page before, the next], such as [:game_previous_page, :game_next_page]; Q, W and the shoulders step it while the keybinds follow their buttons; a moved one's key steps it in place of the keyboard's key, a gamepad's shoulder still counting |
| `cover:` | true, false, a game window, its class name such as "Window_Config", or a part's #id such as "#mf_config_rows" | `false` |  | true: it lies over the window that opened it at that window's place, such as a dialog as large as the window it stands in for; a game window or its class name, such as "Window_Config": it lies exactly over that game window, its place and size, such as the Mods tab of Settings over the game's options list; either window hides until it closes |

| Event | Tells |
|---|---|
| `on_open` | once it shows |
| `on_close` | why it closed: :cancel, :button, :hotkey, :script, :scene, :outside or the gate's answer |
| `on_resize` | its new size, [width, height], as it takes its first place and each time the player's drag or a snap to its sizes: changes it |
| `on_page` | Q or W, or a gamepad's shoulder without tabs in view, reached it from the focus upward: -1 for the page before, 1 for the next |
| `on_submit` | a list inside it without on_submit: picked an item, nearest first: the item |
| `on_cancel` | cancel reached it, told why: :cancel for the cancel key, Numpad 0, a gamepad's B or a right click, :outside for a click outside with close_outside:; a handler that takes no value works too; answering false keeps it open without the cancel sound, such as to ask first or to buzz while something runs |

**Keys:** as window

**Pad:** as window

**Mouse:** as window
<!-- /generated -->

<!-- nav -->
---

← [Window](window.md) · [All components](README.md) · [HUD](hud.md) →
<!-- /nav -->
