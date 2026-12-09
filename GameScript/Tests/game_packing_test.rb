#----------------------------------------------------------------
#  game_packing_test.rb
#
#  Changelog:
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
# the run, a mod's wrapper of the read keeps one list, the frames pack the rest, an event runs, a dump
# writes the common events whole, a mod finds the common event of a list, and the database is read
# again as entering the game does. Then battles read the battle lines of more characters than stay
# unpacked, a gift is looked up, and a dump writes the battle lines whole.

require_relative "support"

# The characters with battle lines; more than the tables that stay unpacked.
CHARACTERS = 40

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
    end
  end
  module DataManager
    def self.load_database; load_normal_database; end
    def self.load_normal_database
      $data_common_events = [nil, RPG::CommonEvent.new(1, 0, ["Hello", "there"]), RPG::CommonEvent.new(2, 0, ["Kept"]),
                             RPG::CommonEvent.new(3, 2, ["Parallel"]), RPG::CommonEvent.new(40, 0, ["Long"] * 3000)]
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
  module SceneManager; def self.run; $scenes.call; end; end
RUBY

# A mod that wraps the database's read and keeps the list of common event 2.
class << DataManager
  alias kept_load_normal_database load_normal_database
  def load_normal_database; kept_load_normal_database; $kept_list = $data_common_events[2].list; $kept_at = "game_packing_test.rb:#{__LINE__}"; end
end

$log = []
load_scripts "logging", "hooks", "frame_times", "run", "game_packing"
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
  sizes = [nil, 2, 1, 1, 3000, nil]
  check("the command counts of the common events before their turn, which leaves them to be packed",
        (0..5).map { |id| game.common_event_size(id) }, sizes)
  pack_all
  check("the frames pack the called common events whose list nobody read, the parallel one and the one a mod kept stay",
        events.compact.map { |event| packed?(event) }, [true, false, false, true])
  check("the command counts of the packed common events, which stay packed",
        [(0..5).map { |id| game.common_event_size(id) }, packed?(events[1]), packed?(events[4])], [sizes, true, true])
  check("the packing logs what it did, what stayed and the code that read it", $log.grep(/packing: packed 2 common/).size == 1 && $log.grep(/stayed unpacked, read before their turn: 2, first in a frame by #{$kept_at} \(1 frame\)\z/).size, 1)
  check("the list the mod kept is still the common event's list", events[2].list.equal?($kept_list), true)
  check("a dump of the common events writes them as they were before the packing", Marshal.dump(events) == whole, true)
  check("the dump leaves them packed", [packed?(events[1]), packed?(events[4])], [true, true])

  list = events[1].list; read_at = "game_packing_test.rb:#{__LINE__}"
  check("an event that runs reads its commands as they were", list.map { |command| [command.code, command.parameters] }, [[401, ["Hello"]], [401, ["there"]]])
  check("its list stays unpacked and the same for every later reader", [events[1].list.equal?(list), packed?(events[1])], [true, false])
  check("a mod finds the common event of a running list, or of the list it kept, and none for a map event's list, without unpacking the others",
        [game.common_event_of(list), game.common_event_of($kept_list), game.common_event_of([RPG::EventCommand.new(401, ["Map"])]), packed?(events[4])], [1, 2, nil, true])
  given = [RPG::EventCommand.new(401, ["Given"])]
  events[4].list = given
  check("a list a mod gives a common event is found and counted as that event's", [game.common_event_of(given), game.common_event_size(4), packed?(events[4])], [4, 1, false])
  Graphics.update
  check("the unpacked common events are logged with their ids and the code that read the first in the next frame",
        $log.grep(/unpacked common events 1 as their commands were read, first by #{read_at}\z/).size, 1)

  DataManager.load_database
  again = $data_common_events
  pack_all
  check("a read of the database again packs its own common events, and the old ones stay as they were",
        [again.compact.map { |event| packed?(event) }, events[1].list.equal?(list), events[4].list.equal?(given)], [[true, false, false, true], true, true])

  check("the battle lines and gifts of every character are packed, each in the same table",
        [tables.all? { |table| packed_table?(table) }, Hash.instance_method(:values).bind(words).call.zip(tables).all? { |now, before| now.equal?(before) }, packed_table?(Hash.instance_method(:[]).bind(NWConst::Present::SETTINGS).call(5))],
        [true, true, true])
  check("a battle reads a character's line as it was", battle_line(1, 12)[:word_1], ["Second", "face", 1])
  check("a gift is looked up as before", [NWConst::Present::SETTINGS.key?(5) && NWConst::Present::SETTINGS[5].key?(301), NWConst::Present::SETTINGS[5][301]], [true, { :love => 3 }])
  (2..CHARACTERS).each { |id| battle_line(id, 10) }
  Graphics.update
  kept = Mod_Framework::Packing::Tables::KEPT
  check("once more tables are read than stay unpacked, the frame packs the ones read longest ago again",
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
