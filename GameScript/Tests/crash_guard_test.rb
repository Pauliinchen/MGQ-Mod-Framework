#----------------------------------------------------------------
#  crash_guard_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Checked that a wrong number of arguments names the mod whose method refused them, and a mod's own wrap no mod
#                            - Checked that a defeat scene that fails goes on after its last question, each of its steps once
#                            - Checked that a full stack names no mod by its hooks and that the log leads to the mods on its way
#                            - Checked the words handed over for an error of the game's own program
#                            - Checked that running out of memory goes back to the map, blaming no mod
#                            - Checked that the error window shows though no frame can be drawn and errors.txt cannot be written
#      Paulinchen  2026-12-26: Checked that the log names the common events that ran as the stack was full
#                            - Checked that the log names the hooked methods the error of a full stack passed
#      Paulinchen  2026-12-20: Created
#
#----------------------------------------------------------------

# Covers crash_guard.rbx and crash_report.rbx in a booted game against FakeTree, as one session:
# normal play costs the guard only its once-per-start points and battles end unchanged; a mod's
# menu that fails goes back to the map, disposes what it left, names the mod in a dialog and a crash
# report and turns it off on the player's choice; an event that fails on the map ends and the player
# keeps the map, cancel included, or reloads it, and one that starts by itself stays held off until
# the player leaves the map; a battle that fails ends as fleeing it would, also
# from a screen it opened and from its start, and an end of its own the game had begun ends as that,
# its dialog waiting through game over; a defeat scene that fails, in its text, in its steps or before
# it begins, plays its steps after the last question once and leads where a defeat leads; a rescue whose own steps fail ends as without the guard; and
# a stack overflow right after a rescue closes the game, whose log names the common events that ran,
# whose error window then shows plain words and whose crash report holds the whole trace.

require_relative "layer_support"

# A picture a screen holds, which a failed screen may leave behind.
class TestSprite
  # Disposes it.
  def dispose
    @disposed = true
  end

  # @return [Boolean] Whether it was disposed.
  def disposed?
    @disposed == true
  end
end

# A fight's start as the game writes it, in a file of its own whose text can be read.
FIGHT = <<-RUBY
  module FightManager
    def self.setup(id)
      $fight_troop.setup(id)
    end
  end
  class FightTroop
    def setup(id)
      # The enemies come after leave().
      @enemies = [FightEnemy.new(id)]
    end
    def leave; end
  end
  class FightEnemy
    def initialize(id)
      @id = id
    end
  end
  $fight_troop = FightTroop.new
RUBY

# A lamp of the game, whose frame lights it, in a file of its own whose text can be read.
LAMP = <<-RUBY
  class Lamp
    def update
      raise IndexError, "no oil" if @empty
      light(:warm)
    end
    def light(color)
      @color = color
    end
    def burn_out
      @empty = true
      self
    end
    def shine(wick)
      dim(wick.trim(1, 2, 3))
    end
    def glow
      light = @color
      $lamp_glow = light
    end
    def dim(level)
      @level = level
    end
  end
  class LampWick
    def initialize(length)
      raise RangeError, "no length" unless length
    end
    def trim(first, second)
    end
  end
RUBY

# The game's own lines that give a window what Auto Battle runs, and lines like them: one that gives the
# window as many arguments as Auto Battle gets, one with a splat, one without brackets and one whose
# arguments hold commas and brackets of their own.
AUTO_BATTLE = <<-'RUBY'
  class AutoBattle
    def create_window
      @auto_battle_command_window.set_handler(:attack_only, proc { auto_battle :attack_only })
      @auto_battle_command_window.set_handler(proc { auto_battle :attack_only })
      @auto_battle_command_window.set_handler(*@handled, proc { auto_battle :attack_only })
      @auto_battle_command_window.set_handler :attack_only, proc { auto_battle :attack_only }
      @auto_battle_command_window.set_handler("all, (#{@kind}", [1, 2].map { |one, two| one }) { auto_battle(:attack_only) }
    end
    def auto_battle(kind)
      @kind = kind
    end
  end
  class AutoBattleWindow
    def set_handler(symbol, method)
    end
  end
RUBY

# A mod that defines the game's Auto Battle anew without its argument.
QUICK_AUTO = <<-RUBY
  class AutoBattle
    def auto_battle
    end
  end
RUBY

# Mods around the lamp: two that only wrap its frame, by an alias and by define_method, two whose own
# frame runs the lamp's, by name and by send, one whose lamps make a wick with no length, and one that
# lights and dims it with other arguments.
LAMP_MODS = {
  "Patch/Lamp_Count.rb" => <<-RUBY,
    class Lamp
      alias lamp_count_update update
      def update
        $lamp_frames = $lamp_frames.to_i + 1
        lamp_count_update
      end
    end
  RUBY
  "Patch/Lamp_Sound.rb" => <<-RUBY,
    module Lamp_Sound
      def self.install
        Lamp.class_eval do
          lamp_update = instance_method(:update)
          define_method(:update) do
            lamp_update.bind(self).call
          end
        end
      end
    end
    Lamp_Sound.install
  RUBY
  "Patch/Lamp_Post.rb" => <<-RUBY,
    class LampPost
      def initialize(lamp)
        @lamp = lamp
      end
      def update
        @lamp.update
      end
    end
  RUBY
  "Patch/Lamp_Relay.rb" => <<-RUBY,
    class LampRelay < LampPost
      def update
        @lamp.send(:update)
      end
    end
  RUBY
  "Patch/Lamp_Wick.rb" => <<-RUBY,
    class WickedLamp < Lamp
      def initialize
        super()
        @wick = LampWick.new(nil)
      end
    end
  RUBY
  "Patch/Plain_Lamp.rb" => <<-RUBY
    class Lamp
      def light
        @color = :white
      end
      def dim(level)
        @level = level
      end
    end
  RUBY
}

# Mods on the way of that start, the first in an endless loop, and one that hooks the fight elsewhere.
FIGHT_MODS = {
  "Patch/Troop_Loop.rb" => <<-RUBY,
    class FightTroop
      alias troop_loop_setup setup
      def setup(id)
        setup(id) if id > 0
        troop_loop_setup(id)
      end
    end
  RUBY
  "Patch/Enemy_Names.rb" => "Mod_Framework::Hooks.after(FightEnemy, :initialize, \"Enemy Names\") { |_id| }",
  "Patch/Fight_End.rb" => "Mod_Framework::Hooks.after(FightTroop, :leave, \"Fight End\") { }"
}

# A mod whose screen fails as it makes its help window, and again as it closes.
GEAR_COMPARE = <<-RUBY
  module Gear_Compare
    class Help < Window_Base
      def initialize
        super(0, 0, 160, 24)
        $gear_help = self
        refresh
      end
      def refresh; self.text = "Compare"; end
    end

    class Scene_Gear < Scene_Base
      def start
        @list = TestSprite.new
        $gear_list = @list
        @port = Viewport.new
        $gear_port = @port
        @help = Help.new
      end

      def terminate
        @help.dispose
        @list.dispose
      end
    end
  end
RUBY

# A mod whose event script fails, one that never ends, its wrap of the game's menu, which only
# runs the menu's own code on, and a block after the frame of the game's options.
CAMP_NOTES = <<-RUBY
  module Camp_Notes
    def self.light_fire
      nil.fire
    end

    def self.burn
      burn
    end

    Mod_Framework::Hooks.around(Scene_Menu, :update, "Camp Notes") { |_scene, _args, original| original.call }
    Mod_Framework::Hooks.after(Scene_Config, :update, "Camp Notes") { nil }
  end
RUBY

# A mod whose blocks run before the frame of the game's menu and options, and before the hp gauge
# fills.
MENU_TINT = <<-RUBY
  module Menu_Tint
    Mod_Framework::Hooks.before(Scene_Menu, :update, "Menu Tint") { nil }
    Mod_Framework::Hooks.before(Scene_Config, :update, "Menu Tint") { nil }
    Mod_Framework::Hooks.before(Window_HpGauge, :fill, "Menu Tint") { |_rate| nil }
  end
RUBY

