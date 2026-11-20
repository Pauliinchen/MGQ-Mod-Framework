<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Buttons and forms](README.md#buttons-and-forms)
<!-- /nav -->

# Dial

`dial` is an angle in whole degrees the player turns a needle round a ring to, such as the way the
party leader faces. 0 is at the top and the angle grows clockwise, always from 0 to 359: an angle
outside wraps in, so 370 is 10 and -10 is 350. Its first value, `label:`, is a caption above it, as
on every input. Bind it to a state and the state keeps its angle.

- Left and Right turn it by `key_step:`, Right clockwise, round past the top; Page Up and Page Down
  by `page_step:`, Page Up clockwise; Home turns it to 0. Up and Down move on, so a dial in a column
  of sliders reads the same.
- A press anywhere on the ring or inside it turns the needle to the pointer, and a held press drags
  it round, also outside the ring and past the top without a jump. A press on its very middle,
  where no angle reads, turns nothing.
- A drag or a click snaps to `step:`, and an angle the mod sets in between goes to the nearest step.
- `on_change` hears every step of a drag; `on_change_end` hears the angle once as the drag ends, and
  after each turn by a key, so a save or a log line runs once per turn rather than on every step.

The dial has no bounds: an angle between two limits is a [slider](slider.md)'s job.

## Examples

### Bound to a state

<!-- example: dial-bind -->
```ruby
dial "Facing", bind: :facing, step: 90, key_step: 90,
               marks: [[0, "Up"], [90, "Right"], [180, "Down"], [270, "Left"]], on_change: ->(angle) { turn_leader(angle) }
```
![A ring with its needle up, its marks Up, Right, Down and Left round it, under its label](images/dial-bind.png)

`marks:` writes texts round the ring at their angles. Here the dial turns the party leader on the
map, whose directions the game numbers 8 up, 6 right, 2 down and 4 left:

```ruby
def turn_leader(angle)
  $game_player.set_direction({ 0 => 8, 90 => 6, 180 => 2, 270 => 4 }[angle])
end
```

### With its value

<!-- example: dial-value -->
```ruby
dial "Angle", bind: :angle, show_value: true
```
![A ring with its needle down right and 135 at the right end of the label row](images/dial-value.png)

`show_value: true` shows the angle at the right end of the label row, such as the angle a picture
the game shows is turned to (`Game_Picture#angle`). A lambda of the angle shows a text of its own
instead, such as `show_value: ->(angle) { "#{angle} of 360" }`.

### An arrow

<!-- example: dial-arrow -->
```ruby
dial "Facing", bind: :facing, step: 90, key_step: 90, needle: :arrow, size: :large,
               marks: [[0, "N"], [90, "E"], [180, "S"], [270, "W"]]
```
![A large ring whose needle ends in an arrow head, N, E, S and W round it](images/dial-arrow.png)

`needle: :arrow` ends the needle in an arrow head pointing out, in place of the slider's round knob.
`size:` takes `:small` (64 pixels across), `:medium` (96, the default) or `:large` (128), or pixels;
the marks lie outside the ring.

### Across

<!-- example: dial-across -->
```ruby
dial "Push", bind: :push, step: 90, key_step: 90, needle: :across,
             marks: [[0, "Up"], [90, "Right"], [180, "Down"], [270, "Left"]], on_change_end: ->(angle) { push_leader(angle) }
```
![A ring with its knob at Left and a line across it to an arrow head at Right](images/dial-across.png)

`needle: :across` keeps the knob at the angle, where the player turns it, and runs the needle
through the middle to an arrow head on the opposite side: the knob marks where a push comes from,
the arrow the way it moves. Here the party leader steps one tile away from the knob's side once
the turn ends; the game numbers its directions 8 up, 6 right, 2 down and 4 left:

```ruby
def push_leader(angle)
  $game_player.move_straight({ 0 => 2, 90 => 4, 180 => 8, 270 => 6 }[angle])
end
```

A press anywhere on the ring still turns the knob to the pointer, on the arrow head's side too.

### Turned off

<!-- example: dial-disabled -->
```ruby
dial "Angle", bind: :angle, show_value: true, disabled: true
```
![A greyed ring, its needle still at its angle](images/dial-disabled.png)

A disabled dial greys its ring out and keeps its needle at its angle; the keys pass over it and a
press buzzes.

### Dragged round past the top

<!-- example: dial-drag -->
```ruby
dial "Angle", bind: :angle, show_value: true
```
![A drag turning the needle from 300 through 0 to 60, the value following](images/dial-drag.gif)

A drag from 300 round past the top to 60 turns the needle with the pointer, without a jump at 0.

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: dial -->
An angle in whole degrees the player turns a needle round a ring to, 0 at the top and growing clockwise, such as the way the party leader faces; an angle outside 0 to 359 wraps in, so 370 is 10.

Written `dial label, ...`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `label:` | a text |  | yes | a caption above it, as MudBlazor draws an input's label |
| `bind:` | the name of a state |  |  | a state that holds its angle, both ways |
| `step:` | a whole number | `1` |  | what a drag or a click snaps to; an angle the mod sets in between goes to the nearest step |
| `key_step:` | a whole number | `15` |  | what Left and Right turn it by |
| `page_step:` | a whole number | `45` |  | what Page Up and Page Down turn it by |
| `marks:` | an Array | `[]` |  | texts drawn round the ring at their angles, each [angle, text], such as [[0, "N"], [90, "E"], [180, "S"], [270, "W"]] |
| `show_value:` | true, false, or a lambda of the value answering its text | `false` | yes | the value at the right end of the label row: true the angle, such as "135", a lambda its own text, such as ->(angle) { "#{angle} of 360" } |
| `needle:` | `:knob`, `:arrow`, `:across` | `:knob` |  | the needle: from the middle to the slider's round knob on the ring; to an arrow head pointing out to the angle; or :across, from the knob at the angle through the middle to an arrow head on the opposite side, such as the way a push from the knob's side moves something |
| `size:` | px, `:small`, `:medium`, `:large` | `:medium` |  | the ring's diameter: :small (64 px), :medium (96 px), :large (128 px), or pixels; the marks lie outside it |
| `color:` | a color name such as :primary or :rainbow, "#RRGGBB", [r, g, b] or a game text color such as 2 |  |  | the color of the needle and its end, as a slider's color:; the theme's primary color by default |

| Event | Tells |
|---|---|
| `on_change` | its angle, at once on each change: every snapped step of a drag, each key's turn |
| `on_change_end` | its angle, once a drag or a click ends with it changed, and after each key's turn, such as for a save |

**Keys:** Left and Right turn it by key_step:, Right clockwise, round past the top; Page Up and Page Down by page_step:, Page Up clockwise; Home turns it to 0; Up and Down move on

**Pad:** the d-pad's Left and Right turn it, Up and Down move on

**Mouse:** a press on the ring or inside it turns the needle to the pointer and starts a drag, which follows the pointer round, also outside the ring
<!-- /generated -->

<!-- nav -->
---

← [Slider](slider.md) · [All components](README.md) · [Rating](rating.md) →
<!-- /nav -->
