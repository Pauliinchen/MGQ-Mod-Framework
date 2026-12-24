#----------------------------------------------------------------
#  collector_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Checked that the new map is drawn in the dark of a map change, before the collection
#      Paulinchen  2026-12-10: Checked that the work before the collection at the start of play runs held and the collections run again after it
#                            - Checked that running low on memory during a pause collects and ends the pause
#      Paulinchen  2026-12-09: Loaded the frame times, which the hooks call
#      Paulinchen  2026-12-02: Loaded the instant menus, whose kept map sprites a run low on memory lets go of
#                            - Checked that a menu transition holds the game's collection until one is due
#      Paulinchen  2026-11-12: Dropped the checks of a dark scene change, which no longer collects
#      Paulinchen  2026-11-11: Checked that a dark scene change collects only after the next scene set up, never at a battle start
#                            - Checked the collections at a faded map change, a dark scene change and a battle start
#      Paulinchen  2026-11-09: Checked the collection and the pictures let go while the game runs low on memory
#                            - Created
#
#----------------------------------------------------------------

# Covers collector.rbx: the new map drawn and the garbage collection at a map change behind a fade once
# ten seconds passed since the last collection, the game's own counted too, the game's collection inside
# a scene transition held until then, and the collection and the pictures let go while the game runs low
# on memory.

require_relative "support"

load_scripts "logging", "hooks", "frame_times", "run", "collector", "instant_menus"
Mod_Framework::Log.define_singleton_method(:write) { |_line| nil }
collector = Mod_Framework::UI::Engine::Collector

# The game as the collector reads it: the map with its fade and the field typed into.
screen = Struct.new(:brightness).new(255)
$game_map = Struct.new(:map_id, :screen).new(51, screen)
$game_temp = Struct.new(:fade_type).new(0)
typing = false
Mod_Framework::UI.define_singleton_method(:typing?) { typing }
due = lambda { collector.instance_variable_set(:@collected_at, Time.now.to_f - collector::DUE - 1) }
collects = lambda do |&block|
  before = GC.count
  block.call
  GC.count > before
end

# The map, whose sprites note the collections run before they drew the new map.
drawn = []
sprites = Object.new
sprites.define_singleton_method(:update) { drawn << GC.count }
map = Object.new
map.instance_variable_set(:@spriteset, sprites)

# Only the collections the test runs count, never one Ruby starts by itself.
GC.disable

# A map walk: the game collects, then doors with and without a fade, once the clock is due.
collector.note_frame
GC.start
collector.note_frame
right_after_the_games = collects.call { collector.transferred(map) }
due.call
faded_lines = nil
before_the_door = GC.count
faded = collects.call { faded_lines = logged_lines { collector.transferred(map) } }
drawn_in_the_dark = drawn.dup
due.call
$game_temp.fade_type = 2
visible = collects.call { collector.transferred(map) }
drawn_in_sight = drawn.size - drawn_in_the_dark.size
screen.brightness = 0
typing = true
typed_into = collects.call { collector.transferred(map) }
typing = false
after_the_fadeout = collects.call { collector.transferred(map) }
GC.enable

check("a door right after the game's collection collects nothing; once due a faded door collects and logs it, a door " \
      "on a visible screen does not, nor one after an event's fadeout while a field is typed into, until typing ends",
      [right_after_the_games, faded, faded_lines, visible, typed_into, after_the_fadeout],
      [false, true, ["collector: collected at the map change to map 51 in #{faded_lines.first[/in (\d+) ms/, 1]} ms, 11 s after the last collection"],
       false, false, true])

check("the new map is drawn in the dark of each faded door, before the collection there, and not at once at a door on a visible screen " \
      "[drawn at the two faded doors, drawn before the second one's collection, drawn in sight]",
      [drawn_in_the_dark.size, drawn_in_the_dark.last == before_the_door, drawn_in_sight], [2, true, 0])

# The memory: a check every few seconds; while the DLL answers low, the framework's and the game's
# pictures are let go of down to a few and a collection runs at once.
guard = Mod_Framework::UI::Engine::MemoryGuard
low = false
asked = []
trimmed = []
dll = Object.new
dll.define_singleton_method(:has?) { |_topic| true }
dll.define_singleton_method(:call) do |topic, _request = nil|
  asked << topic
  { "used" => 1750, "free" => low && topic == guard::CHECK_TOPIC ? 280 : 700, "private" => 1100, "low" => low }
end
Mod_Framework.define_singleton_method(:bridge) { dll }
Mod_Framework::UI.define_singleton_method(:trim_pictures) { |left| trimmed << [:framework, left]; 28 }
module Mod_Framework::UI::Engine::GameMenus; module PictureCache; end; end
Mod_Framework::UI::Engine::GameMenus::PictureCache.define_singleton_method(:forget) { |left| trimmed << [:game, left]; 60 }
guard::CHECK_FRAMES.times { guard.check }
plenty = [asked.dup, trimmed.dup]
low = true
Mod_Framework::UI::Engine::Collector.pause
collections = GC.count
lines = logged_lines { guard.check }
check("memory is checked once every few seconds, and nothing is let go of while it is plenty", plenty, [[guard::CHECK_TOPIC], []])
check("running low during a pause lets go of pictures down to a few, collects at once, ends the pause and logs the numbers",
      [trimmed, GC.count > collections, Mod_Framework::UI::Engine::Collector.paused?, lines.last],
      [[[:framework, guard::PICTURES_LEFT], [:game, guard::GAME_PICTURES_LEFT]], true, false,
       "memory: the game ran low on memory, 280 MB of address space free with 1750 MB used and 1100 MB private: let go of 88 pictures and collected in #{lines.last[/in (\d+) ms/, 1]} ms, 700 MB free now"])

# A menu opened and closed: the engine collects inside every scene transition unless the collector
# is disabled, as rb_gc does on Ruby 1.9.2. Within ten seconds of the last collection the transition
# runs with it held; once due the engine collects as before; a hold another script set stays.
engine_transition = lambda do
  was = GC.disable
  GC.enable unless was
  GC.start unless was
  :shown
end
collector.note_frame
GC.start
collector.note_frame
answered = held = nil
held_lines = logged_lines { held = collects.call { answered = collector.transition(&engine_transition) } }
due.call
due_collects = collects.call { collector.transition(&engine_transition) }
GC.disable
collector.note_frame
other_hold = collector.transition(&engine_transition) && GC.disable
GC.enable
check("a menu transition right after a collection runs held, answers what the engine answered, collects nothing and logs " \
      "the hold; once due the engine collects inside it; a hold of another script stays after it",
      [held, answered, held_lines.size, held_lines.first.to_s.include?("held the game's collection in a scene transition"), due_collects, other_hold],
      [false, :shown, 1, true, true, true])

# Play begins: the packing given to the collection runs with the collections held, which run again
# once it ends, since a hold left on lets the 32-bit game's memory grow until it ends.
inside = nil
collected = collects.call { collector.collect("the start of play") { inside = GC.disable } }
check("the work before the collection at the start of play runs held, the collections run again after it, and it collects",
      [inside, GC.disable, collected], [true, false, true])
GC.enable
