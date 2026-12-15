<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Your mod](README.md#your-mod)
<!-- /nav -->

# Hooks

`Mod_Framework::Hooks` runs a block of your mod before, after or around a method of the game, and
`Mod_Framework::Run` runs blocks as the game starts, at F12 and as it closes. Every mod's hooks of
one method share one wrap, so mods never undo each other's, and a failing block is logged and never
stops the others.

## Examples

### Before and after a method

```ruby
module Gold_Log
  @gained = 0

  # Writes a line into the framework's log.
  def self.log(message)
    Mod_Framework.log("Gold Log: #{message}")
  end

  # Counts the gold the party got.
  def self.gained(amount)
    @gained += amount
  end

  # Tells the gold the party got in this game session.
  def self.total
    @gained
  end

  Mod_Framework::Hooks.after(Game_Party, :gain_gold, "Gold Log", Gold_Log) do |amount|
    Gold_Log.gained(amount) if amount > 0
  end
end
```

- `Hooks.before(owner, method, tag, log) { |*args| }` and `Hooks.after` run the block with the
  object as `self` and the method's arguments; `after` leaves the method's result as it is.
- For a module's method give its singleton class, `SceneManager.singleton_class`.
- A second hook with the same tag replaces the first. `log` is where a failing block is logged,
  such as your mod's module; the framework's log without one.
- Before-blocks run from the last registered to the first and after-blocks from the first to the
  last, as nested wraps would.

### Around a method

`Hooks.around` decides when the game's method runs and what it answers. Its block gets the object,
the arguments and the original, whose `call` runs the method with the arguments, or with those it
is given:

```ruby
module Double_Gold
  Mod_Framework::Hooks.around(Game_Party, :gain_gold, "Double Gold") do |_party, args, original|
    original.call(args[0] * 2)
  end
end
```

- `original.call` with fewer arguments than the method takes passes the method's own for the rest.
- For a method the game calls every frame, such as a window's `update`, pass `lend: true` after the
  log, `Hooks.around(owner, method, tag, log, lend: true)`: every call then borrows the `args` and
  the `original` the call before gave back and makes no object, so your block keeps neither past
  the call. An optional argument the call left out is `nil` in `args`, and `original.call` leaves
  it out too.
- For hooks your mod needs only now and then, such as while a mode of your mod is on, pass
  `gate: "Your gate"` to `before`, `after` or `around`, and turn the gate off with
  `Hooks.gate("Your gate", false)` while they have nothing to do: the gate's blocks and wraps are
  left out, and a method none of whose hooks runs is the game's own again, so its calls cost
  nothing. `Hooks.gate("Your gate", true)` puts them back in their places; a gate nobody turned off
  is on. One of your blocks may turn its own gate.
- `Hooks.inside(owner, method, tag)` names the code your innermost hook of a method wraps, for a call
  past your own hook: `$game_party.send(Hooks.inside(Game_Party, :gain_gold, "Double Gold"), 100)`.
- A script your mod loads later, once the game runs, belongs inside `Hooks.loading { }`: every hook is
  in its method meanwhile, whatever its gate, so a script that wraps a method itself wraps it with the
  hooks, and the log tells what it hooked in one line. The mods the framework loads need none.

## The game's run

The game ends through its own `ExitProcess`, so Ruby's `at_exit` never runs. Work for the game's end
goes into `Run.on_close`, which runs as the game's scenes end, on a quit or an error:

```ruby
module Gold_Log_Run
  Mod_Framework::Run.on_start("Gold Log") { Gold_Log.log("counting the gold from now on") }
  Mod_Framework::Run.on_close("Gold Log") { Gold_Log.log("the party got #{Gold_Log.total} G in this game session") }
end
```

- `Run.on_start(tag) { }` runs once the game starts running, before its first scene, or at once
  when it runs already, as for a Default mod.
- `Run.on_reset(tag) { }` runs whenever F12 starts the game's scenes again, which runs no script
  again.
- `Run.on_close(tag) { }` runs once as the game closes, before the framework's log writes its last
  lines.
- Each takes `log:`, where a failing block is logged.

## The map behind the menus

The menus open over the map at once, and the map's sprites stay alive behind them, hidden, and show
again as they close. Meanwhile `Scene_Map#dispose_spriteset` and `Scene_Map#create_spriteset` do not
run, so hooks on them do not either. A mod that draws on the map hides or frees its parts on
**Map hidden** and shows or makes them again on **Map shown**:

```ruby
module Camp_Overlay
  # Hides the overlay drawn on the map behind the menus, or shows it again.
  def self.show(shown)
    @overlay.visible = shown if @overlay && !@overlay.disposed?
  end

  Mod_Framework::InstantMenus.on_map_hidden("Camp Overlay") { |_spriteset| Camp_Overlay.show(false) }
  Mod_Framework::InstantMenus.on_map_shown("Camp Overlay") { |_spriteset| Camp_Overlay.show(true) }
end
```

- `InstantMenus.on_map_hidden(tag) { |spriteset| }` runs as the map ends for a menu with its sprites
  kept, in place of `dispose_spriteset`; `on_map_shown(tag) { |spriteset| }` runs as the map comes
  back with them, in place of `create_spriteset`. Both get the map's `Spriteset_Map`.
- When the framework lets go of kept sprites, such as as a save is written or loaded, a battle comes
  next, memory runs low or they fail to come back, it frees them through `Spriteset_Map#dispose`,
  and the map makes new ones through `create_spriteset` as it comes back; Map shown does not run then.
- A second `Spriteset_Map` your mod makes behind the menus may be freed as usual: the kept sprites
  take the same pictures from the game's `Cache`, and a picture of the cache that is disposed is only
  forgotten by the cache; the collector frees it once nothing holds it, so keep no picture of the
  cache in a list or variable after disposing it.
- A second registration with the same tag replaces the first; `log:` is where a failing block is
  logged.

## Running behind other windows

`Mod_Framework.keep_running = true` keeps the game running while another window is in front, such as
for an online mod; the game's buttons stay quiet meanwhile. `UI.in_front?` tells whether the game's
window is in front.

<!-- nav -->
---

← [Settings](settings.md) · [All components](README.md) · [Screen](screen.md) →
<!-- /nav -->
