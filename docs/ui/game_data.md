<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Game parts](README.md#game-parts)
<!-- /nav -->

# Game data

`UI::Game` and `UI::Equip` read the game's own data the way its menus show it: the party, a
character's stats and gear, an item's stats, effects, gems and sets. They only read; nothing here
changes the game, and a game screen opened to look at refuses every change. A component that reads
them in its `render` renders again once that part of the game changes, such as after a new piece of
gear or a gem set into an item.

## Examples

### The weapon a character wears, with its elements

<!-- example: game_data-weapon -->
```ruby
weapon = UI::Equip.item(actor, 0)
icons = UI::Equip.elements(weapon).map { |element| element[:icon] }
basic, rates = UI::Equip.stats(weapon)
header UI::Game.item_name(weapon), icon: weapon.icon_index, title_color: UI::Game.item_color(weapon), subtitle: UI::Game.type_name(weapon),
       title_after: icons.empty? ? nil : -> { chip_set { chip icons: icons } }
stat_grid basic + rates, columns: 2, size: :small, dense: true
lines UI::Equip.effects(weapon, actor: actor), columns: :room, sort: true, escapes: true
```
![The leader's weapon with its icon, name, type and elements over its stats and effect lines](images/game_data-weapon.png)

An item without stats or effects shows `UI::Equip::NOTHING_TEXT` in their place: both `stats` and
`effects` are then empty.

### An item from the bag set against the worn one

<!-- example: game_data-compare -->
```ruby
worn = UI::Equip.item(actor, slot)
after = UI::Equip.gems_after(worn, item)
compared = UI::Equip.compare(worn, item, gems: after[:gems])
stat_grid compared[:item][0], before: compared[:worn][0], columns: 2, size: :small, dense: true
lines UI::Equip.effects(item, gems: after[:gems], shared: compared[:shared], actor: actor), columns: :room, sort: true, escapes: true
```
![A weapon of the bag: its stats colored against the leader's weapon, over its effect lines](images/game_data-compare.png)

`before:` colors the stats the new item raises or lowers, and the effect lines both items have fold
into one line, such as "1 shared effect". `after[:worn_notes]` tells per socket where each worn gem goes,
"Stays in this item" or "Moves to" the new item, and `after[:item_notes]` which gems move over.

### A gem of the bag

<!-- example: game_data-gem -->
```ruby
gem = UI::Equip.gem_bag.first
info = UI::Equip.gem_info(gem)
text UI::Game.item_name(gem), color: UI::Game.item_color(gem)
lines info[:lines], size: :tiny
```
![The bag's first gem: its name over the lines it adds](images/game_data-gem.png)

### What the leader's gear, abilities, job and race add up to

```ruby
applied = UI::Game.applied_effects(UI::Game.leader)
groups = applied[:effects].group_by { |category, _text, _formula, _times| category }.map do |category, entries|
  { label: category, lines: entries.map { |_category, text, formula, times| { text: times > 1 ? "#{text} ×#{times}" : text, tooltip: formula } } }
end
lines groups, columns: :room
```

`applied_effects` adds up what everything a character has gives, as the game's battles combine it:
the same kind from several sources added up, multiplied or the highest counting, each named as the
game names it on equipment. `:effects` come by category, HP, MP and SP first, then the rest and the
skill chains; `:boosts` by element, skill type, weapon, skill, critical and counter. A total of
several sources carries its formula, such as "Every skill 90% × Dagger 572% = 514.8%", and a kind
the game applies one by one its count. `:skill_types` lists the skill types the character can use,
each with whether it is sealed. Without the framework's DLL it answers nil.

### A game screen to look at

Granberia's Status screen before she joins, built from the game's data. With one character Q and W
stay on her:

```ruby
granberia = Game_Actor.new(16)
granberia.recover_all
UI::Game.open_scene(Scene_Status, actors: [granberia], look_only: true)
```

The Party Formation of three characters, read as the party:

```ruby
characters = [16, 21, 19].map do |id|
  character = Game_Actor.new(id)
  character.recover_all
  character
end
UI::Game.open_scene(Scene_PartyEdit, actors: characters, party: true, look_only: true) do |shown|
  Mod_Framework.log("looked at #{shown.name} last")
end
```

`open_scene` opens one of the game's character screens, a `Scene_MenuBase` such as `Scene_Status`,
`Scene_Equip`, `Scene_Ability` or the Party Formation `Scene_PartyEdit`, on any characters: the
player's own or characters a mod made, which are never in `$game_actors` or the save. While it runs,
also in every screen called from it:

- `$game_party.menu_actor` is the character shown, from `index:` on, and Q and W, like
  `UI::Game.next_actor`, step through the list, wrapping. A screen another mod replaced with
  `UI.replace_scene` opens as that mod's screen for the character shown.
- The screen's own windows get the listed character for `$game_actors[id]`, and with `party: true`
  read the list as the party: its members, the first four as the fighting ones, and as many places
  as characters, so the Party Formation shows no empty row. Everything else, such as other mods'
  hooks and HUDs, reads the player's own.
- With `look_only: true` nothing of the characters, the party, the bag or the player's place
  changes: gear, abilities and their saved setups, skills, job, favorites, the formation's edits and Warp To are refused
  with a buzz and a line in the log. The game's Equip screen greys Optimize, Clear and every slot,
  `UI::Equip.gems_changeable?` answers false, `UI::Equip.slot_rows` greys every slot, and `UI::Game.look_only?` tells a mod's own screen to
  grey what would change gear. Each screen's key help leaves out the keybinds of the refused
  changes: Remove, Warp To and Favorite in the Party Formation, Remove all Abilities, Remove Ability
  and Ability Set Function in Abilities, Remove Equip in the Equip screen.

The block runs once the game is back at the screen that opened it, with the character shown last.
Another scene class, an empty list or a second screen while one runs is refused and logged.

## The gear: `UI::Equip`

| Call | Tells |
|---|---|
| `item(actor, slot)` | the item a character wears in a slot, nil for an empty one |
| `slot_rows(actor)` | a character's slots as rows of a `list`, an empty slot as a faint row; a fixed slot, and every slot while `UI::Game.look_only?`, greyed |
| `item_rows(actor, slot)` | the items a character can wear in a slot as rows of a `list`: a Remove row while the slot holds an item, then the bag's items with their counts; the same frozen Array until the gear, the bag or the favorites change, so a list on it never reads the bag again |
| `gem_rows(item, socket)` | the bag's gems that go into a socket as rows of a `list`, after a Remove gem row with `remove: true` |
| `slot_note(actor, slot)` | the line under an item's name: the slot's name and the item's type, and the color it shows in, the warning color when the slot is fixed |
| `socketed?(item)` | whether an item has sockets |
| `gems_text(item)` | how many sockets hold a gem, such as `"1/2"` |
| `in_set?(item)` | whether an item belongs to a set |
| `gems_changeable?(actor, slot)` | whether the gems in a character's slot can change: its item has sockets, the slot is not fixed and no game screen to look at runs |
| `gems_fixed?(actor, item, slot)` | whether a character wears an item with sockets where its gems cannot change; without `slot` the slot that holds it |
| `stats(item, gems: ...)` | the stats an item adds with its gems: `[parameter rows, rate rows]` for a `stat_grid`; `gems:` reads it with other gems |
| `sockets(item)` | the gem in each socket, nil for an empty one |
| `elements(item)` | the elements an item strikes with that show by its name, at most three with an icon: each `{ id:, name:, icon: }` |
| `compare(worn, item, gems: ...)` | both items' stats, paired so each stat has a row on both sides: `{ worn:, item:, shared: }`, `shared:` the effect lines both have |
| `gems_after(worn, item)` | what putting the item on does with the gems: `{ gems:, kept:, moved:, worn_notes:, worn_note:, item_notes:, item_note: }`, each note a text and its color |
| `room(items, worn)` | the items of a list that likely need the most room set against the worn one, for `compact_for:`; given one item, what it likely takes; for the same rows of `item_rows` the same answer until the gear changes |
| `effects(item, actor: ..., shared: ..., gems: ...)` | an item's effect lines in groups for `lines`; with `actor:` a gold line per set, with `shared:` the lines another item has fold into one |
| `base_stats(item)` | the game's own Base Stats of the item, without its gems, as `stat_grid` rows |
| `special_effects(item)` | the game's own Special Effects in groups for `lines`, without the traits of its type |
| `type_lines(item)` | the traits an item has by its type, such as a weapon's normal attack |
| `set_lines(item, actor)` | each set the item belongs to: `{ name:, worn:, size:, note:, color:, lines: }`, `lines:` a group per step, faint until the character wears enough pieces |
| `gem_info(gem)` | what a gem adds: `{ elements:, stats:, effects:, lines:, brief:, description:, color: }` |
| `gem_preview(item, socket, gem, actor: ..., slot: ...)` | what setting a gem, or nil to empty the socket, would change: `{ socket:, old:, gem:, moved_from:, pushed:, emptied:, changed:, unchanged:, note:, refusal: }`, `old:` the gem the socket holds now, `changed:` every socket it changes, `unchanged:` `:already` for the gem the socket holds or `:empty` to empty an empty socket, else nil, `note:` what it does and `refusal:` why the game would refuse it |
| `gem_colors(item, socket, tooltip: ...)` | a filter per gem color for a socket, such as for a `toggle_group`: `{ icon:, value:, tooltip:, disabled: }`, off where the bag has none or another socket holds one |
| `gem_color(gem)` | a gem's color, the value its filter in `gem_colors` has |
| `same_gem?(one, other)` | whether two gems are the same gem of the database, such as the gem a socket holds and one of the bag; false while either is nil |
| `gem_bag` | the gems in the bag, which the game offers for its sockets |
| `stats_with(actor, slot, item)` | the eight parameters a character would have wearing an item in a slot, on a copy of the character; given a list of items, one such list per item, much faster than a call per item |

## Items and characters: `UI::Game`

| Call | Tells |
|---|---|
| `item_name(item)` | an item's name as the game's menus show it |
| `item_color(item)` | the game's text color of an item's name, for `title_color:` or `color:` |
| `type_name(item)` | an equipment's weapon or armor type, such as `"Sword"` |
| `type_key(item)` | an equipment's type as a value, `[:weapon, id]` or `[:armor, id]`, the same frozen Array for each type |
| `type_filters(rows)` | a filter per weapon or armor type of some items or rows, such as for a `select`: `{ text:, value: }`; for the same rows of `item_rows` the same answer |
| `element_icon(element)` | the icon of an element, by its id or name |
| `element_name(id)` | an element's name |
| `favorite?(item)` | whether the party marked an item a favorite |
| `favorite_icon` | the star of a favorite |
| `favorite_text(on)` | the game's words of marking an item a favorite, or with `true` of taking the mark away |
| `empty_socket_icon` | the icon of a socket without a gem |
| `applied_effects(actor)` | what a character's job, race, gear, gems, abilities and states add up to: `{ skill_types:, effects:, boosts: }`, see [What the leader's gear, abilities, job and race add up to](#what-the-leaders-gear-abilities-job-and-race-add-up-to) |
| `stat_rows(actor, params: ..., rates: ...)` | a character's stats as `stat_grid` rows, the parameters, then the rates |
| `actor_title(actor)` | a character's name and level, such as `"Luka  Lv 42"` |
| `slot_name(actor, slot)` | a slot's name, such as `"Weapon"` |
| `param_short(id)` | a parameter's short name, such as `"ATK"` |
| `number(value)`, `added(value)` | a number as the game writes it, big ones with its units; `added` with its sign |
| `next_actor(actor, step)` | the menu's character before (`-1`) or after (`1`) a character, as the game's menus step with Q and W, with the cursor sound, in a game screen to look at through its list; nil when there is no other; `sound: false` plays none |
| `item_ref(item)`, `actor_ref(actor)` | an item or a character named for the log, such as `"Zantetsuken (Weapon 12)"` and `"Luka (actor 1)"` |
| `REMOVE` | the `data:` of the Remove row of `UI::Equip.item_rows` and `gem_rows`, which a pick hands back |

## The party and the game: `UI::Game`

| Call | Tells |
|---|---|
| `members`, `leader` | the party's members and its leader |
| `gold`, `count(item)` | the party's gold, how many of an item it holds |
| `level(actor)`, `states(battler)`, `equips(actor)` | a character's level, a battler's states, a character's gear |
| `level_progress(actor, kind)` | how far a character is from a level to the next, from 0.0 to 1.0, for `:base`, `:class` (the job) or `:tribe` (the race); full at the highest level and for a kind the game lacks |
| `level_text(level)`, `points_text(now, most)` | a level and HP or MP numbers as the framework's boxes write them, such as `"Lv 42"` and `"189 / 252"` |
| `hp_rate(battler)`, `mp_rate(battler)`, `tp_rate(battler)` | HP, MP and TP as a share from 0.0 to 1.0, for a `progress` |
| `mhp(battler)`, `mmp(battler)` | max HP and max MP |
| `variable(id)`, `switch(id)` | a game variable and a game switch |
| `common_event_of(list)` | the id of the common event whose commands a list is, such as the list an interpreter runs; nil for another list, such as a map event's. It unpacks none of the common events the framework keeps packed, so use it in place of a search through `$data_common_events` |
| `common_event_size(id)` | how many commands common event `id` holds, as the size of its list tells; nil for an id without a common event. It unpacks none and leaves the ones the framework packs later to be packed, so use it in place of reading the lists |
| `common_event_due` | the id of the common event that starts by itself now, the first one with the Autorun trigger whose switch is on; nil while none is due. It looks through the Autorun ones alone, so use it in place of a search through `$data_common_events` every frame |
| `map_id`, `map_name` | the map the player is on |
| `place_name(map)`, `own_map_name(map)` | what a map is called: its title, else its own name in the game's data; and that own name alone. Without `map` it is the map the player is on |
| `open_scene(scene_class, actors:, index:, party:, look_only:) { \|shown\| }` | opens a game screen on any characters, see [A game screen to look at](#a-game-screen-to-look-at); false when refused |
| `look_only?` | whether a game screen to look at runs |
| `map_free?`, `map_free_reason` | whether the player stands free on the map, and why not |
| `buttons_held?` | whether a window of the framework holds the game's buttons, such as an open window, a dialog or a wheel; the map's clicks and talk wait while one does |
| `on_character(id, characters:) { \|character, how\| }`, `pointer_tile`, `character_sprite(character)` | takes clicks, right clicks, clicks beside, talk and the pointer's hover on characters of the map a mod lists, tells the map tile under the pointer and the sprite the game draws a character with, see [Map characters](map_characters.md) |
| `walk_to(target, act:) { \|how\| }`, `walking?`, `stop_walk`, `click_walk(id, on)` | walks the hero to a tile or up to a character of the map and talks there, and holds the walk on a click off for a mod, see [Walk to](map_walk.md) |
| `cutscene?`, `top_message?` | whether the game shows a CG, and its message at the top of the screen |
| `term(name)`, `key_name(button)` | a term of the game, such as `:optimize`, and the key a button is bound to, such as `"S"`; in WASD its WASD key, such as `"2"` |

<!-- nav -->
---

← [Command](command.md) · [All components](README.md) · [Colors](colors.md) →
<!-- /nav -->