# The game's own scripts as far as the guard follows them, loaded as the game's script section 3
# after the mods, as the game's plugins load: its scenes, events, battles and map.
GAME_SCRIPTS = <<-'RUBY'
  module RPG
    class EventCommand < Struct.new(:code, :indent, :parameters); end
    class CommonEvent
      attr_reader :name, :list, :switch_id; attr_accessor :trigger
      def initialize(name, list, trigger = 0, switch_id = 0); @name = name; @list = list; @trigger = trigger; @switch_id = switch_id; end
      def autorun?; @trigger == 1; end
      def parallel?; @trigger == 2; end
    end
  end
  class Scene_Base
    def main; start; post_start; update until scene_changing?; pre_terminate; terminate; end
    def start; end
    def post_start; end
    def pre_terminate; end
    def terminate; $terminated << self.class; end
    def scene_changing?; !SceneManager.scene.equal?(self); end
    def update; frame; $frames += 1; $flow.alive? && $frames < MOST_FRAMES ? $flow.resume : SceneManager.exit; end
  end
  class Scene_Map < Scene_Base
    def update; super; return unless SceneManager.scene.equal?(self); $game_map.update; @message_window.update if @message_window; end
  end
  class Window_Message < Window_Base
    def initialize; super(0, 0, 640, 120); end
    def update; draw_message unless $game_message.texts.empty?; end
    def draw_message; $game_message.texts.each { |text| raise ArgumentError, "the text code #{text} has no picture" if text.start_with?("\\") }; end
  end
  class Scene_Menu < Scene_Base
    def update; super; raise IndexError, "no row 9"; end
  end
  class Window_Gauge < Window_Base
    def fill(rate); raise RangeError, "no gauge at #{rate}" if rate > 1; end
  end
  class Window_HpGauge < Window_Gauge; end
  class Window_MpGauge < Window_Gauge; end
  class Scene_Battle < Scene_Base
    def start; raise RangeError, "no battle back" if $plan == :start; @turns = 0; BattleManager.method_wait_for_message = method(:wait_for_message); end
    def post_start; $game_party.in_battle = true; end
    def update
      super
      return unless SceneManager.scene.equal?(self)
      @turns += 1
      return if @acted
      @acted = $plan != :turn
      case $plan
      when :win, :handout then BattleManager.process_victory
      when :flee then BattleManager.process_abort
      when :lose, :novel then $game_party.dead = true; BattleManager.process_defeat
      when :options then SceneManager.call(Scene_Config) if @turns == 1
      else raise ArgumentError, "the enemy has no target" if @turns >= 2
      end
    end
    def wait_for_message; update; end
    def process_event_on_battle_end(timing); update; end
  end
  class Scene_Config < Scene_Base
    def update; super; raise KeyError, "no row for the battle speed"; end
  end
  class Scene_Title < Scene_Base; end
  class Scene_Gameover < Scene_Base; end
  module SceneManager
    @stack = []
    def self.scene; @scene; end
    def self.goto(scene_class); @scene = scene_class.new; end
    def self.call(scene_class); @stack.push(@scene); @scene = scene_class.new; end
    def self.push(scene_class); @stack.push(scene_class.new); end
    def self.return; @scene = @stack.pop; end
    def self.clear; @stack.clear; end
    def self.exit; @scene = nil; end
  end
  module BattleManager
    def self.setup(can_escape, can_lose); @phase = :init; @can_escape = can_escape; @can_lose = can_lose; end
    def self.battle_end?; @phase.nil?; end
    def self.event_proc=(block); @event_proc = block; end
    def self.method_wait_for_message=(method); @method_wait_for_message = method; end
    def self.can_escape?; @can_escape; end
    def self.process_abort; SceneManager.scene.process_event_on_battle_end(:abort); replay_bgm_and_bgs; SceneManager.return; battle_end(1); end
    def self.process_victory
      @phase = nil
      SceneManager.scene.process_event_on_battle_end(:victory)
      replay_bgm_and_bgs
      $game_message.add("The party won.")
      gain_exp
      SceneManager.return
      battle_end(0)
    end
    def self.gain_exp; $exp_given += 1; raise ZeroDivisionError, "no exp table" if $plan == :handout; end
    def self.process_defeat
      @phase = nil
      SceneManager.scene.process_event_on_battle_end(:defeat)
      $game_message.add("The party was defeated.")
      @method_wait_for_message.call if @method_wait_for_message
      revive_battle_members
      if @can_lose
        replay_bgm_and_bgs
        SceneManager.return
      else
        change_novel_scene
      end
      battle_end(2)
    end
    def self.change_novel_scene
      SceneManager.clear
      SceneManager.push(Scene_Map)
      raise NameError, "no defeat scene 5" if $plan == :novel
      SceneManager.goto(Scene_Gameover)
    end
    def self.revive_battle_members; $game_party.dead = false; end
    def self.replay_bgm_and_bgs; $replayed += 1; end
    def self.battle_end(result); @phase = nil; $battle_ends << result; @event_proc.call(result) if @event_proc; @event_proc = nil; $game_party.in_battle = false; end
  end
  class Game_Party < Struct.new(:in_battle, :dead); def all_dead?; dead ? true : false; end; end
  class Game_Message
    attr_reader :texts
    attr_accessor :visible
    def initialize; @texts = []; end
    def add(text); @texts << text; end
    def clear; @texts = []; end
    def busy?; !@texts.empty?; end
  end
  class Game_Screen
    attr_reader :brightness, :fading_in
    def initialize; @brightness = 255; end
    def start_fadeout(frames); @brightness = 0; end
    def start_fadein(frames); @fading_in = frames; end
  end
  class Game_Player
    attr_reader :x, :y, :centered
    def initialize; @x = 4; @y = 9; end
    def center(x, y); @centered = [x, y]; end
  end
  class Game_Interpreter
    attr_reader :event_id
    def initialize(depth = 0); @depth = depth; clear; end
    def clear; @map_id = 0; @event_id = 0; @list = nil; @index = 0; @branch = {}; @fiber = nil; end
    def setup(list, event_id = 0); clear; @map_id = $game_map.map_id; @event_id = event_id; @list = list; create_fiber; end; def create_fiber; @fiber = Fiber.new { run } if @list; end
    def run; while @list[@index]; execute_command; @index += 1; end; Fiber.yield; @fiber = nil; end
    def running?; !@fiber.nil?; end
    def update; @fiber.resume if @fiber; end
    def execute_command; command = @list[@index]; @indent = command.indent; @params = command.parameters; send("command_#{command.code}"); end
    def command_skip; @index += 1 while @list[@index + 1].indent > @indent; end
    def command_0; end
    def command_101; $game_message.add(@params[0]); wait_for_message; end
    def wait_for_message; Fiber.yield while $game_message.busy?; end
    def command_121; $switches << @params[0]; end
    def command_221; $game_map.screen.start_fadeout(30); end
    def command_301; BattleManager.setup(*@params[0]); BattleManager.event_proc = Proc.new { |n| @branch[@indent] = n }; SceneManager.call(Scene_Battle); Fiber.yield; end
    def command_355; eval(@params[0]); end
    def command_601; command_skip if @branch[@indent] != 0; end
    def command_602; command_skip if @branch[@indent] != 1; end
    def command_603; command_skip if @branch[@indent] != 2; end
    def command_604; end
  end
  class Game_Event
    attr_reader :trigger
    def initialize(id, trigger, list); @id = id; @trigger = trigger; @list = list; @interpreter = Game_Interpreter.new; end
    def trigger_in?(triggers); triggers.include?(@trigger); end
    def update; @interpreter.setup(@list, @id) unless @interpreter.running?; @interpreter.update; end
  end
  class Game_CommonEvent
    def initialize(common_event_id); @event = $data_common_events[common_event_id]; @interpreter = Game_Interpreter.new; end
    def update; @interpreter.setup(@event.list) unless @interpreter.running?; @interpreter.update; end
  end
  class Game_Map
    attr_reader :map_id, :interpreter, :screen, :setups, :unlocked, :parallels, :events, :common_events
    def initialize; @map_id = 7; @interpreter = Game_Interpreter.new; @screen = Game_Screen.new; @setups = 0; @unlocked = []; @parallels = []; @events = {}; @common_events = []; end
    def setup(map_id); @map_id = map_id; @setups += 1; end
    def unlock_event(event_id); @unlocked << event_id; end
    def update
      @parallels.each { |parallel| parallel.update }
      @events.each_value { |event| event.update }
      @common_events.each { |event| event.update }
      update_interpreter
    end
    def update_interpreter; loop { @interpreter.update; return if @interpreter.running?; return unless setup_autorun_common_event }; end
    def setup_autorun_common_event
      event = $data_common_events && $data_common_events.find { |each| each && each.autorun? && $game_switches[each.switch_id] }
      @interpreter.setup(event.list) if event
      event
    end
  end
  class Game_Interpreter
    attr_accessor :return_flag; def command_230; @index -= 1; Fiber.yield; end
    def command_117; child = Game_Interpreter.new(@depth + 1); child.setup($data_common_events[@params[0]].list, @event_id); child.run; end
    def return_map; return unless @return_flag; $game_switches[NWConst::Sw::LIBRARY_H_MEMORY] = false; SceneManager.goto(Scene_Library_H); @return_flag = false; end
  end
  module NWConst; module Sw; LIBRARY_H_MEMORY = 443; end; end
  class Scene_Library_H < Scene_Base; end
RUBY

