#----------------------------------------------------------------
#  bar_support.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Held the lookup of a row the Bar's and the Quests window's tests share
#      Paulinchen  2026-12-21: Held the own party's character the Bar's test and the parts table share
#                            - Gave the own party's character its map sprite, which the Leader HUD reads
#                            - Created
#
#----------------------------------------------------------------

# What the tests of the Bar of UI Additions share: a game with a map scene, the DLL's answers the
# Bar and the Leader HUD beside it ask for, and a frame on the map.

require_relative "layer_support"

# The game: a map scene whose update the Bar follows, and the Leader HUD's config rows.
BAR_GAME = lambda do
  Object.class_eval <<-RUBY
    module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; MOD_CONTENTS = [{ :key => :return }]; end; end
    class Scene_Map; def start; end; def update_scene; end; def scene_changing?; false; end; end
    module Vocab; def self.hp_a; "HP"; end; def self.mp_a; "MP"; end; end
  RUBY
end

# A character of the own party.
BarActor = Struct.new(:id, :name) do
  # @return [String] The face sheet.
  def face_name; "face"; end
  # @return [Integer] The face's index on its sheet.
  def face_index; id; end
  # @return [String] The map sprite's sheet.
  def character_name; "figure"; end
  # @return [Integer] The map sprite's index on its sheet.
  def character_index; id; end
  # @return [Integer] The base level.
  def base_level; 10; end
  # @return [Float] The share of HP left.
  def hp_rate; 1.0; end
  # @return [Float] The share of MP left.
  def mp_rate; 0.5; end
  # @return [Integer] The HP left.
  def hp; 100; end
  # @return [Integer] The most HP.
  def mhp; 100; end
  # @return [Integer] The MP left.
  def mp; 25; end
  # @return [Integer] The most MP.
  def mmp; 50; end
  # @return [Boolean] Whether the character exists, as a hidden one does not.
  def exist?; true; end
end

# The Leader HUD's facts at its default step, which it asks as it shows beside the Bar.
BAR_HUD_FACTS = { "step" => 3, "width" => 240, "default" => 240, "large" => true, "name" => 16, "level" => 14, "bar_text" => 14, "bar" => 12,
                  "level_bar" => 4, "level_gap" => 2, "picture_gap" => 6, "row_gap" => 2, "line" => "step 3", "steps" => [[240, 0, "step 3"]] }

# The Bar's one shape, a strip along the bottom.
BAR_SHAPE = { "size" => [520, 32], "slots" => [10, 1, 278], "icons" => [117, 1], "frames" => [94, 1], "stacked" => false, "beside" => false }

# The measures the DLL draws the Bar's groups with.
BAR_MEASURES = { "slot" => 26, "line" => 28, "frame" => 30, "cell_gap" => 2, "border" => 6, "first_gap" => 10, "second_gap" => 9, "flat_gap" => 8 }

# Makes the DLL's side for the Bar: the Leader HUD's facts and the Bar's one shape along the bottom.
#
# @param tree [FakeTree] The tree.
# @param shapes_asked [Array<Hash>] Where each ask for the Bar's shapes is noted.
# @return [FakeBridge] The DLL's side.
def bar_dll(tree, shapes_asked = [])
  fake = tree_dll(tree)
  fake.answer("ui.unit_frame.look") { |_request| BAR_HUD_FACTS }
  fake.answer("ui.bar.shapes") do |request|
    shapes_asked << request
    { "edges" => { "bottom" => [[520, 32, "10x1 side"]] }, "shapes" => { "10x1 side" => BAR_SHAPE }, "default" => [520, 32, "10x1 side"], "measures" => BAR_MEASURES }
  end
  fake
end

# Finds a row of Settings > Mods by its key.
#
# @param key [Symbol] The row's key.
# @return [Hash] The row.
def bar_row(key)
  Mod_Framework::ModOptions.rows.find { |row| row[:key] == key }
end

# Opens the map, whose start shows the Bar, with the faces the party frames draw.
#
# @return [Proc] Runs one frame on the map: the tick, the drawing of what it changed and the map's update.
def open_bar_map
  Cache.define_singleton_method(:face) { |_name| Bitmap.new(384, 384) }
  $scene_now = Scene_Map.new
  $scene_now.start
  lambda do
    frame
    Graphics.update
    $scene_now.update_scene
  end
end
