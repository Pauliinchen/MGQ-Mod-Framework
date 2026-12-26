<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Services](README.md#services)
<!-- /nav -->

# Redraw scene

`UI.redraw_scene(SceneClass, Component, if:, params:, size:)` draws one of the game's scenes through a
component of your own while the scene itself runs on: the game still makes its windows, moves the
cursor between them, reads every key and does every action, and only the drawing is yours. The
component opens as a scene of exactly that class starts and closes as it ends, so
`Scene_Storehouse`, which is built on `Scene_Item`, keeps its own drawing. Its render describes a
`window`, which opens in the middle over the map as it stood, neither blurred nor darkened, and
lies under the game's windows, so a window of the scene you leave to the game, such as its Equip
Info, shows over it. While its parts all hide, as while the game hides the scene's windows behind
its Equip Info, the window hides too, and it shows again in its place with them. The player moves
it with Alt as any window, and it opens where it was left.
While the window of a menu scene shows, the HUDs and the windows on `layer: :hud` or `:over` hide,
also from the picture of the map behind it; a scene that shows no map behind it, such as the title,
keeps them.

## Examples

### The game's Item screen as one window

<!-- example: redraw_scene-item -->
```ruby
# Once, as the mod loads:
module Item_Look
  UI = Mod_Framework::UI

  # The game's Item screen: its help, its categories, its items and its key help in one window.
  class ItemScreen < UI::Component
    def render
      window UI::Game.term(:item), id: :item_look do
        text game_window: scene_window(:help_window), most_lines: 2
        tabs game_window: scene_window(:category_window), pages: false
        list game_window: scene_window(:item_window), columns: 2, rows_shown: 10
        key_help game: true
      end
    end
  end

  UI.redraw_scene Scene_Item, ItemScreen, if: -> { UI.new_look? }
end

# In render: nothing; the menu's Item opens the window in place of the game's full screen.
```
![The menu's Item in one window: its help, its categories, its items and its key help](images/redraw_scene-item.png)

`scene_window(:item_window)` finds the scene's window by the variable the game keeps it in, or
`scene_window(Window_ItemList)` by its class; where the scene has no such window, such as in another
translation, it answers nil, the part hides and the game draws that window itself, logged once. A
render that reads a window renders again once the window changes: its cursor, its rows, which
window is active, its scroll, whether it shows and its text.
A part with `visible: false` that follows a game window keeps that window from drawing, for a window
the screen leaves out, such as the empty frame the game's Shop shows under its commands.

Each part with `game_window:` draws what its window shows, and the window draws nothing while the
part is there: [text](text.md#a-game-windows-text) its text, [tabs](tabs.md#a-game-windows-commands)
its commands, [list](list.md#a-game-windows-rows) its rows, [contents](contents.md) whatever it
draws, as the game lays it out, such as the party list with its faces and bars. The keys stay the
game's, also the keybinds the player moved, and the pointer on a part works its window as on the
game's own windows: pointing at a row of the window that has the cursor moves the cursor there, a
click picks it, a right click goes back and the wheel scrolls.
[Key help](key_help.md#the-game-screens-own-line) with `game: true` shows the scene's own key help
line in the game's words.

### The game's menu screens in the screen frame

While Game Screens says New Look, every menu screen of the game that no component redraws, the
menu and its screens, the town screens, the Library, Save and Load, Game End and the title's
commands among them, opens in one window over the map, its screen frame. The scene runs as on the
game's 640x480 screen, and the frame shows the windows the game shows, each as the game draws it: a
help window's text, a row of commands as [tabs](tabs.md#a-game-windows-commands), and a row whose
[patch](game_windows.md) names its `tabs:` too, as wide as the game's window or as its tabs need
where that is wider, the frame widening just enough for them, as for Warp's four worlds, a column of commands as a
[list](list.md#a-game-windows-rows), any other window as [contents](contents.md),
laid out as the game places them, the gap of a hidden one closed, a row the game lays over the top
of a list before it. Windows of one class the scene keeps in a list, such as the save files or the
Gem screen's sockets, draw as one list of the windows in sight, also where the scene keeps each of
them in a variable of its own too. Each is as big as what it shows, not the game's rectangle: a help holds two
lines, one where the game's help holds one, as on Save and Load, more where its text wraps into
more, and keeps the tallest height it needed until the screen closes, so the windows under it stay
put; a list shows the game's rows. A window that draws nothing and has no cursor hides, unless it lies beside one that draws, such
as the sockets of Gem Equip before a piece of gear is picked, whose room keeps the gems right of
them where the game puts them; a window the game opens over another, smaller than it or drawn
above it, such as a question, Equip Info, the translation's Detailed Info, the cap message or the
Shop's "Who will equip this?", lies in a frame above the others where the game puts it, flush with
an edge or in the middle as it is there. One in the middle lies in the room under the help,
never covering it, and the window keeps the height of the windows it shows: the frame is never
taller than that room, its list shows the whole rows that fit, as the game's own lists do, and
scrolls the rest, and the frame lies in the middle of the room. A window counts only where its viewport shows it, so the windows the game
narrows beside the target list lie beside it, not over it. The game's key help line shows at the foot and takes no room while the game
shows none. The window keeps the tallest height it had while the same windows show, so it neither
shrinks nor moves as the game hides its key help line, as while Ability's Ability Set box shows: the
windows take that room, and a box lies in all of it where the game puts it. Once other windows show,
such as an ability's details in place of the lists or the target list alone, it takes their height. As
windows that showed before show again, such as after the target list or the game's Equip Info, the
window takes back the height it had with them.
Only the game's own scenes and windows are framed; a mod's keep their own drawing.

A call without a component tunes a screen's frame, each window named by the variable the scene keeps
it in, one that another window keeps by that window's name and its own variable's, such as
`param_setting_window_custom_window`:

```ruby
UI.redraw_scene Scene_Shop, title: "Shop", size: [640, 528]
UI.redraw_scene Scene_Config, title: "Config", trim: { config_window: true },
                              instead: { tone_config_window: :config_window }
```

| Option | Takes | Does |
|---|---|---|
| `title:` | a text, or a lambda answering one | the window's title; none without it |
| `id:` | a Symbol | the window's id, `mf_` and the scene's class name in lower case without it |
| `size:` | `[width, height]` | the window's largest size, see [below](#a-window-that-fits-every-screen) |
| `keys:` | `:over`, or a window | the key help over the bottom corner of the windows, or the text of that window as the key help |
| `foot:` | a window | that window drawn in the middle of the room left of the key help, such as a page line |
| `alone:` | windows | while one of them shows, it shows alone with the boxes over it, such as the target list |
| `instead:` | `{ window => windows }` | while the window shows, it takes the place of the first window it names, and those it names hide |
| `trim:` | `{ window => true, :left or :bottom }` | the window narrows to what its rows draw, from its leftmost drawing too, or ends under its lowest drawing, as low as its tallest page so far |
| `width:` | `{ window => pixels }` | the window's width inside its frame; tabs take at least that, more where their tabs need it |
| `height:` | `{ window => pixels }` | the room the window keeps, whatever its own height, so a box the game opens over that room lies over it, also while the game makes the window lower, as Warp's places for a world of one place; keep it within the room down to the window under it, or that window counts as lying over it |
| `rows:` | `{ window => count }` | how many rows of the window show, or how many of a list of windows |
| `room:` | windows | each keeps its room while the game shows it, also while it draws nothing, such as a list a page of the UI layer covers |
| `middle:` | windows | each is a box the frame lays over the middle of its windows, whatever place the game gives it, such as Difficulty's number box |
| `sentences:` | windows | the text of each runs on over the line breaks the game put inside a sentence, wrapped where it fits; a line of keys such as ←/→ Select keeps its own line, such as Config's help |
| `full_help:` | windows | the help pane of each keeps a room of two lines from the start, right on the part under it, a short help on its top line, and a longer help scrolls by itself inside it (text's `scroll: :auto`), so the frame keeps its size as the help changes, such as Config's help on its tab row |
| `steps:` | windows | the rows of each whose help names Left and Right, such as ←/→ Select, show a list's value arrows around their value at all times, which a click steps (contents' `steps:`), and the help leaves that line out while such a window has the cursor, such as Config's rows; the list's `update_help` must set nothing but its help, as it runs for each row to read it |
| `over:` | a game window's class name | the frame lies over that window's place, such as the title's commands |

Each of `alone:`, `instead:`, `trim:`, `width:`, `height:`, `rows:`, `room:`, `middle:`, `sentences:`, `full_help:` and `steps:` may also be a lambda
that answers its value as the scene starts, for a screen whose windows another script keeps in other
variables, such as the newest translation, which shows Config's rows under tabs of its own.

The framework's own calls give each screen its title, the name of the command that opened it or the
screen's own, its id and its size, and keep the layout decisions of its screens: the target list in
place of the rest, the skill types' help and a gem's description in place of the help, the ten
rows of Item and Storehouse, the six of Skill and of Skill Erase's skills, the eight of Skill Erase's
abilities, Difficulty's number box over the middle of its window, Config's twelve rows as wide as its help, also under the newest translation's tabs, its boxes in
their place, the room of its rows under the pages of Settings and its help running on over the
game's line breaks inside a sentence, an ability's details in place of the lists, the key help over the corner of Status and
Party Formation, the autosave alone, room for fifteen places on Warp and the Library's key line and
page line. The ids for [UI.patch](patch.md):
`#mf_menu_screen`, `#mf_item_screen`, `#mf_skill_screen`, `#mf_status_screen`,
`#mf_config_screen`, `#mf_ability_screen`, `#mf_ability_set_slots_screen` (Save Ability Set and
Load Ability Set), `#mf_ability_set_details_screen`, `#mf_gem_screen`, `#mf_gem_equip_screen` (Gem
by gear), `#mf_gem_item_screen` (Gem of one piece of gear), `#mf_formation_screen`,
`#mf_multi_formation_screen` (Party Formation of several parties), `#mf_job_change_screen`,
`#mf_job_show_screen` (the Library's Job Info and Race Info), `#mf_skill_erase_screen`,
`#mf_skill_relearn_screen`, `#mf_difficulty_screen`, `#mf_file_screen` (Save, Load and Autosave
Load), `#mf_party_sets_screen`, `#mf_game_end_screen`, `#mf_shop_screen`, `#mf_storehouse_screen`,
`#mf_smith_screen` (Reinforcement), `#mf_synthesis_screen`, `#mf_warp_screen`, `#mf_prize_screen`,
`#mf_library_screen`, `#mf_combat_replayer_screen`, `#mf_recollection_screen`, `#mf_jukebox_screen`
and `#mf_title_screen` (the title's commands, which the title's Mods box
[joins](window.md#one-cursor-with-a-game-window); the title keeps its HUDs, as it shows its own
picture, not the map). A part of a frame takes the `id:` a patch of its window sets, such as
`#mf_config_rows` for Config's rows, else `mf_` and its window's class name in lower case. The
pointer works the Shop's amount and the Storehouse's box as an amount, see
[Patch](patch.md#the-gold-window-see-through), a click on a world of Warp shows its places while the
places have the cursor, a click on the Library's page turns to the next page and the wheel over it
scrolls the details text, see [Contents](contents.md#keys-the-pointer-presses), and a notch of the
wheel over the names of Scene Recollection and the Jukebox turns a page. The CG viewers and game
over stay the game's own screens; a click on a CG viewer shows the next picture and a right click
closes it, and a click on game over goes to the title, see
[Map characters](map_characters.md#a-scene-that-reads-its-keys-itself). A scene one of whose windows
a patch places with `at:` or [Replace window](replace_window.md) draws keeps the game's drawing, so
the mod's own layout of the screen holds; the log names the window once. A mod that redraws one of
these scenes with a component loads after the framework, so its component draws the scene.

### A window that fits every screen

```ruby
UI.redraw_scene Scene_Item, ItemScreen, if: -> { UI.new_look? }, size: [640, 532]
```

`size:` declares the largest size the window takes in the game's skin, `[width, height]` in the
game's pixels, such as the Item window with its target list. The window keeps the game's full layout
at every size; where the UI's screen at the player's *UI Size* would not hold the largest window any
mod declared whole, all of the framework's UI draws a little smaller, the same for every window at
that *Resolution* and *UI Size*, text included and drawn sharp at its real pixels, see
[Screen](screen.md#scale-to-fit). The game's own scene runs as on its 640x480 screen. Measure the
size in the game at *UI Size* *Medium*, where nothing is made smaller; a size declared after the game
started counts from the next change of the size.

Where the framework cannot scale, on JoiPlay, with an engine file it cannot change or without its
DLL, the screen stays at 640x480 and nothing is made smaller: a scene whose declared size is larger
than 640x480 keeps the game's own screen there, as under Old Look, and the log names it once. A
scene whose size fits, or that declares none, is drawn through its component as everywhere.

### Only while Game Screens says New Look

`UI.new_look?` tells whether the Game Screens row of the Display tab of Settings says New Look, the default.
Keep the gate on it, so the player can have the game's own screens back; it is asked as each scene
starts, so a change counts from the next screen opened. `params:` gets the scene and answers the
component's other params, and a component that declares `param :scene` gets the scene itself.

## The window

- Its title is the name of the game's command that opened it, such as `UI::Game.term(:item)`. While
  Game Screens is New Look it wears the player's look and casts its shadow; while it is Old Look it
  wears the game's own skin in the game's Window Color, the title a heading in the game's
  system color, as the game heads its pages.
- It takes no key and closes on no cancel: cancel goes back as the scene's own cancel does, and on
  the scene's first level the scene closes it.
- A window or a dialog with `cover: "#id"` lies exactly over a part of it, such as the mods' options
  over a list of rows, and the part hides until that window closes. A game window the component
  leaves to the game lies over a part with `UI.patch "Window_Name" { |w| w.set cover: "#id" }`.

## Order and failures

- One component draws a scene class: that of the last mod loaded whose `if:` answers true as the
  scene starts, and the log names the mods. While an `if:` answers false, the scene draws as it would
  without that call: through the mod before, the framework's screen frame, or the game. So a mod can
  redraw the Party Formation for a party of its own alone, and the player's stays in its frame.
- An `if:` that raises is logged once and counts as false.
- A component that fails to open is logged, and the game draws its scene.
- A `size:` larger than 640x480 where the framework cannot scale is logged once, and the game draws
  its scene.
- The log names each window opened and closed with its scene, and each window a part follows.

<!-- nav -->
---

← [Replace scene](replace_scene.md) · [All components](README.md) · [Patch](patch.md) →
<!-- /nav -->
