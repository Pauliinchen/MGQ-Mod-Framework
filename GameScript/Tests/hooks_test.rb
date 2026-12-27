#----------------------------------------------------------------
#  hooks_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Checked that a hook of an inherited method runs what a plugin loaded later puts in the parent's
#      Paulinchen  2026-12-26: Counted the calls the hooks leave open around nested events
#                            - Checked that a paired block runs however its call ends
#      Paulinchen  2026-12-24: Checked a guard written as code and code put into a method
#      Paulinchen  2026-12-21: Checked that a failing guard reaches the game and its tag's log
#      Paulinchen  2026-12-15: Checked a plugin that loads and wraps a method while a gate is off
#                            - Checked a block that turns its own gate off
#                            - Checked the code a tag's hook wraps
#      Paulinchen  2026-12-09: Loaded the frame times, which the hooks call
#                            - Checked that a lending wrap and the blocks after a method keep nothing of their last call
#      Paulinchen  2026-12-03: Checked that a guard on a tag whose first wrap took none is refused, logged
#                            - Checked that a guard sends the calls it refuses straight to the original, making no object
#      Paulinchen  2026-12-02: Checked that a plugin between two wraps stays through a gate and a later registration
#                            - Counted objects with the collector off only up to a count of objects
#                            - Checked that a lending wrap of a method with optional arguments makes no object per call
#                            - Checked that a gate turned off puts the game's own method back and turned on wraps it again
#                            - Checked that a lending wrap makes no object per call and keeps a waiting call's original apart
#      Paulinchen  2026-11-04: Kept a few flows of the hooks with a check per outcome that matters
#                            - Rewrote the checks as flow tests of before, after, around and the report
#      Paulinchen  2026-10-30: Checked outermost blocks and a registration logged at once after the run
#      Paulinchen  2026-10-28: Moved into the Mod Framework from MGQ Online
#                            - Checked that a failing block is logged in the log of the mod that registered it
#                            - Checked that report finds a wrap a later definition replaced
#                            - Left holding the player to MGQ Online
#      Paulinchen  2026-10-12: Checked around with other arguments
#      Paulinchen  2026-10-08: Checked the hook report and a wrap of a method defined later
#                            - Checked that the hooks are logged as one line per script, once
#      Paulinchen  2026-10-07: Checked that who holds the player is logged when it changes
#      Paulinchen  2026-10-04: Followed the scripts to their new names, without mp_
#      Paulinchen  2026-10-03: Checked around and holding the player
#      Paulinchen  2026-10-02: Created
#
#----------------------------------------------------------------

# Covers hooks.rbx: before and after blocks of two mods on a game method and a module's method, a
# failing block, around wraps with their arguments and errors, the report, a method defined later
# and one a plugin defines again, outermost blocks around a mod that registers late, and wraps that
# lend their original to every call of a method the game calls every frame and keep nothing of their
# last call, and a gate that puts
# the game's own method back while it is off, also for a plugin that loads meanwhile and for a block
# that turns its own gate, and a plugin between two wraps that stays in the method while the wraps
# are linked anew, and events nested through hooked methods, whose small stack holds one call of the
# hooks for each hooked method, whose paired blocks run however a call ends and whose methods a full
# stack's error passed are named.

require "objspace"
require_relative "support"

$calls = []
$log = []

load_scripts "logging", "hooks", "frame_times"
Mod_Framework::Log.define_singleton_method(:write) { |line| $log << line }
hooks = Mod_Framework::Hooks

# A mod's own log, as a mod's module has one.
module Some_Mod
  # The lines it wrote.
  LINES = []

  # Writes a line into the mod's log.
  #
  # @param message [String] The line.
  def self.log(message); LINES << message; end
end

# A stand-in for a game class.
class Scene_Test
  def initialize; @name = "scene"; end
  def update(value); $calls << [:update, value]; value * 2; end
  def double(value); value * 2; end
  def add(a, b); a + b; end
  def fails; raise ArgumentError, "the game's own error"; end
end

# A stand-in for a module's method, such as Graphics.update.
module Frames; def self.update; $calls << :frame; end; end

