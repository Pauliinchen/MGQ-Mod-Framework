#----------------------------------------------------------------
#  frame_times_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-09: Created
#
#----------------------------------------------------------------

# Covers frame_times.rbx with hooks.rbx: one tick of the game in which a mod's block after
# Scene_Map#update, a mod's around Graphics.update registered before the framework's block before
# it, and a hook on a method the game calls many times a tick run, then a screen transition, as the
# DLL hears of it: who runs, when the game's own Graphics.update starts, and the names of the
# accounts and the scene.

require_relative "bridge_support"

# The game's Graphics, whose update draws the tick, as the framework finds it when it loads.
module Graphics
  def self.update; $calls << :engine; end
  def self.transition; $calls << :transition; end
end

load_scripts "logging", "hooks", "frame_times", "run", "bridge", "mods"
Mod_Framework::Log.define_singleton_method(:write) { |_line| nil }
hooks = Mod_Framework::Hooks
times = Mod_Framework::FrameTimes

# The game's map scene, whose update runs once a tick.
class Scene_Map
  def update; $calls << :map; end
end

# A map character, whose update runs once a tick for each.
class Game_Character
  def update; $calls << :character; end
end

# The game's scene manager.
module SceneManager
  class << self
    # @return [Object] The running scene.
    attr_accessor :scene
  end
end

# The game's map.
$game_map = Struct.new(:map_id).new(7)
$calls = []

names = []
fake = FakeBridge.new
fake.answer(Mod_Framework::FrameTimes::NAMES_TOPIC) { |pairs| names.concat(pairs); nil }
$dll = fake
Mod_Framework.available = true
Mod_Framework.bridge.open(fake)
times.start("ModFramework.dll")

# Blocks as a mod's script and the framework's own script hold them, by the files they come from.
mod_block = eval("proc { $calls << :mod }", TOPLEVEL_BINDING, "Patch/Camp_Notes/Scripts/notes.rbx")
framework_block = eval("proc { $calls << :framework }", TOPLEVEL_BINDING, "#{Mod_Framework::FOLDER}/Scripts/tree.rbx")
hooks.around(Graphics.singleton_class, :update, "Lights") { |_graphics, _args, original| $calls << :lights; original.call }
hooks.after(Scene_Map, :update, "Camp Notes", &mod_block)
hooks.outermost(Graphics.singleton_class, :update, :before, "Mod Framework components", &framework_block)
hooks.after(Game_Character, :update, "Camp Notes", &mod_block)

SceneManager.scene = Scene_Map.new
SceneManager.scene.update
Game_Character.new.update
Graphics.update
Graphics.transition
Mod_Framework.bridge.flush

check("the tick runs every block and the game's own methods", $calls, [:map, :mod, :character, :mod, :lights, :framework, :engine, :transition])
check("the accounts and the scene are named once", names.sort,
      [[2, "Screen transitions"], [3, "Lights"], [4, "Camp_Notes"], [5, "Mod Framework"], [6, "Scene_Map"]])
check("the DLL hears who runs on the methods of the tick, the drawing once with the map and scene inside the mod's around, and the transition",
      fake.times.map { |entry| entry.first == :frame ? [:frame, entry[2], entry[3]] : entry },
      [[:owner, 4], [:owner, 0], [:owner, 3], [:owner, 0], [:owner, 5], [:owner, 0], [:frame, 7, 6], [:owner, 0], [:owner, 3], [:owner, 0],
       [:owner, 2], [:owner, 0]])