# The game's story scenes, which play the scene after a lost battle over the map, as far as the way on
# from one that failed needs them.
STORY_SCRIPTS = <<-RUBY
  class Game_Novel
    attr_reader :interpreter, :screen, :event_id
    attr_accessor :bg_data
    def initialize; @screen = Game_Screen.new; @interpreter = Game_Interpreter.new; clear; end
    def clear; @interpreter.clear; @event_id = 0; @bg_data = nil; end
    def setup(event_id); @event_id = event_id; @interpreter.setup($data_common_events[event_id].list); end
  end
  class Scene_Novel < Scene_Base
    def update
      super
      return unless SceneManager.scene.equal?(self)
      $game_novel.interpreter.update
      SceneManager.return unless $game_novel.interpreter.running?
    rescue
      # The game's memory may be collected at any time, and nothing of the game holds a called event.
      GC.start
      raise
    end
    def terminate; super; $game_novel.clear; end
  end
  class Game_Interpreter
    def command_102; end
    def command_404; end
    def command_111; @branch[@indent] = true; end
    def command_115; @index = @list.size; end
    def command_411; command_skip if @branch[@indent]; end
    def command_412; end
    def indirect_check(list); called = list.find { |each| each.code == 117 && $scenes.include?(each.parameters[0]) }; called ? $data_common_events[called.parameters[0]].list : list; end
  end
  def BattleManager.change_novel_scene
    $game_map.interpreter.clear
    SceneManager.clear
    SceneManager.push(Scene_Map)
    raise NameError, "no defeat scene" if $failing.delete(:setup)
    $game_novel.setup($game_temp.lose_event_id)
    SceneManager.goto(Scene_Novel)
  end
RUBY

# Loses a battle for good whose defeat scene fails, and lets the game go on until the map runs again.
#
# @param event [Integer] The common event of the defeat scene.
# @param failing [Array<Symbol>] Where it fails: :setup, :text, :step and :leading, each once.
# @return [Array] What the scene's steps did, in their order.
def lose_with_scene(event, *failing)
  pass_time(60)
  $failing = failing
  $game_temp.lose_event_id = event
  fight(:lose, true, false)
  wait_until { !SceneManager.scene.is_a?(Scene_Map) }
  wait_until { SceneManager.scene.is_a?(Scene_Map) }
  $switches.dup
end

# Defines what the game has before its mods load: its error log, which names each frame's script
# section inside the trace itself as the game's does, and its error window.
def define_error_window
  Object.class_eval <<-RUBY
    module ErrorLogWriter
      ERROR_SECTION_NUM = (/^(?:Section)?{?(\\d+)}?:/).freeze
      ERROR_SECTION = (/^(?:Section)?{?\\d+}?:/).freeze
      def self.write(error); $errors_txt << [error.class, $@.size]; $@.each { |frame| frame.sub!(/\\A/, "( Section )") }; end
    end
    module MessageBox
      MB_FATAL = 0x042010
      def self.fatalerror(error); Graphics.safe_update; messagebox("Due to error " + error.class.name, "Game", MB_FATAL); end
      def self.messagebox(text, _title, _type); Graphics.safe_update; $boxes << text; end
    end
    def Graphics.safe_update; raise RGSSError, "failed to create bitmap"; end
    module Audio; class << self; [:bgm_stop, :bgs_stop, :me_stop, :se_stop].each { |stop| define_method(stop) { $stopped << stop } }; end; end
  RUBY
end

# Loads the game's scripts as its section 3, as the game names a section in a trace, and sets up a
# game on map 7.
def define_game
  $RGSS_SCRIPTS = [nil, nil, nil, [3, "Game Scenes", "", GAME_SCRIPTS]]
  Object.class_eval(GAME_SCRIPTS, "{0003}", 1)
  $game_map = Game_Map.new
  $game_player = Game_Player.new
  $game_party = Game_Party.new(false, false)
  $game_message = Game_Message.new
  $game_switches = {}
end

# Makes an event's list from [code, indent, parameter] rows, ended as the game ends a list.
#
# @param rows [Array<Array>] The commands.
# @return [Array<RPG::EventCommand>] The list.
def event_list(rows)
  (rows + [[0, 0, nil]]).map { |code, indent, parameter| RPG::EventCommand.new(code, indent, [parameter]) }
end

# Starts an event of the map's interpreter, as the player starting event 12.
#
# @param rows [Array<Array>] Its commands, see event_list.
def start_event(rows)
  $game_map.interpreter.setup(event_list(rows), 12)
end

# Starts an event that fights a battle and notes the branch it takes after it.
#
# @param plan [Symbol] How the battle goes, see Scene_Battle#update.
# @param can_escape [Boolean] Whether it can be fled.
# @param can_lose [Boolean] Whether it may be lost.
def fight(plan, can_escape, can_lose)
  $plan = plan
  $switches.clear
  start_event([[301, 0, [can_escape, can_lose]], [601, 0, nil], [121, 1, "won"], [602, 0, nil], [121, 1, "escaped"], [603, 0, nil], [121, 1, "lost"],
               [604, 0, nil], [121, 0, "after the battle"]])
end

# Lets frames go by, each a frame of the scene that runs, until a block answers true.
#
# @yieldreturn [Boolean] Whether to stop.
def wait_until
  Fiber.yield until yield
end

# Lets time go by, past the guard's window for a second error.
#
# @param seconds [Integer] How long.
def pass_time(seconds)
  $time_passed += seconds
end

# The most frames the session runs before the test gives up on it.
MOST_FRAMES = 3000

# Finds an open question by its place id.
#
# @param id [Symbol] The id, such as :confirm_box.
# @return [Object, nil] Its root, nil while it does not show.
def question(id)
  Mod_Framework::UI::Engine::Tree.roots.find { |root| root.id == id }
end

# Clicks a choice of an open question.
#
# @param tree [FakeTree] The tree.
# @param id [Symbol] The question's place id.
# @param choice [Symbol, Integer] :yes or :no, or the choice's place.
def answer_question(tree, id, choice)
  tree.post("events", [[question(id).find(:"#{id}_#{choice}").node, "click"]])
end

# Reads the guard's dialog while it shows.
#
# @param tree [FakeTree] The tree.
# @return [Array, nil] [its text, its choices' texts, the place of the choice lit first]; nil while
#   none shows.
def dialog_shown(tree)
  id = Mod_Framework::CrashGuard::QUESTION_ID
  box = question(id)
  return nil unless box

  choices = []
  choices << box.find(:"#{id}_#{choices.size}") while box.find(:"#{id}_#{choices.size}")
  [box.find(:"#{id}_question").text, choices.map { |part| part.text }, choices.index { |part| tree.nodes[part.node][:props]["autofocus"] }]
end

# Waits until the guard's dialog shows and the tree drew it.
#
# @param tree [FakeTree] The tree.
# @return [Array] See dialog_shown.
def wait_dialog(tree)
  wait_until { question(Mod_Framework::CrashGuard::QUESTION_ID) }
  Fiber.yield
  dialog_shown(tree)
end

# Takes a choice of the guard's dialog and waits until it closed.
#
# @param tree [FakeTree] The tree.
# @param choice [Integer, nil] The choice's place; nil for the game's cancel.
def answer_dialog(tree, choice)
  id = Mod_Framework::CrashGuard::QUESTION_ID
  confirm = Mod_Framework::UI::Engine::Confirm
  asked = confirm.asked_id
  choice ? answer_question(tree, id, choice) : tree.post("events", [[question(id).node, "cancel"]])
  wait_until { question(id).nil? && confirm.asked_id != asked }
end

# Tells the text of the last toast the log names.
#
# @return [String, nil] The text.
def last_toast
  $logged.grep(/toast \d+ for [\d.]+ s: /).last.to_s[/ s: (.*)\z/m, 1]
end

# Tells the guard's lines of the log.
#
# @return [Array<String>] The lines after "crash guard: ".
def guard_lines
  $logged.grep(/\Acrash guard: /).map { |line| line.sub(/\Acrash guard: /, "") }
end

# Tells the file of the last crash report the log names.
#
# @return [String, nil] The file, relative to the game folder.
def last_report_file
  guard_lines.grep(/\Athe crash report is in /).last.to_s[/is in (.*)\z/, 1]
end

# Reads the last crash report.
#
# @return [Array<String>] Its lines.
def last_report
  File.binread(last_report_file).force_encoding("UTF-8").split("\r\n")
end

