#----------------------------------------------------------------
#  game_packing_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Stood in for what the mods' loader tells of the entry to come
#      Paulinchen  2026-12-15: Covered the common event that starts by itself, found without a search and without unpacking any
#      Paulinchen  2026-12-10: Covered the code that unpacked the most common events in a frame named in the log
#                            - Loaded the start's loading, which the packing asks first
#                            - Covered the packing in the frames of the save list, which leaves nothing to pack at once as play begins
#                            - Covered the packing left as play begins, packed at once and collected behind the covered screen
#      Paulinchen  2026-12-09: Loaded the frame times, which the hooks call
#      Paulinchen  2026-12-02: Covered the code that read a list named in the log
#                            - Covered the command count of a common event, packed or not
#                            - Covered the read of the database before the run
#                            - Covered the lookup of the common event of a list
#                            - Covered the battle lines and gifts of each character, packed until a read
#                            - Created
#
#----------------------------------------------------------------

# Covers game_packing.rbx through a game session: the game's Exit-EX plugin reads the database before
# the run, a mod's wrapper of the read keeps one list, the player picks Continue at once and the map's
# start packs the rest behind the covered screen, an event runs, a dump writes the common events
# whole, a mod finds the common event of a list, the map looks for a common event that starts by
# itself, a mod's scan reads the rest in the event's frame,
# and the title comes back, the database is read again
# as entering the game does, the frames of the save list pack its common events and the map's start
# packs nothing at once and collects. Then battles read the battle lines of more characters than stay
# unpacked, a gift is looked up, and a dump writes the battle lines whole.

require_relative "support"

# The characters with battle lines; more than the tables that stay unpacked.
CHARACTERS = 40

# The called common events after the first four, which a mod's scan reads in one frame.
SCANNED = 8

