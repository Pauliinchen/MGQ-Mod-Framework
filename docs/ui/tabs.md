<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Navigation](README.md#navigation)
<!-- /nav -->

# Tabs

`tabs` shows one page per `tab`, only the picked tab's page at a time. As MudBlazor's tabs they have
no boxes: the picked tab's title and a bar under it are in the primary color, the others in the
plain text color, and the tab under the cursor stands on the picked plate in the one border, as a
lit row, its title in the text on that plate. Tab and Shift+Tab step the
tabs nearest the focus, the pad's shoulders do the same, and a click picks one; the arrows stay in
the page. `tabs_header` holds parts before the tabs in their row, such as a Back button, and
`tabs_subheader` parts under that row and over every page, which stay where they are as the tabs
change.

## Examples

### Pages

<!-- example: tabs-pages -->
```ruby
tabs bind: :page do
  tab "Info", id: :info do
    text item_name
  end
  tab "Gems", id: :gems do
    text gem_names
  end
end
```
![Two tabs with their pages](images/tabs-pages.png)

### A Back button before the tabs

<!-- example: tabs-header -->
```ruby
tabs do
  tabs_header do
    button "Back", on_click: :close
  end
  tab "Info" do
    text item_name
  end
  tab "Set" do
    text set_bonus
  end
end
```
![Tabs with a Back button before them](images/tabs-header.png)

### What every page is about, under the tabs

<!-- example: tabs-subheader -->
```ruby
tabs bind: :page do
  tabs_subheader do
    text item_type, typo: :caption, color: :dim
  end
  tab "Info", id: :info do
    text item_name
  end
  tab "Gems", id: :gems do
    text gem_names
  end
end
```
![Tabs with the item's type under them](images/tabs-subheader.png)

### Badges and a tab that comes and goes

<!-- example: tabs-badge -->
```ruby
tabs do
  tab "Chat", badge: -> { unread }, badge_color: :info do
    list messages
  end
  if in_party
    tab "Party" do
      list members, text: :name
    end
  end
end
```
![A tab with a badge](images/tabs-badge.png)

### A bar alone

<!-- example: tabs-bar -->
```ruby
stack row: true do
  tabs pages: false, bind: :channel do
    tab "Global", id: :global
    tab "Say", id: :say
  end
  button "Clear", on_click: -> { clear }
end
```
![A bar of tabs beside a button](images/tabs-bar.png)

### A bar of colored tabs with dots

<!-- example: tabs-dots -->
```ruby
tabs pages: false, bind: :channel do
  tab "All", id: :all
  tab "Global", id: :global, badge: -> { unread.include?(:global) }, badge_color: :info
  tab "Party", id: :party, color: [170, 170, 255], badge: -> { unread.include?(:party) }, badge_color: :info
end
```
![A bar of tabs, a tab in its own color, dots on the tabs with news](images/tabs-dots.png)

`badge: true` draws a dot, such as for a chat that holds lines the player has not read; unread
lines are new, so `badge_color: :info` ([Badge](badge.md)). A tab with `color:` writes its title and
the bar under it in that color while picked.

### A bar alone over the list it fills

<!-- example: tabs-bar-enter -->
```ruby
stack row: true do
  tabs pages: false, enter: true, bind: :kind do
    tab "Items", id: :items
    tab "Weapons", id: :weapons
  end
  button "Gold", on_click: -> { offer_gold }
  button "Cancel", on_click: :close
end
list bag, text: :name, bind: :picked
```
![A bar of tabs and buttons over a list](images/tabs-bar-enter.png)

Left and Right walk the tabs and the buttons as one row. With `enter: true`, confirm or a click on
a tab picks it and hands the focus to the part under the bar, here the list the tab fills; Down goes
there too. Cancel in the list comes back to the tab.

### A game window's commands

<!-- example: tabs-game-window -->
```ruby
tabs game_window: scene_window(:category_window), pages: false
```
![The categories of the game's Item screen as tabs](images/tabs-game-window.png)

In a component of [Redraw scene](redraw_scene.md), `game_window:` makes a tab of each command of a
game command window, such as the Item screen's categories, greyed where the game disables it, and
picks the tab of the game's cursor. The keys stay the game's; the pointer on a tab moves the game's
cursor there and a click picks it, as on the game's own windows.

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: tabs -->
Tabs over one page each; only the picked tab's page shows. Each page is a tab, tabs_header holds parts before the tabs in their row, such as a Back button, and tabs_subheader parts under that row that stay as the tabs change.

Written `tabs ...` with a `do ... end` block of markup.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `bind:` | the name of a state |  |  | a state that holds the picked tab, both ways: its id:, else its place from 0 |
| `pages:` | true, false | `true` |  | false makes a bar of tabs alone, whose tabs the arrows walk with the parts beside them |
| `wrap:` | true, false | `false` |  | the tabs go on in a new row when their row is full, such as many tabs in a narrow window |
| `enter:` | true, false | `false` |  | a tab picked moves the focus into its page; on a bar alone, into the part under the bar, such as the list the tab fills |
| `arrows:` | true, false | `false` |  | Left and Right step the tabs too, wherever the focus has no use for them |
| `spacing:` | `0`, `1`, `2`, `3`, `4`, `5`, `6` | `1` |  | room between the row of tabs and the page, 4 px a unit |
| `game_window:` | any value |  |  | a window of the running game scene, such as scene_window(:item_window), which it follows: what it shows, its cursor and scroll, and whether it shows; the window draws nothing while the part is there, and the pointer on the part works the window by the game's rules; nil, for a window the scene lacks, hides the part and leaves the game's drawing |
| `press:` | any value |  |  | { click:, right_click:, wheel:, wheel_frames:, active: } with game_window:, for a window the game turns or pages by keys alone: a click on the part presses the game's button click: once, a right click the button right_click: once, a notch of the wheel over it the buttons of wheel: [away from the player, toward], each a button or an Array pressed together, held for wheel_frames: frames, 1 by default; only while the game window active: names has the cursor, the one it follows by default, or always with active: true |

| Event | Tells |
|---|---|
| `on_change` | the tab the player picked: its id:, else its place from 0 |

**Keys:** Tab and Shift+Tab step the tabs nearest the focus, round at either end; the arrows stay in the page

**Pad:** the shoulders step the tabs nearest the focus; tabs that show a single tab pass them on, such as to the window's on_page

**Mouse:** a click on a tab picks it

**Places:** `tabs_header` (parts before the tabs), `tabs_subheader` (parts under the tabs, over every page), each `tab` by its id
<!-- /generated -->

### Tab

<!-- generated: tab -->
One tab of tabs and its page, a column of parts.

Written `tab title, ...` with a `do ... end` block of markup.
It goes inside `tabs`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `title:` | a text |  | yes | the tab's text |
| `badge:` | any value |  | yes | a count above 0 on a pill at the tab's end, "9+" above 9; true shows a dot |
| `badge_color:` | a color name such as :primary or :rainbow, "#RRGGBB", [r, g, b] or a game text color such as 2 |  |  | the color of what its badge means, such as :info for unread lines; the primary color by default; see badge |
| `color:` | a color name such as :primary or :rainbow, "#RRGGBB", [r, g, b] or a game text color such as 2 |  |  | the tab's own color: its text and the bar under it while it is picked |
| `icon:` | an IconSet index, a name UI.icon gave one, or { file: "Graphics/Pictures/x" } |  |  | an icon drawn before its text |
| `spacing:` | `0`, `1`, `2`, `3`, `4`, `5`, `6` | `1` |  | room between the parts of its page, 4 px a unit |
<!-- /generated -->

### Tabs header

<!-- generated: tabs_header -->
The parts before the tabs in their row, such as a Back button.

Written `tabs_header ...` with a `do ... end` block of markup.
It goes inside `tabs`.
<!-- /generated -->

### Tabs subheader

<!-- generated: tabs_subheader -->
The parts under the row of tabs and over every page, which stay where they are as the tabs change, such as what every page is about.

Written `tabs_subheader ...` with a `do ... end` block of markup.
It goes inside `tabs`.
<!-- /generated -->

<!-- nav -->
---

← [Expansion panels](expansion_panels.md) · [All components](README.md) · [Menu](menu.md) →
<!-- /nav -->
