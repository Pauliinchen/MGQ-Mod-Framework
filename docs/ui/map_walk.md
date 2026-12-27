<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [On the map](README.md#on-the-map)
<!-- /nav -->

# Walk to

`UI::Game.walk_to` walks the hero to a tile of the current map, or up to a character on it, along
the shortest path. With `act: :talk` the hero turns to the character at the end and confirm is
pressed once, so the game's own talk, loot or boarding runs as if the player had pressed it. The
game itself has no path finding: the framework's DLL finds the path, and the hero takes it with the
game's own steps, so its speed, dash, followers, random battles and touch events stay the game's.

A left click on the map walks the hero by itself, see [Click walk](#click-walk); a mod starts a
walk of its own with `walk_to`, such as from a click on a character it takes with
[`UI::Game.on_character`](map_characters.md). Without the framework's DLL no walk starts.

## Examples

### Up to an NPC on a right click

```ruby
# A right click on an NPC walks up to it and turns to it, without talking.
Mod_Framework::UI::Game.on_character(:sample_walk, takes: [:right_click], characters: :events) do |event, _how|
  Mod_Framework::UI::Game.walk_to(event)
end
```

`characters: :events` takes every event of the map that has a sprite, so a right click on an NPC,
a chest or a door starts the walk, and no game menu opens. At the end the hero faces the event;
with `act: :talk` confirm would be pressed there, so the NPC talks and the chest opens, as the left
click of the [Click walk](#click-walk) does.

### To a tile

```ruby
# Walks to a tile and says how it went.
Mod_Framework::UI::Game.walk_to([12, 8]) do |how|
  Mod_Framework.toast(how == :arrival ? "You are there." : "The walk stopped.")
end
```

The block hears exactly once how the walk ended (see below). A walk a mod starts from a click,
such as from `:miss` to the tile of `UI::Game.pointer_tile`, takes the place of that click's
[Click walk](#click-walk), and the click does not end it.

A walk a mod starts draws nothing on the way: a mod that marks the goal draws it itself, such as
with the tile outline of [Map characters](map_characters.md#an-npc-and-the-tile-under-the-pointer-outlined).

## Click walk

A left click on a free map that no mod took walks the hero, in both layouts, at every size and map
zoom, unless the player turned *Click walk* off in *Settings → Keybinds*, which leaves `walk_to` alone:

- **On an event the player can start** (an NPC, a chest, a door, a sign: a page started by the
  action button or by touch, with commands), on its sprite or on its tile: the hero walks up to it
  and acts on it as the game would, as `walk_to(event, act: :talk)` does. The NPC talks, the chest
  opens, the door that starts as it is stepped on starts. Events without a sprite, such as a hidden
  door, are found on the tile clicked.
- **On an event that does nothing** and stands in the way, such as a statue: the hero walks up to
  it and turns to it, nothing pressed.
- **On the ground:** the hero walks onto the tile clicked. A tile the hero cannot reach or stand on
  walks nowhere.

The click itself never presses confirm. A mod's registration wins: a click on a character it takes
with `:click` goes to it, and nothing walks (see [Map characters](map_characters.md#the-clicks-on-the-map-and-on-messages)).
A click beside the characters still reaches the registrations that take `:miss`. The walk ends as
any walk does: a direction, confirm, cancel, another click, an event or a message.

Four corner brackets in the look's `primary` color mark the goal while the hero walks: round the tile
clicked, or round the tile of the event clicked, which they follow as it moves. They lie on the
ground under the characters. The corners slide in from outside the tile, then breathe slowly, and
fade out once the hero arrives or the walk stops; another click moves them to its goal at once. With
Animations off they stand still and come and go at once. A click that walks nowhere marks nothing.

A mod that wants no click walk, such as while its own game runs on the map, holds it off by an id
of its own; the hero walks on a click again once no mod holds it off:

```ruby
Mod_Framework::UI::Game.click_walk(:sample_puzzle, false)  # a click no longer walks the hero
Mod_Framework::UI::Game.click_walk(:sample_puzzle, true)   # it walks again once no mod holds it off
```

## Where the hero stops

- **A tile:** the hero stands on it. A tile the hero cannot stand on, such as a wall, a table or
  the tile of an NPC, is no goal and `walk_to` answers false; hand the NPC itself instead.
- **A character** (an event at the hero's level, a follower, a character a mod lists): on one of
  the four tiles next to it, or two tiles away across a counter, as the game's talk reaches it,
  whichever is nearest. There the hero turns to it.
- **An event below or above the hero,** such as a spot on the floor: on its own tile, as the
  game's talk starts such an event only there.
- **A touch event** starts by itself as the hero bumps into it or steps on it; that start counts as
  arrival.

A character that moves while the hero walks is followed: whenever the hero stands between two steps
and the character stands on another tile, the path is planned again. A step the game refuses, such
as someone stepping into the path, plans again around that tile. After 8 plans more the walk ends.

## How a walk ends

| `how` | When |
|---|---|
| `:arrival` | the hero reached the goal; with `act: :talk` confirm was pressed once; or the target event started by itself |
| `:input` | the player pressed a direction, confirm or cancel (keys or a gamepad, in either layout), or clicked the map where no window took the click; a direction moves the hero at once as usual. The press or click that started the walk does not end it |
| `:no_path` | no path when planning again, or the plans ran out |
| `:interruption` | the map is no longer free: an event runs (also one walked into), a message shows, the player moves to another map, a move route runs, another scene opens such as a random battle; a window of the framework takes the game's buttons; F12 |
| `:lost_target` | the target left the map, was erased or turned see-through, or the plans ran out while it kept moving |
| `:stop` | `UI::Game.stop_walk`, or a new `walk_to` |

`walk_to` answers false and runs no block when the walk cannot start: the map is not free, a window
of the framework holds the game's buttons, the target is not on this map or is the hero itself, no
tile to stand on at the goal, no path, or the goal more than 48 tiles away either way. When the
hero already stands at the goal it answers true and the walk ends at once with `:arrival`. On a map
that loops, the hero walks across its edge where that way is shorter, as the game's own steps do.

## Keys and skip

A walk has no keybind of its own and reads the game's buttons, never a key, so Classic and WASD
work alike. It never reads or holds the skip: holding it neither ends nor changes a walk, and after
`act: :talk` the message runs under the game's own skip.

## Calls

| Call | Does |
|---|---|
| `UI::Game.walk_to(target, act: :talk) { \|how\| }` | walks to `target`, a tile `[x, y]` of the current map or a `Game_Character` on it; `act:` `:talk` or left out to walk only; the block is optional; true when the walk started |
| `UI::Game.walking?` | whether a walk runs |
| `UI::Game.stop_walk` | ends a running walk with `:stop`; false when none ran |
| `UI::Game.click_walk(id, on)` | `false` holds the [Click walk](#click-walk) off for the mod's `id`, `true` lets it go; answers whether a click walks the hero now |

## Log

Each walk is logged under `map walk:`, never each step: its start with the mod, the target and the
steps (`map walk: Sample_Walk to event 12 at (14, 9), 7 steps, act talk`), a refusal with why
(`map walk: Sample_Walk to (30, 2) refused: no path (33 x 21 tiles searched)`) and its end with how,
the steps taken, the plans made again and what was pressed (`map walk: to event 12 at (14, 9)
ended: arrival after 7 steps, 1 new plan, pressed C`; `ended: interruption (an event runs)`). A
block that fails is logged once per mod, and a plan that took longer than a frame once per map.
The walks of the [Click walk](#click-walk) start as `click walk`, and the click itself is logged
with what it walks to (`map click: left at (412, 160) walks to event 12 at (14, 9)`, `map click:
left at (320, 214) pressed nothing, no walk to (30, 2)`); a hold and its release are logged with
the mod's id.

<!-- nav -->
---

← [Map characters](map_characters.md) · [All components](README.md) · [Confirm](confirm.md) →
<!-- /nav -->