# Stand-ins for the game: its common events and their commands, the database's read, the battle
# lines and gifts, the frames and the run.
Object.class_eval <<-RUBY
  module RPG
    class EventCommand
      attr_accessor :code, :indent, :parameters
      def initialize(code, parameters); @code = code; @indent = 0; @parameters = parameters; end
    end
    class CommonEvent
      attr_accessor :id, :name, :trigger, :switch_id, :list
      def initialize(id, trigger, texts)
        @id = id; @name = "Event " + id.to_s; @trigger = trigger; @switch_id = 1
        @list = texts.map { |text| EventCommand.new(401, [text]) }
      end
      def autorun?; @trigger == 1; end
    end
  end
  module DataManager
    def self.load_database; load_normal_database; end
    def self.load_normal_database
      $data_common_events = [nil, RPG::CommonEvent.new(1, 0, ["Hello", "there"]), RPG::CommonEvent.new(2, 0, ["Kept"]),
                             RPG::CommonEvent.new(3, 2, ["Parallel"]), RPG::CommonEvent.new(40, 0, ["Long"] * 3000)] +
                            (5..#{4 + SCANNED}).map { |id| RPG::CommonEvent.new(id, 0, ["Scan"]) }
    end
  end
  module NWConst
    module Actor
      SKILL_WORDS = {}
      (1..#{CHARACTERS}).each do |id|
        SKILL_WORDS[id] = { [10] => { :ct_type => :basic, :word_1 => ["Line of " + id.to_s, "face", 0] }, [11, 12] => { :word_1 => ["Second", "face", 1] } }
      end
    end
    module Present
      SETTINGS = { 5 => { 0 => { :word_1 => ["Nothing?", "face", 3] }, 301 => { :love => 3 } } }
    end
  end
  module Graphics; def self.update; end; end
  class Scene_Base; def main; end; end
  class Scene_Title < Scene_Base; end
  class Scene_Load < Scene_Base; end
  class Scene_Map < Scene_Base; end
  class Game_Map
    attr_reader :searches
    def setup_autorun_common_event
      @searches = @searches.to_i + 1
      $data_common_events.find { |event| event && event.autorun? && $game_switches[event.switch_id] }
    end
  end
  module SceneManager; def self.run; $scenes.call; end; end
RUBY

# A mod that wraps the database's read and keeps the list of common event 2.
class << DataManager
  alias kept_load_normal_database load_normal_database
  def load_normal_database; kept_load_normal_database; $kept_list = $data_common_events[2].list; $kept_at = "game_packing_test.rb:#{__LINE__}"; end
end

# Whether the player entered the game, and what the entry to come does with the database, as the
# mods' loader tells.
$entered = false
module Mod_Framework; module Mods; def self.entered?; $entered; end; module Loader; def self.entry_database; :unknown; end; end; end; end

$log = []
load_scripts "logging", "hooks", "frame_times", "run", "collector", "loading", "game_packing"
Mod_Framework::Log.define_singleton_method(:write) { |line| $log << line }
Mod_Framework::Run.install

# The game's Exit-EX plugin, which reads the database in its setup before the run.
class << SceneManager
  alias exit_ex_run run
  def run; DataManager.load_database; exit_ex_run; end
end

# Runs frames until what waits is packed.
def pack_all
  50.times { Graphics.update }
end

# Tells whether a common event's commands are packed.
#
# @param event [RPG::CommonEvent] The common event.
# @return [Boolean] Whether they are.
def packed?(event)
  event.instance_variable_get(:@list).is_a?(String)
end

# Tells whether a table is packed: empty to Hash's own size.
#
# @param table [Hash] The table.
# @return [Boolean] Whether it is.
def packed_table?(table)
  Hash.instance_method(:size).bind(table).call == 0
end

# Picks a battle line the way the game does: the last key naming the skill, whose lines the game
# then keeps in the entry.
#
# @param id [Integer] The character.
# @param skill_id [Integer] The skill.
# @return [Hash] The entry.
def battle_line(id, skill_id)
  table = NWConst::Actor::SKILL_WORDS[id]
  key = table.keys.select { |skill_key| skill_key.include?(skill_id) }.last
  entry = table[key]
  entry[:words] ||= ["kept by the game"]
  entry
end

$scenes = lambda do
  events = $data_common_events
  whole = Marshal.dump(events)
  words = NWConst::Actor::SKILL_WORDS
  tables = words.values
  plain_words = Marshal.load(Marshal.dump(words))
  game = Mod_Framework::UI::Game
  sizes = [nil, 2, 1, 1, 3000] + [1] * SCANNED + [nil]
  check("the command counts of the common events before their turn, which leaves them to be packed",
        (0...sizes.size).map { |id| game.common_event_size(id) }, sizes)
  Scene_Title.new.main
  title_packed = events.compact.any? { |event| packed?(event) } || tables.any? { |table| packed_table?(table) }
  $entered = true
  collections = GC.count
  Scene_Map.new.main
  began = [title_packed, tables.all? { |table| packed_table?(table) }, $log.grep(/packing: packed the [\d.]+ MB left at once in \d+ ms as play began\z/).size,
           $log.grep(/collector: collected at the start of play in \d+ ms/).size, GC.count > collections]
  collections = GC.count
  Scene_Map.new.main
  check("the title's start packs nothing; the player enters at once and the map's start packs everything left at once, " \
        "logs it and collects once; the next scene collects no more",
        began + [GC.count == collections], [false, true, 1, 1, true, true])
  check("the map's start packs the called common events whose list nobody read, the parallel one and the one a mod kept stay",
        events.compact.map { |event| packed?(event) }, [true, false, false, true] + [true] * SCANNED)
  check("the command counts of the packed common events, which stay packed",
        [(0...sizes.size).map { |id| game.common_event_size(id) }, packed?(events[1]), packed?(events[4])], [sizes, true, true])
  check("the packing logs what it did, what stayed and the code that read it", $log.grep(/packing: packed #{2 + SCANNED} common/).size == 1 &&$log.grep(/stayed unpacked, read before their turn: 2, first in a frame by #{$kept_at} \(1 frame\)\z/).size, 1)
  check("the list the mod kept is still the common event's list", events[2].list.equal?($kept_list), true)
  check("a dump of the common events writes them as they were before the packing", Marshal.dump(events) == whole, true)
  check("the dump leaves them packed", [packed?(events[1]), packed?(events[4])], [true, true])

  list = events[1].list; read_at = "game_packing_test.rb:#{__LINE__}"
  check("an event that runs reads its commands as they were", list.map { |command| [command.code, command.parameters] }, [[401, ["Hello"]], [401, ["there"]]])
  check("its list stays unpacked and the same for every later reader", [events[1].list.equal?(list), packed?(events[1])], [true, false])
  check("a mod finds the common event of a running list, or of the list it kept, and none for a map event's list, without unpacking the others",
        [game.common_event_of(list), game.common_event_of($kept_list), game.common_event_of([RPG::EventCommand.new(401, ["Map"])]), packed?(events[4])], [1, 2, nil, true])

  map = Game_Map.new
  $game_switches = { 1 => true, 7 => false }
  events[5].trigger = 1
  events[5].switch_id = 7
  waiting = [game.common_event_due, map.setup_autorun_common_event, map.searches]
  $game_switches[7] = true
  due = [game.common_event_due, map.setup_autorun_common_event.equal?(events[5]), map.searches]
  events[5].trigger = 0
  check("the map starts an autorun common event once its switch is on, searches for none before and unpacks none",
        [waiting, due, map.setup_autorun_common_event, packed?(events[4]), packed?(events[5])], [[nil, nil, nil], [5, true, 1], nil, true, true])
  given = [RPG::EventCommand.new(401, ["Given"])]
  events[4].list = given
  check("a list a mod gives a common event is found and counted as that event's", [game.common_event_of(given), game.common_event_size(4), packed?(events[4])], [4, 1, false])
  events.each { |event| event.list if event }; scan_at = "game_packing_test.rb:#{__LINE__}"
  Graphics.update
  check("the common events unpacked in a frame are logged with their ids and the code that unpacked the most, not the first",
        $log.grep(/unpacked common events 1, 5, 6, 7, 8, 9, 10, 11, 12 as their commands were read, most of them by #{scan_at}\z/).size, 1)

  # Only the collections the start of play runs count, never one Ruby starts by itself.
  GC.disable
  Scene_Title.new.main
  DataManager.load_database
  again = $data_common_events
  again[6].instance_variable_set(:@trigger, 1)
  due_again = game.common_event_due
  again[6].trigger = 0
  check("a database read again has its own autorun common events", due_again, 6)
  Scene_Load.new.main
  pack_all
  collections = GC.count
  Scene_Map.new.main
  collected = GC.count > collections
  GC.enable
  check("after the title came back, a read of the database again packs its own common events in the frames of the save " \
        "list, the old ones stay as they were, and the next map's start packs nothing at once and collects what the packing left",
        [again.compact.map { |event| packed?(event) }, events[1].list.equal?(list), events[4].list.equal?(given), collected,
         $log.grep(/collector: collected at the start of play/).size, $log.grep(/left at once/).size],
        [[true, false, false, true] + [true] * SCANNED, true, true, true, 2, 1])

  check("the battle lines and gifts of every character are packed, each in the same table",
        [tables.all? { |table| packed_table?(table) }, Hash.instance_method(:values).bind(words).call.zip(tables).all? { |now, before| now.equal?(before) }, packed_table?(Hash.instance_method(:[]).bind(NWConst::Present::SETTINGS).call(5))],
        [true, true, true])
  check("a battle reads a character's line as it was", battle_line(1, 12)[:word_1], ["Second", "face", 1])
  check("a gift is looked up as before", [NWConst::Present::SETTINGS.key?(5) && NWConst::Present::SETTINGS[5].key?(301), NWConst::Present::SETTINGS[5][301]], [true, { :love => 3 }])
  (2..CHARACTERS).each { |id| battle_line(id, 10) }
  pack_all
  kept = Mod_Framework::Packing::Tables::KEPT
  check("once more tables are read than stay unpacked, the frames pack the ones read longest ago again",
        [tables.count { |table| !packed_table?(table) }, packed_table?(tables[0]), packed_table?(tables.last)], [kept, true, false])
  check("the unpacked and packed again tables are logged by name", [$log.grep(/unpacked SKILL_WORDS\[1\], SETTINGS\[5\], SKILL_WORDS\[2\], .* as they were read/).size, $log.grep(/packed SKILL_WORDS\[1\], .* again/).size], [1, 1])
  check("a table packed again gives back what the game kept in it", NWConst::Actor::SKILL_WORDS[1][[11, 12]][:words], ["kept by the game"])
  check("a table the constant hands out reads whole as another Hash's argument, the same table as before",
        [packed_table?(tables[2]), {}.merge(NWConst::Actor::SKILL_WORDS[3]).keys, NWConst::Actor::SKILL_WORDS[3].equal?(tables[2])], [true, [[10], [11, 12]], true])
  check("so does a table the constant yields", {}.merge(NWConst::Present::SETTINGS.values.first)[301], { :love => 3 })

  plain_words[1][[11, 12]][:words] = ["kept by the game"]
  (2..CHARACTERS).each { |id| plain_words[id][[10]][:words] = ["kept by the game"] }
  dumped = Marshal.dump(words)
  check("a dump of the battle lines writes plain tables with what they hold", [Marshal.load(dumped) == plain_words, dumped.include?("Packing")], [true, false])
end

in_game_folder { SceneManager.run }
