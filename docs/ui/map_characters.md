<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [On the map](README.md#on-the-map)
<!-- /nav -->

# Map characters

`UI::Game.on_character` lets your mod take clicks, talk and the pointer's hover on characters of
the map that it lists, such as NPCs, chests or the characters of other players. Your block gets
the game's own character (a `Game_Event`, `Game_Player`, `Game_Follower` or a character your mod
made) and how it was reached:

- `:click`: a left click on the drawn sprite of a listed character; it presses nothing else.
- `:talk`: confirm on the map, once the game's own check of the tile ahead started no event, for
  the first listed character on the tile the hero faces.
- `:hover` and `:leave`: the pointer comes onto a listed character and goes off it again.
- `:right_click`: a right click on the drawn sprite of a listed character; no game menu opens.
- `:miss`: a left click on the free map that hit none of the registration's characters, such as
  on empty ground; the character is `nil`. A left click on the map presses nothing itself and
  walks the hero there, see [Click walk](map_walk.md#click-walk).

`UI::Game.pointer_tile` tells the map tile under the pointer. The framework draws nothing for any
of these: what your mod shows or changes is up to it. The game's events always win. Without the
framework's DLL there are no clicks and no hover.

## Examples

### A companion's name on a click

```ruby
Mod_Framework::UI::Game.on_character(:sample_followers, characters: -> { $game_player.followers.visible_folloers }) do |follower, how|
  actor = follower.actor
  Mod_Framework.toast("#{actor.name} #{how == :click ? 'was clicked' : 'was talked to'}.") if actor
end
```

The lambda answers the `Game_Character`s of the current map your mod takes; the game spells the
followers' method `visible_folloers`. Without `:hover` it is asked at each click and each talk,
never once a frame, so it may build its list then. A second `on_character` of the same id replaces
the first.

### An NPC and the tile under the pointer outlined

<!-- example: map_characters-hover -->
```ruby
module Hover_Outlines
  UI = Mod_Framework::UI

  # A thin line around a map character, as large as the frame its sprite shows.
  class CharacterOutline < UI::Component
    param :character

    def render
      sprite = UI::Game.character_sprite(character)
      hud follow: character, side: :middle, frame: false, mouse: :none, fade: false do
        stack width: sprite ? sprite.src_rect.width : 32, height: sprite ? sprite.src_rect.height : 48, border: :primary
      end
    end
  end

  # A thin line around the tile under the pointer, or around the tile [x, y] given as tile:.
  class TileOutline < UI::Component
    param :tile, nil

    def render
      hud id: tile ? "tile_#{tile.join('_')}" : "pointer_tile", frame: false, mouse: :none, fade: false,
          at: -> { Hover_Outlines.spot_of(tile || UI::Game.pointer_tile) }, hide_while: -> { (tile || UI::Game.pointer_tile).nil? } do
        stack width: 32, height: 32, border: :success
      end
    end
  end

  # The screen spot of a tile's top left corner, which moves as the map scrolls.
  def self.spot_of(tile)
    x, y = tile || [0, 0]
    [($game_map.adjust_x(x) * 32).round, ($game_map.adjust_y(y) * 32).round]
  end

  UI.show(TileOutline)
  UI::Game.on_character(:sample_hover, takes: [:hover], characters: :events) do |character, how|
    @outline.hide(at_once: true) if @outline
    @outline = how == :hover ? UI.show(CharacterOutline, character: character) : nil
  end
end
```
![A villager outlined in the primary color and the tile under the pointer in green](images/map_characters-hover.png)

`characters: :events` takes every event of the current map that has a sprite, so NPCs, chests and
doors take one line. `takes: [:hover]` takes only the hover: a click on these characters goes on
as if the registration were not there, which on the map walks the hero up to it. The block
hears `:hover` as the pointer comes onto a listed character and `:leave` as it goes; a pointer that moves
straight onto another listed character gives `:leave` and that one's `:hover` in the same frame.
Both outlines are the mod's own `hud`s: the one on the character follows it as it walks, the one on
the tile reads its spot every frame, so it stays on the tile while the map scrolls.

The same `TileOutline` marks any tile of the map, such as where a quest leads:

```ruby
spot = Mod_Framework::UI.show(Hover_Outlines::TileOutline, tile: [12, 8])
```

It stays on its tile as the map scrolls, each tile under an `id:` of its own. A tile has no map of
its own: hide it with `spot.hide` once the player leaves the map, or give its `hud`
`if: -> { $game_map.map_id == 4 }`, which closes it on any other map.

### A menu at an NPC on a right click

<!-- example: map_characters-menu -->
```ruby
module Npc_Menu
  UI = Mod_Framework::UI

  # Tints the sprite of an NPC as picked, or takes the tint off again.
  def self.mark(npc, picked)
    sprite = UI::Game.character_sprite(npc)
    sprite.color.set(255, 255, 160, picked ? 96 : 0) if sprite
  end

  UI::Game.on_character(:sample_menu, takes: [:right_click, :miss], characters: :events) do |npc, how|
    mark(@picked, false) if @picked
    @picked = how == :right_click ? npc : nil
    if @picked
      mark(npc, true)
      UI.menu(["Talk", "Turn to me"], beside: npc) do |choice, _index|
        npc.start if choice == "Talk"
        npc.turn_toward_player if choice == "Turn to me"
      end
    end
  end
end
```
![A small menu of Talk and Turn to me beside the villager that was right clicked](images/map_characters-menu.png)

A right click on an event tints it as picked and opens a small menu just right of its sprite, its
top level with the sprite's top, the way a tooltip shows beside what it explains, instead of
opening the game's menu. `beside: npc` takes the event itself: the framework finds where its sprite
shows at every screen size and zoom, so your code never works out pixels. Where the right has no
room the menu opens left of the sprite; it follows the event as the map scrolls, hides while
the event's sprite does not show and closes once the player leaves the map. Talk starts
the event as confirm in front of it would; cancel, Numpad 0 or a click outside closes the menu.
The tint stays until another event is right clicked or a left click on the map hits no event,
which runs the block with `:miss`. A left click on an event walks up to it and acts on it, as any
[Click walk](map_walk.md#click-walk), and keeps the tint, since the registration does not take
`:click`.
[Menu](menu.md) has the rest of `UI.menu`.

## What a mod does with a character

The block gets the game's own character, so everything the game offers works on it:

- **Person or object:** the game's own `character.object_character?` is true for a tile graphic or
  a sheet whose name starts with `!`, such as chests, doors and gates. A few props drawn from
  ordinary sheets count as persons.
- **Highlight:** `UI::Game.character_sprite(character)` answers the sprite the game draws it with,
  nil while none shows, so a mod tints it, flashes it or outlines it as above:

  ```ruby
  Mod_Framework::UI::Game.on_character(:sample_glow, takes: [:hover], characters: :events) do |event, how|
    sprite = Mod_Framework::UI::Game.character_sprite(event)
    sprite.color.set(255, 255, 160, how == :hover ? 96 : 0) if sprite && event.object_character?
  end
  ```

- **Change:** the character's own methods, such as `set_direction(2)`, `turn_toward_player`,
  `opacity = 128` or `set_graphic("Actor1", 0)`. The game sets an event's graphic, direction and
  opacity again whenever its page changes.
- **Its tile:** `character.x` and `character.y`.
- **Walk up to it:** `UI::Game.walk_to(character, act: :talk)` walks the hero there and talks, see
  [Walk to](map_walk.md). A left click on an event that no registration takes does so by itself.

## The tile under the pointer

`UI::Game.pointer_tile` answers the map tile `[x, y]` under the pointer, nil while a click there
would not reach the map's characters. The game's own map reads the tile further, such as
`$game_map.terrain_tag(x, y)`, `$game_map.region_id(x, y)` and `$game_map.passable?(x, y, 2)`.
Events without a sprite, such as a hidden item spot, are never hovered; `$game_map.events_xy(x, y)`
finds them on the tile.

## When the hover works

The hover and the tile under the pointer follow the same rule as a click: on a free map
(`UI::Game.map_free?`), with the pointer on no window or part of the framework and no game window,
and while no window holds the game's buttons. The hover ends the moment any of these ends or the
scene changes. There is no hover by the keys or a gamepad. The
hover names exactly what a click there would hit, see below.

With `:hover` the characters are looked at whenever the pointer moved or the map scrolled, and
every 10 frames while both stay still, so a character that walks under the pointer or away from
it, leaves the screen or turns see-through is noticed. A `characters:` lambda is asked each of these times: keep it cheap and answer a list
your mod has at hand rather than building one.

## Where a click lands

- A click hits the frame of the character's sprite as the game cuts it from its sheet: a sheet
  named with `$` holds 3 × 4 frames, any other 12 × 8, so a click on the head of a tall character
  hits it although the head stands on the tile above.
- Where frames overlap, the one drawn in front takes the click: the higher `screen_z`, then the
  lower character on the screen, then the later in the lists, the registrations in the order they
  were made.
- Only listed characters are tested: the hero's sprite or an event drawn over a listed character
  never blocks it. A character that is see-through, off the screen or on another map is never hit.
- A click goes to a listed character only on a free map (`UI::Game.map_free?`) while no window of
  the framework holds the game's buttons (`UI::Game.buttons_held?`).
- A right click on a listed character goes to the registration that takes `:right_click`, by the
  same test as a left click, and opens no game menu. Without `:right_click` it opens the game's
  menu, on a listed character as on any spot of the map.
- `:miss` comes after the click went to a listed character or to nothing, for every registration
  that takes it and whose characters the click did not hit, in the order they were made. A click
  that another registration's character took is a miss for this one. A registration without
  `:click` takes no click itself, but a left click on one of its characters is no miss to it
  either.
- A mod's own click on the map follows the same rule with `UI::Game.map_free?` and
  `UI::Game.buttons_held?`.

## Talk

Confirm on a free map runs the game's own check first: the events on the hero's tile, on the tile
ahead and across a counter. Only when that started nothing does your block run with `:talk`, for
the first listed character on the tile the hero faces. A character across a counter, two tiles
away or on the hero's own tile is not talked to.

## Params

| Param | Takes | Default | About |
|---|---|---|---|
| id | a Symbol | | names the registration in the log; registering it again replaces it |
| `characters:` | `:events` or a lambda | | `:events` takes every event of the current map that has a sprite; a lambda answers the `Game_Character`s of the current map the registration takes |
| `takes:` | an Array of `:click`, `:talk`, `:hover`, `:right_click`, `:miss` | `[:click, :talk]` | what the registration takes |
| block | `\|character, how\|` | | runs with the character and `:click`, `:talk`, `:hover`, `:leave` or `:right_click`, or with `nil` and `:miss`; its answer is not read |

## A scene that reads its keys itself

```ruby
Mod_Framework::UI::Game.click_scene(Scene_CGViewer)
```

`UI::Game.click_scene` has a click on a scene of that class press confirm once and a right click
cancel once, for a scene that shows no window and reads the game's keys itself, such as the game's
CG viewers, where confirm shows the next picture and cancel closes. A scene built on the class is
not meant; name it too where it takes the clicks. Anything but a class is refused, logged.

## Pictures the game moves a cursor over

```ruby
Mod_Framework::UI::Game.art_cells(:poker_cards,
                                  cells: -> { Mod_Framework::GameCasino.card_cells },
                                  index: -> { Mod_Framework::GameCasino.card_index },
                                  reader: [Spriteset_PokerTrump, :update])
```

`UI::Game.art_cells` lets the pointer work a cursor the game moves over pictures of its scene by its
keys alone, such as the poker's cards, which Left and Right pick and confirm turns. `cells:` answers
each cell's `[x, y, width, height]` in the pixels of the scene's pictures, in the order the cursor
steps through them, or nil while they take no pointer, such as while the poker's rules show; it is
asked every frame. `index:` answers the cell the cursor is on. Pointing at a cell presses the
step buttons, `steps:` (Left and Right by default), one a frame until the cursor is on it; a click
on a cell does the same and then presses confirm; a right click anywhere presses cancel, such as
the poker's draw. Without `index:` a click on a cell presses confirm at once, such as on the slot
machine of the battle's slot skill, which stops a reel. `reader:` names the game's method right before
which the scene reads the keys, such as the cards' update; the buttons are pressed there, so a scene
that reads Input anew in between, as the battle does in its own loop, still sees them. Each click
is logged with what it pressed.

## The clicks on the map and on messages

In both layouts, Classic and WASD, a click goes to the first of these that applies:

1. A window of the framework or of the game under the pointer, the game's choices included, or a
   part of a HUD that takes the pointer, such as one with `on_right_click:`.
2. A window of the framework that holds the game's buttons: its own rule, never confirm or cancel.
3. A message that shows, in any scene, also while its window is hidden: a left click anywhere
   presses confirm once and a right click cancel once. While the game asks with its choices, its
   number or its item, a left click outside them does nothing.
4. A scene `click_scene` names: a left click presses confirm once and a right click cancel once.
5. On a free map, a listed character under the pointer, see above.
6. Else on the map, free or while an event runs: a left click presses nothing, so the hero never
   talks to or opens what it faces by a click, and a right click presses cancel once (the game's
   menu). A menu or window of the framework that closes on a click outside closes by step 1 or 2,
   never by a confirm. On a free map the left click walks the hero to the tile or up to the event
   under the pointer and acts on it, see [Click walk](map_walk.md#click-walk).

On a free map a left click then runs `:miss` for the registrations it missed, see above. Art cells
that take the pointer come before all of these but a window of the framework under the pointer: a
left click on a cell and a right click anywhere are theirs.

Each of these clicks is logged once with what it did: `map click: left at (320, 214) walks to
(10, 6)`, `map click: left at (320, 214) pressed nothing` (an event runs), `map click: right at (320, 214) pressed B`, `message click: left at (40, 30) pressed C`, `scene click: right at (320, 240) pressed B`,
`map click: left at (412, 160) taken by sample_followers (character of event 41)`, `map click:
right at (412, 160) taken by sample_menu (character of event 41)`. A registration, and a block that fails, are logged once under
`map characters:`; a failing block presses nothing. A lambda or block that fails while the pointer
hovers is logged once and turns the registration's hover off until the next map. The hovers and
the misses of a registration on a map are logged as counts once the map ends, such as
`map characters: sample_menu heard 3 clicks beside its characters on map 4`.

<!-- nav -->
---

← [Bubble](bubble.md) · [All components](README.md) · [Walk to](map_walk.md) →
<!-- /nav -->
