<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Display](README.md#display)
<!-- /nav -->

# Text

`text` is a line of text, in a size and weight from the theme (`typo:`) and a color.

## Examples

### Sizes

<!-- example: text-typo -->
```ruby
text "Iliasville", typo: :h6
text "First Chapter", typo: :subtitle1
text "Luka's home village.", typo: :body1
text "Last saved a minute ago", typo: :caption
```
![Texts in each size](images/text-typo.png)

### Any size in pixels

```ruby
text "Luka", font_size: 26
```

`font_size:` draws it in any whole pixel size, larger than `typo: :h6` or between two typos, such as
the leader's name in a box the player made large. It wins over `typo:`'s size, and its lines are as
high as the font needs: 24 pixels up to a 20 pixel font, 4 more than the font past that.

### Colors

<!-- example: text-color -->
```ruby
text "Ready", color: :success
text "Low on herbs", color: :warning
text "Lost", color: :error
```
![Texts in the theme's colors](images/text-color.png)

### Wrapped and cut

<!-- example: text-wrap -->
```ruby
text item_text, wrap: true, most_lines: 3, width: 240
```
![A text wrapped onto three lines](images/text-wrap.png)

### The text that fits

```ruby
text -> { gold = UI::Game.gold; ["Gold: #{gold} G", "#{gold} G", "#{gold / 1000}k"] }
```

Give `text` ever shorter texts, longest first: it shows the first that fits its line, measured in
pixels in its own font, and the last when none fits, cut. While a shorter text shows, the whole
text is its tooltip. The line takes the room of the longest text when it has it, so a shorter one
shows only where its stack or its HUD is narrower, as a gold counter in a HUD beside other parts.
It works on a line that neither wraps nor reads the game's text codes (`wrap:`, `most_lines:` and
`escapes:` take the first text). The texts may be live, as here, or plain:
`text ["Iliasville Inn", "Inn"]`. [progress](progress.md#the-text-that-fits) takes them the same
way.

### The game's text codes on a plate

<!-- example: text-plate -->
```ruby
text "Got \\C[2]Herb\\C[0] x3", escapes: true, plate: true
```
![A line with the game's color code on a dark plate](images/text-plate.png)

### Clicked

<!-- example: text-click -->
```ruby
text "Alice", color: :primary, on_click: -> { show(alice) }
```
![A name that takes a click](images/text-click.png)

### A live value

<!-- example: text-live -->
```ruby
text -> { "#{UI::Game.gold} G" }
```
![A gold counter](images/text-live.png)

### Lines of a height of their own

<!-- example: text-line-height -->
```ruby
text "Stand back, I will take this one! Nobody touches the slime while I am here.", typo: :body2, line_height: 18, wrap: true, width: 220
```
![A wrapped line in the small font, its lines 18 pixels apart](images/text-line-height.png)

`line_height:` sets the height of each line in pixels, the text in its middle, never below an icon
the text draws; without it each line is as high as its `typo:` needs.

### Squeezed into its width

<!-- example: text-squeeze -->
```ruby
text "Alma Elma, Queen Succubus of the Four Heavenly Knights", typo: :body2, fit: :squeeze, width: 260
```
![A name too long for its line, drawn narrower so it fits whole](images/text-squeeze.png)

A line too wide for its room ends in "..." by default (`fit: :cut`). `fit: :squeeze` hands the whole
line to the game's `draw_text`, which draws it narrower into its width, as the game's own windows
draw a line too long, such as a name in a box of a fixed width. The game narrows a line to about
60% of its width at most and cuts off its end past that, without "...". It takes no `escapes:`.

`fit: :narrow` suits a name beside other parts in a row, such as a gem's name before the icons of
its elements in a tooltip: the name gives up its room first, draws narrower down to 85% of its
width and past that ends in "...", its whole text then its tooltip.

### A search highlighted

<!-- example: text-highlight -->
```ruby
text "Herbs grow by the river, and the herbalist buys them.", wrap: true, highlight: "herb"
```
![A sentence with Herb and herb on the primary color](images/text-highlight.png)

`highlight:` draws a text on the theme's primary color, its letters in their own color and outline,
wherever it occurs, ignoring case, such as the words a search typed; a list and a table take it too.

### A game window's text

<!-- example: text-game-window -->
```ruby
text game_window: scene_window(:help_window), most_lines: 2
```
![The help of the game's Item screen telling the item picked](images/text-game-window.png)

In a component of [Redraw scene](redraw_scene.md), `game_window:` shows the text of a window of the
running scene, such as its help window, with the game's text codes, and changes as the game sets
another text. While the window's text is empty, such as the help while the cursor is on a row
without one, the part hides and takes no room.

### A text that scrolls by itself

```ruby
text game_window: scene_window(:help_window), most_lines: 2, scroll: :auto
```

With `most_lines:`, `scroll: :auto` keeps a longer text whole in the room of those lines instead
of ending it in "...": it waits 1.2 s at its top, moves up at 30 pixels a second until its last
line shows, waits 1.2 s there and goes back to its top, with a scrollbar at its right while it is
longer than its room. A text that fits never moves and shows no scrollbar. The pointer on it holds
it, so the player can read at their own pace, and the wheel and the scrollbar move it by hand; once
the pointer leaves, it waits 1.2 s and goes on from where it is. It takes no keys. A new text
starts at its top at once. The waits and the speed are those of Jetpack Compose's
[basicMarquee](https://developer.android.com/reference/kotlin/androidx/compose/foundation/basicMarquee.modifier),
and the pointer holds it as [WCAG 2.2.2](https://www.w3.org/WAI/WCAG22/Understanding/pause-stop-hide.html)
asks of moving text. [Redraw scene](redraw_scene.md)'s `full_help:` shows a help this way.

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: text -->
A line of text.

Written `text text, ...`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `text:` | a text, or an Array of ever shorter texts |  | yes | what it says, or an Array of ever shorter texts of which the first that fits its line shows, picked by its pixels; the whole text then becomes its tooltip |
| `typo:` | `:h6`, `:subtitle1`, `:subtitle2`, `:body1`, `:body2`, `:caption`, `:overline` | `:body1` |  | its size and weight |
| `font_size:` | a whole number |  |  | its size in pixels, any whole size, such as 24 for a name in a large box; it wins over typo:'s size, and its lines grow with it |
| `color:` | a color name such as :primary or :rainbow, "#RRGGBB", [r, g, b] or a game text color such as 2 |  | yes | its color |
| `align:` | `:start`, `:center`, `:end` |  |  | where its lines sit in its width, and it across its stack |
| `wrap:` | true, false | `false` |  | breaks into lines that fit |
| `most_lines:` | a whole number, `:fill` |  |  | the most lines, or :fill for as many as its room holds; the last ends in ... and the whole text becomes its tooltip |
| `min_font_size:` | a whole number |  |  | it gets this small before it cuts; texts in one row share the smallest size |
| `italic:` | true, false | `false` |  | draws it slanted, such as a place's name between the rows of a log |
| `faint:` | true, false | `false` |  | draws it at half its opacity, such as a place's name between the rows of a log |
| `fit:` | `:cut`, `:squeeze`, `:narrow` | `:cut` |  | what a line too wide for its room does: :cut ends it in ...; :squeeze hands it whole to the game's draw_text, which draws it narrower into its width as the game's own windows draw a line too wide; not with escapes:; :narrow gives up its room in a row first, then draws narrower, down to 85% of its width, and past that ends in ... with the whole text as its tooltip |
| `line_height:` | a whole number |  |  | the height of each of its lines in pixels, its text in their middle, never below an icon it draws; its typo:'s own by default |
| `scroll:` | `false`, `:auto` | `false` |  | with most_lines:, :auto keeps a longer text whole in the room of those lines: it scrolls by itself, with a scrollbar at its right, waiting 1.2 s at its top and its end, and goes back to its top; the pointer on it holds it, and the wheel and the scrollbar move it; a new text starts at its top |
| `plate:` | true, false | `false` |  | draws it on a dark plate as wide as its text, so it reads over a busy map |
| `escapes:` | true, false | `false` |  | draws the game's text codes, such as \C[2] for a color and \I[64] for an icon |
| `sentences:` | true, false | `false` |  | with game_window:, a line break the game put inside a sentence becomes a space, so the wrap breaks the line where it fits; a break after . ! ? or :, before or after a line of keys such as ←/→ Select, and around an empty line stays |
| `steps:` | any value |  |  | with game_window:, the game lists whose rows show their value arrows, see contents steps:; while one of them has the cursor, a line of keys that names Left and Right, such as ←/→ Select, leaves the text, as the arrows show those keys |
| `highlight:` | a text |  | yes | a text drawn on the theme's primary color, its letters in their own color and outline, wherever it occurs, ignoring case, such as the words a search typed |
| `game_window:` | any value |  |  | a window of the running game scene, such as scene_window(:item_window), which it follows: what it shows, its cursor and scroll, and whether it shows; the window draws nothing while the part is there, and the pointer on the part works the window by the game's rules; nil, for a window the scene lacks, hides the part and leaves the game's drawing |
| `press:` | any value |  |  | { click:, right_click:, wheel:, wheel_frames:, active: } with game_window:, for a window the game turns or pages by keys alone: a click on the part presses the game's button click: once, a right click the button right_click: once, a notch of the wheel over it the buttons of wheel: [away from the player, toward], each a button or an Array pressed together, held for wheel_frames: frames, 1 by default; only while the game window active: names has the cursor, the one it follows by default, or always with active: true |

| Event | Tells |
|---|---|
| `on_click` | nothing; it was clicked |

**Keys:** none

**Mouse:** a click tells on_click
<!-- /generated -->

<!-- nav -->
---

← [Options list](options_list.md) · [All components](README.md) · [Field](field.md) →
<!-- /nav -->
