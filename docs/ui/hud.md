<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Roots](README.md#roots)
<!-- /nav -->

# HUD

`hud` is a box over the map or the battle that never takes the keys, such as a gold counter or the
name of the map. Cancel, the arrows and confirm stay the game's. Show the component whose `render`
describes it with `UI.show`.

It fades in and out as it shows and hides (`fade: false` turns that off; `enter:`, `leave:` and
`motion_frames:` say how and how fast, see [a box of a battle line](#a-box-of-a-battle-line)), and the pointer passes
through it but on its buttons, the parts that show a tooltip and those that take a right click. The HUD parts of one zone stack
away from its edge; `UI.room(:top_left)` tells the pixels they take, for a game window of
your own that keeps clear of them. `UI.room(:top)` counts the HUD parts stacked at the top
and the strips docked along the top edge, so a mod can move a bar of the game's own, such as the
boss's HP bar in battle, below them: `bar.y = UI.room(:top) + 4`. A part the player moved
elsewhere no longer counts, and the top corners count apart (`:top_left`, `:top_right`). The HUDs
of a column a mod defines stack down from a spot of its own, see
[a column of boxes](#a-column-of-boxes).

## Without a class

A HUD without state or methods of its own needs no class: `UI.show` takes its render as a block.
Once it needs state or methods of its own, make it a class.

```ruby
UI.show do
  hud anchor: :top_right do
    text -> { "#{UI::Game.gold} G" }
  end
end
```

## Examples

### In a corner

<!-- example: hud-corner -->
```ruby
hud anchor: :top_right do
  text -> { "#{UI::Game.gold} G" }
end
```
![A gold counter in the top right corner](images/hud-corner.png)

### Above the game's windows

<!-- example: hud-over -->
```ruby
hud anchor: :bottom, layer: :over do
  text "Hold A to skip messages"
end
```
![A line above the game's windows](images/hud-over.png)

### Above every window

<!-- example: hud-notices -->
```ruby
hud anchor: :top_right, layer: :notices, min_size: [160, 32] do
  text "Saved to slot 3"
end
```
![A line at the top right above the game's menu](images/hud-notices.png)

`layer: :notices` puts the box where the framework's notices lie: above every window, dialog and
menu, also the game's, such as a line that must stay in sight while the menu is open. In a zone too
full for its parts it shrinks to its `min_size:` before any part there hides.

### Without a frame

<!-- example: hud-frameless -->
```ruby
hud anchor: :bottom_left, frame: false, width: 160 do
  alert "Saved to slot 3", severity: :success
end
```
![A notice at the bottom left that is all its alert](images/hud-frameless.png)

`frame: false` leaves out the box's frame and background, so only what it holds shows, such as
an alert, which has a plate of its own and takes the width it is given. The framework's toasts
are such boxes.

### A strip along an edge

<!-- example: hud-strip -->
```ruby
hud dock: :top do
  text "Iliasville", typo: :subtitle1
end
```
![A strip along the top edge](images/hud-strip.png)

### A bar docked at its own size

```ruby
hud dock: :bottom, edges: [:top, :bottom, :left, :right], id: :camp_bar, width: 300 do
  stack row: true do
    button "Map", on_click: -> { open_map }
    button "Notes", on_click: -> { open_notes }
  end
end
```

With `edges:` a HUD given `dock:` docks at its own size instead of taking its edge's whole length:
in the middle of its edge, or where the player left it along the edge. It still claims the band of
its height (at the top or the bottom) or its width (at the left or the right) along the whole edge,
so the HUD parts of every zone, the notices among them, keep out of that band, as they keep out of
a strip.

- The player moves it with Alt along its edge, and to another edge `edges:` names once the pointer
  lies 8 px nearer that edge than its own; there it lies at the pointer's place along the edge. It
  never floats free of an edge. Landing within 8 px of a corner of its edge, it lies flush in that
  corner.
- Its side on the screen's edge does not resize; its other sides and corners do.
- With [sizes](#sizes-that-snap) whose lambda takes the edge, each edge has its own list, and the
  HUD moves only to an edge whose list holds its size: `sizes: ->(edge) { edge == :left ? [[66, 300]] : [[300, 32], [66, 300]] }`.
- While Alt is held, its band shows tinted in the look's primary color.
- It keeps its edge, the offset along it and its size under your mod's name and its `id:`.

### Sizes that snap

```ruby
hud anchor: :top_left, id: :camp_leader, resizable: :width, sizes: [170, 204, 240] do
  text "Luka  Lv 30"
end
```

With `sizes:` the player's Alt drag shows only the sizes you list: the box jumps, while the edge is
dragged, to the listed size nearest the pointer, and it never shows a size between them. Each size
is `[width, height]` or `[width, height, :name]`; with `resizable: :width` plain widths, as here,
which leave the height to what the box holds, and with `resizable: :height` plain heights.

- A side alone picks the size nearest on its own axis; a corner picks the one nearest in both sides
  together. The size shown stays until another lies more than 8 px nearer, so the box does not
  flicker at the half-way point.
- The side across from the dragged one stays where it is; on the other axis the middle stays, or a
  side on the screen's edge stays there.
- A size larger than the screen is left out. A kept size snaps too, as the game starts, the screen
  changes or the list changes: one with a name to that name's size while the list holds it, else to
  the nearest.
- A lambda is read at each render, so the list may follow what the mod knows, such as
  `sizes: -> { party_box_shown? ? [170, 204] : [170, 204, 240] }`; a changed list counts at once.
- `neighbor_gap: 8` leaves out the sizes that would come nearer than 8 px to a box of another zone
  in its row, such as a box at the top left that must not grow into one at the top middle; its
  smallest size always stays.

### A height that eases

<!-- example: hud-ease -->
```ruby
hud dock: :top do
  stack tail: true, height: small ? 36 : 86 do
    text "Alma Elma", typo: :subtitle2
    text "Queen Succubus, one of the Four Heavenly Knights", typo: :caption
    progress value: 68, label: "HP"
  end
end
```
![A strip along the top that turns small, easing to its new height, its title gone and its bar kept](images/hud-ease.gif)

A part of a HUD whose `height:` changes from one number of pixels to another eases there over a
few frames, so the HUD and the parts docked beside it slide along instead of jumping; with
Animations off it takes the new height at once. Here the strip turns small: `tail: true` keeps
its newest rows, so the bar stays and the title gives way.

### Sliding in

<!-- example: hud-slide -->
```ruby
hud anchor: :top_left, enter: :slide, hide_while: -> { $game_player.moving? } do
  text UI::Game.map_name, typo: :subtitle1
end
```
![A banner with the map's name sliding in from the left edge, and out again while the player walks](images/hud-slide.gif)

`enter: :slide` slides the HUD in from beyond the screen's edge at its zone as it fades in, and
out there again as it hides or closes, as a toast does: a zone at the left from the left, one at
the right from the right, the top from above, the bottom and the center from below, and a HUD at
a spot from the edge nearest it. It slides over the frames it fades, so with `fade: false` or
Animations off it shows and hides at once.

### A box of a battle line

<!-- example: hud-plate -->
```ruby
leader = UI::Game.leader
hud at: -> { [8, line_top] }, width: 288, enter: :move, leave: :fade, motion_frames: [15, 30],
    background: { color: [0, 0, 0, 170], fade: [:right, 48] }, border: false, padding: 2 do
  stack row: true do
    avatar face: [leader.face_name, leader.face_index], shape: :box, background: false
    stack spacing: 0, grow: 1 do
      text leader.name, color: [120, 220, 120], typo: :body2, line_height: 18
      text "Stand back, I will take this one!", typo: :body2, line_height: 18, wrap: true
    end
  end
end
```
![A see-through plate at the left with the leader's face, name and line, thinning to nothing toward the screen's middle](images/hud-plate.png)

A battle message box: a plain see-through plate whose last 48 px thin out toward the battle, the
speaker's face from its face file, and lines 18 px apart.

- `enter:` is how the HUD comes, `leave:` how it goes, by default the way it came: `:fade`,
  `:slide` (slides while it fades) or `:move` (slides without fading). Here it slides in opaque and
  fades out in place.
- `motion_frames:` is how many frames each takes, one number for both or `[in, out]`; the look's
  fade frames by default, 12 in the built-in looks. The slide eases out as it comes and in as it
  goes; the fade counts up as it comes and down in whole steps as it goes.
- `at:` given as a lambda is read every frame: the HUD jumps to a new spot the frame the answer
  changes, without a motion between the spots, and one still sliding in keeps sliding at the new
  spot. A HUD at a spot slides from the screen's edge nearest it, so a box at the right comes from
  the right.
- The handle `UI.show` answers takes it off with `hide`, after its `leave:`, or with
  `hide(at_once: true)` in the same frame, also a box still fading out after a `hide`, such as
  every box at a battle's end.

### A column of boxes

A mod defines a column once, as it loads, and each box joins it with `column:`:

```ruby
UI.column :battle_left, at: [8, 88], gap: 8
```

<!-- example: hud-column -->
```ruby
hud column: :battle_left, id: :luka_line, width: 288, enter: :move, leave: :fade,
    background: [0, 0, 0, 170], border: false, padding: 2 do
  text "Luka", color: [120, 220, 120], typo: :body2
  text "Stand back, I will take this one!", typo: :body2, wrap: true
end
```
![A see-through box at the left with a name and a line, the top of a column of battle lines](images/hud-column.png)

- The column stacks its boxes down from `at:`, each by the height its layout gives it plus `gap:`
  pixels, so the mod never measures a box. The newest lies on top; the others jump down by its
  height and the gap the frame it comes, without sliding, while it comes as its `enter:` says.
- A box that leaves, by `hide` or while its `hide_while:` answers true, keeps its place until its
  `leave:` ends; then the boxes below close up at once.
- `anchor:` says where the spot's x counts from: the screen's left edge with `:top_left` (the
  default), its middle with `:top` or its right edge with `:top_right`. The column stays there at
  every screen resolution and UI size: `UI.column :battle_right, at: [8, 88], anchor: :top_right`
  keeps its boxes 8 pixels from the right edge. Do not work an edge out from `Graphics.width` as the
  mod loads: it changes with the resolution.
- `align:` says which edge of each box lies at the spot's x: `:left`, `:right`, or `:center` for its
  middle. Unless told it follows `anchor:`, so a strip at the top whose width the mod does not know
  takes only `UI.column :battle_top, at: [0, 52], gap: 2, anchor: :top`. A box slides in from the
  side its column lines up on.
- A box in a column leaves its `anchor:`, `dock:` and `at:` aside and does not move with Alt. One
  naming a column no `UI.column` defined shows at its own place, and the log says so; it joins the
  column once a `UI.column` defines it.
- Defining a column again, such as at another spot when the screen changes, moves the boxes shown
  in it there at once.
- Give each box an `id:` of its own: `UI.show` brings a shown box of the same id forward instead of
  showing another.

### Where the game places its windows

```ruby
hud at: :game_window do
  paper visible: game_window.shown?(:name_window) do
    contents game_window: game_window.window(:name_window)
  end
end
```

In a component of [Replace window](replace_window.md#the-games-message-and-the-boxes-it-keeps),
`at: :game_window` lays each part directly in the hud where the game places the window that part
draws, such as the message's name box joined to its corner, moved into the band the game's windows
take in the middle of the screen. The hud begins at the parts it shows and is as large as they are. It
has no frame of its own, does not move with Alt and shows over a CG, as the game's
windows do, such as the message over a story picture or in the novel. It lies over every hud of
`layer: :hud`, whatever its `z:`, as the game's windows lie over the HUD parts; so does a component
of Replace window, and a hud whose parts draw a game window. A window whose top or bottom
lies on an edge of [UI.game_room](component.md), the room beside the parts docked along the
screen's edges, draws flush on the docked part there, such as the message a mod keeps above its bar,
and the boxes joined to it move with it.

```ruby
hud at: :game_window, box: :bottom do
  paper do
    contents game_window: game_window.window
  end
end
```

`box: :bottom` lays the game's whole screen at the bottom middle of the framework's instead, so the
windows keep their places to one another at every *UI Size*, such as the battle's skill list right
above its band. A replaced window that lies in a viewport, such as the battle's commands in the
band that slides between them, has its hud lie on the viewport's rectangle: what the parts draw is
cut to it as the game's viewport cuts its windows, and they hide while the viewport hides.

```ruby
hud at: :game_window, box: :art do
  paper do
    contents game_window: game_window.window
  end
end
```

`box: :art` lays the game's whole screen over the whole of the framework's instead, as the game's
art lies at the resolution's size, such as the poker's cards, while the windows draw smaller at
*Medium* and *Small*. Each window keeps its place on the art along each side by how the game lines
it up: one flush with an edge of the game's screen stays flush with that edge, such as the slot's
prize table at the top right, one across the whole screen or in its middle stays in the middle,
such as the poker's hands, and any other keeps the place of its top or its left on the art, such
as the poker's bet over the cards' top. A window whose top lies on the foot of another window drawn
so stays joined under it, such as the battle's poker hands under its help.

### Out of the way of a message

`hide_while:` is asked every frame. `:top_message` hides the box while the game's message shows at
the top of the screen, where it would cover the box; a lambda hides it while it answers true.

<!-- example: hud-top-message -->
```ruby
hud anchor: :top_left, hide_while: :top_message do
  text "Luka  Lv 30"
end
```
![A box at the top left fading out under a message at the top and back once it closed](images/hud-top-message.gif)

### A line the pointer passes through

<!-- example: hud-info -->
```ruby
hud anchor: :bottom_left, mouse: :none do
  text "Found 3 Herbs."
end
```
![A line of info at the bottom left](images/hud-info.png)

### A right click

```ruby
hud anchor: :bottom_right do
  button "Herb", tooltip: "Use a Medicinal Herb", on_click: -> { use_herb },
         on_right_click: -> { UI.menu(["Medicinal Herb", "Antidote", "Clear"], at: :pointer) { |choice, _index| place(choice) if choice } }
end
```

`on_right_click:` takes a right click on any part, here a button whose right click opens a small
menu at the pointer to change what it uses. The right click goes no further: on the map it opens
no game menu, and over a window it cancels nothing. On a disabled part it buzzes; to grey what a
part holds and keep its right click, put `disabled:` with `inert: true` on a part inside it. A part without
it keeps the right click as before: on the map the game's menu, in a window cancel or the menu of
its `context_menu:`.

### Over a character's head

With `follow:` the box stays beside a map character: `:player`, an event, or an event's id on this
map. It lies over the head (`side: :top`), under the feet (`:bottom`) or on the character
(`:middle`), above the map's pictures, and hides while the character is gone or see-through. Boxes
that follow one tile stack upward. A box that moves off a HUD that stays put keeps 2 pixels to it,
or as many as fit.

<!-- example: hud-follow -->
```ruby
hud follow: :player, side: :top do
  text "Luka", plate: true
end
```
![A name over the player's head](images/hud-follow.png)

### Over the map behind a menu

<!-- example: hud-behind-menu -->
```ruby
hud follow: :player, side: :top, shown_in: [Scene_Map, Scene_Menu], mouse: :none do
  text "Luka", plate: true
end
```
![A name over the player's head on the map that stays dimmed behind the game's menu](images/hud-behind-menu.png)

Where a scene draws the map on behind its windows, such as a menu over a map that goes on moving,
a box that follows a character shows there too once `shown_in:` names that scene, under Game
Screens New Look as under Old Look. It belongs to that map, like the characters on it: it lies on
the viewport of the character's sprite on that map, under every window of the menu, the New Look
window too, so a tone the scene puts on that map tints the box too. Where the scene draws no such
map, or keeps the map hidden behind it, the character shows nowhere and the box hides.

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: hud -->
A box over the map or the battle that never takes the keys, or one that follows a map character. UI.show shows a component whose top part is one.

Written `hud ...` with a `do ... end` block of markup.
Opened by `UI.show`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `at:` | [x, y], or :game_window in a component of UI.replace_window |  | yes | an exact spot [x, y] on the screen instead of its zone, rarely needed; a lambda is read every frame, and it jumps to a new spot the frame the answer changes; :game_window in a component of UI.replace_window lays each part directly in it where the game places the window that part draws, its own game_window: or the first inside it, moved into the band of the framework's screen, without a frame, not moved with Alt and shown over a CG as the game's windows; a replaced window in a viewport, such as the battle's band, cuts the parts to the viewport's rectangle and hides them while the viewport hides |
| `movable:` | true, false | `true` |  | false keeps the player from moving it with Alt |
| `save_place:` | true, false | `true` |  | false keeps the place the player moved it to only until it opens again, never in the settings, such as a box that finds its own place for each line |
| `shown_in:` | scene classes or patterns of their names |  |  | the only scenes it shows in; elsewhere it fades out without closing and keeps its place; without it, it hides on the title and the game over |
| `place_name:` | a text |  |  | the name the player sees for its stored place |
| `if:` | a lambda answering true or why not, or :map_free |  |  | asked every frame; anything but true closes it, the answer its reason |
| `z:` | a whole number |  |  | which root lies above which within the band of its layer, 0 by default |
| `box:` | `:bottom`, `:art` |  |  | with at: :game_window, :bottom lays the game's whole screen at the bottom middle of the framework's, so the windows keep their places to one another at every UI Size, such as a list right above the battle's band; :art lays it over the whole screen as the game's art lies, each window keeping its place on the art: flush with an edge it stays flush, in the middle it stays in the middle, else its start keeps its place, and a window right under another stays joined to it; by default each window moves into the band in the screen's middle |
| `anchor:` | `:top_left`, `:top`, `:top_right`, `:left`, `:center`, `:right`, `:bottom_left`, `:bottom`, `:bottom_right` | `:top_left` |  | the zone of the screen it stacks in with the other parts there, by order: and then the load order of their mods |
| `dock:` | `:left`, `:right`, `:top`, `:bottom` |  |  | the edge of the screen it takes the whole length of, such as a boss strip; the zones keep clear of it |
| `edges:` | a Symbol or an Array of Symbols |  |  | with dock:, the edges the player may move it to with Alt: it docks at its own size, in the middle of its edge or where the player left it, and claims the band of its height (at the top or bottom) or width along the whole edge, which the zones keep clear of; it moves to another of these edges once the pointer lies 8 px nearer it and that edge's sizes: hold its size, and never floats free; while Alt is held its band shows tinted |
| `order:` | a whole number | `0` |  | its place in its zone's stack, lower nearer the edge; notices are 100 |
| `link:` | :player, a map character such as an event, a sprite, or an event's id on this map |  |  | a map character a thin line in the theme's edge color runs to from its edge, up or down to the character's feet and across to its side, such as from a box to the character it speaks for; it shows while the character shows |
| `column:` | a Symbol or a text |  |  | the name of a column UI.column defined, which it joins as it shows: the column stacks its huds down from its spot, the newest on top, and one that leaves keeps its place until its leave: ends; anchor:, dock: and at: give way, and it does not move with Alt; a name no UI.column defined leaves it at its own place, logged |
| `layer:` | `:hud`, `:over`, `:notices` | `:hud` |  | :hud lies under the game's windows, :over above them, :notices above every window and dialog with the notices, such as a notice of your own; in a zone too full for its parts, a hud in :notices shrinks to its min_size: first |
| `resizable:` | `false`, `true`, `:width`, `:height` | `false` |  | the player resizes it with Alt |
| `sizes:` | an Array of sizes, each [width, height] or [width, height, :name], plain widths or heights, or a lambda answering them, taking the edge with dock: |  |  | with resizable:, the only sizes the player's Alt drag shows, each [width, height] or [width, height, :name], or plain widths with resizable: :width and heights with :height; the drag jumps live to the one nearest the pointer, and a kept size snaps to them as the list changes; a lambda is read at each render, and with dock: and edges: it is asked once for each edge, which it takes |
| `neighbor_gap:` | a whole number |  |  | with sizes: and anchor:, the least pixels it keeps from a hud of another zone in its row whose rows it shares: a size that would end nearer is not offered, the first always is, while both lie in their zones; a kept size shows as the widest offered and comes back once it is offered again |
| `hide_while:` | a lambda answering true while it hides, true, false, or :top_message |  |  | asked every frame: while it answers true it fades out without closing, keeps its place and frees its room in its zone; :top_message hides it while the game's message shows at the top of the screen |
| `mouse:` | `:parts`, `:all`, `:none` | `:parts` |  | :parts takes the pointer only on its parts that take clicks or a right click, show a tooltip or scroll by the wheel, such as a long text, and lets it through elsewhere, :all on all of it, :none nowhere, such as a line of info |
| `fade:` | true, false | `true` |  | it comes and goes by enter: and leave: as it shows and hides; false shows and hides it at once |
| `enter:` | `:fade`, `:slide`, `:move` | `:fade` |  | how it comes as it shows: :fade fades it in; :slide also slides it in from beyond the screen's edge at its zone as it fades in, as a toast does: the top left, left and bottom left from the left, the top from above, the bottom and the center from below, one at a spot from the edge nearest it; :move slides it so without fading |
| `leave:` | `:fade`, `:slide`, `:move` |  |  | how it goes as it hides or closes, the way enter: comes reversed: out there by :slide or :move; enter:'s by default |
| `motion_frames:` | a whole number of frames, or [in, out], nil in either for the look's |  |  | the frames its coming and its going take, one number for both or [in, out], such as [15, 30], or [nil, 1] to come in the look's frames and go at once; the look's fade frames by default, 12 in the built-in looks |
| `frame:` | true, false | `true` |  | false draws neither its frame nor its background and keeps no room for them, so only what it holds shows, such as a notice that is all its alert |
| `quiet_close:` | true, false | `false` |  | a script closing it in a frame confirm or cancel went down leaves that press to the game, for a hud no press closes, such as a nameplate taken off as its character leaves reach; by default that press stays away from the scene to the frame's end, as it may have closed the hud |
| `plate_opacity:` | a whole number |  |  | how see-through its frame and background draw, 0 to 255, on top of the look's own; what it holds and an animated color stay whole |
| `follow:` | :player, a map character such as an event, a sprite, or an event's id on this map |  |  | the map character it lies beside, above the map's pictures and the screen's tone and flash; it hides while the character is gone, see-through or on another map, and shows over a CG; huds that follow one tile stack upward in the order they opened; with shown_in: naming a menu scene that draws the map on behind its windows, it shows on that map too; anchor:, dock: and at: give way, and it does not move with Alt |
| `side:` | `:top`, `:bottom`, `:middle`, `:left`, `:right` | `:top` |  | with follow:, over the character's head, under its feet, on it, or beside it at its left or right, its middle about the height of the character's head |
| `flip:` | true, false | `false` |  | with follow:, it takes the other side where its own leaves the screen or a HUD that stays put covers it even moved along that side by up to 40 pixels of a 1280x960 screen, or where the screen's edge and the boxes before it would push it more than 40 pixels of a 1280x960 screen from its character and the other side pushes it less: the bottom for the top, the right for the left, and back |
| `sides:` | an Array |  |  | with follow:, the sides of the character it may take, such as [:left, :right, :top, :bottom], in place of side: and flip:: it takes the one that covers the fewest other characters among those on the screen, clear of the HUDs that stay put and moved no more than 40 pixels of a 1280x960 screen, each judged where it would lie moved off the HUDs and the figures drawn there, the earlier on a tie, and keeps it while it stays so; a bubble with pin: also takes :top_right, :top_left, :bottom_right and :bottom_left, above or below the character with its body stretching right or left of its pin |
| `preferred_side:` | `:top`, `:bottom`, `:left`, `:right`, `:top_right`, `:top_left`, `:bottom_right`, `:bottom_left` |  |  | with sides:, the side among them it takes where that side lies clear as sides: judges it, or where no side does, such as the side the one before it took; else it picks among the clear sides as without it |
| `on_screen:` | true, false | `false` |  | with follow:, it slides back onto the screen whole at the screen's edges |
| `lift:` | a whole number |  |  | with follow:, the pixels of the character above its feet its side lies at, in place of the top of the character's frame, such as just above the head of a figure shorter than its frame; they grow with the map's zoom |
| `stacking:` | true, false | `false` |  | with follow:, it moves off the huds with stacking: placed before it that it would overlap, up over them on the top side, or down under them where up would leave the screen, and down under them on the bottom, as the nameplates of games stack, so each stays readable |

| Event | Tells |
|---|---|
| `on_open` | once it shows |
| `on_close` | why it closed: :cancel, :button, :hotkey, :script, :scene, :outside or the gate's answer |
| `on_resize` | its new size, [width, height], as it takes its first place and each time the player's drag or a snap to its sizes: changes it |

**Keys:** none: cancel, the arrows and confirm stay the game's, also after a click on its buttons

**Mouse:** as mouse: says: clicks on its buttons, while the pointer passes through the rest; Alt-drag moves it
<!-- /generated -->

<!-- nav -->
---

← [Dialog](dialog.md) · [All components](README.md) · [Popover](popover.md) →
<!-- /nav -->
