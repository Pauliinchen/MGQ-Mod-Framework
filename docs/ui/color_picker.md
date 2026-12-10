<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Buttons and forms](README.md#buttons-and-forms)
<!-- /nav -->

# Color picker

`color_picker` is a color the player picks, as MudBlazor's color picker: swatches to pick from,
sliders of the color's red, green and blue under them, and a swatch of the color with its
`"#RRGGBB"`. Its first value, `label:`, is a caption above it, as on every input. Bind it to a state
and the state keeps the color as `"#RRGGBB"`, which every color param and `UI.color` take.

- The arrows step over the swatches and confirm or a click picks one; the picked swatch is framed.
  Resting on a swatch shows its `"#RRGGBB"`.
- Each slider steps its part of the color by Left and Right, a click on its track or a drag of its
  knob, as a [slider](slider.md) does. A color no swatch holds frames none.
- The state may also be set to any color a color param takes, such as `2` or `:primary`; the
  picker shows it, and the state gets `"#RRGGBB"` once the player picks.
- `swatches: :hive` shows a hive of hexagons in place of the swatches, `spectrum: true` the color
  picker of Windows 11 in place of the sliders, and `recent:` and `saved:` the rows of colors every
  color picker shares. The examples below show each.

## Examples

### Bound to a state

<!-- example: color_picker-bind -->
```ruby
color_picker "Window color", bind: :window_color
```
![The game's text colors as swatches, three sliders and the color under them](images/color_picker-bind.png)

The swatches are the game's 32 text colors, as `\C[n]` shows them in a message.

### Swatches alone

<!-- example: color_picker-swatches -->
```ruby
color_picker "Name color", bind: :name_color, sliders: false
```
![The game's text colors as swatches without sliders](images/color_picker-swatches.png)

### Colors of your own

<!-- example: color_picker-palette -->
```ruby
color_picker "Mark color", bind: :mark_color, palette: [:primary, :secondary, :tertiary, :error], sliders: false
```
![Four swatches in the theme's colors](images/color_picker-palette.png)

`palette:` takes any colors a color param takes. A color name is picked as the `"#RRGGBB"` it has
in the player's look.

### A hive

<!-- example: color_picker-hive -->
```ruby
color_picker "Banner color", bind: :banner_color, swatches: :hive, sliders: false
```
![A hive of colored hexagons, white in the middle, a band of greys under it and the Recent and Saved rows](images/color_picker-hive.png)

The hive holds 331 hexagons in one big hexagon, as the Office Colors dialog draws its colors: white
in the middle, each ring outward darker, and the hue the direction from the middle, red at the top.
A band of 21 greys from white to black lies under it. The picked hexagon wears a white frame in a
black line.

- Up and Down go along a column of hexagons, Left and Right to the next column, keeping to the row
  the walk started on, and Down past the bottom into the greys. An arrow at the edge stops there.
  The hive is an [area](hotkeys.md#areas) of its own: the Jump Out of a List keybind goes into it
  and leaves it. Confirm picks the hexagon under the cursor.
- A click picks a hexagon, and a drag over the hive picks each hexagon it passes.
- With the hive, the Recent and Saved rows show under it unless `recent: false` or `saved: false`.
  Each row is an [area](hotkeys.md#areas) of its own, which the Jump Out of a List keybind goes into
  and leaves.

### The picker of Windows 11

<!-- example: color_picker-spectrum -->
```ruby
color_picker "Banner color", bind: :banner_color, swatches: false, spectrum: true
```
![A field of the hues fading to white downward, a bar of the color, a brightness bar, the hex field, the mode select and the Red, Green and Blue fields](images/color_picker-spectrum.png)

`spectrum: true` shows the color picker of Windows 11 in place of the sliders:

- the color field, the hues from left to right, fading to white downward, always at full brightness;
  a click or a drag sets the hue and the whiteness, and the arrows step them by 5;
- a bar of the color;
- the brightness bar, the one part that darkens the color, whose knob Up and Down, a click, a drag
  or the wheel step by 5;
- the `"#RRGGBB"` field: Enter takes six digits, and anything else buzzes and keeps the color;
- the mode select, RGB or HSV, and its number fields: Red, Green and Blue from 0 to 255, or Hue
  from 0 to 359 with Saturation and Value from 0 to 100.

Muted colors, such as Monarch's maroon, come from the field and the brightness bar; the hive keeps
clear colors.

### Recent and Saved

```ruby
color_picker "Mark color", bind: :mark_color, recent: true, saved: true
```

The Recent row holds the eleven colors the player picked last in any color picker of any mod,
newest first: a hexagon, a grey, a swatch, the end of a drag in the field or on the brightness bar,
a field's Enter or a number. A color picked again stays where it is. The Saved row holds the
player's own colors, and its **+** saves the color shown; a 12th saved color drops the oldest. Both
rows are kept once for every save, and a click on a square picks its color again. Under the hive
the squares are as large as lets a full Saved row with its **+** fit the hive's width.

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: color_picker -->
A color the player picks from swatches or a hive of hexagons, or sets by sliders of its red, green and blue or the color picker of Windows 11, as MudBlazor's color picker, such as the color of the windows.

Written `color_picker label, ...`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `label:` | a text |  | yes | a caption above it, as MudBlazor draws an input's label |
| `bind:` | the name of a state |  |  | a state that holds the color as "#RRGGBB", both ways; it may also be set to any color a color param takes |
| `palette:` | an Array |  |  | the colors of its swatches, each any color a color param takes; the game's 32 text colors, as \C[n] shows them, by default |
| `swatches:` | `:text`, `:hive`, `false` | `:text` |  | the swatches: the game's text colors or palette:; :hive, hexagons of every hue from white in the middle to dark at the edge with a band of greys under them; or false for none |
| `sliders:` | true, false | `true` |  | sliders of the color's red, green and blue show under the swatches |
| `spectrum:` | true, false | `false` |  | the color picker of Windows 11 shows in place of the sliders: a field of the hues fading to white downward, a bar of the color, a brightness bar, a "#RRGGBB" field, a mode select of RGB and HSV and their number fields |
| `recent:` | true, false |  |  | a row of the colors the player picked last in any color picker, newest first, which a click picks again; true with swatches: :hive, else false |
| `saved:` | true, false |  |  | a row of the colors the player saved in any color picker, with a + that saves the color shown, a 12th dropping the oldest; true with swatches: :hive, else false |
| `required:` | any value |  |  | true, or the error to show, such as "Name the formation": an empty value is an error, "Required" by default |
| `validate:` | a lambda of one item, or its method name |  |  | a lambda of its value answering the error to show, or nil while the value is fine, such as ->(name) { "Too short" if name.size < 3 }; a method name calls that method of the component |

| Event | Tells |
|---|---|
| `on_change` | the color as "#RRGGBB", as the player picked a swatch or moved a slider |

**Keys:** the arrows step over the swatches and confirm picks one; in the hive Up and Down go along its column, Left and Right to the next column and Down past its bottom into the greys, and confirm picks; the hive, the Recent row, the Saved row, the spectrum's field, its brightness bar and the column of its other fields are areas of their own, which only the jump keybind goes into and out of; Left and Right step a slider, Up and Down move on; in the spectrum's field the arrows step the hue and the whiteness by 5, on its brightness bar Up and Down the brightness by 5

**Pad:** the d-pad steps over the swatches or the hive and A picks one; Left and Right step a slider

**Mouse:** a click picks a swatch or a hexagon, and a drag over the hive picks each hexagon it passes; a click on a slider's track or a drag of its knob sets that part of the color; a click or a drag in the spectrum's field or on its brightness bar sets them there, and the wheel over the bar steps it; resting on a swatch shows its "#RRGGBB"
<!-- /generated -->

<!-- nav -->
---

← [Rating](rating.md) · [All components](README.md) · [Radio group](radio_group.md) →
<!-- /nav -->