# A game window whose methods a plugin defines again.
class Window_Plugin
  def refresh; :game; end
  def update; :game; end
end

# Two mods follow a game method; the second registration of a tag takes the first one's place.
hooks.before(Scene_Test, :update, "first") { |value| $calls << [:first_before, @name, value] }
hooks.after(Scene_Test, :update, "first") { |value| $calls << [:first_after, value] }
hooks.before(Scene_Test, :update, "second") { |_value| $calls << :second_before }
hooks.after(Scene_Test, :update, "second") { |_value| $calls << :second_after }
Scene_Test.new.update(3)
check("before blocks run last registered first and after blocks first registered first, on the object with the arguments",
      $calls, [:second_before, [:first_before, "scene", 3], [:update, 3], [:first_after, 3], :second_after])
$calls.clear
hooks.after(Scene_Test, :update, "first") { |_value| $calls << :first_again }
Scene_Test.new.update(1)
check("a second registration replaces the first in its place", $calls, [:second_before, [:first_before, "scene", 1], [:update, 1], :first_again, :second_after])
$calls.clear
hooks.after(Frames.singleton_class, :update, "frames") { $calls << [:after_frame, self] }
Frames.update
check("a module's method runs its blocks on the module", $calls, [:frame, [:after_frame, Frames]])

