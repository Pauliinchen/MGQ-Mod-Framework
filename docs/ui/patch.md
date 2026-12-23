<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Services](README.md#services)
<!-- /nav -->

# Patch

`UI.patch(selector) { |t| ... }` changes a window of another mod, one of the framework's screens
or one of the game's windows, by the ids, classes and types its owner gave, without touching its
code. The block runs each time such a part renders, after its owner's render, so the changes stay.
PARTS.md, shipped in `Patch/Mod_Framework`, lists the ids of the framework's screens and of the game's title and menu.

## Examples

### The game's menu, renamed and trimmed

<!-- example: patch-menu -->
```ruby
UI.patch "Window_MenuCommand" do |menu|
  menu.set "#formation", text: "Party Order"
  menu.hide "#library"
end
```
![The game's menu with Formation named Party Order and no Library command](images/patch-menu.png)

A game window is named by its class, and a command by its symbol inside it. `set` on a command
changes its `text:`, `disabled:`, `visible:`, `icon:` and `badge:`; `hide` takes it off the list,
and the window is as tall as the commands left. [Command](command.md) adds commands of your own.
While a patch adds commands to a window or changes its commands, the commands the game disables
there grey out as the framework's disabled parts do; a window whose patches only hide commands or
set the window's own params draws them as the game does.

### The gold window see-through

<!-- example: patch-gold -->
```ruby
UI.patch("Window_Gold") { |gold| gold.set opacity: 160 }
```
![The gold window, the map showing through it](images/patch-gold.png)

`opacity:` dims the window's frame and background, from 255 whole to 0 for neither, on top of how
see-through the look draws them; its text stays whole. It follows the game's own `opacity` of the
window, as a script that fades a window sets it; the window's `back_opacity` counts only under Old
Look, since the look says how see-through a back is. In a screen the framework draws in one frame,
such as the menu, a window has no frame of its own to dim.

`set` on a game window itself takes `opacity:`, `anchor:`, `at:`, `width:`, `height:`, `theme:`,
`movable: true`, `key_help: true`, `cover:`, `cancel: :ok` and `amount: true`, and keeps them when the
game's scene moves the window again; `draw:`, `id:`, `box:`, `zone:`, `press:` and `z:` change the framework's
view of it, see [Game windows](game_windows.md). `cover: "#id"` lays the window exactly over a part of the framework, such as a
pane of a screen [Redraw scene](redraw_scene.md) draws, in its place and size while the part shows.
`cancel: :ok` has cancel and Numpad 0 do what confirm does on a window that reads only confirm, such
as the game's result line of a job change, so every box has the cancel way out.
`amount: true` has the pointer work a window whose arrows change an amount, such as the Shop's number
or the Storehouse's Held and Stored box: a notch of the wheel over it presses Right, away from the
player, or Left, toward, once; a click on it confirms and a right click cancels. The framework sets it
on those two windows itself.
`hide` with no selector hides the whole window, which the game's scripts still see as they set it.

### The Party Formation's list and pane alone, in the middle

<!-- example: patch-formation-frame -->
```ruby
module Formation_Box
  UI = Mod_Framework::UI

  # The box's width and height, and the list's height at its top; the pane takes the rest.
  BOX = [344, 270]
  LIST_HEIGHT = 136

  # Tells the box's left and top: in the middle of the screen.
  def self.place
    [(Graphics.width - BOX[0]) / 2, (Graphics.height - BOX[1]) / 2]
  end

  UI.patch "Foo::PTEdit::Window_PartyMember" do |list|
    left, top = place
    list.set at: [left, top], width: BOX[0], height: LIST_HEIGHT
  end
  UI.patch "Foo::PTEdit::Window_ActorStatus" do |pane|
    left, top = place
    pane.set at: [left, top + LIST_HEIGHT], width: BOX[0], height: BOX[1] - LIST_HEIGHT, key_help: true
  end
  UI.patch("Foo::PTEdit::Window_WaitMember") { |waiting| waiting.hide }
  UI.patch("Foo::PTEdit::Window_SortEval") { |sort| sort.hide }
end
```
![The Party Formation's list over its detail pane in the middle of the screen, the map around it](images/patch-formation-frame.png)

A mod that shows the party in a small box, such as a view of another player's party, works out the
box's place from `Graphics.width` and `Graphics.height`, the screen the Party Formation lays out its
windows on, so the box stands in the middle at every screen size; fixed numbers hold at 640x480
alone. The list shows four rows here and scrolls past them; the pane draws its contents anew at its
new width and stands 14 px taller than the game draws it, the height of the key help line, so the
line stays clear of the Affection value. `key_help: true` puts the screen's key help line, which the game
draws at the screen's bottom right corner, at that window's bottom right corner; `key_help: false`
leaves the line out while that window is there, for a mod that shows a key help of its own in the
screen, such as a window drawn in the place of the pane by [Replace window](replace_window.md). A hidden window
that works keys of its own, such as the sort line, which sorts the waiting members, stops them while
it is hidden, and the key help leaves out its entry; the log names both once per screen.

A screen the framework draws as a window over the map, such as the Party Formation, keeps the
game's drawing while a patch places one of its windows with `at:` or [Replace window](replace_window.md)
draws one, so a layout like this one holds; the log names the window once.

### A pick let through only sometimes

```ruby
UI.patch "Window_MenuCommand" do |menu|
  menu.on "#save", :click do |original|
    original.call if UI::Game.switch(12)
  end
end
```

`on` wraps the handler of a pick, the game's own too: `original.call` runs it, and a block that
does not call it takes the pick in its place, refusing it as here or doing something else, which
the log names, while the menu keeps the keys. `on :cancel` with no selector wraps the window's
cancel.

### The members who stay out of battle greyed in the formation list

<!-- example: patch-formation-rows -->
```ruby
UI.patch "Window_MenuStatus" do |formation|
  formation.rows do |rows|
    fighting = $game_party.battle_members.size
    rows.map do |row|
      next row if row[:index] < fighting

      row.merge(grey: true, line_above: row[:index] == fighting ? :error : nil)
    end
  end
end
```
![The formation list with the members past the fighting ones greyed under a red line](images/patch-formation-rows.png)

### The party leader's name in gold in the battle's status

<!-- example: patch-battle-name -->
```ruby
UI.patch "Window_BattleStatus" do |status|
  status.rows do |rows|
    rows.map { |row| row[:index] == 0 ? row.merge(name_color: :gold) : row }
  end
end
```
![The battle's status with the party leader's name in gold](images/patch-battle-name.png)

`rows` on a game list window, such as the menu's status list or the battle's, gets one `{ index: }`
per row each time the window draws its rows, and the looks you merge into a row apply to it:

| Look | Does |
|---|---|
| `name_color:` | draws the character's name in that color: a color name, `"#RRGGBB"`, `[r, g, b]` or a game text color such as 16 |
| `name:` | shows that text in place of the character's name, or of a command's text |
| `grey: true` | greys the row's texts, faces and icons |
| `line_above:` | draws a line of that color along the row's top edge |

The name is what the game draws with its `draw_actor_name` methods. On a command window, `rows` gets
the commands, and a command takes `name_color:`, `grey:`, `line_above:` and `name:` the same way:
its `name:` is the text it shows, and `game_name:` its text in the game's list, which keeps that
text when you give another `name:`, so the game still reads its own. A window of a nested class is
named by its whole class name, such as `"Foo::PTEdit::Window_PartyMember"`, the party edit's list,
and a patch reaches a class that is defined after it once a window of it is made. `read` on a game
window reads a value it keeps, such as `party.read(:actors)`, the ids of the characters the party
edit holds while the player edits it.

### A button in another mod's window

```ruby
UI.patch "#ew_equipment_window" do |w|
  w.set "#ew_stats stat_grid", size: :small
  w.append "#ew_buttons" do
    button "Compare", variant: :outlined, on_click: -> { compare(w.read(:actor)) }
  end
end
```

This adds a Compare button to the Equipment Window and draws its stats small, by the ids it gives,
which start with its prefix `ew_`. `read` takes a value the
owner exposed with `expose :actor`. A part your patch adds keeps its focus and state as the owner
renders again, and mods loaded after yours patch it by the `id:` you give it, such as
`#Gear_Compare/compare` for `id: :compare` in a mod named Gear_Compare.

## Selectors

| Selector | Names |
|---|---|
| `#id` | a part by its id |
| `#Owner/id` | one mod's part of that id, when two mods share an id |
| `.name` | the parts with `class: :name` |
| `list`, `"Party_Picker::MemberCard"` | the parts of a built-in or of a component class |
| `"#camp_notes list"` | a space means inside, `>` directly inside; at most three steps |
| `Window_MenuCommand`, `Window_Command` | a game window by its class; `Window_Command` names every command window |
| `"Foo::PTEdit::Window_PartyMember"` | a game window of a nested class by its whole name |
| `"Window_MenuCommand #equip"` | a command of a game command window by its symbol |

## Operations

Each operation takes a selector of parts inside the named part, or none for the named part itself.

| Operation | Does |
|---|---|
| `t.set "#title", text: "..."` | sets params, which win over the owner's and are checked like markup |
| `t.before`, `t.after`, `t.prepend`, `t.append` | add the markup of their block next to the parts or inside them |
| `t.hide "#close"` | hides parts; hiding wins over a set |
| `t.replace "#badge", BigBadge` | puts your component in a part's place; not on a game window, whose place [Replace window](replace_window.md) takes |
| `t.on "#clear", :click do \|original\| ... end` | wraps a handler; not calling `original.call` takes the event in its place, refusing it or doing something else |
| `t.rows "#notes" do \|rows\| ... end` | changes the rows of a list or an options list after the owner made them; on a game window, its commands or its rows' looks |
| `t.read(:count)` | reads a value the owner exposed with `expose`; on a game window, a value it keeps, such as `:actors` |

## Order and failures

- Patches apply in the load order of their mods. When two mods set the same param of a part, the
  one loaded last wins, and the log names both.
- Inside the block `self` is your mod's own, so its methods work, but an `@variable` belongs to the
  block's helper: use methods or local variables there.
- A patch that raises is logged with your file and line and stays off for that window for the rest
  of the session; the window shows without it. A selector that matches nothing is logged once with
  the ids and types found there.

<!-- nav -->
---

← [Redraw scene](redraw_scene.md) · [All components](README.md) · [Speaker list](speaker_list.md) →
<!-- /nav -->
