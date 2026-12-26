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
- An after-block that ends what your before-block began, such as a note of what runs now, takes
  `paired: true` after the log: it then runs last and for every call, also one that raised, where a
  plain after-block does not run. The error may have come before your before-block ran, so the
  paired block checks what it ends.
- While the game's method runs, its hooks before and after it leave one call open, a hook around it
  four. An event's commands run on a stack of their own, small in the game, that each common
  event calling the next fills, so follow `Game_Interpreter`'s methods with `before` and `after`.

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

A method the game calls for every object each frame, such as `Game_Event#update`, takes a guard
beside `lend:`, `guard:`: a lambda that gets the object and answers whether the block runs. Where
it answers false the game's method runs at once and the block does not; with `lend: true` on a
method of a fixed number of arguments or of optional ones, no call makes an object. A guard that
fails is logged once in the tag's log. A tag that wrapped the method without a guard first keeps
running its block for every call:

```ruby
module Statues
  # Tells whether an event stands frozen.
  def self.frozen?(event)
    event.instance_variable_get(:@frozen) == true
  end

  frozen = lambda { |event| Statues.frozen?(event) }
  Mod_Framework::Hooks.around(Game_Event, :update_self_movement, "Statues", nil, lend: true, guard: frozen) do |_event, _args, _original|
    nil
  end
end
```

Where even the lambda costs too much, as on a method the game calls hundreds of times each frame,
write the hook as Ruby code in a string; it then runs in the game's method itself, with the object
as `self`, and makes no call:

- `guard: "active"` is a guard as code. It stays the one the tag gave first.
- `Hooks.inline(owner, method, tag, before: code, after: code)` puts code before and after the
  method, either alone if you like. A `return` in the code before answers the call without the
  method; the method's result is returned unchanged past the code after. When the code before stands
  in for other methods the game's own calls inside, name them in
  `answers: [[Game_Event, :update_stop]]`: while a mod hooks one of them, or defines it anew, your
  code is left out and the game's method runs whole.

An error in such code reaches the game as the game's own would and is not logged for your mod.

## The notices of the game's messages

While Speech Bubbles is on, the game's messages of gains, full heals and locked chests show as
[toasts](toast.md#an-events-messages) and never reach `$game_message`. Each goes through
`Mod_Framework::MessageNotices.notice(text, icon, key)`, so a mod that follows the game's messages,
such as one that shows them to other players, hooks after it:

![A chest just opened, its rapier told in a toast at the top left](images/speech-notice.png)

```ruby
module Notice_Log
  Mod_Framework::Hooks.after(Mod_Framework::MessageNotices.singleton_class, :notice, "Notice Log") do |text, icon, _key|
    Mod_Framework.log("Notice Log: #{text} (icon #{icon.inspect})")
  end
end
```

- `text` is what the toast says, without the game's codes; `icon` is its IconSet index, nil for none;
  `key` is what a later toast of the same message replaces it by, nil for an item's own toast.
- `notice` answers whether the toast was queued. An after block does not get the answer; where the DLL
  refused a toast, which the log names, the message shows in its box too. A `Hooks.around` can read it.
- Only the game's own `Game_Interpreter` shows notices. The messages of an interpreter of your mod's
  own class, such as one that replays an event, and of the common events it calls stay messages.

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

## Script errors

A script error that would close the game takes it back to the map instead, once (see
[Script errors](../GUIDE.md#script-errors) in the player guide). A mod that keeps work of its own
across a screen, an event or a battle hears of it first, before the guard ends the battle or the
event, and puts its work back:

```ruby
module Camp_Timer
  # Stops the camp's timer when the crash guard ends the event or battle that ran it.
  Mod_Framework::CrashGuard.on_rescue("Camp Timer") { |rescued| Camp_Timer.stop unless rescued.screen == :menu }
end
```

- `CrashGuard.on_rescue(tag) { |rescued| }` runs as the guard rescues the game. `rescued.error` is
  the error, `rescued.scene` the screen it came in, `rescued.screen` is `:battle`, `:map` or
  `:menu`, and `rescued.ended` lists the `Game_Interpreter`s of the events the guard ends.
  `rescued.battle` is the battle the guard ends (the screen, or the battle under the screen it
  opened; nil for none), and `rescued.ending` the end the game had begun as the error came
  (`:victory`, `:defeat` or `:abort`; nil for none), or the end fleeing gives a battle whose screen
  is gone, which the guard finished before the blocks run, so a mod follows it as after the game's
  own end. An event that end stopped is in `rescued.ended`.
  `rescued.mod` names the mod the error is put down to first (nil for none), and `rescued.blame`
  tells every mod named (`mods`) and the evidence (`evidence`, see below).
- `rescued.note(name, line)` adds a line to the crash report's context, such as the mod's own state.
  Never put in player names, addresses or other private data. `rescued.report_file` names the
  report once it is written.
- A block may end the battle itself by its mod's own rules, such as an online mod's rule for
  leaving a battle; the guard then leaves that end as it is, and the block may set `rescued.outcome`
  to what the dialog names in the player's words, such as "the duel, which you forfeited". Otherwise the guard ends it as fleeing
  would: as an escape when the battle can be fled, else through the game's own defeat.
- A block that raises is logged, and the error then closes the game as it would without the guard.
- `CrashGuard.rescuing?` tells whether the guard's own steps run, such as the battle's end.
- `CrashGuard.fleeable?` tells whether the battle can be fled by the guard's rule: the game's
  Escape command allows it and the party has not fallen. A mod that ends a battle by its own rules
  asks it rather than repeating the rule.
- The error is put down to a mod by the best evidence there is, which the log line names: the
  nearest frame of the trace in a mod's file (`raised` when that frame raised it or called the
  framework's code that did, `called` when it called the code that raised it; a hook's frame that
  only passes the call on to the game's method does not count), then the framework when its own
  code raised it (never for its call of a wrapped method, which only passes the run on), then the
  mod whose screen it came in (`screen`), then the mods whose hooks run before or around the
  nearest method of the trace any mod hooks so (`hooked`): its before blocks and the wraps whose
  blocks are on the trace around it, never its after blocks, which did not run. A stack overflow
  whose trace names no method goes by the hooks of the screen's frame (`update` of its classes)
  instead. Only `raised` is sure; the dialog says "likely" for `called` and `screen`, and "may
  involve" for `hooked`.
- A second registration with the same tag replaces the first; `log:` is where a failing block is
  logged.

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