# A failing block leaves the method and the other blocks running and is logged once in its mod's log.
$calls.clear
hooks.before(Scene_Test, :update, "broken", Some_Mod) { |_value| raise "boom" }
hooks.after(Scene_Test, :update, "broken framework") { |_value| raise "bang" }
2.times { Scene_Test.new.update(1) }
check("the method and the other blocks still run", [$calls.count([:update, 1]), $calls.count(:second_after)], [2, 2])
check("each failure is logged once, in the log of the mod that registered it or the framework's",
      [*Some_Mod::LINES, $log.grep(/boom|hooks: broken framework failed after Scene_Test#update: RuntimeError: bang/).size],
      ["broken failed before Scene_Test#update: RuntimeError: boom", 1])

# Around wraps decide what the method returns and stack; a wrap may pass other arguments.
hooks.around(Scene_Test, :double, "one") { |_scene, args, original| args[0] > 5 ? :refused : original.call + 1 }
hooks.around(Scene_Test, :double, "two") { |_scene, _args, original| [original.call] }
check("around wraps stack, the inner one deciding first", [Scene_Test.new.double(2), Scene_Test.new.double(9)], [[5], [:refused]])
hooks.around(Scene_Test, :add, "args") { |_scene, args, original| args[0] > 5 ? original.call(args[0] * 10, args[1]) : original.call }
hooks.around(Scene_Test, :double, "two") { |_scene, _args, original| [original.call, :again] }
check("a tag wrapping again replaces its wrap, which is logged", [*Scene_Test.new.double(2), $log.grep(/two wrapped Scene_Test#double again/).size], [5, :again, 1])
hooks.around(Scene_Test, :double, "two", nil, :guard => lambda { |_scene| false }) { |_scene, _args, original| [original.call, :guarded] }
check("a guard on a tag whose first wrap took none is refused, logged, and the new block runs for every call",
      [*Scene_Test.new.double(2), $log.grep(/two REFUSED a guard on Scene_Test#double/).size], [5, :guarded, 1])
check("a wrap runs the original with arguments of its own or with the method's", [Scene_Test.new.add(9, 1), Scene_Test.new.add(2, 1)], [91, 3])
Some_Mod::LINES.clear
hooks.around(Scene_Test, :fails, "passes", Some_Mod) { |_scene, _args, original| original.call }
check("an error of the original reaches the game", (Scene_Test.new.fails rescue $!.message), "the game's own error")
hooks.around(Scene_Test, :add, "broken", Some_Mod) { |_scene, _args, _original| raise "bad wrap" }
check("a failing wrap reaches the game and only it is logged, in its mod's log",
      [(Scene_Test.new.add(1, 1) rescue $!.message), *Some_Mod::LINES], ["bad wrap", "broken failed around Scene_Test#add: RuntimeError: bad wrap"])

# The report: one line per tag, once.
$log.clear
hooks.report
lines = $log.dup
$log.clear
hooks.report
check("the report logs once one line per tag with the methods it follows and wraps, a module's method as the module calls it",
      [lines.grep(/hooks: (first: follows 1, wraps 0 game method\(s\): follows Scene_Test#update|one: follows 0, wraps 1 game method\(s\): wraps Scene_Test#double)\z/).size,
       lines.grep(/hooks: frames: .*: follows Frames\.update\z/).size, $log.size], [2, 1, 0])

# A method the game defines only later, as a plugin does, and plugins that define a wrapped method
# again, as the translation's plugins load after the mods: one with a plain def, which drops the
# hooks, and one that calls the wrap it replaced.
early = (hooks.around(Window_Plugin, :late, "late") { |_scene, _args, original| original.call + 1 } rescue $!.class)
class Window_Plugin; def late; 1; end; end
hooks.around(Window_Plugin, :late, "late") { |_scene, _args, original| original.call + 1 }
check("a wrap of a method not defined yet fails and the next try once it is defined wraps it", [early, Window_Plugin.new.late], [NameError, 2])
hooks.after(Window_Plugin, :refresh, "plugin test") { $calls << :refresh_after }
hooks.after(Window_Plugin, :update, "plugin test") { $calls << :update_after }
$log.clear
hooks.report(true)
class Window_Plugin
  def refresh; :plugin; end
  alias plugin_update update
  def update; plugin_update; end
end
Window_Plugin.new.update
2.times { hooks.report(true) }
check("it names once a method a plain def replaced, but not one whose hooks still run", $log.grep(/defined again/),
      ["hooks: Window_Plugin#refresh was defined again after its hooks were installed; they run only if the new definition calls the old one"])

# The framework's frame blocks stay outside a mod that registers after the run's report.
class Scene_Frame
  def update; $calls << :update; end
end
$calls.clear
hooks.outermost(Scene_Frame, :update, :before, "frame start") { $calls << :frame_start }
hooks.outermost(Scene_Frame, :update, :after, "frame end") { $calls << :frame_end }
$log.clear
hooks.before(Scene_Frame, :update, "late mod") { $calls << :mod_before }
hooks.after(Scene_Frame, :update, "late mod") { $calls << :mod_after }
Scene_Frame.new.update
check("outermost blocks stay outside the blocks of a tag registered after the run's report, which is logged at once",
      [*$calls, $log.grep(/hooks: late mod: follows 1, wraps 0 game method\(s\): follows Scene_Frame#update\z/).size],
      [:frame_start, :mod_before, :update, :mod_after, :frame_end, 2])

# A wrap that lends serves a method the game calls every frame: no call makes an object, and a call
# that waits in a fiber inside the method keeps its own original while another call runs. A wrap that
# does not lend leaves each call's original working after the call, as a handler run later needs.
class Window_Every_Frame
  def initialize(name); @name = name; end
  def update; @name; end
  def read(button); button; end
  def wait; Fiber.yield; @name; end
  def label; @name; end
  def near(dx = 12, dy = 8); dx * 100 + dy; end
end

# Counts the objects a block's code and the code it calls make on the block's second run, after the
# first made what is made once.
#
# @yield The block.
# @return [Integer] The objects.
def objects_made
  yield
  ObjectSpace.trace_object_allocations_clear
  counting = lambda do
    count = 0
    ObjectSpace.each_object { |object| count += 1 if ObjectSpace.allocation_sourcefile(object) }
    count
  end
  without_collector(counting) { ObjectSpace.trace_object_allocations { yield } }
end

hooks.around(Window_Every_Frame, :update, "every frame", nil, :lend => true) { |_window, _args, original| original.call }
hooks.around(Window_Every_Frame, :read, "every frame", nil, :lend => true) { |_window, args, original| args[0] == :C ? original.call : original.call(:B) }
hooks.around(Window_Every_Frame, :near, "every frame", nil, :lend => true) { |_window, args, original| args[1] == 1 ? original.call(args[0] || 12, 2) : original.call }
list = Window_Every_Frame.new(:list)
made = objects_made { 100.times { list.update; list.read(:C); list.read(:X); list.near; list.near(5) } }
check("a lending wrap makes no object per call, with arguments, without or with optional ones left out, and runs the original with the method's arguments or others",
      [made, list.update, list.read(:C), list.read(:X), list.near, list.near(5), list.near(5, 6), list.near(nil, 1)], [0, :list, :C, :B, 1208, 508, 506, 1202])
hooks.around(Window_Every_Frame, :wait, "every frame", nil, :lend => true) { |_window, _args, original| [original.call, original.object] }
first = Window_Every_Frame.new(:first)
second = Window_Every_Frame.new(:second)
waiting = Fiber.new { first.wait }
waiting.resume
other = Fiber.new { second.wait }
other.resume
by_second = other.resume
by_first = waiting.resume
check("a call waiting in a fiber keeps its own original while another call of the method runs",
      [by_second[0], by_second[1].equal?(second), by_first[0], by_first[1].equal?(first)], [:second, true, :first, true])
kept = []
hooks.around(Window_Every_Frame, :label, "kept") { |_window, _args, original| kept << original; original.call }
first.label
second.label
check("a wrap that does not lend leaves each call's original working after the call", kept.map { |original| original.call }, [:first, :second])

# A window the game calls every frame and then drops without freeing it, as a battle leaves some.
class Window_Dropped
  def update; nil; end
  def read(button); button; end
end

# A button a call of the dropped window passes.
class Button_Dropped
end

hooks.around(Window_Dropped, :update, "every frame", nil, :lend => true) { |_window, _args, original| original.call }
hooks.after(Window_Dropped, :read, "every frame") { |_button| nil }

# Calls a window's wrapped methods once and drops the window and the button it passed.
def call_and_drop
  window = Window_Dropped.new
  window.update
  window.read(Button_Dropped.new)
  nil
end

call_and_drop
3.times { GC.start(full_mark: true, immediate_sweep: true) }
check("a lending wrap and the blocks after a method keep neither the window of their last call nor its argument [windows, buttons]",
      [ObjectSpace.each_object(Window_Dropped).count, ObjectSpace.each_object(Button_Dropped).count], [0, 0])

# A map method the zoom wraps only while its gate is on, with another tag's wrap outside it that
# stays: off, the gated wrap and the gated block are left out and, once no wrap runs, the method is
# the game's own again, while a method a plugin defined again, which no gate changes, is left alone
# unlogged; on, both run again in their places.
class Map_Gated
  def tiles; [:game]; end
  def width; 20; end
end
hooks.around(Map_Gated, :tiles, "zoom", nil, :gate => "zoom steps") { |_map, _args, original| original.call + [:zoom] }
hooks.around(Map_Gated, :tiles, "other mod") { |_map, _args, original| original.call + [:other] }
hooks.around(Map_Gated, :width, "zoom", nil, :lend => true, :gate => "zoom steps") { |_map, _args, original| original.call * 2 }
hooks.after(Map_Gated, :width, "zoom", nil, :gate => "zoom steps") { $calls << :after_width }
map = Map_Gated.new
$calls.clear
on = [map.tiles, map.width, $calls.dup]
$log.clear
hooks.gate("zoom steps", false)
gate_lines = $log.grep(/defined again/)
$calls.clear
off = [map.tiles, map.width, $calls.dup]
width_is_game = Map_Gated.instance_method(:width) == Map_Gated.instance_method(Map_Gated.instance_methods.grep(/\Amod_framework_around_\d+_width\z/).first)
hooks.gate("zoom steps", true)
$calls.clear
again = [map.tiles, map.width, $calls.dup]
check("a gate turned off leaves its wraps and blocks out and puts the game's own method back, turned on links them again",
      [on, off, width_is_game, again, gate_lines],
      [[[:game, :zoom, :other], 40, [:after_width]], [[:game, :other], 20, []], true, [[:game, :zoom, :other], 40, [:after_width]], []])

# A plugin that defines a method again between two wraps, as the game's plugins load after the mods
# and the framework wraps more methods once the game runs, stays in the method while a gate turns
# the outer wrap off and on and while a later registration links the wraps anew.
class Game_Thing
  def act; [:game]; end
end
hooks.after(Game_Thing, :act, "mod") { $calls << :mod_after }
class Game_Thing
  alias plugin_act act
  def act; plugin_act + [:plugin]; end
end
hooks.around(Game_Thing, :act, "framework", nil, :gate => "thing steps") { |_thing, _args, original| original.call + [:framework] }
thing = Game_Thing.new
$calls.clear
placed = [thing.act, $calls.dup]
hooks.before(Game_Thing, :act, "late mod") { $calls << :late_before }
$calls.clear
registered = [thing.act, $calls.dup]
hooks.gate("thing steps", false)
off = thing.act
hooks.gate("thing steps", true)
again = thing.act
check("a plugin between two wraps stays in the method through a later registration and a gate turned off and on",
      [placed, registered, off, again],
      [[[:game, :plugin, :framework], [:mod_after]], [[:game, :plugin, :framework], [:late_before, :mod_after]], [:game, :plugin], [:game, :plugin, :framework]])

# A mod whose hooks wait for a world, and a plugin that loads before one opens and wraps the same
# methods itself.
class Map_World
  def tiles; [:game]; end
  def turn; $calls << :turn; end
end
hooks.gate("world", false)
$log.clear
hooks.loading do
  hooks.around(Map_World, :tiles, "online", nil, :lend => true, :gate => "world") { |_map, _args, original| original.call + [:world] }
  hooks.before(Map_World, :turn, "online", nil, :gate => "world") { $calls << :world_turn }
  class Map_World
    alias plugin_tiles tiles
    def tiles; plugin_tiles + [:plugin]; end
    alias plugin_turn turn
    def turn; plugin_turn; end
  end
end
lines = $log.grep(/hooks: online: /)
map = Map_World.new
$calls.clear
closed = [map.tiles, map.turn && $calls.dup]
hooks.gate("world", true)
$calls.clear
opened = [map.tiles, map.turn && $calls.dup]
check("hooks behind a gate that is off as a plugin wraps their methods run once it is on, and not before",
      [closed, opened], [[[:game, :plugin], [:turn]], [[:game, :world, :plugin], [:world_turn, :turn]]])
check("what a load hooks is logged as one line", lines.size, 1)
hooks.around(Map_World, :tiles, "late mod") { |_map, _args, original| original.call + [:late] }
check("the code a tag's hook wraps runs past that hook and those around it, and a method the tag does not hook is its own",
      [map.send(hooks.inside(Map_World, :tiles, "online")), map.send(hooks.inside(Map_World, :tiles, "late mod")), hooks.inside(Map_World, :to_s, "online")],
      [[:game], [:game, :world, :plugin], :to_s])

# A block that turns its own gate off, as a world that closes does, followed by another mod's.
class Frame_World
  def update; $calls << :update; end
end
hooks.after(Frame_World, :update, "online", nil, :gate => "world") { $calls << :world_closes; hooks.gate("world", false) }
hooks.after(Frame_World, :update, "other mod") { $calls << :other }
$calls.clear
2.times { Frame_World.new.update }
check("a block that turns its own gate off leaves the blocks after it running", $calls, [:update, :world_closes, :other, :update, :other])

# A guard serves a method the game calls for every object every frame that a mod changes for a few
# objects: a call it refuses runs the original at once, with the arguments the call gave, and
# neither kind of call makes an object.
class Game_Event_Test
  def initialize(frozen); @frozen = frozen; end
  def update_self_movement(step, pace = 0); step + pace; end
end
frozen = lambda { |event| event.instance_variable_get(:@frozen) }
hooks.around(Game_Event_Test, :update_self_movement, "statues", nil, :lend => true, :guard => frozen) { |_event, _args, _original| :stands }
statue = Game_Event_Test.new(true)
walker = Game_Event_Test.new(false)
made = objects_made { 100.times { statue.update_self_movement(1); walker.update_self_movement(1) } }
check("a guard runs the block only where it answers true and the original at once elsewhere, and a lending guarded wrap makes no object either way",
      [made, statue.update_self_movement(1), walker.update_self_movement(2), walker.update_self_movement(2, 3)], [0, :stands, 2, 5])
Some_Mod::LINES.clear
hooks.around(Game_Event_Test, :update_self_movement, "cracked", Some_Mod, :lend => true, :guard => lambda { |_event| raise "bad guard" }) { |_event, _args, original| original.call }
# A guard and hooks written as code run in the method itself, on the object.
class Window_Test
  attr_accessor :active, :drawn, :tone
  def process(key = nil, &block); block ? block.call(key) : [:game, key]; end
  def update; content; drawn; end
  def content; @drawn = :drawn; end
end
hooks.around(Window_Test, :process, "mouse", nil, :lend => true, :guard => "active || @drawn") { |_window, _args, original| [:mouse, original.call] }
window = Window_Test.new
passive = [window.process, window.process(1), window.process(2) { |key| [:block, key] }]
window.active = true
check("a guard written as code lets the block run only where it is true, on the object, and the original run at once elsewhere, with its arguments and block",
      [passive, window.process, window.process(1)], [[[:game, nil], [:game, 1], [:block, 2]], [:mouse, [:game, nil]], [:mouse, [:game, 1]]])
hooks.around(Window_Test, :process, "mouse", nil, :lend => true, :guard => "false") { |_window, _args, original| [:again, original.call] }
check("a guard written as code stays as its tag wraps the method again with another, which is logged",
      [window.process(1), $log.grep(/mouse REFUSED a guard on Window_Test#process: its first wrap took another, which stays/).size], [[:again, [:game, 1]], 1])

hooks.inline(Window_Test, :update, "rest", :before => "return :rested if active", :after => "self.tone = @drawn", :answers => [[Window_Test, :content]])
rested = [window.update, window.tone]
window.active = false
check("code before a method answers its call or leaves it to the method, whose answer stays past the code after it",
      [rested, window.update, window.tone], [[:rested, nil], :drawn, :drawn])
window.active = true
hooks.after(Window_Test, :content, "a mod", nil, :gate => "a mod's content") { @drawn = :by_a_mod }
hooked = window.update
hooks.gate("a mod's content", false)
check("the code is left out while a mod hooks a method it answers for", [hooked, window.update], [:by_a_mod, :rested])
hooks.loading { class Window_Test; def content; @drawn = :by_a_plugin; end; end }
check("the code is left out once a plugin defines such a method anew", window.update, :by_a_plugin)
# A script that wraps the method with a plain alias keeps the code as it was compiled.
class Window_Aliased
  def all; [1, 2, 3]; end
  def shown; all.first(2); end
end
hooks.inline(Window_Aliased, :shown, "rest", :before => "return [1, 2]", :answers => [[Window_Aliased, :all]])
hooks.loading { class Window_Aliased; alias_method :plain_shown, :shown; def shown; plain_shown; end; end }
aliased = Window_Aliased.new
before = aliased.shown
hooks.around(Window_Aliased, :all, "a mod", nil, :gate => "a mod's list") { |_window, _args, original| original.call.reverse }
hooked = aliased.shown
hooks.gate("a mod's list", false)
check("code in a method a script aliased is left out while a mod hooks a method it answers for", [before, hooked, aliased.shown], [[1, 2], [3, 2], [1, 2]])

check("a failing guard reaches the game and its tag's log once",
      [(walker.update_self_movement(1) rescue $!.message), (walker.update_self_movement(1) rescue $!.message), *Some_Mod::LINES],
      ["bad guard", "bad guard", "cracked failed the guard of around Game_Event_Test#update_self_movement: RuntimeError: bad guard"])

# Common events nested as the game runs them, through three methods each, which two mods follow with
# before, after and paired blocks: beside the game's calls each hooked method leaves one call open.
class Event_Nested
  def run(depth); step(depth); :ran; end
  def step(depth); call_common(depth); end
  def call_common(depth); depth == 0 ? $bottom.call : Event_Nested.new.run(depth - 1); end
end
open_calls = lambda do
  sizes = [5, 6].map { |depth| size = nil; $bottom = lambda { size = caller.size }; Event_Nested.new.run(depth); size }
  sizes[1] - sizes[0]
end
bare = open_calls.call
%w(first second).each do |mod|
  hooks.before(Event_Nested, :run, mod) { |depth| $calls << [mod, :before, depth] }
  hooks.after(Event_Nested, :run, mod) { $calls << [mod, :after] }
  hooks.before(Event_Nested, :step, mod, nil, :gate => "world steps") { nil }
  hooks.before(Event_Nested, :call_common, mod) { nil }
  hooks.after(Event_Nested, :call_common, mod, nil, :paired => true) { nil }
end
hooks.after(Event_Nested, :run, "first", nil, :paired => true, :gate => "world steps") { |depth| $calls << [:paired, depth] }
open_in_world = open_calls.call
hooks.gate("world steps", false)
check("each hooked method of nested events leaves one call of the hooks open, one behind a gate that is off none [bare, gate on, gate off]",
      [bare, open_in_world, open_calls.call], [3, 6, 5])
hooks.gate("world steps", true)

# The paired block ends what its mod began whether the method returns, raises or turns the gate off,
# after the other blocks, and not in a call the gate was off for as it began.
ends = [lambda { :done }, lambda { raise IOError, "no camp" }, lambda { hooks.gate("world steps", false) }, lambda { hooks.gate("world steps", true) }].map do |bottom|
  $bottom = bottom
  $calls.clear
  ran = begin; Event_Nested.new.run(0); rescue IOError => e; e.message; end
  [ran, $calls.map { |call| call.first(2) }]
end
begun, done = [["second", :before], ["first", :before]], [["first", :after], ["second", :after]]
check("a paired block runs last for every call that began with its gate on, however it ends, and the plain ones only after a return", ends,
      [[:ran, begun + done + [[:paired, 0]]], ["no camp", begun + [[:paired, 0]]], [:ran, begun + done + [[:paired, 0]]], [:ran, begun + done]])

# Mods hook methods a story scene's window only inherits; a plugin loaded after them changes the parent's.
class Window_Talk
  def open_and_wait; [:opened]; end
  def show_name(name, size = 1); [name, size]; end
  protected
  def shown; :old; end
end
class Window_Story_Talk < Window_Talk; end
hooks.before(Window_Story_Talk, :open_and_wait, "first") { $calls << :before }
hooks.around(Window_Story_Talk, :show_name, "first", nil, :lend => true) { |_window, _args, original| [:around] + original.call }
hooks.inline(Window_Story_Talk, :shown, "first", :before => "$calls << :inline")
hooks.after(Window_Story_Talk, :shown, "second") { $calls << :after }
class Window_Talk
  alias plugin_open_and_wait open_and_wait
  def open_and_wait; [:name_cleared] + plugin_open_and_wait; end
  def show_name(name, size = 2); [:plugin, name, size]; end
  def shown; :new; end
  protected :shown
end
$calls.clear
window = Window_Story_Talk.new
check("each kind of hook of an inherited method runs what a plugin loaded later put in the parent's, with its arguments and its protection [results, blocks, protected]",
      [[window.open_and_wait, window.show_name("Alice"), window.show_name("Alice", 3), window.send(:shown)], $calls, (window.shown rescue $!.class)],
      [[[:name_cleared, :opened], [:around, :plugin, "Alice", 2], [:around, :plugin, "Alice", 3], :new], [:before, :inline, :after], NoMethodError])
check("the code of such a method is found where the parent has it", hooks.code_location(Window_Story_Talk, :shown), Window_Talk.instance_method(:shown).source_location)

# An endless loop fills the stack: the innermost hooked methods its error passed are named once.
$bottom = lambda { Event_Nested.new.run(0) }
full = begin; Event_Nested.new.run(0); rescue SystemStackError => e; e.class; end
named = hooks.take_overflow
check("the error of a full stack names the innermost hooked methods it passed, each once, and hands them over once",
      [full, named.sort, hooks.take_overflow], [SystemStackError, %w(Event_Nested#call_common Event_Nested#run Event_Nested#step), []])
