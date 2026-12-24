#----------------------------------------------------------------
#  leader_hud_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Covered the borders of the bars, each a darker shade of its own bar
#      Paulinchen  2026-12-21: Created
#
#----------------------------------------------------------------

# Covers the Leader HUD of UI Additions as a player meets it: its rows, the HUD on the map with the
# party leader's face, name, level, HP and level bars, hidden by its row, by UI Additions, under a
# message at the top and without a leader, its look at the step the player dragged it to, and the
# HUD back after F12.

require_relative "layer_support"

# The game's options screen, which Settings > Mods needs, its map scene and its names of HP and MP.
LEADER_GAME = lambda do
  Object.class_eval <<-RUBY
    module NWConst; module Config; CONTENTS = [{ :key => :return }]; DATA = {}; DATA_TEXT = {}; DEFAULT = {}; MOD_CONTENTS = [{ :key => :return }]; end; end
    class Scene_Map; def start; end; end
    module Vocab; def self.hp_a; "HP"; end; def self.mp_a; "MP"; end; end
  RUBY
end

# The game's message as far as the HUD reads it: whether it shows and where.
LeaderMessage = Struct.new(:visible, :position)

# The party's leader: base level 30 halfway to the next, the job at its highest level and a race
# level just begun.
class HudLeader
  attr_accessor :hp

  # Makes Alice with 189 of 252 HP and 40 of 80 MP.
  def initialize
    @hp = 189
  end

  # @return [Integer] The character's id.
  def id; 1; end
  # @return [String] The name.
  def name; "Alice"; end
  # @return [String] The face sheet.
  def face_name; "alice_fc1"; end
  # @return [Integer] The face's index on its sheet.
  def face_index; 5; end
  # @return [String] The map sprite's sheet.
  def character_name; "Actor1"; end
  # @return [Integer] The sprite's index on its sheet.
  def character_index; 5; end
  # @return [Integer] The base level.
  def base_level; 30; end
  # @return [Integer] The most HP.
  def mhp; 252; end
  # @return [Integer] The MP.
  def mp; 40; end
  # @return [Integer] The most MP.
  def mmp; 80; end
  # @return [Integer] The base level's experience.
  def base_exp; 1500; end
  # @return [Integer] The job's experience.
  def class_exp; 9000; end
  # @return [Integer] The race's experience.
  def tribe_exp; 400; end
  # @return [Boolean] Whether a kind of level is at its highest, which only the job's is.
  def max_level?(kind); kind == :class; end
  # @return [Integer] The experience the current base or race level starts at.
  def current_level_exp(kind); { :base => 1000, :tribe => 400 }[kind]; end
  # @return [Integer] The experience the next base or race level starts at.
  def next_level_exp(kind); { :base => 2000, :tribe => 800 }[kind]; end
end

# What C#'s UnitFrameSteps answers at steps 1, 3 and 6, by width.
HUD_STEPS = {
  170 => { "step" => 1, "width" => 170, "name" => 14, "level" => 12, "bar_text" => 12, "bar" => 8, "level_bar" => 3, "level_gap" => 2,
           "picture_gap" => 4, "row_gap" => 2 },
  240 => { "step" => 3, "width" => 240, "name" => 16, "level" => 14, "bar_text" => 14, "bar" => 12, "level_bar" => 4, "level_gap" => 2,
           "picture_gap" => 6, "row_gap" => 2 },
  384 => { "step" => 6, "width" => 384, "name" => 24, "level" => 20, "bar_text" => 20, "bar" => 18, "level_bar" => 7, "level_gap" => 2,
           "picture_gap" => 10, "row_gap" => 4 }
}

# Finds a row of Settings > Mods by its key.
#
# @param key [Symbol] The key.
# @return [Hash, nil] The row.
def hud_row(key)
  Mod_Framework::ModOptions.rows.find { |row| row[:key] == key }
end

# Lists the parts a part holds, itself first, depth first.
#
# @param part [Object] The part.
# @return [Array] The parts.
def hud_parts(part)
  [part] + Array(part.children).map { |child| hud_parts(child) }.flatten
