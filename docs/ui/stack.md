<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Layout](README.md#layout)
<!-- /nav -->

# Stack

`stack` lays its parts out in a column, in a row with `row: true`, or over one another with
`layered: true`. The gaps come from the theme's spacing, so you write no pixel offsets. A gap that
must keep its pixels in every look, such as one a size in pixels was counted with, goes in `gap:`
in place of `spacing:`.

## Examples

### A column

<!-- example: stack-column -->
```ruby
stack do
  text "Alice"
  text "Level 42", typo: :caption
end
```
![A column of two texts](images/stack-column.png)

### A row of buttons at the end

<!-- example: stack-row -->
```ruby
stack row: true, justify: :end do
  button "Cancel", on_click: :close
  button "Save", variant: :filled, on_click: -> { save }
end
```
![A row of buttons at the end](images/stack-row.png)

### Sharing the room

<!-- example: stack-grow -->
```ruby
stack row: true do
  button "Optimize", variant: :outlined, grow: 1, on_click: -> { optimize }
  button "Clear", variant: :outlined, grow: 1, on_click: -> { clear }
end
```
![Two buttons sharing a row](images/stack-grow.png)

### The newest at the bottom

With `tail: true` a column keeps its newest parts: it fills from its bottom and leaves out from the
top what its height does not hold, a wrapped text its first lines first. It suits status lines and
logs.

<!-- example: stack-tail -->
```ruby
stack tail: true, height: 72, spacing: 0 do
  text "Alice joined the party."
  text "Found 3 Herbs."
  text "Luka reached level 10."
  text "Got 120 G."
end
```
![The last three of four lines at the bottom of a column](images/stack-tail.png)

### One over another

With `layered: true` its parts lie over one another, each as wide as the stack, the later over the
earlier, at its top, or with `justify: :end` at its bottom; the stack is as high as its highest part.
It suits a short line over the empty corner of a list, as the game's Status screen keeps its key help
over the corner of its page.

```ruby
stack layered: true, justify: :end do
  contents game_window: scene_window(:main_status_window)
  key_help game: true
end
```

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: stack -->
Parts in a column, in a row with row: true, over one another with layered: true, or as the game lays out its windows with game:.

Written `stack ...` with a `do ... end` block of markup.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `row:` | true, false | `false` |  | true lays its parts out in a row |
| `layered:` | true, false | `false` |  | true lays its parts over one another, each as wide as the stack, the later over the earlier, at its top, with justify: :end at its bottom or with justify: :center in its middle, such as a key help over the corner of a list or a question over the middle of a screen |
| `game:` | an Array |  |  | the places on the game's 640x480 screen of the game windows its parts draw, one per part in order, each [x, y, width, height], [x, y, width, height, true] for one that lies over the others, [x, y, width, height, :joined] for one with no gap to the part under it, [x, y, width, height, :help] for a help, both for a help right on the tabs: the places are cut into bands and columns along lines no window crosses and each part takes its own size there, so a part that hides closes its gap, and columns the game ends at the right edge of the parts around them end there too; one over the others keeps its place as the game lines it up, flush with an edge or in the middle, the stack growing by its padding under one flush with the bottom edge, so what it holds lines up with theirs; one in the middle or as high as the game's screen lies in the room the helps leave, no larger than it, never makes the stack larger while parts lie among the others, and shows whole rows only where what it holds asks (contents whole_rows:) |
| `spacing:` | `0`, `0.25`, `0.5`, `1`, `1.5`, `2`, `2.5`, `3`, `3.5`, `4`, `4.5`, `5`, `5.5`, `6` | `2` |  | room between its parts, 4 px a unit, also half a unit such as 2.5, or 0.25 for 1 px |
| `gap:` | a whole number |  |  | room between its parts in pixels, in place of spacing:, for a gap a measure in pixels gives, such as one C# counts a size with; it stays at any spacing unit of the look; below 0 its parts lie over each other by that much, such as a line of text right under another whose font leaves empty rows above and below its letters |
| `justify:` | `:start`, `:center`, `:end`, `:space_between` | `:start` |  | where its parts sit along it when room is left |
| `wrap:` | true, false | `false` |  | a row goes on in a new line when full |
| `tail:` | true, false | `false` |  | a column keeps its newest parts: it lays them out from its bottom and leaves out from the top what its height does not hold, a wrapped text its first lines first, such as status lines or a log |
| `on_button:` | { z: -> { ... } }: a lambda or a method name, or nil, for each of the game's buttons :a, :x, :y and :z it takes |  |  | what the game's buttons :a, :x, :y and :z (Shift, A, S and D on the keyboard) do while the focus is on it or inside it, such as { z: -> { open_filter } }; where a screen mirrors the game's own, a key may be a Game Hotkey that mirrors the button, such as { game_show_only_favorites: -> { open_filter } }, so a moved use's key presses it in place of the button's keyboard key, a gamepad's button still counting |
| `button_help:` | { z: "Filter" }: what each button of on_button: does, for the key help |  |  | what each button of on_button: does, which the key help names, such as { z: "Filter" }; nil leaves a button out, such as on a row it does nothing on |
| `page_hotkeys:` | [:game_previous_page, :game_next_page]: the Game Hotkeys that step on_page |  |  | the Game Hotkeys whose keys step on_page, [the page before, the next], such as [:game_previous_page, :game_next_page]; Q, W and the shoulders step it while the keybinds follow their buttons; a moved one's key steps it in place of the keyboard's key, a gamepad's shoulder still counting |

| Event | Tells |
|---|---|
| `on_page` | Q or W, or a gamepad's shoulder without tabs in view, reached it from the focus upward: -1 for the page before, 1 for the next |
| `on_submit` | a list inside it without on_submit: picked an item, nearest first: the item |
<!-- /generated -->

<!-- nav -->
---

← [Wheel](wheel.md) · [All components](README.md) · [Container](container.md) →
<!-- /nav -->
