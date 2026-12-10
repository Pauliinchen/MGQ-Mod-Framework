#----------------------------------------------------------------
#  game_load_cover_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-10: Created
#
#----------------------------------------------------------------

# Covers game_load_cover.rbx through a game session: a New Game's map fades in at once; a save's
# load holds the black screen while the event the load started runs, the map's scene changes held
# back meanwhile, then draws one black frame on time and fades in; a load whose event shows a
# message fades in after its first frame; the next map change fades in at once.

require_relative "support"

# Stand-ins for the game: the map's interpreter, message and player, the screen, and the scenes
# with the game's fade-in after a dark scene change.
Object.class_eval <<-RUBY
  module Graphics
    class << self
      attr_accessor :brightness, :drawn, :resets
      def update; @drawn << [@brightness, $game_map.frames]; end
      def transition(_duration = 10); @brightness = 255; end
      def frame_reset; @resets += 1; end
    end
  end
  class Game_Interpreter
    attr_reader :event_id
    def initialize; @event_id = 0; @frames_left = 0; end
    def start(list, frames, message_at = nil); @list = list; @frames_left = frames; @message_at = message_at; end
    def running?; @frames_left > 0; end
    def update
      return unless running?
      @frames_left -= 1
      $game_message.busy = true if @message_at == @frames_left
    end
  end
  class Game_Map
    attr_reader :interpreter, :frames
    def initialize; @interpreter = Game_Interpreter.new; @frames = 0; end
    def map_id; 7; end
    def update(main); @frames += 1; @interpreter.update if main; end
  end
  class Game_Message; attr_accessor :busy; def busy?; @busy; end; end
  class Game_Player; def transfer?; false; end; end
  module SceneManager; class << self; attr_accessor :scene; def run; end; end; end
  class Scene_Base
    def main; SceneManager.scene = self; post_start; end
    def post_start; perform_transition; end
    def perform_transition; Graphics.transition; end
    def update; Graphics.update; end
  end
  class Scene_Load < Scene_Base
    def on_load_success; Graphics.brightness = 0; end
  end
  class Scene_Map < Scene_Base
    attr_reader :scene_changes
    def perform_transition
      return super unless Graphics.brightness == 0
      Graphics.transition(0)
      fadein(3)
    end
    def fadein(duration); duration.times { |i| Graphics.brightness = 255 * (i + 1) / duration; Graphics.update }; end
    def scene_change_ok?; !$game_message.busy?; end
    def update; super; $game_map.update(true); @scene_changes = @scene_changes.to_i + (scene_change_ok? ? 1 : 0); end
  end
RUBY

module Mod_Framework; module UI; module Game; end; end; end
load_scripts "logging", "hooks", "frame_times", "run", "game_load_cover"
$log = []
Mod_Framework::Log.define_singleton_method(:write) { |line| $log << line }
lists = { 114 => [:transfer_process] }
Mod_Framework::UI::Game.define_singleton_method(:common_event_of) { |list| lists.key(list) }
Mod_Framework::Run.install

# Starts a map scene after a dark scene change and tells the brightness of each frame drawn and
# the frames of the map run before the fade-in's first.
#
# @param load [Boolean] Whether a save's load leads to it.
# @return [Array] The frames drawn as [brightness, map frames so far], the frame resets and the
#   map frames whose scene changes ran.
def map_after(load)
  Graphics.brightness = 0
  Graphics.drawn = []
  Graphics.resets = 0
  $game_message.busy = false
  Scene_Load.new.on_load_success if load
  scene = Scene_Map.new
  scene.main
  [Graphics.drawn, Graphics.resets, scene.scene_changes.to_i]
end

$game_map = Game_Map.new
$game_message = Game_Message.new
$game_player = Game_Player.new
SceneManager.run

# A mod loaded as the player enters the game wraps Scene_Base#post_start by its own alias.
class Scene_Base
  alias entering_mod_post_start post_start
  def post_start; entering_mod_post_start; $entering_mod_ran = true; end
end

$game_map.interpreter.start([:opening], 4)
check("a New Game's map fades in at once, the opening event left to the frames after, and a mod's later wrap of the scenes' start runs for it",
      [map_after(false), $entering_mod_ran], [[[[85, 0], [170, 0], [255, 0]], 0, 0], true])

$game_map = Game_Map.new
$game_map.interpreter.start(lists[114], 3)
drawn, resets, changes = map_after(true)
check("after a load the map's frames run at black while the event the load started runs, its scene changes held back, " \
      "then one black frame draws on time and the map fades in with its timing started anew",
      [drawn, resets, changes], [[[0, 0], [0, 1], [0, 2], [0, 3], [85, 3], [170, 3], [255, 3]], 2, 0])
check("the hold is logged with its frames, the event and why it ended",
      $log.grep(/load cover: held the black screen 3 frames \(\d+ ms\) after the load on map 7 while common event 114 ran; no event of the map runs\z/).size, 1)
check("the map's scene changes run again after the hold", Scene_Map.new.scene_change_ok?, true)

$game_map = Game_Map.new
$game_map.interpreter.start([:message], 5, 4)
check("a load whose event shows a message fades in after the first frame, so the player reads it on a lit screen",
      map_after(true)[0], [[0, 0], [0, 1], [85, 1], [170, 1], [255, 1]])

$game_map = Game_Map.new
$game_map.interpreter.start([:door], 3)
$game_message.busy = false
Graphics.drawn = []
Graphics.brightness = 0
SceneManager.scene.fadein(3)
check("the next fade-in on the map, such as a map change, holds nothing", Graphics.drawn, [[85, 0], [170, 0], [255, 0]])
