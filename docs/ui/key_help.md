<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Display](README.md#display)
<!-- /nav -->

# Key help

`key_help` is a line that names keys as the player bound them and what they do, as the game's own
key help does: "X or Numpad 0: Close". What a key does always starts with a capital, whatever case
the entry's text: is written in. By itself it adds the keys of the part in focus and of the
parts it lies in, such as the pane the focus is in and its window: their keybinds, the game's buttons
they take, and the jump keys while a list with other parts around it is in focus. It follows the
focus as it moves and never names every part in view, so it stays one line. The keys it adds come
after its entries, or before the entry of cancel when that entry comes last, so the way out stays
last. A keybind whose action an entry names already is not added again. Entries that do not fit its
width go on to the next line.

## Examples

### The close key

<!-- example: key_help-close -->
```ruby
key_help entries: [{ button: :B, text: "Close" }]
```
![A key help naming the close key](images/key_help-close.png)

### Keys of the screen

<!-- example: key_help-screen -->
```ruby
key_help entries: [{ key: "Q", text: "Previous" }, { key: "W", text: "Next" }, { button: :B, text: "Close" }]
```
![A key help naming several keys](images/key_help-screen.png)

### The game screen's own line

<!-- example: key_help-game -->
```ruby
key_help game: true
```
![The key help of the game's Item screen in a window](images/key_help-game.png)

In a component of [Redraw scene](redraw_scene.md), `game: true` shows the scene's own key help
line, such as "S:Save favorite D:Display only favorites", in the game's words and as the game
changes it, while the game's line at the screen's corner draws nothing. Each entry's keys up to
its colon, such as "D:", draw in the system color and the rest in the plain one, as the entries of
your own do.

### A game window's key help

```ruby
key_help game_window: scene_window(:footer_help_window)
```

Some screens show their key help in a window of their own, such as the line at the foot of the
game's Library, "↑/↓:Select　←/→:Page　Q/W:Jump". `game_window:` shows that window's text as the
entries, split at the game's wide spaces, in the game's words and as the game changes it, such as
"This entry's details are unknown." on an entry not found yet, while the window draws nothing. The
keys of each entry draw in the system color as with `game: true`.

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: key_help -->
A line that names keys as the player bound them and what they do, as the game's key help does: "X or Numpad 0: Close"; each text starts with a capital.

Written `key_help ...`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `entries:` | an Array | `[]` |  | each { button:, key:, hotkey:, text: }: one of the game's buttons such as :B, a key's name or a keybind, and what it does; the pair [:L, :R], or the two Game Hotkeys that step a page, is named with a slash, such as "Q/W" |
| `auto:` | true, false | `true` |  | adds the keybinds and the game's buttons of the part in focus and of the parts it lies in, and the jump keys while a list with other parts around it is in focus, after its entries, or before its entry of cancel when that one ends them |
| `game:` | true, false | `false` |  | shows the running game scene's own key help line, such as "D:Display only favorites", in the game's words, after its entries and in place of auto:; the game's line then draws nothing |
| `game_window:` | any value |  |  | a window of the running game scene that shows the screen's key help as its text, such as the Library's line at its foot: its entries, split at the game's wide spaces, after its entries and in place of auto:; the window draws nothing while the part is there, and nil, for a window the scene lacks, hides the part |
| `chips:` | true, false | `false` |  | draws each entry's keys in a thin box in the theme's edge color and its text dim, in place of "Keys: Text" |

**Keys:** none

**Mouse:** none
<!-- /generated -->

<!-- nav -->
---

← [Tooltip](tooltip.md) · [All components](README.md) · [Help line](help_line.md) →
<!-- /nav -->
