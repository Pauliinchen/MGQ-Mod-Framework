<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Display](README.md#display)
<!-- /nav -->

# Contents

`contents` shows what a window of the running game scene draws, in the part's place and as the
game lays it out: its texts in their colors and sizes, its icons, faces and bars, scrolled as the
window is, with the cursor's plate under the window's cursor and a scrollbar beside its rows while it
has more rows than show. The game goes on drawing its window, which only stays hidden; the framework draws the
same again in its own look, so the rows read as the game's do, such as an item's count as ":99" or a
skill's costs in their colors, and every rule behind them stays the game's.

## Examples

### The game's item list

```ruby
contents game_window: scene_window(:item_window), width: 616, rows_shown: 10
```

In a component of [Redraw scene](redraw_scene.md), `game_window:` names the window. `width:` and
`rows_shown:` size the game's window to the part, so its columns, its pages, Q and W and its scroll
match what the part shows. `height:` sizes it in place of `rows_shown:` where the window's rows
grow with its height, such as the game's party list, which always pages by four. Without them the
part takes the window's own size, such as the gold's. With `grow:` the part takes the height its
stack gives it and the window that height, so a list shows the rows that fit and scrolls the rest,
as a box over the middle of a [screen frame](redraw_scene.md) does in a window lower than the box;
with `whole_rows:` too, that height holds whole rows of the list only, under what the window draws
above them, such as the box's title. A list sized by `rows_shown:`, or one with more
rows than show, keeps room for its scrollbar beside its rows, so the values the game draws at the
rows' right end, such as an ability's AP cost, stay clear of it: `width:` then holds the rows and
the scrollbar, and the rows are drawn that much narrower. A window that hides its scroll arrows
shows no scrollbar.

### The gold

```ruby
contents game_window: scene_window(:gold_window)
```

### The game's Config rows

```ruby
contents game_window: scene_window(:config_window), rows_shown: 12, trim: true
```

`trim: true` narrows the game's window to what all its rows draw, each text by its own width, for a
window that draws its texts at fixed places, such as the Config rows, whose window is as wide as the
screen. Rows the game has not drawn yet, below those in sight, are drawn first, so the window keeps
its width as the player scrolls.

### The details of an ability

```ruby
contents game_window: scene_window(:xstatus_ability_window), width: 616, height: 266, trim_bottom: true
```

`trim_bottom: true` ends the part under the window's lowest drawing, for a window whose pages draw
more or less, such as the details of an ability with one effect or nine; `height:` sizes the game's
window for its longest page, so what it draws at its foot, such as the page keys, lies under that
page.

### The page line of a list in pages

```ruby
contents game_window: scene_window(:page_window), trim: true, trim_left: true
```

`trim_left: true` starts the part at the window's leftmost drawing, for a window that draws a short
text at a place it reckons from the screen's width, such as "← 1/26 →" under the names of the
game's Scene Recollection; with `trim: true` the part is as wide as what the window draws, so a
stack can put it in the middle of a row.

### Keys the pointer presses

```ruby
contents game_window: scene_window(:main_contents_window), width: 366, height: 408,
         press: { click: :RIGHT, wheel: [:Y, :Z], wheel_frames: 4, active: scene_window(:main_command_window) }
```

A window the game turns or pages by keys alone, such as the Library's page, which Left and Right turn
and S and D scroll while its list has the cursor, takes the pointer with `press:`: a click on the
part presses the game's button `click:` once, a notch of the wheel over it the buttons of `wheel:`,
the first entry for a turn away from the player and the second for one toward, each a button or an
Array of buttons pressed together. `wheel_frames:` holds them for that many frames, as a key held
down, such as D for four frames, which scrolls the Library's details a line, a quarter line a frame.
It presses only while the game window `active:` names has the cursor, the window the part follows by
default, so the keys go where the game's own keys go, and a box the game opens over the part takes
the pointer instead. The wheel over the part presses its buttons in place of scrolling the window's
rows, such as Q and W over the names of Scene Recollection, which turn their pages:

```ruby
contents game_window: scene_window(:main_command_window), width: 616, height: 400, press: { wheel: [:L, :R] }
```

```ruby
contents game_window: game_window.window, press: { click: :C, right_click: :B, wheel: [:UP, :DOWN] }
```

`right_click:` presses its button for a right click on the part, such as cancel on the poker's bet,
whose wheel steps the bet and whose click bets. `active: true` presses whatever window has the
cursor, for a window the game opens and closes without ever giving it the cursor, such as the
poker's rules, which a right click closes.

`list`, `tabs` and `text` with `game_window:` take `press:` too. The log names each part's press once.

A window the game's mouse rules leave alone takes the pointer by those rules too while a part with
`press:` draws it, such as the message's number, whose digits the framework counts as its rows:
pointing at a digit moves the cursor there, a click takes the number, and
`press: { wheel: [:UP, :DOWN] }` turns the digit under the pointer.

### A window of Replace window

```ruby
contents game_window: game_window.window(:name_window)
```

In a component of [Replace window](replace_window.md#the-games-message-and-the-boxes-it-keeps),
`game_window:` names the replaced window, `game_window.window`, or a window it keeps, such as the
message's name box. The part draws what the window drew from its making, as Luka's HP drawn as his
window is made, outside a redrawn scene too, and while the game waits for a key, the window's
pause sign at the middle of the part's foot, as the message's.

### The map's name on a plate of the look

```ruby
hud anchor: :top_left, background: { color: :theme, fade: [:horizontal, 120] }, border: false do
  contents game_window: game_window.window, width: 216, fills: false
end
```

`fills: false` leaves out the fills and gradients the window draws, such as the dark strip the game
draws behind the map's name, so the part's own background takes their place, here the look's plate
thinning out toward both sides.

### The game's question box

```ruby
contents game_window: scene_window(:popup_confirm_window), inner: true
```

`inner: true` draws the windows the game window holds that lie inside it without a frame of their
own (their `opacity` 0) too while they show, where they lie: the game's question box is a frame that
holds its question and its Yes and No, each a window of its own. Keep such a part in your render
while the box hides, with `visible:`, so the framework has what the box drew before it shows; a part
added only once it shows opens empty where the game drew it earlier. Pointing at Yes or No moves the cursor there and a click answers, as on the game's own box.

### The game's save slots

```ruby
contents game_windows: scene_window(:savefile_windows), width: 616, height: 120
```

`game_windows:` follows windows the scene arranges itself one under another and scrolls itself,
such as the slots of the Ability Set screens or the sockets of the Gem screen, where
`scene_window` answers the list the scene keeps. The part draws those the game shows that draw
something or show the cursor, one under another with a line between, the cursor where the game
sets it, and grows and shrinks as the game shows more or fewer of them, such as two sockets while
the list of gems takes the place of the other two, or three where the gear has three sockets and
the game keeps a fourth window empty. `width:` and `height:` size each window, those in sight only, so a list of 99 save
files draws three of them anew, not all; a window whose middle lies below the game's list, the edge
of the next that the game shows under its last whole one, does not draw. The scene moves its cursor
itself, so the pointer on a window the cursor can reach presses Up or Down until the game's cursor
is there, a click confirms there, a right click cancels and a notch of the wheel presses Up or
Down once, short of the first and the last window, where the game's keys wrap around.

```ruby
contents game_windows: scene_window(:savefile_windows), width: 616, height: 120, rows_shown: 1
```

`rows_shown:` draws only the first of the windows the game shows, such as the autosave of Autosave
Load, which the game shows with two empty files under it; the others draw nothing either.

### The pages of the novel's backlog

```ruby
contents game_window: backlog, pages: true, scroll: backlog.instance_variable_get(:@contents_viewport).oy
```

`pages: true` draws the pages the framework kept for the game window in place of what the window
draws, one under another, each as the framework drew it, such as the pages of the novel's message
in its backlog: where the game copies its message's contents into the backlog as a page ends, the
framework keeps the drawing it recorded of that page, and drops the oldest where the game drops
it, so it keeps as many pages as the game. The translation's message makes its contents anew as
each text opens, before the game copies the page before, which it then finds blank; the framework
keeps that page as the text opens, so its backlog shows each page. `scroll:` scrolls them up by
that many pixels, such as as far as the game scrolls its backlog. Only the pages in sight draw.

### Rolling text

```ruby
contents game_window: game_window.window, roll: 508
```

`roll:` makes the part that many pixels high for a window that rolls its contents up through
itself, such as the game's rolling text of the Ending, which starts them under its inside and ends
once their foot left its top. The part rolls them the same way through its own height, in the
time the game takes, so they can cross the framework's whole screen, which is taller than the
game's at *Large*.

## What it draws

- What the game draws on the window from the scene's start: the framework records the drawing of
  the windows a scene makes while [Redraw scene](redraw_scene.md) draws it, and once the
  component shows only of those a `contents` part follows, also after a change of the screen's
  size; so it does for a window [Replace window](replace_window.md) draws and the windows made
  with it, and for a window from the moment a `contents` part follows it.
- The window's pause sign while it waits for a key, at the middle of the part's foot, or with
  `pause_at: :text_end` right after the last letter, as a speech page shows it; and the engine's
  down arrow under the part, in the frame's padding where the engine draws it, while a window
  without rows is open whole, shows its arrows and its contents reach below its inside, as the
  poker's result does once its fanfare ended.
- Nothing while the viewport the window lies in hides, such as the battle's band while a turn runs.
- A text in the look's font and outline, in the game's color and size, where the game puts it.
- A fill or a bar that reaches beyond the part, such as in a row half scrolled out, is left out; a
  text or a picture, such as a face, an icon or the art behind the Library's page, is cut at the
  part's edge, as the game's window cuts it.
- A text the game draws right before icons inside its box, such as a catalyst's name before its
  sockets on Reinforcement, ends before the first icon, squeezed whole into the room left.
- A text too wide for its room keeps its size wherever the game's text drawing squeezes it whole,
  such as Job Change's "Intermediate Jobs". That drawing narrows each letter to about a quarter of
  the font size at the most and cuts the text past that; there the text draws in the largest
  smaller font that fits whole, such as Status's "Attribute Accessory Info".
- Pointing at a row of the window that has the cursor moves the cursor there, a click picks it, a
  right click goes back and the wheel scrolls, as on the game's own windows.
- A window that sizes itself as it draws, such as the box of Scene Recollection, as wide as half the
  game's screen, keeps the width and the height the part asks for.

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: contents -->
What a window of the running game scene, or a window UI.replace_window draws and the windows it keeps, draws, drawn in its place as the game draws it: its texts, icons, faces and bars, scrolled as the window is, with the cursor's plate, a scrollbar beside its rows and its pause sign.

Written `contents ...`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `rows_shown:` | a whole number |  |  | how many rows of the window show; the window is sized to them, so its pages and its scroll match; with game_windows:, how many of the windows the scene shows draw, the first of them, such as the autosave alone |
| `trim:` | true, false | `false` |  | the window narrows to what all its rows draw, also those out of sight, its texts by their own width, for a window that draws at fixed places, such as the game's Config rows |
| `whole_rows:` | true, false | `false` |  | the part shows whole rows of the window's list only, or of the list the window holds, under what the window draws above them, such as a box's title; with grow: the window takes the height that leaves, so its list shows those rows and scrolls the rest |
| `trim_left:` | true, false | `false` |  | the part starts at the window's leftmost drawing, for a window that draws a short text at a place it reckons from the screen's width, such as the page line under the game's lists of pages side by side; with trim: the part is as wide as what the window draws |
| `trim_bottom:` | true, false | `false` |  | the part ends under the window's lowest drawing, for a window whose pages draw more or less, such as an ability's details, the windows it holds counted with inner:; height: sizes the window for its longest page |
| `inner:` | true, false | `false` |  | the windows without a frame the game window holds that lie inside it draw too while they show, where they lie, such as the question and the Yes and No of the game's question box; the pointer works the one with the cursor |
| `shown_width:` | a whole number |  |  | the part's width where it shows less of the window than the window's width:, which the window keeps, such as a speech bubble as wide as its text draws at the scale; what the window draws past it is cut |
| `shown_height:` | a whole number |  |  | the part's height where the window keeps another, such as a message box whose window is as high as its text and the choices under it together |
| `pause_at:` | `:middle`, `:text_end` | `:middle` |  | where the pause sign shows: :middle at the middle of the part's foot, as the engine draws it, :text_end right after the window's last letter or icon, in the middle of its line |
| `fills:` | true, false | `true` |  | false leaves out the fills and gradients the window draws, such as the dark strip behind the map's name, where the part's own background takes their place |
| `pages:` | true, false | `false` |  | true draws the pages the framework kept of another window for the game window, one under another as that window drew them, in place of what the game window draws, such as the pages of the novel's message in its backlog |
| `scroll:` | a whole number | `0` |  | with pages:, how many pixels the pages are scrolled up, such as as far as the game scrolls its backlog |
| `roll:` | a whole number |  |  | the part's height for a window that rolls its contents up through itself, such as the game's rolling text: they roll from under the part's foot until they leave its top, in the time the game rolls them through its window, such as over the framework's whole screen |
| `steps:` | true, false | `false` |  | each row of the game list whose help names Left and Right in a line of keys, such as the ←/→ Select of the game's Config rows, shows a list's value arrows around its value at all times, and a click on them steps it by the list's own step, back on the left half and on on the right, as Left and Right do; text steps: leaves that line out of the help; the help of each row is read by running the list's update_help with the cursor on that row, so its update_help must set nothing but its help |
| `game_windows:` | any value |  |  | in place of game_window:, windows the scene arranges itself one under another and scrolls, such as scene_window(:savefile_windows): those it shows that draw something or show the cursor draw one under another with a line between, the cursor where the game sets it; width: and height: size each window; the pointer on one the game's cursor can reach presses Up or Down until the cursor is there, a click confirms, a right click cancels and a notch of the wheel presses Up or Down once, short of the first and the last window |
| `game_window:` | any value |  |  | a window of the running game scene, such as scene_window(:item_window), which it follows: what it shows, its cursor and scroll, and whether it shows; the window draws nothing while the part is there, and the pointer on the part works the window by the game's rules; nil, for a window the scene lacks, hides the part and leaves the game's drawing |
| `press:` | any value |  |  | { click:, right_click:, wheel:, wheel_frames:, active: } with game_window:, for a window the game turns or pages by keys alone: a click on the part presses the game's button click: once, a right click the button right_click: once, a notch of the wheel over it the buttons of wheel: [away from the player, toward], each a button or an Array pressed together, held for wheel_frames: frames, 1 by default; only while the game window active: names has the cursor, the one it follows by default, or always with active: true |

**Keys:** the window's own keys

**Mouse:** the pointer works the window by the game's rules: pointing at a row moves the cursor there, a click picks it, the wheel scrolls; with steps: a click on a value's arrows steps it
<!-- /generated -->

<!-- nav -->
---

← [Lines](lines.md) · [All components](README.md) · [Marker](marker.md) →
<!-- /nav -->
