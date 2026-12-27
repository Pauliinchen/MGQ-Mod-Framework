<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Looks](README.md#looks)
<!-- /nav -->

# Theme window

The Theme window is the framework's own design window, which the Theme row of the Display tab of
Settings opens. In it the player gives every part of the interface a color of their own, for the
look in use, a look your mod adds with `UI.preset` included; your parts take the colors with no
code. It is no part your mod places: it shows what the player gets from your [looks](themes.md).

<!-- example: theme_window-open -->
```ruby
# Where your mod offers the player the Theme window, as the Theme row of the Display tab does:
Mod_Framework::ThemeWindow.open

# In render: nothing.
```
![The Theme window: the hive with the Recent and Saved rows, the theme, the parts, the picker of Windows 11 and the Examples](images/theme_window-open.png)

- **Left:** a [color picker](color_picker.md#a-hive) with the hive and the Recent and Saved rows.
- **Middle:** the theme select, the parts under their headings and a color picker with the
  [picker of Windows 11](color_picker.md#the-picker-of-windows-11), both pickers showing the color of
  the part picked; then **New**, **Reset** and **Apply**.
- **Under the left and the middle:** the help line names the part and what it colors.
- **Right:** the Examples, each a real part in its own default role: in a window bordered in Frame
  and Outline its title and heading (Title), tabs with the selected one in Primary and a badge in Info
  beside Skills, the row of the cursor (Highlight), an HP bar and a check (Primary), a set name
  (Tertiary), a toggle group (Secondary), plain and faint text (Text), a name field and the buttons
  Leave and Rest; under it the alert chips and the game's window. A click or confirm on one picks its
  part. The window's own back leaves the Examples out, so they are as see-through as the colors shown
  would be once applied.

The window opens on the parts. Each part of it is an [area](hotkeys.md#areas): the hive, the Recent
row, the Saved row, the theme select, the parts, the picker's field, its brightness bar, the rest of
the picker, the buttons and the Examples. The arrows work inside the area that has the focus and stop
at its edge; only the Jump Out of a List keybind moves between the areas, leaving one whole and
coming into the next on the part that held the focus there last. The mouse works everywhere. The
game's cancel key as bound and Numpad 0 move the focus back to the parts, and close the window
there.

## What a color changes

A theme or a color picked shows in the Examples alone. **Apply** puts the theme to use with the
colors shown, in every window at once, the game's own windows too, and keeps them once for every
save. **Reset** takes input while the theme shown has colors of the player's own: it shows the theme
in its original colors, and Apply confirms them. Closing the window without Apply leaves everything
as it was. A theme or part marked `*` has colors of the player's own.

| Part | Role it sets | Roles worked out from it |
|---|---|---|
| Primary | `primary` | the shades `back`, `plate`, `well`, `field` and `track`, and `own`; the game's own windows show `back` too, through the window color they read; the player's own window color stays as it is, and Game's Default starts from it |
| Secondary | `secondary` | |
| Tertiary | `tertiary` | `gold` follows `tertiary` |
| Info, Success, Warning, Error | `info`, `success`, `warning`, `error` | `ally` follows `success` |
| Frame | `edge` | the shade `tab` |
| Outline | `rim` | |
| Highlight | `picked` | |
| Title | `title` | the shade `heading`, which `system` follows |
| Text | `text` | the shade `dim`; `default` follows `text` |

A shade keeps the look's own color until the player gives its part a color. Then it takes that
color's hue and stays as dark or as light, and as muted, as the look made it, with its own alpha:
Monarch's maroon window back turns a dark blue for a blue Primary. A look your mod adds with
`UI.preset` sets the shades it wants, or leaves them out to have them worked out from its parts.
`text_dark` and `text_light` stay the look's, since the framework picks whichever reads better on a
fill. Colors your mod names with `UI.color` are not listed.

## Themes the player makes

- **New** makes a theme of the look and the colors the window shows, under a name the player types,
  and puts it to use. It starts from that look, so it keeps the look's sizes, motion and shadows,
  and the look gets its own colors back. The theme is kept once for every save and listed after the
  looks. A theme made from your mod's look waits until your mod loads.

<!-- nav -->
---

← [Themes](themes.md) · [All components](README.md)
<!-- /nav -->