# Tells a line of the last crash report.
#
# @param label [String] The line's name, as indented, such as "Blame" or "  Map".
# @return [String, nil] What follows the name.
def report_line(label)
  line = last_report.find { |each| each.start_with?("#{label}:") }
  line && line.sub(/\A#{Regexp.escape(label)}:\s+/, "")
end

# Tells the line under a line of the last crash report, such as the code under its place.
#
# @param label [String] The line's name.
# @return [String, nil] The line under it, stripped.
def report_line_under(label)
  report = last_report
  at = report.index { |line| line.start_with?("#{label}:") }
  at && report[at + 1].to_s.strip
end

# Tells the report sentence the dialog ends with, as the player reads the file.
#
# @return [String] Such as "The full report is in Logs\Crashes\2026-12-20 18-30-12.txt.".
def report_sentence
  "The full report is in #{last_report_file.tr('/', '\\')}."
end

# Counts the calls of the guard's own code while a block runs.
#
# @param events [Array<Symbol>] What counts: :call for its methods, :b_call for its blocks too, its
#   hooks' blocks among them.
# @return [Hash{Symbol => Integer}] Each method's calls, a block's counted under its method.
def guard_calls(*events)
  counts = Hash.new(0)
  trace = TracePoint.new(*events) { |point| counts[point.method_id] += 1 if point.path.end_with?("crash_guard.rbx") }
  trace.enable { yield }
  counts
end

# Lets a guard's run end with an error from what it wraps, as the scene loop's error reaches it.
#
# @param scene [Scene_Base] The scene.
# @param error [Exception] The error.
# @return [Exception, Object] What came out: the error raised on, or what the guard answered.
def guard_through(scene, error)
  failing = Object.new
  failing.define_singleton_method(:call) { raise error }
  Mod_Framework::CrashGuard.guard(scene, failing)
rescue error.class => e
  e
end

class << Time
  alias_method :real_now, :now

  # Tells the time as the test lets it pass.
  def now
    real_now + $time_passed
  end
end

$time_passed = 0
$frames = 0
$errors_txt = []
$terminated = []
$switches = []
$battle_ends = []
$replayed = 0
$exp_given = 0
$set_requests = []
$plan = nil

in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  dll.answer("mods.state") do |_request|
    { "mods" => [{ "name" => "Gear_Compare", "title" => "Gear Compare", "version" => "1.4.0", "id" => 41, "on" => true },
                 { "name" => "Camp_Notes", "title" => "Camp Notes", "version" => "0.9.2", "on" => true, "needed_by" => ["Camp Recipes"] },
                 { "name" => "Menu_Tint", "title" => "Menu Tint", "version" => "2.0.0", "on" => true }] }
  end
  dll.answer("mods.set") { |request| $set_requests << request; { "written" => true, "refused" => [] } }
  dll.answer("log.file") { |_request| "Logs/Mod Framework 2026-12-20.log" }
  dll.answer("notices.toast") { |_toast| 3000 }
  memory = { "used" => 1900, "free" => 90, "private" => 1500, "short" => true }
  dll.answer("memory.read") { |_request| memory }
  handed = {}
  dll.answer("crash.watch") { |words| handed[:words] = words; nil }
  dll.answer("crash.about") { |versions| handed[:versions] = versions; nil }
  closed_by = nil
  begin
    boot_tree(dll, :game => lambda { define_error_window }, :plugins => lambda { define_game }) do
      File.write("Patch/Gear_Compare.rb", GEAR_COMPARE)
      load_mod("Patch/Gear_Compare.rb", GEAR_COMPARE)
      load_mod("Patch/Camp_Notes.rb", CAMP_NOTES)
      load_mod("Patch/Menu_Tint.rb", MENU_TINT)
      FileUtils.mkdir_p("Logs")
      File.binwrite("Logs/Mod Framework 2026-12-20.log", (1..40).map { |line| "18:00:00  [script] line #{line}\r\n" }.join)
      guard = Mod_Framework::CrashGuard
      $flow = Fiber.new do
        check("the DLL gets the words and the versions for an error of the game's own program",
              [handed[:words].values_at("folder", "title", "closes"), handed[:versions].lines.first],
              [["Logs/Crashes", "MGQ Paradox", "The game has to close because of an error outside its scripts."], "Versions\r\n"])

        # Normal play: map frames cost the guard nothing; an event and a battle reach it only at the
        # points that run once per event, battle and screen; battles won, fled and lost end as
        # without the guard.
        Fiber.yield
        idle = guard_calls(:call, :b_call) { 60.times { Fiber.yield } }
        played = guard_calls(:call) do
          fight(:win, true, false)
          wait_until { $switches.include?("after the battle") }
          30.times { Fiber.yield }
        end
        # The hooks' own methods, named after their lines, run with the guard's methods they call.
        played = played.reject { |name, _calls| name.to_s.start_with?("mod_framework_block_") }
        check("map frames run no code of the guard, an event and a battle only at their starts and ends", [idle, played.sort],
              [{}, [[:battle_ended, 1], [:create_fiber, 1], [:ending_began, 3], [:guard, 2], [:screen_started, 1]]])
        won = $switches.dup
        fight(:flee, true, false)
        wait_until { $switches.include?("after the battle") }
        fled = $switches.dup
        fight(:lose, false, true)
        wait_until { $switches.include?("after the battle") }
        check("battles won, fled and lost end as the game ends them, the guard silent",
              [won, fled, $switches, $battle_ends, $exp_given, guard_lines], [["won", "after the battle"], ["escaped", "after the battle"], ["lost", "after the battle"], [0, 1, 2], 1, []])
        $battle_ends.clear

        # A chain of common events 20 deep runs a script at its bottom with nothing of the guard on
        # the event's own stack, which is small in the game, but the block the game's fiber has too.
        $data_common_events = (0..20).map { |id| RPG::CommonEvent.new("Chain #{id}", event_list(id == 20 ? [[355, 0, "$event_frames = caller"]] : [[117, 0, id + 1]])) }
        $data_common_events << RPG::CommonEvent.new("Camp Fire", event_list([[355, 0, "Camp_Notes.light_fire"]]))
        start_event([[117, 0, 1]])
        wait_until { !$game_map.interpreter.running? }
        own = $event_frames.map { |frame| Mod_Framework::Logging.frame_parts(frame)[0] }.grep(Mod_Framework::Logging::OWN_FILES)
        check("a chain of common events 20 deep runs to its end with only the guard's one block at the event's root on its stack",
              [$event_frames.grep(/command_117/).size, own], [20, ["Patch/Mod_Framework/Scripts/crash_guard.rbx"]])

        # A mod's menu fails as it makes its help window: the game goes back to the map, the screen's
        # leftovers go, the half-made window among them, the crash report sums it up, and the player
        # turns the mod off from the next start in the dialog.
        SceneManager.call(Gear_Compare::Scene_Gear)
        shown = wait_dialog(tree)
        check("a failed menu goes back to a new map, its leftovers disposed: its picture, its viewport and the window whose making failed",
              [SceneManager.scene.class, $gear_list.disposed?, Mod_Framework::UI.freed?($gear_port), $gear_help.disposed?, $errors_txt.last[0], guard_lines.grep(/\Adisposed /)],
              [Scene_Map, true, true, true, NoMethodError, ["disposed 2 part(s) Gear_Compare::Scene_Gear left", "disposed 1 window(s) whose making failed: Gear_Compare::Help"]])
        check("the dialog names the mod, what it stopped and the crash report, and offers to turn the mod off or keep it, Keep it lit", shown,
              ["A script error in Gear Compare stopped the screen. The game went back to the map. #{report_sentence}", ["Turn off Gear Compare", "Keep it"], 1])
        check("the crash report sums up what failed with the mod's line of code, whom it blames and what the guard did",
              [report_line("What failed")[/\A\w+/], report_line("Mod code"), report_line_under("Mod code"), report_line("Blame"), report_line("Guard")],
              ["NoMethodError", "Patch/Gear_Compare.rb, line 8, in refresh", 'def refresh; self.text = "Compare"; end',
               "A script error in Gear Compare stopped the screen.", "Rescued, back to the map: the screen."])
        check("the crash report lists the platform, the versions as the Mod List shows them, the whole trace and the log's last lines",
              [report_line("  Platform"), report_line("  Mod Framework"), last_report.grep(/\A    (Gear_Compare|Camp_Notes) /), last_report.grep(%r{\A  Patch/Gear_Compare\.rb:8:in .refresh'}).size,
               last_report.grep(/\A  18:00:00  \[script\] line \d+\z/).size],
              ["Windows", "0.1.0", ["    Gear_Compare 1.4.0, on", "    Camp_Notes no version, on"], 1, 30])
        answer_dialog(tree, 0)
        wait_until { last_toast }
        check("Turn off turns the mod off as the Mod List does", [$set_requests, last_toast], [[{ "on" => { "Gear_Compare" => false } }], "Gear Compare stays off from the next start."])

        # A common event an event calls fails while two parallel events wait and the map's names
        # cannot be read: the failed event alone ends and the player keeps the map; the report names
        # the called common event, says what it could not read and holds the rest.
        pass_time(60)
        $switches.clear
        $data_mapinfos = Object.new.tap { |names| names.define_singleton_method(:[]) { |_id| raise IOError, "MapInfos.rvdata2 is locked" } }
        2.times { $game_map.parallels << Game_Interpreter.new.tap { |parallel| parallel.setup(event_list([[230, 0, nil]])) } }
        start_event([[221, 0, nil], [117, 0, 21], [121, 0, "after the fire"]])
        shown = wait_dialog(tree)
        check("the failed event alone ended among the running ones, its event unlocked and the screen brought back",
              [$game_map.interpreter.running?, $game_map.parallels.map { |parallel| parallel.running? }, $game_map.unlocked, $game_map.screen.fading_in, $switches],
              [false, [true, true], [12], 30, []])
        $game_map.parallels.clear
        check("a part of the report that cannot be read says so and the rest stays whole",
              [report_line("  Map"), report_line("  Event"), report_line("Mod code"), last_report.include?("Trace")],
              ["(could not be read: IOError)", "map event 12, command 117 at line 2 of its list, calling common event 21 (Camp Fire)", "Patch/Camp_Notes.rb, line 3, in light_fire", true])
        $data_mapinfos = nil
        check("the dialog after an event offers End event, Reload map and turning the mod off, End event lit", shown,
              ["A script error in Camp Notes stopped the event. The game went back to the map. #{report_sentence}", ["End event", "Reload map", "Turn off Camp Notes"], 0])
        answer_dialog(tree, nil)
        check("cancel takes End event, which keeps the map as it is", [$game_map.setups, guard_lines.last], [0, "the player kept the map with the event ended"])

        # A parallel common event fails: the report names it, and turning off a mod that another mod
        # needs asks first, as the Mod List asks.
        pass_time(60)
        $game_map.parallels << Game_Interpreter.new.tap { |parallel| parallel.setup($data_common_events[21].list) }
        wait_dialog(tree)
        $game_map.parallels.clear
        check("the report names the common event that failed", report_line("  Event"), "common event 21 (Camp Fire), command 355 at line 1 of its list")
        answer_dialog(tree, 2)
        wait_until { question(:confirm_box) }
        Fiber.yield
        answer_question(tree, :confirm_box, :no)
        wait_until { $logged.grep(/\Amods: Camp_Notes stays on/).any? }
        check("turning off a mod others need asks first, and no keeps it on", [$set_requests.size, $logged.grep(/\Amods: Camp_Notes stays on/)],
              [1, ["mods: Camp_Notes stays on, as the player answered in the crash guard's dialog"]])

        # It fails again later and the player reloads the map.
        pass_time(60)
        start_event([[355, 0, "Camp_Notes.light_fire"]])
        wait_dialog(tree)
        map = SceneManager.scene
        answer_dialog(tree, 1)
        wait_until { $game_map.setups == 1 }
        check("Reload map sets the map up anew around the player on a new map screen",
              [$game_map.map_id, $game_player.centered, SceneManager.scene.class, SceneManager.scene.equal?(map)], [7, [4, 9], Scene_Map, false])
        Fiber.yield

        # A reload whose map cannot be set up closes the game with that error, which nothing swallows.
        pass_time(60)
        guard.reload_map
        $game_map.define_singleton_method(:setup) { |_map_id| raise IOError, "Map007.rvdata2 is locked" }
        through = guard_through(SceneManager.scene, IOError.new("another error"))
        class << $game_map; remove_method :setup; end
        guard.instance_variable_set(:@returning, false)
        Fiber.yield
        check("a reload whose map cannot be set up closes the game with that error", [through.message, guard_lines.last[/\Ano rescue: it came within/]],
              ["Map007.rvdata2 is locked", "no rescue: it came within"])

        # The game's menu fails in its own code, which a mod's wrap only runs on and another mod's
        # block ran before: the dialog says both may be involved, by their hooks rather than as the
        # menu's caller, and offers OK alone, turning off neither.
        # A defeat's end noted before an F12 reset belongs to no battle that runs.
        pass_time(60)
        $game_message.add("Which way?")
        guard.ending_began(:defeat)
        ends = $battle_ends.size
        SceneManager.call(Scene_Menu)
        shown = wait_dialog(tree)
        check("a menu that fails keeps the message of the event that runs on, and ends no battle an old note names",
              [$game_message.texts, $battle_ends.size - ends], [["Which way?"], 0])
        $game_message.clear
        check("a game's screen that fails in a method two mods hook says both may be involved, by their hooks, with OK alone",
              [shown, guard_lines.grep(/trace points at/).last, report_line("Game code"), report_line_under("Game code")],
              [["A script error stopped the screen. The game went back to the map. It may involve Menu Tint and Camp Notes. #{report_sentence}", ["OK"], 0],
               "the trace points at the mods Menu_Tint, Camp_Notes, whose hooks run before or around update, a method of the trace", "script Game Scenes, line 28, in update",
               'def update; super; raise IndexError, "no row 9"; end'])
        # A change of the screen before the player answered shows the dialog again.
        SceneManager.goto(Scene_Map)
        Fiber.yield
        check("a change of the screen before the answer shows the dialog again", wait_dialog(tree), shown)
        answer_dialog(tree, 0)

        # A text code of an event's message fails as the message window draws it: the event that
        # waits on the message ends with it, and the dialog offers End event.
        pass_time(60)
        SceneManager.scene.instance_variable_set(:@message_window, Window_Message.new)
        start_event([[101, 0, "\\Z[1]"], [121, 0, "after the message"]])
        shown = wait_dialog(tree)
        check("a message that fails as it is drawn ends the event that waits on it with the message, and the dialog offers End event",
              [$game_map.interpreter.running?, $game_message.texts, $switches.include?("after the message"), shown],
              [false, [], false, ["A script error stopped the event. The game went back to the map. No mod could be named from it. #{report_sentence}", ["End event", "Reload map"], 0]])
        answer_dialog(tree, nil)

        # A parallel map event, a parallel common event and a common event that starts by itself
        # fail in turn: End event keeps each from starting again on the map, a reload of the map
        # too, and once the player left the map each starts again as the game starts it.
        $burning = true
        $started = []
        burn = lambda { |name| event_list([[355, 0, "$started << #{name.inspect}; Camp_Notes.light_fire if $burning"]]) }
        $data_common_events += [RPG::CommonEvent.new("Camp Smoke", burn.call("smoke"), 2), RPG::CommonEvent.new("Camp Alarm", burn.call("alarm"), 1, 9)]
        starts = [lambda { $game_map.events[5] = Game_Event.new(5, 4, burn.call("lantern")) }, lambda { $game_map.common_events << Game_CommonEvent.new(22) },
                  lambda { $game_switches[9] = true }]
        starts.each do |start|
          pass_time(60)
          start.call
          wait_dialog(tree)
          answer_dialog(tree, nil)
          30.times { Fiber.yield }
        end
        $game_map.setup(7)
        30.times { Fiber.yield }
        check("End event holds each event that starts by itself off on the map, a reload of the map too, and the log names each",
              [$started, guard_lines.grep(/\Aheld /)],
              [["lantern", "smoke", "alarm"], ["held map event 5 off until the player leaves map 7, since it would start again by itself",
                                               "held common event 22 off until the player leaves map 7, since it would start again by itself",
                                               "held common event 23 off until the player leaves map 7, since it would start again by itself"]])
        $burning = false
        $game_map.setup(8)
        wait_until { %w[lantern smoke alarm].all? { |name| $started.count(name) > 1 } }
        check("once the player left the map, each starts again as the game starts it, and the log says so",
              guard_lines.grep(/\Athe player left map 7/).map { |line| line.sub(/off \d+ time/, "off N time") },
              ["the player left map 7, so map event 5, common event 22, common event 23 start again as the game starts them, held off N time(s) before"])
        $game_switches[9] = false
        $game_map.events.clear
        $game_map.common_events.clear
        $game_map.setup(7)

        # The message of a parallel event fails while the map's own event waits: the parallel event
        # ends and stays held, the map's event runs on.
        pass_time(60)
        SceneManager.scene.instance_variable_set(:@message_window, Window_Message.new)
        start_event([[230, 0, nil]])
        $game_map.events[6] = Game_Event.new(6, 4, event_list([[101, 0, "\\Z[2]"]]))
        shown = wait_dialog(tree)
        check("a parallel event's message that fails ends that event, the map's own event runs on",
              [$game_map.interpreter.running?, $game_message.texts, guard_lines.grep(/\Aheld map event 6 off/).size, shown[1]], [true, [], 1, ["End event", "Reload map"]])
        answer_dialog(tree, nil)
        $game_map.interpreter.clear
        $game_map.events.clear
        $game_map.setup(8)
        $game_map.setup(7)

        # The map fails in a hook of its frame while an event's message shows, and the message
        # window's frame is hooked too, so both hooks' own frames are alike: the event and its
        # message run on.
        pass_time(60)
        SceneManager.scene.instance_variable_set(:@message_window, Window_Message.new)
        Mod_Framework::Hooks.before(Window_Message, :update, "Map Breaker") { nil }
        Mod_Framework::Hooks.around(Scene_Map, :update, "Map Breaker") { |_map, _args, original| $map_breaks ? ($map_breaks = false; raise(KeyError, "no tile 9")) : original.call }
        start_event([[101, 0, "Which way?"]])
        wait_until { $game_message.busy? }
        $map_breaks = true
        wait_dialog(tree)
        check("a map that fails beside a message, not in it, keeps the event and its message", [$game_map.interpreter.running?, $game_message.texts], [true, ["Which way?"]])
        answer_dialog(tree, nil)
        $game_map.interpreter.clear
        $game_message.clear

        # A scene the Library replays on the map fails: the replay ends through the game's own way
        # back to the Library, which brings the player's game back.
        pass_time(60)
        $game_switches[NWConst::Sw::LIBRARY_H_MEMORY] = true
        start_event([[355, 0, "Camp_Notes.light_fire"]])
        $game_map.interpreter.return_flag = true
        shown = wait_dialog(tree)
        check("a replay of the Library that fails goes back to the Library, the replay ended, and offers no reload",
              [SceneManager.scene.class, $game_switches[NWConst::Sw::LIBRARY_H_MEMORY], $game_map.interpreter.return_flag, shown],
              [Scene_Library_H, false, false, ["A script error in Camp Notes stopped the event. The game went back to the Library. #{report_sentence}", ["Turn off Camp Notes", "Keep it"], 1]])
        answer_dialog(tree, nil)
        check("cancel takes Keep it, which keeps the mod on", guard_lines.last, "the player kept Camp_Notes on")
        SceneManager.goto(Scene_Map)
        Fiber.yield

        # A battle that can be fled fails in the game's own code: it ends as an escape and its event
        # takes the escape branch.
        pass_time(60)
        fight(:turn, true, false)
        wait_until { $switches.include?("after the battle") }
        check("the battle ends as an escape and the event takes its escape branch", [$battle_ends, $switches, SceneManager.scene.class],
              [[1], ["escaped", "after the battle"], Scene_Map])
        check("the dialog tells what stopped, naming no mod, with OK alone", wait_dialog(tree),
              ["A script error stopped the battle, which ended as an escape. The game went back to the map. No mod could be named from it. #{report_sentence}", ["OK"], 0])
        answer_dialog(tree, 0)

        # The battle's Options fail in their own code, after a mod's block ran before it: the game
        # returns to the battle under them, which ends as fleeing it would, and the dialog says that
        # mod may be involved and offers to turn it off; a mod whose block runs after that code,
        # which never ran, is not named.
        pass_time(60)
        fight(:options, true, false)
        wait_until { $switches.include?("after the battle") }
        check("a screen the battle opened that fails ends the battle under it as an escape, through the battle's own escape",
              [$battle_ends, $switches, SceneManager.scene.class, guard_lines.grep(/\A(returned to the battle|the battle ends as)/).last(2)],
              [[1, 1], ["escaped", "after the battle"], Scene_Map, ["returned to the battle under Scene_Config", "the battle ends as an escape"]])
        check("the mod whose block ran before the failed code may be involved, the one whose block runs after it is not named", wait_dialog(tree),
              ["A script error stopped the battle, which ended as an escape. The game went back to the map. It may involve Menu Tint. #{report_sentence}",
               ["Turn off Menu Tint", "Keep it"], 1])
        answer_dialog(tree, nil)

        # The battle's screen fails as it starts, before the battle begins: it ends all the same.
        pass_time(60)
        fight(:start, true, false)
        wait_until { $switches.include?("after the battle") }
        check("a battle whose screen fails as it starts ends as an escape", [$battle_ends.last, $switches, SceneManager.scene.class], [1, ["escaped", "after the battle"], Scene_Map])
        wait_dialog(tree)
        answer_dialog(tree, 0)

        # The victory fails as it hands out the experience: it counts as won, handed out once.
        pass_time(60)
        $exp_given = 0
        fight(:handout, true, false)
        wait_until { $switches.include?("after the battle") }
        check("a victory that fails as it hands out counts as won, nothing handed out again", [$battle_ends.last, $switches, $exp_given, $game_message.texts, wait_dialog(tree)[0][/\A[^.]*\./]],
              [0, ["won", "after the battle"], 1, [], "A script error stopped the battle, which counts as won."])
        answer_dialog(tree, 0)

        # The defeat of a battle that cannot be lost fails after it revived the party, as it sets up
        # the defeat scene: the battle counts as lost, though it could be fled, and as the game's
        # defeat does, the event that started it stops instead of going on as if it was won.
        pass_time(60)
        $battle_ends.clear
        ended = guard_lines.grep(/1 event\(s\) ended\z/).size
        fight(:novel, true, false)
        wait_until { $battle_ends.any? && SceneManager.scene.is_a?(Scene_Map) && question(guard::QUESTION_ID) }
        check("a defeat that fails after the revive counts as lost, back on the map with the party up and the event stopped, as an event the rescue ends",
              [$battle_ends, $switches, $game_party.all_dead?, $game_map.interpreter.running?, wait_dialog(tree)[0][/\A[^.]*\./], guard_lines.grep(/1 event\(s\) ended\z/).size - ended],
              [[2], [], false, false, "A script error stopped the battle, which counts as lost.", 1])
        answer_dialog(tree, 0)

        # A battle that cannot be fled but may be lost: it counts as lost through the game's own
        # defeat, which runs without the failed battle's screen, and its event takes the defeat branch.
        pass_time(60)
        $battle_ends.clear
        fight(:turn, false, true)
        wait_until { $switches.include?("after the battle") }
        check("a battle that cannot be fled counts as lost and its event takes the defeat branch, its defeat's line no window shows dropped",
              [$battle_ends, $switches, SceneManager.scene.class, $game_message.texts], [[2], ["lost", "after the battle"], Scene_Map, []])
        wait_dialog(tree)
        answer_dialog(tree, 0)

        # One that cannot be fled nor lost: the game's own defeat shows game over, and the dialog
        # waits for the map.
        pass_time(60)
        fight(:turn, false, false)
        wait_until { SceneManager.scene.is_a?(Scene_Gameover) }
        Fiber.yield
        gameover = question(guard::QUESTION_ID)
        SceneManager.goto(Scene_Map)
        check("a battle that cannot be fled nor lost ends in game over, its dialog waiting for the map, which it does not call the way back",
              [$battle_ends, gameover, wait_dialog(tree)[0]], [[2, 2], nil, "A script error stopped the battle, which counts as lost. No mod could be named from it. #{report_sentence}"])
        answer_dialog(tree, 0)

        # A defeat scene: text, the question, the steps that set the story back, one of them under a
        # condition's indent, and the event every defeat ends with. A second enemy's scene only calls it.
        Object.class_eval(STORY_SCRIPTS)
        $game_novel = Game_Novel.new
        $game_temp = Struct.new(:lose_event_id).new(0)
        after = $data_common_events.size
        # As the game's own lookup does, it takes the event a scene ends with for another's scene too.
        $scenes = [after, after + 1]
        fail_at = lambda { |place| "raise ArgumentError, 'no picture' if $failing.delete(:#{place})" }
        $data_common_events << RPG::CommonEvent.new("After Defeat", event_list([[355, 0, fail_at.call(:leading)], [121, 0, "Hades"]]))
        $data_common_events << RPG::CommonEvent.new("Defeat", event_list([[121, 0, "scene"], [355, 0, fail_at.call(:text)], [102, 0, nil], [404, 0, nil], [121, 0, "card taken"],
                                                                          [355, 0, fail_at.call(:step)], [121, 0, "story back"], [117, 0, after]]))
        $data_common_events << RPG::CommonEvent.new("Defeat of another", event_list([[117, 0, after + 1]]))
        steps = ["card taken", "story back", "Hades"]
        check("a defeat scene that does not fail plays as the game plays it", [lose_with_scene(after + 1), question(guard::QUESTION_ID)], [["scene"] + steps, nil])
        rest = "The rest of the defeat scene was skipped, and the game went on as after every defeat, usually to Hades."
        [["in its text", [:text]], ["in a step after its question", [:step]], ["in its text and again in a step", [:text, :step]]].each do |where, failing|
          played = [after + 1, after + 2].map do |event|
            done = lose_with_scene(event, *failing)
            said = wait_dialog(tree)[0]
            answer_dialog(tree, 0)
            [done, said[0, said.index(" No mod")]]
          end
          check("a defeat scene that fails #{where} plays its steps once and leads where a defeat leads, also one another enemy's scene calls", played,
                [[["scene"] + steps, "A script error stopped the story scene. #{rest}"]] * 2)
        end
        check("a defeat scene that fails before it begins plays its steps alone", [lose_with_scene(after + 1, :setup), wait_dialog(tree)[0][/\A.*Hades\./]],
              [steps, "A script error stopped the battle, which counts as lost. The defeat scene was skipped, and the game went on as after every defeat, usually to Hades."])
        answer_dialog(tree, 0)
        check("where the event every defeat ends with fails too, the game goes back to the map",
              [lose_with_scene(after + 1, :text, :leading), wait_dialog(tree)[0][/\A.*the map\./]],
              [["scene", "card taken", "story back"], "A script error stopped the story scene. The game went back to the map."])
        answer_dialog(tree, 0)

        # A scene with a condition whose first branch fails: the other branch does not run.
        condition = event_list([[102, 0, nil], [111, 0, nil], [355, 1, fail_at.call(:step)], [0, 1], [411, 0], [121, 1, "other branch"], [0, 1], [412, 0], [117, 0, after]])
        $data_common_events << RPG::CommonEvent.new("Defeat with a condition", condition)
        check("a defeat scene that fails in a branch does not run the other branch", lose_with_scene($data_common_events.size - 1, :step), ["Hades"])
        answer_dialog(tree, 0)

        # A fixed party's scene, whose end stands in a branch before a command that ends the event.
        ending = event_list([[102, 0, nil], [111, 0, nil], [117, 1, after], [115, 1], [0, 1], [412, 0], [121, 0, "own end"]])
        $data_common_events << RPG::CommonEvent.new("Defeat of a fixed party", ending)
        check("where nothing but the event's end is left, the dialog says that the game went back to the map",
              [lose_with_scene($data_common_events.size - 1, :leading), wait_dialog(tree)[0][/\A.*the map\./]], [[], "A script error stopped the story scene. The game went back to the map."])
        answer_dialog(tree, 0)

        # The scene that opens for a battle the guard just ended fails too, within seconds of that rescue.
        guard.instance_variable_set(:@back_at, Time.now + 60)
        check("a defeat scene that fails right after another rescue is rescued too", [lose_with_scene(after + 1, :text), guard.instance_variable_get(:@back_at).nil?], [["scene"] + steps, false])
        answer_dialog(tree, 0)

        # A rescue whose own steps fail ends as without the guard: the error goes on, as it came, to
        # the game's error path.
        pass_time(60)
        scene = SceneManager.scene
        written = $errors_txt.size
        guard.on_rescue("Broken Notes") { |_rescued| raise "the notes are gone" }
        through = guard_through(scene, TypeError.new("no implicit conversion of nil"))
        # The game's error path writes errors.txt again as it closes the game, the error in $!.
        begin; raise through; rescue TypeError; ErrorLogWriter.write(through); end
        check("an on_rescue block that fails leaves the error as it came to the game's error path, errors.txt holding it once",
              [through.class, through.message, $errors_txt.size - written, SceneManager.scene.equal?(scene), guard_lines.grep(/rescue FAILED/).size],
              [TypeError, "no implicit conversion of nil", 1, true, 1])
        guard.on_rescue("Broken Notes") { |_rescued| nil }

        # Naming the mod is no step of the way back: when it fails, the game goes back all the same
        # and the dialog names no mod.
        pass_time(60)
        guard.singleton_class.send(:alias_method, :real_blame, :blame)
        guard.define_singleton_method(:blame) { |_trace, _scene, _overflow| raise NoMethodError, "the trace has no frames" }
        through = guard_through(SceneManager.scene, TypeError.new("no implicit conversion of nil"))
        guard.singleton_class.send(:alias_method, :blame, :real_blame)
        check("a blame that fails still takes the game back to the map, the dialog naming no mod", [through, wait_dialog(tree)],
              [nil, ["A script error stopped the map. The game went back to the map. No mod could be named from it. #{report_sentence}", ["OK"], 0]])
        answer_dialog(tree, 0)

        # Out of memory: the pictures the game keeps go first, then the map, and no mod is blamed for
        # the memory all of them fill, though a mod's code asked for the picture.
        pass_time(60)
        full = RGSSError.new("failed to create bitmap (237 pictures in memory)")
        full.set_backtrace(["Patch/Camp_Notes.rb:5:in `burn'"])
        freed = 0
        guard.define_singleton_method(:free_memory) { freed += 1 }
        through = guard_through(SceneManager.scene, full)
        check("out of memory frees memory and goes back to the map, the dialog saying so and blaming no mod", [through, freed, wait_dialog(tree)],
              [nil, 1, ["The game ran out of memory, which stopped the map. The game went back to the map. Start the game again soon, which frees the memory. #{report_sentence}", ["OK"], 0]])
        answer_dialog(tree, 0)
        pass_time(60)
        memory["short"] = false
        broken = RGSSError.new("failed to create bitmap")
        broken.set_backtrace(["Patch/Gear_Compare.rb:4:in `refresh'"])
        check("the same error with memory left, as for a damaged picture file, still names the mod",
              guard.blame_or_none(broken, SceneManager.scene).mods, ["Gear_Compare"])
        through = guard_through(SceneManager.scene, NoMemoryError.new("failed to allocate memory"))
        check("Ruby's own out of memory goes back to the map too", [through, wait_dialog(tree)[0][/\A[^.]*\./]], [nil, "The game ran out of memory, which stopped the map."])
        answer_dialog(tree, 0)

        # F12 on the way back to the map: the title forgets the way back, so the next game's first
        # error is rescued rather than taken for a second one.
        pass_time(60)
        guard.instance_variable_set(:@returning, true)
        guard.guard(Scene_Title.new, Object.new.tap { |done| done.define_singleton_method(:call) { nil } })
        through = guard_through(SceneManager.scene, TypeError.new("no implicit conversion of nil"))
        check("after F12 on the way back to the map, the next error is rescued", [through, wait_dialog(tree)[0][/\A[^.]*\./]], [nil, "A script error stopped the map."])
        answer_dialog(tree, 0)

        # A screen that fails as it closes while the game quits lets the quit go on.
        pass_time(60)
        quitting = SceneManager.scene
        SceneManager.exit
        through = guard_through(quitting, KeyError.new("no picture of the closing fade"))
        SceneManager.instance_variable_set(:@scene, quitting)
        Fiber.yield
        check("a screen that fails as the game quits lets the quit go on", [through, guard_lines.last[/\A[^:]*/]], [nil, "Scene_Map failed as the game quits, so the quit goes on"])
        pass_time(60)

        # A stack overflow's trace may hold only the framework's call of a wrapped method's code,
        # which passes the run on: neither the framework nor the mods that hook the frame of the screen
        # it came in, as that shows nothing about the loop.
        short = ["#{Mod_Framework::Mods.original_file}:185:in `call'"]
        leads = [SceneManager.scene, Scene_Menu.new, Scene_Config.new].map { |screen| guard.blame(short, screen, true) }
        check("a full stack with only the framework's call in its trace names no mod, whatever mods hook the screen's frame",
              leads.map { |blame| [blame.evidence, blame.mods, guard.from_text(blame)] }, [[:none, [], "No mod could be named from it."]] * 3)

        # The log leads from the start of a fight to the mods on its way: one that defines the troop's
        # setup again under an alias, one that hooks what makes an enemy; not one that hooks elsewhere.
        files = { "Fight.rb" => FIGHT }.merge(FIGHT_MODS)
        files.each { |file, code| File.write(file, code); load("./#{file}") }
        check("the leads for a full stack at a fight's start are the mods that change what it calls, each with the methods",
              guard::Candidates.of(["FightManager.setup", "Scene_Base#no_such"]),
              { "Troop_Loop" => ["FightTroop#setup"], "Enemy_Names" => ["FightEnemy#initialize"] })
        File.delete(*FIGHT_MODS.keys)
        # It may also hold only the frame where the stack ran out, which raised nothing: a mod's frame
        # names that mod as likely, a frame of the framework names nobody.
        overflows = [["Patch/Camp_Notes.rb:5:in `burn'"], ["Patch/Mod_Framework/Scripts/text.rbx:12:in `width'"]].map { |trace| guard.blame(trace, SceneManager.scene, true) }
        check("a stack overflow's one frame names a mod as likely, never the framework", overflows.map { |blame| [blame.evidence, blame.mods] },
              [[:called, ["Camp_Notes"]], [:none, []]])
        # Two windows share the code of the gauge they inherit, and a mod's block runs before one's
        # fill: an error in that code names the mod for that window alone.
        gauges = [Window_HpGauge, Window_MpGauge].map do |klass|
          trace = begin; klass.allocate.fill(2); rescue RangeError => e; e.backtrace; end
          guard.blame(trace, SceneManager.scene, false)
        end
        check("code a hooked class shares with a class beside it names the hook's mod only for the hooked class",
              gauges.map { |blame| [blame.evidence, blame.mods] }, [[:hooked, ["Menu_Tint"]], [:none, []]])

        # A mod's own wrap of the method that failed is no caller of it, by an alias or by
        # define_method, while a frame of the same name that starts another object's method is one.
        { "Lamp.rb" => LAMP }.merge(LAMP_MODS).each { |file, code| File.write(file, code); load("./#{file}") }
        fail_with = lambda { |lamp| begin; lamp.update; rescue StandardError => e; e; end }
        dark = Lamp.new.burn_out
        check("an error under two mods' wraps names no mod, under a mod's frame that calls the failed method that mod",
              [dark, LampPost.new(dark), LampRelay.new(dark)].map { |lamp| guard.blame_or_none(fail_with.call(lamp), nil).mods }, [[], ["Lamp_Post"], ["Lamp_Relay"]])
        made = begin; WickedLamp.new; rescue RangeError => e; e; end
        check("a mod's constructor that makes another object, whose own constructor fails, names that mod", guard.blame_or_none(made, nil).mods, ["Lamp_Wick"])

        # The game's Ruby raises a wrong number of arguments on the line of the call, one frame farther
        # out than the Ruby of these tests, so the mod whose method refused them is not in the trace.
        real = fail_with.call(LampPost.new(Lamp.new))
        refused = ArgumentError.new("wrong number of arguments (1 for 0)")
        refused.set_backtrace(real.backtrace.drop(1))
        blame = guard.blame_or_none(refused, nil)
        report = guard::Report.new(refused, nil, nil).lines("", "", []).grep(/\AMod code/)[0][%r{Patch/.*}]
        check("a wrong number of arguments names the mod that defined the called method with fewer, and its line [the mod, the evidence, the report's line]",
              [blame.mods, blame.to_s, report],
              [["Plain_Lamp"], "the mod Plain_Lamp, whose light does not take the arguments it was called with", "Patch/Plain_Lamp.rb, line 2, in light"])
        # The same error on a line that also calls what another object gave, or that reads a local
        # variable of the method's name: what refused cannot be told, so no mod is named.
        lines = File.readlines("Lamp.rb")
        unsure = [["dim(wick.trim", "3 for 2", "shine"], ["$lamp_glow = light", "0 for 1", "glow"]].map do |code, counts, name|
          error = ArgumentError.new("wrong number of arguments (#{counts})")
          error.set_backtrace(["#{Lamp.instance_method(:shine).source_location[0]}:#{lines.index { |line| line.include?(code) } + 1}:in `#{name}'"])
          guard.blame_or_none(error, nil).mods
        end
        check("a wrong number of arguments on a line with a call that cannot be told names no mod by it [a call on another object, a local variable]", unsure, [[], []])
        File.delete(*LAMP_MODS.keys)

        # A call in doubt that gets another number of arguments than the error says is out of it.
        { "Auto_Battle.rb" => AUTO_BATTLE, "Patch/Quick_Auto.rb" => QUICK_AUTO }.each { |file, code| File.write(file, code); load("./#{file}") }
        path, first = AutoBattle.instance_method(:create_window).source_location
        counted = (1..5).map do |line|
          error = ArgumentError.new("wrong number of arguments (1 for 0)")
          error.set_backtrace(["#{path}:#{first + line}:in `block in create_window'"])
          guard.blame_or_none(error, nil).mods
        end
        check("a call in doubt keeps the mod from being named only where it may get as many arguments [two, one, a splat, two without brackets, two that hold commas]",
              counted, [["Quick_Auto"], [], [], ["Quick_Auto"], ["Quick_Auto"]])
        File.delete("Patch/Quick_Auto.rb")

        # A screen the title opened has no map to go back to: the error closes the game as before.
        SceneManager.instance_variable_get(:@stack).push(Scene_Title.new)
        through = guard_through(Scene_Menu.new, TypeError.new("no implicit conversion of nil"))
        SceneManager.instance_variable_get(:@stack).pop
        Fiber.yield
        check("a screen the title opened leaves the error to the game's error path", [through.class, guard_lines.last],
              [TypeError, "no rescue: Scene_Menu was opened from the title, which has no way back to the map"])

        # The battle's last step fails, which cannot run twice: the error closes the game as before.
        BattleManager.setup(true, false)
        BattleManager.event_proc = lambda { |_result| raise KeyError, "no branch 0" }
        ended = begin; BattleManager.battle_end(0); rescue KeyError => e; e; end
        through = guard_through(scene, ended)
        Fiber.yield
        check("an error inside the battle's last step leaves it to the game's error path, the end not run again",
              [through.class, $battle_ends.last(2), guard_lines.last],
              [KeyError, [2, 0], "no rescue: it came inside the battle's last step, BattleManager.battle_end, which cannot run twice"])
        BattleManager.event_proc = nil
        BattleManager.setup(true, false)
        BattleManager.battle_end(1)

        # A mod's script fails, and right after, another never ends, in a common event that calls
        # itself over and over inside a chain of others, all added to the database by a mod while the
        # game runs: the second error closes the game.
        pass_time(60)
        start_event([[355, 0, "Camp_Notes.light_fire"]])
        wait_until { question(guard::QUESTION_ID) }
        $loops = 0
        camp = $data_common_events.size
        $data_common_events.concat((1..7).map { |night| RPG::CommonEvent.new("Camp Night #{night}", event_list([[117, 0, camp + night]])) })
        $data_common_events << RPG::CommonEvent.new("Camp Watch", event_list([[355, 0, "Camp_Notes.burn if ($loops += 1) == 40"], [117, 0, camp + 7]]))
        $camp_events = [0, 1, 2, 6, 7].map { |place| camp + place }
        $unknown_list = guard.running_events(Game_Interpreter.new.tap { |parallel| parallel.setup(event_list([[230, 0, nil]])) })
        start_event([[117, 0, camp]])
        Fiber.yield
      end
      SceneManager.goto(Scene_Map)
      SceneManager.scene.main while SceneManager.scene
    end
  rescue Exception => e
    closed_by = e
  end

  check("the stack overflow right after the rescue closes the game, as the failed reload did", [closed_by.class, guard_lines.grep(/\Ano rescue: it came within/).size],
        [SystemStackError, 2])
  outer, second, third, inner, looping = $camp_events
  check("the log names the events that ran as the stack was full, outermost first, the ends of a long chain, the endless loop once with its depths and an unknown list by its length",
        [guard_lines.grep(/\Athe stack was full/), $unknown_list],
        [["the stack was full as these events ran: map 7, event 12, common event #{outer} at depth 1, common event #{second} at depth 2, common event #{third} at depth 3, " \
          "... 3 more ..., common event #{inner} at depth 7, common event #{looping} 40 times at depths 8 to 47"], "map 7, no map event, an event list of 2 commands at depth 0"])
  # Each frame fails, as with no room left in the memory, and errors.txt cannot be written.
  $boxes = []
  $stopped = []
  ErrorLogWriter.define_singleton_method(:write) { |_error| raise Errno::EACCES, "errors.txt" }
  begin; raise closed_by; rescue SystemStackError; MessageBox.fatalerror(closed_by); end
  check("the error window shows though no frame can be drawn and errors.txt cannot be written, in plain words, naming the crash report, the sound stopped",
        [$boxes, $stopped.size],
        [["The game has to close because of a script error.\n\nIt came right after the game went back to the map from an earlier error.\n\n" \
         "It likely came from the mod Camp Notes. Turning it off in the Mod List may help.\n\n" \
         "The full report is in #{last_report_file.tr('/', '\\')}, and errors.txt in the game folder holds the game's own."], 4])
  $boxes = []
  short = Mod_Framework::CrashGuard.window_text(NoMemoryError.new("failed to allocate memory")).lines.first
  check("out of memory has words of its own", short, "The game has to close because it ran out of memory.\n")
  rescued = Dir["Logs/Crashes/*.txt"].map { |file| File.binread(file)[/^Guard:.*$/].to_s.strip }.grep(/closed right after/)
  check("the report of the rescue right before says that the game closed and names the closing report", [rescued.size, rescued.last.to_s.include?(last_report_file.tr("/", "\\"))], [1, true])
  check("the closing report names the mod as likely, as for every stack overflow, and folds the repeating frames",
        [report_line("Guard")[/\A[^:]*/], report_line("Blame"), last_report.grep(%r{\A  Patch/Camp_Notes\.rb:\d+:in .burn'}).size,
         last_report.grep(/\A  the 1 frame\(s\) above repeat \d+ times in a row\z/).size],
        ["Closed the game as before", "It came right after the game went back to the map from an earlier error. It likely came from the mod Camp Notes. Turning it off in the Mod List may help.", 1, 1])
end
