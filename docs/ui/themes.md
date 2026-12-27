<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Looks](README.md#looks)
<!-- /nav -->

# Themes

Every window, dialog and HUD of the framework and its mods wears one look, which the player picks
in the [Theme window](theme_window.md), opened by the Theme row of the Display tab of Settings:
Monarch (the default), Legacy, Game's Default, then the presets mods add. The game's own windows
wear it too while the Game Screens row says New Look; Old Look gives them the game's own skin. Your
parts wear the player's look with no call, and no mod sets the look in use. In the Theme window the
player also gives any part of any look, yours too, a color of their own and makes new themes from
them.

## The looks

Each picture shows the same window in one look.

### Monarch

<!-- example: themes-monarch -->
```ruby
window "Inn", width: 260, theme: "Monarch" do
  text "Rest for 50 G?"
  switch "Save after resting", bind: :save_after
  stack row: true, justify: :end do
    button "Leave", on_click: :close
    button "Rest", variant: :filled, on_click: -> { rest }
  end
end
```
![The window in Monarch: maroon with a gold edge and a thin shadow down and right](images/themes-monarch.png)

Maroon with a gold edge in a black rim, its filled buttons, bars and checks the red of its backs.
Its windows, popovers and dialogs cast a shadow down and right.

### Legacy

<!-- example: themes-legacy -->
```ruby
window "Inn", width: 260, theme: "Legacy" do
  text "Rest for 50 G?"
  switch "Save after resting", bind: :save_after
  stack row: true, justify: :end do
    button "Leave", on_click: :close
    button "Rest", variant: :filled, on_click: -> { rest }
  end
end
```
![The window in Legacy: black glass with a grey edge](images/themes-legacy.png)

Black glass with a grey edge, its filled buttons light blue. It casts no shadows.

### Game's Default

<!-- example: themes-game -->
```ruby
window "Inn", width: 260, theme: "Game's Default" do
  text "Rest for 50 G?"
  switch "Save after resting", bind: :save_after
  stack row: true, justify: :end do
    button "Leave", on_click: :close
    button "Rest", variant: :filled, on_click: -> { rest }
  end
end
```
![The window in Game's Default: the game's own window](images/themes-game.png)

The game's own window skin in its Window Color. It casts no shadows.

## A preset of your own

`UI.preset` adds a preset to the looks the player picks from in the Theme window. It is one line in your own script:
you copy no file of the framework and build nothing, since the framework's DLL ships built. Call it
once, as your mod loads:

```ruby
UI.preset "Moonlight", from: "Legacy", description: "Night blue with a violet edge.",
          palette: { primary: "#B08CFF", back: [20, 16, 40, 235] }
```

`from:` names the preset it starts from. Every key you leave out takes that preset's value, but
for `description:`, which belongs to one preset alone:

| Key | Takes | What it sets | Left out |
|---|---|---|---|
| `from:` | a preset's name, such as `"Legacy"` | the preset it starts from | needed |
| `palette:` | roles and their colors, see below | its colors | the colors of `from:` |
| `description:` | one line of up to 80 letters, such as `"Night blue with a violet edge."` | the line that tells what it looks like | none |
| `typography:` | sizes in pixels by name, each at least 1, such as `{ body1: 20, caption: 14 }` | the size of each `typo:`: `h6`, `subtitle1`, `subtitle2`, `body1`, `body2`, `caption`, `overline` | the sizes of `from:` |
| `spacing:` | pixels, at least 1, such as `4` | one unit of `margin:`, `padding:` and `spacing:` | the unit of `from:`, 4 in the built-in looks |
| `rows:` | `[normal, dense]`, heights in pixels of at least 1, the dense one no higher, such as `[24, 20]` | the row heights; a list or table with `dense: true` takes the dense one | the heights of `from:` |
| `motion:` | `[fade, slide]`, frames of at least 1, such as `[12, 8]` | how fast its parts move, see [Motion](#motion) | the frames of `from:`, 12 and 8 in the built-in looks |
| `elevation:` | four depths in pixels by level, the first 0, such as `[0, 1, 2, 4]` | its shadows, see [Shadows](#shadows); the first is for parts inside a window, which draw no shadow | the depths of `from:` |

A key or a value that does not fit is refused with your mod's file and line, and so is a preset
name another mod gave first. A typography name the framework does not know is refused too. The
sizes follow the player's look: a window pinned to your preset keeps the player's sizes.

A palette sets roles, each `"#RRGGBB"`, `[r, g, b]` or `[r, g, b, a]`:

| Roles | What they color |
|---|---|
| `primary` | the main accent, as MudBlazor themes use it: filled buttons, bars, checks, switches, sliders, the selected tab, plain badge counts |
| `secondary` | the quieter picks: toggle groups, filters and the count of the filters picked |
| `tertiary` | marks of something special: the player's upvotes and set names |
| `info`, `success`, `warning`, `error` | the severities of alerts and toasts, and a badge by what it means: `info` for something new, such as an update |
| `text`, `dim`, `gold`, `own`, `ally`, `system`, `default` | texts: plain, faint, gold amounts, the player's own name, allies and labels; `gold` follows `tertiary` and `default` follows `text` |
| `text_dark`, `text_light` | the two texts a part with `contrast: true` writes on a fill, whichever reads better there; a dark text gets `text_light` round it |
| `back`, `plate`, `picked`, `field`, `heading`, `edge`, `track`, `rim`, `title`, `well`, `tab` | the boxes: the window's back, plates, the row picked, fields, headings, the edge, tracks, the rim, titles, wells and tabs |

A preset that starts from Game's Default takes the boxes and `primary` from the game's window unless
it sets them; its other accents are Monarch's.

A preset that sets a part but leaves out its shades gets them worked out from it: the boxes from
`primary`, `tab` from `edge`, `heading` from `title`, `dim` from `text` and `own` from `primary`
([Theme window](theme_window.md#what-a-color-changes)).

Every border is one look: the `rim` line outside and the `edge` line inside, on windows, buttons,
rows, bars, fields, checks and chips alike. An accent shows as a fill, a mark or a text, never as a
border. The one exception is the focus line: a field typing or not, a box or a row that holds the
keys draws its `edge` line in `primary`, as MudBlazor's focused field; a box that scrolls draws it only
where another part of its window takes the keys too. Buttons, toggle items, chips
and tabs draw no focus line: a filled button or a toggle item that is on darkens, as MudBlazor's
focused filled button, and an outlined or text button and a tab stand on the picked plate, the tab's
plate in the one border as a lit row.

### Without the DLL

`UI.preset` and `UI.color` need the framework's DLL. One given before the DLL starts waits and is
added once it starts, so your mod need not load after the framework. When the DLL does not start
(it is missing, fails or is another build than the framework's scripts), no mod window, box or field
opens, the Theme row is not offered and the game's own windows wear Monarch.

## Motion

Every fade and slide of the framework takes its frames from the look's `motion: [fade, slide]`,
12 and 8 in the built-in looks:

| Count | What moves by it |
|---|---|
| fade | a HUD or a marker as it comes and goes, with a HUD's `enter:` and `leave:` (`:fade`, `:slide` and `:move` alike, since a HUD slides over the frames it fades); a window as it hides and shows again; a wheel; a `pulse:`; an answered offer's row; a toast fading out |
| slide | a part easing in from beside its place (`enter_from`), a page turn of `slides`, a HUD part easing to a new height, a toast sliding in and the others making room |

A page turn, a height and a toast keep their own pace in the built-in looks and speed up or slow
down by the look's count against Monarch's. A toast's time on the screen stays the same.

- A HUD's `motion_frames:` wins over the look.
- A window pinned to a look moves at that look's pace when the look sets `motion:` itself, else at
  the player's look's.
- The player's Animations row Off lands every motion at once, toasts too.

## Shadows

A part casts a shadow down and right of its box, black at about a third, as deep as the look's
`elevation:` says for its level. Under the box nothing changes, so a see-through back shows what
lies under it as before. The shadow fades and slides with its part.

| Level | Parts | Monarch |
|---|---|---|
| 0 | every part inside a window: paper, cards, tabs, expansion panels, a `:persistent` or `:mini` drawer | none, always |
| 1 | a window, a HUD with its frame | 1 px |
| 2 | a popover, a `:temporary` drawer, the list of a `select` and of a text field's completions, a tooltip | 2 px |
| 3 | a dialog, a menu, the question, message and number boxes | 4 px |

Legacy and Game's Default cast no shadows. These cast none in any look:

- a HUD with `frame: false`, a toast, a bubble, a marker and a wheel;
- a part with a `background:` or `border:` of its own, such as a plate that fades to nothing at
  one side;
- a window with `join:`, a part of `theme: :game` and the game's own windows. While Look on Game
  Windows is On, the window of a [redrawn game screen](redraw_scene.md) and a window joined beside
  it, such as the title's Mods box, cast the look's shadow.

## Colors and icons of your own

`UI.color` names a color for every color param and the text code `\C[name]`, with a color of its own
in some presets if you like; [Colors](colors.md) tells all it takes. `UI.icon` names an IconSet
index, or a picture, for every part's `icon:`:

```ruby
UI.color :rare_loot_legendary, [181, 162, 21], "Legacy" => "#FFD878"
UI.icon :rare_loot_star, 125
UI.icon :rare_loot_halo, { file: "Graphics/Pictures/halo" }
# In render:
text "Angel Halo", color: :rare_loot_legendary
button "Claim", icon: :rare_loot_star, on_click: -> { claim }
```

Color and icon names are shared by every mod, so start them with your mod's name.

## Defaults of your own parts

`UI.defaults` sets defaults for a built-in in your own mod's parts: looks and sizes, never an id, a
handler or a text. A param a call gives wins, and other mods' parts never take them.
`:severity_icons` gives each severity the icon your alerts and toasts show unless they name one:

```ruby
UI.defaults :button, variant: :outlined
UI.defaults :alert, dense: true
UI.defaults :severity_icons, warning: 56, error: :rare_loot_star
# In render:
button "Leave", on_click: :close                    # outlined
alert "The chest is locked.", severity: :warning    # dense, with icon 56
```

## Text on fills

Every text draws in the plain text color (white in Monarch) with a black outline, on a filled
button, a chip, a tab or a bar too. `contrast: true` on a part writes its texts on a fill, and
those of every part inside it, in `text_dark` or `text_light`, whichever reads better on the fill;
a dark text then gets `text_light` round it instead of the black outline. `text_color:` and
`outline:` set by hand win. Give it to your own parts through `UI.defaults`:

```ruby
UI.defaults :button, contrast: true
# In render:
button "Buy", variant: :filled, color: :gold, on_click: -> { buy }   # a dark text on the gold
```

## A look pinned on your own windows

`theme:` on a part draws it and what it holds in one preset, whichever look the player picked.
Pin one only on your own windows, such as a screen that should keep the look it was made in:

```ruby
window "Iliasville", theme: "Legacy" do
  text "Luka's home village."
end
```

A pinned window takes that look's colors and shadows: one pinned to Legacy stays flat while the
player picked Monarch. A popover, a `:temporary` drawer, a menu, a `select`'s list, a text field's
completions or a tooltip that opens from a part of the window draws in the window's look too,
unless it names its own `theme:`.

`theme: :game` draws a part as the game's own windows look now: in the game's window skin, or in
the player's look while Game Screens is New Look. Another mod's windows and the framework's
screens keep the player's look. `theme: :player` gives a part that look inside one of `:game`, such
as in the window of [Redraw scene](redraw_scene.md), whose names else take the game's own colors.

<!-- nav -->
---

← [Colors](colors.md) · [All components](README.md) · [Theme window](theme_window.md) →
<!-- /nav -->