end

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  fake.answer("ui.unit_frame.look") do |request|
    look = request["look"]
    default = look == "small" ? 170 : 240
    facts = HUD_STEPS[request["width"] || default]
    large = look == "large" || (look == "auto" && facts["width"] >= 240)
    facts.merge("default" => default, "large" => large, "line" => "step #{facts['step']} (#{facts['width']} px), #{large ? 'Large' : 'Small'} (#{look.capitalize})",
                "steps" => [170, 204, 240, 288, 336, 384].each_with_index.map { |width, place| [width, 0, "step #{place + 1}"] })
  end
  boot_tree(fake, :game => LEADER_GAME) do
    ui = Mod_Framework::UI
    additions = Mod_Framework::Additions
    options = Mod_Framework::Options
    leader = HudLeader.new
    $game_party = Struct.new(:leader).new(leader)
    $game_message = LeaderMessage.new(false, 2)
    Cache.define_singleton_method(:face) { |_name| Bitmap.new(384, 384) }
    Cache.define_singleton_method(:character) { |_name| Bitmap.new(96, 128) }
    $scene_now = Scene_Map.new
    $scene_now.start
    shown = lambda do
      frame
      Graphics.update
      ui::Engine::Layer.tops.find { |top| top.id.to_s == "lh_leader_hud" }
    end
    hud = shown.call
    root = lambda { hud.root.engine }
    props = lambda { tree.nodes[root.call.node][:props] }
    picture = lambda { hud_parts(root.call).find { |part| part.respond_to?(:image) }.image }
    rows = [additions::LEADER_HUD_OPTION, additions::LOOK_OPTION].map { |key| hud_row(key) }
    check("Settings > Mods holds the Leader HUD rows of UI Additions, On and Auto at first",
          rows.map { |row| [row[:name], options.value_text(row)] }, [["[UI Additions] Leader HUD", "On"], ["[UI Additions] Leader HUD Look", "Auto"]])

    registered = $registered.find { |request| request[0].to_s.include?("lh_leader_hud") }
    check("on the map the HUD shows at the top left, its place kept under UI Additions, its steps 8 px clear of a box of another zone",
          [props.call.values_at("layout_id", "dock", "visible"), registered && registered.last["gap"]],
          [["UI_Additions/lh_leader_hud", "top_left", true], 8])
    texts = root.call.base_surface.bitmap.texts.map { |text| text[2] }
    bars = hud_parts(root.call).select { |part| part.respond_to?(:rate) }
    check("every bar is framed in a darker shade of its own color [HP, MP, base, job, race]",
          bars.map { |bar| (edge = bar.instance_variable_get(:@options)[:border]) && [edge.red, edge.green, edge.blue].map { |part| part.to_i } },
          [[120, 16, 16], [24, 64, 136], [160, 120, 32], [32, 120, 56], [104, 56, 152]])
    check("it shows the leader's face, name, level and HP, and the level bars half done, full at the highest level and just begun",
          [picture.call, texts & ["Alice", "Lv 30", "189 / 252"], bars.last(3).map { |bar| bar.rate.round(2) }],
          [:face, ["Alice", "Lv 30", "189 / 252"], [0.5, 1.0, 0.0]])

    # Its row, UI Additions, a message at the top and a party without a leader each hide it.
    $logged = []
    hidden = []
    options.step(rows[0], 1)
    hidden << props.call["visible"] if shown.call
    options.step(rows[0], 1)
    options.step(hud_row(additions::OPTION), 1)
    hidden << props.call["visible"] if shown.call
    options.step(hud_row(additions::OPTION), 1)
    $game_message.visible = true
    $game_message.position = 0
    hidden << props.call["visible"] if shown.call
    $game_message.visible = false
    $game_party = Struct.new(:leader).new(nil)
    hidden << props.call["visible"] if shown.call
    $game_party = Struct.new(:leader).new(leader)
    shown.call
    check("its row, UI Additions, a message at the top and no leader each hide it, and it shows again; each pick is kept and logged",
          [hidden, props.call["visible"], $logged.grep(/\Aui additions: /)],
          [[false, false, false, false], true, ["ui additions: Leader HUD off", "ui additions: Leader HUD on", "ui additions: off", "ui additions: on"]])

    # Dragged to step 6, the Small look shows the map sprite there, Auto the face; each logged once.
    tree.rects[root.call.node] = [8, 8, 384, 125]
    options.pick(rows[1], "Small")
    12.times { shown.call }
    small = picture.call
    options.pick(rows[1], "Auto")
    12.times { shown.call }
    check("dragged to step 6, Small shows the map sprite and Auto the face, each step and look logged once",
          [small, picture.call, $logged.grep(/\Aleader hud: step/)],
          [:sprite, :face, ["leader hud: step 6 (384 px), Small (Small)", "leader hud: step 6 (384 px), Large (Auto)"]])

    Mod_Framework::Run.begin_run
    gone = shown.call
    $scene_now = Scene_Map.new
    $scene_now.start
    hud = shown.call
    check("F12 takes the HUD away, and the next map scene shows it again", [gone, hud && props.call["visible"]], [nil, true])
  end
end
