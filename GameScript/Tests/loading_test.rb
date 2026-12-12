#----------------------------------------------------------------
#  loading_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-10: Created
#
#----------------------------------------------------------------

# Covers loading.rbx through a game's start: two owners register their work before the title, the
# title keeps its commands shut and shows the bar once its fade in ended, a unit fails, another
# waits for its thread, a late registration holds the bar, the collection runs in a frame of its
# own, the bar shows full for one frame and the commands open with a held confirm held back; then
# the title shown again has no bar, and an F12 reset that reads the database again shows it again,
# its commands opening though its bar fails to hide.

require_relative "support"

# Stand-ins for the game: the frames, the title with its commands and the run.
Object.class_eval <<-RUBY
  module Graphics
    @frame_count = 0
    def self.update; @frame_count += 1; end
    def self.frame_count; @frame_count; end
  end
  class Window_TitleCommand
    attr_reader :active
    def initialize; @opening = true; @active = true; end
    def open; @opening = true; self; end
    def close; @opening = false; self; end
    def opening?; @opening; end
    def activate; @active = true; self; end
    def deactivate; @active = false; self; end
    def disposed?; false; end
  end
  class Scene_Base
    def main; start; post_start; end
    def start; end
    def post_start; end
  end
  class Scene_Title < Scene_Base
    def start; create_command_window; end
    def create_command_window; @command_window = Window_TitleCommand.new; end
  end
  module SceneManager; def self.run; $scenes.call; end; end
RUBY

Mod_Framework = Module.new unless defined?(Mod_Framework)
load_scripts "logging", "hooks", "frame_times", "run", "collector", "loading"
Mod_Framework.available = true
$log = []
Mod_Framework::Log.define_singleton_method(:write) { |line| $log << line }

module Mod_Framework
  module UI
    module Engine
      # The buttons the frame's read found held, each with the reads since it went down.
      module Capture
        @held = {}
        def self.held_buttons; @held.keys; end
        def self.held_frames(button); @held[button]; end
        def self.hold(button, reads); @held[button] = reads; end
      end

      # Counts the buttons held back until let go.
      module Controls
        @held_back = []
        def self.hold_back_held; @held_back.concat(Capture.held_buttons); end
        def self.held_back; @held_back; end
      end
    end
  end

  module Loading
    # The bar, each show noted, its handle telling how it was hidden.
    module Bar
      Handle = Struct.new(:hidden)
      def self.shown; @shown ||= []; end
      def self.show
        handle = Handle.new(nil)
        def handle.hide(options = {}); self.hidden = options; end
        shown << handle
        handle
      end
    end
  end
end

Mod_Framework::Run.install
Loading = Mod_Framework::Loading

# The work each frame ran, by the frame.
$ran = Hash.new { |hash, frame| hash[frame] = [] }

# Runs frames until the title's commands open or 20 passed, noting the bar's share after each.
#
# @param commands [Window_TitleCommand] The title's commands.
# @return [Array<Float>] The shares.
def frames_until_open(commands)
  shares = []
  20.times do
    Graphics.update
    shares << Loading.share
    break if commands.active
  end
  shares
end

waits = 2
Loading.add("Mod Framework packing", "tables", 3) do |index|
  $ran[Graphics.frame_count] << "table #{index}"
  raise "a table that does not pack" if index == 1
end
Loading.add("Weather and Lighting", "map scan steps", 2) do |index|
  $ran[Graphics.frame_count] << "step #{index}"
  index == 0 && (waits -= 1) >= 0 ? Loading::WAIT : true
end

$scenes = lambda { ($titles ||= []) << Scene_Title.new; $titles.last.main }
SceneManager.run
commands = $titles.last.instance_variable_get(:@command_window)
check("the commands stay shut and without the keys once the fade in ended", [commands.opening?, commands.active], [false, false])
check("the bar shows once the title's fade in ended", Loading::Bar.shown.size, 1)

Graphics.update
Loading.add("Late mod", "maps", 4) { |index| $ran[Graphics.frame_count] << "map #{index}" }
Mod_Framework::UI::Engine::Capture.hold(:B, 0)
Graphics.update
Mod_Framework::UI::Engine::Capture.hold(:B, 1)
Mod_Framework::UI::Engine::Capture.hold(:C, 30)
shares = [Loading.share] + frames_until_open(commands)

check("the bar never drops back and ends full", [shares == shares.sort, shares.last], [true, 1.0])
collected_frame = $log.index { |line| line.include?("collected at the end of the start's loading") }
check("one collection after the last unit, in a frame with no unit", [collected_frame.nil?, $ran[Graphics.frame_count - 1]], [false, []])
check("a waiting unit ran again in later frames until its thread was done", $ran.values.flatten.count("step 0"), 3)
check("the bar went at once and the commands opened the game's way with the keys", [Loading::Bar.shown.last.hidden, commands.opening?, commands.active],
      [{ :at_once => true }, true, true])
check("a confirm held as the commands opened counts only once let go", Mod_Framework::UI::Engine::Controls.held_back, [:B, :C])
check("the collections run again", GC.enable, false)
check("the log names the failed unit with its owner, the late owner as a defect, the end with the ignored presses",
      [$log.grep(/Mod Framework packing: tables unit 1 FAILED/).size, $log.grep(/DEFECT: Late mod registered 4 maps/).size,
       $log.grep(/ended after \d+ frames in [\d.]+ s; button presses ignored meanwhile: 1\z/).size, $log.grep(/^loading: Weather and Lighting, 2 map scan steps: \d+ ms/).size],
      [1, 1, 1, 1])

check("work registered after the commands opened is the owner's own", Loading.add("Other mod", "maps", 1) { }, false)
$titles.last.main
check("the title shown again has no bar", Loading::Bar.shown.size, 1)

$scenes = lambda do
  Loading.add("Mod Framework packing", "common events", 2) { |index| $ran[Graphics.frame_count] << "event #{index}" }
  ($titles ||= []) << Scene_Title.new
  $titles.last.main
end
SceneManager.run
commands = $titles.last.instance_variable_get(:@command_window)
check("an F12 reset that reads the database again shows the bar again", [Loading::Bar.shown.size, commands.active], [2, false])
def (Loading::Bar.shown.last).hide(options = {}); raise "a bar that does not hide"; end
check("its title opens its commands once its work is done, though its bar failed to hide, and the collections run again",
      [frames_until_open(commands).last, commands.active, GC.enable, $log.grep(/hide_bar failed: RuntimeError/).size], [1.0, true, false, 1])
