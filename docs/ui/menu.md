<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Navigation](README.md#navigation)
<!-- /nav -->

# Menu

`menu` is a button that opens a menu of items beside it, as MudBlazor's `MudMenu`, such as the
actions on a party member. Up and Down pick an item and go round and confirm takes it; the pointer
frames the item under it and a click takes that one. Cancel or a click
outside closes the menu. An item may hold items of its own: taking it opens
them in a menu beside its row, and cancel there steps back. A menu lies above every window and
dialog, also one opened after it; it moves with the window it was opened from as the player
Alt-drags it and closes with it, and one menu opens at a time.

`UI.menu` opens the same menu from your code, at a spot, at the pointer, beside a row of a list,
beside a map character or under a part, such as when the player clicks a name.

## Examples

### Items behind a button

<!-- example: menu-items -->
```ruby
menu "Ana", items: ["Invite", "Trade", { text: "Duel", disabled: true, tooltip: "Not in a battle." }],
            on_submit: ->(item) { act_on("Ana", item) }
```
![A button whose menu opens under it, Duel greyed out](images/menu-items.gif)

An item is a text or `{ text:, disabled:, tooltip:, data:, items: }`. `on_submit` gets the item as you
gave it; an item with `disabled: true` is greyed out, buzzes and tells `on_refuse` instead.

### Items of an item

<!-- example: menu-sub -->
```ruby
menu "Party", items: [{ text: "Leader", items: ["Luka", "Alice"] }, { text: "Formation", items: ["Save", "Load"] }, "Status"],
              on_submit: ->(item) { party(item) }
```
![A menu whose item opens a second menu beside its row](images/menu-sub.gif)

### A menu of your own: UI.menu

<!-- example: menu-pointer -->
```ruby
text "Ana", on_click: -> { UI.menu(["Invite", "Trade", "Whisper"], at: :pointer, title: "Ana") { |choice, _index| act_on("Ana", choice) if choice } }
```
![A menu with its title, opened at the pointer over a name](images/menu-pointer.gif)

`UI.menu(choices, ...)` takes the choices as `items:` does and answers a handle (`open?`, `close`,
`id`), or false while another menu is open. Its block gets the choice taken and its place, or nil
when the menu closed without one. Where it opens:

| Param | Where |
|---|---|
| none | in the middle of the screen |
| `at: [x, y]`, `at: :pointer` | its bottom at that spot, or at the pointer |
| `beside: "#members", row: 2` | beside that row of a list, or of a game window such as `"Window_MenuCommand"` or a plugin's `"Foo::PTEdit::Window_PartyMember"` |
| `beside: npc` | beside a map character's sprite, such as an event, `$game_player` or a follower: right of it, else left of it, its top level with the sprite's; it follows the sprite as the map scrolls, hides while the sprite does not show and closes once the character left the map, see [A menu at an NPC](map_characters.md#a-menu-at-an-npc-on-a-right-click) |
| `under: "#ana_name"` | under that part or game window, over it where the room below is short |
| `under: "#options", row: 2` | under the value of that row of a list, at least as wide as the value, as a select's list |

It also takes `title:` (a line over the choices), `most_rows:` (the rows it shows before it
scrolls, 10), `width:` (pixels; as wide as its choices otherwise), `opens: :down` (its top left at
`at:` rather than its bottom) and `if:` (asked every frame as a window's `if:`; anything but true
closes it, such as `if: :map_free`). It always stays on the screen. Its block gets a third value
when it closed without a choice: why, such as `"cancel"`, `"a click outside"` or the answer of
`if:`.
A choice with `disabled: true` is greyed out: taking it buzzes and its `tooltip:` says why, and
`on_refuse: ->(choice, index) { ... }` hears it with its place, such as to log it; the menu stays
open.

```ruby
UI.menu(["Invite", { text: "Duel", disabled: true, tooltip: "Not in a battle." }], at: :pointer,
        on_refuse: ->(choice, _index) { Mod_Framework.log("Duel refused: " + choice[:tooltip]) }) { |choice, _index| act_on(choice) if choice }
```

### A menu for the mouse alone

Closing on cancel and Numpad 0 is the default of every menu. A menu that the player points at
over the map, where cancel must still open the game's menu, turns it off:

```ruby
UI::Game.on_character(:sample_mouse_menu, takes: [:right_click], characters: :events) do |npc, _how|
  UI.menu(["Talk", "Turn to me"], at: :pointer, opens: :down, mouse_only: true, close_on_leave: 90, if: :map_free) do |choice, _index, why|
    npc.start if choice == "Talk"
    npc.turn_toward_player if choice == "Turn to me"
    Mod_Framework.log("the menu at an NPC closed: #{why}") if why
  end
end
```

| Param | What it does |
|---|---|
| `mouse_only: true` | The keys never reach it and it holds none of the game's buttons: the arrows walk the hero, confirm acts on the map, and cancel and Numpad 0 open the game's menu. No row is lit as it opens; the row under the pointer lights and a click takes it; a greyed row shows its tooltip and buzzes. A click outside it, left or right, closes it and goes no further; a right click on it does nothing. At the pointer with `opens: :down` the pointer rests 4 px inside its top left corner, on its padding, and stays inside it near an edge of the screen. |
| `close_on_leave: 90` | It closes once the pointer has been off it that many frames in a row (90 is 1.5 seconds); each return of the pointer starts the count again. |

The `menu` part takes `mouse_only:` and `close_on_leave:` too.

It is a dialog of the UI layer above every window and dialog, and closes with the window it opens from: the part
`under:` or `beside:` names, else the part whose click or confirm your code handles, such as the
log a name was clicked in; `from: "#chat_log"` names another. A choice with `items:` opens them in a
menu beside its row, whose cancel steps back. A menu in the middle of the screen names what closes
it in a line at its foot; a menu at a spot, at the pointer, beside a row or under a part has none,
since it stands where the player looks already. `UI.patch` reaches the menu by its id, `#mf_menu`,
and its parts `#mf_menu_title`, `#mf_menu_list` and `#mf_menu_keys` (the foot line); the menu of
items after it is `#mf_menu_2`, then `#mf_menu_3`.

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: menu -->
A button that opens a menu of items beside it, such as the actions on a player; an item may hold items of its own, which open in a menu beside its row.

Written `menu label, ...`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `label:` | a text |  | yes | the text of the button that opens it |
| `icon:` | an IconSet index, a name UI.icon gave one, or { file: "Graphics/Pictures/x" } |  | yes | an icon on the button that opens it, before its label: |
| `items:` | an Array of items, each a text or { text:, disabled:, tooltip:, data:, items: }, items: making a menu of its own, or a lambda without arguments answering them | `[]` |  | its items, each a text or { text:, disabled:, tooltip:, data:, items: }: disabled: true greys it out, items: opens a menu of its own; a lambda is asked as it opens |
| `side:` | `:bottom`, `:top`, `:right`, `:left` | `:bottom` |  | the side of its button it opens on, lined up with the button's left or top |
| `mouse_only:` | true, false | `false` |  | true: the keys never reach its menu and cancel reaches what lies under it; pointing lights an item, a click takes it, and a click outside, left or right, closes it |
| `close_on_leave:` | a whole number |  |  | the frames after which its menu closes once the pointer stayed off it, such as 90; each return of the pointer starts the count again |

| Event | Tells |
|---|---|
| `on_submit` | the item the player took, as given |
| `on_refuse` | the item with disabled: true the player tried to take, which buzzed |

**Keys:** confirm on its button opens it; Up and Down move and go round; confirm takes an item or opens its items; cancel closes it, or steps back from the items of an item

**Pad:** A opens it and takes; B closes it or steps back

**Mouse:** a click on its button opens it; pointing frames an item and a click takes it; a click outside closes it
<!-- /generated -->

<!-- nav -->
---

← [Tabs](tabs.md) · [All components](README.md) · [Breadcrumbs](breadcrumbs.md) →
<!-- /nav -->
