#----------------------------------------------------------------
#  look_only_scene_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Checked that the party list the framework redraws in a frame method lists the shown characters
#      Paulinchen  2026-12-20: Loaded the scenes, whose list of the open screens the look-only scene reads
#      Paulinchen  2026-12-09: Loaded the frame times, which the hooks call
#      Paulinchen  2026-12-02: Stepped the framework frames with every game frame, as in the game
#      Paulinchen  2026-11-16: Dropped the owner's companions, which nothing gives any more
#                            - Read the key help entries through the keybinds' wrap, as in the game
#                            - Covered the Abilities screen's key help without the keybinds of its refused changes
#                            - Covered the owner's companions in the Party Formation's companion list and its key help without the
#                              keybinds that only buzz
#                            - Covered the refused changes of the Abilities screen
#                            - Created
#
#----------------------------------------------------------------

# Covers UI::Game.open_scene in the way MGQ Online's party view uses it: three characters outside
# the party open in the Party Formation as the party, look only, from the map, its key help without
# the keybinds that only buzz; its Status steps between them, its Equip screen greys what changes gear, its Abilities screen keeps every ability,
# its key help without the keybinds of its refused changes, every change is refused, and back on the map the party, the bag, the player's place and the menu's
# character are as before.

require_relative "support"

$buzzes = 0
$hud = []
$log = []

# The game's sounds, which count the buzzes.
module Sound
  def self.play_buzzer; $buzzes += 1; end
  def self.play_ok; end
  def self.play_equip; end
end

# The game's frame, in which a mod's HUD reads the party.
module Graphics
  @frame = 0
  def self.frame_count; @frame; end
  def self.update; @frame += 1; Mod_Framework::UI::Engine::Key.next_frame; end
end

# The game's input, read once a frame.
module Input
  def self.update; end
end

# A character of the game: its gear and its worn abilities by skill type change as the game
# changes them.
class Game_Actor
  attr_reader :id, :name, :equips, :equip_abilities
  attr_accessor :favorite_edit_flag
  def initialize(id, name); @id = id; @name = name; @equips = [:sword, :shield]; @equip_abilities = { 1 => [10, 11] }; end
  def change_equip(slot, item); @equips[slot] = item; end
  def equip_change_ok?(_slot); true; end
  def remove_ability_index(stype_id, index); @equip_abilities[stype_id].delete_at(index); end
  def remove_ability_type(stype_id); @equip_abilities[stype_id].clear; end
end

# The game's characters by id, made as they are first read.
class Game_Actors
  NAMES = { 1 => "Luka", 2 => "Alice", 3 => "Sylph" }
  def initialize; @data = {}; end
  def [](id); @data[id] ||= Game_Actor.new(id, NAMES[id]); end
end

# The game's party, its bag and its menu's character, as Paradox keeps them.
class Game_Party
  attr_reader :items
  def initialize(ids); @actors = ids; @items = { :potion => 3 }; @menu_actor_id = ids[0]; end
  def actors; @actors; end
  def all_members; @actors.map { |id| $game_actors[id] }; end
  def members; all_members; end
  def battle_members; all_members.first(max_battle_members); end
  def max_battle_members; 4; end
  def include_actors; @actors; end
  def include_members; include_actors.map { |id| $game_actors[id] }; end
  def party_member_max; 8; end
  def remove_actor(id); @actors.delete(id); end
  def lose_item(item, amount); @items[item] -= amount; end
  def menu_actor; $game_actors[@menu_actor_id]; end
  def menu_actor=(actor); @menu_actor_id = actor.id; end
  def menu_actor_next; self.menu_actor = members[(members.index(menu_actor) + 1) % members.size]; end
  def menu_actor_prev; self.menu_actor = members[(members.index(menu_actor) - 1) % members.size]; end
end

# The hero, whom Warp To moves and who looks like the party's leader.
class Game_Player
  attr_reader :transfer, :look
  def reserve_transfer(map_id, x, y); @transfer = [map_id, x, y]; end
  def refresh; @look = $game_party.battle_members.first.name; end
end

# The game's scene manager with its stack of scenes to return to.
module SceneManager
  @stack = []
  class << self; attr_reader :scene; end
  def self.goto(scene_class); @scene = scene_class.new; end
  def self.call(scene_class); @stack.push(@scene); @scene = scene_class.new; end
  def self.return; @scene = @stack.pop; end
  def self.exit; @scene = nil; end
end

# The game's scene: each frame runs the next step of the test, and the game ends after the last.
class Scene_Base
  def main
    start
    update until scene_changing?
  end
  def start; end
  def scene_changing?; !SceneManager.scene.equal?(self); end
  def update
    Graphics.update
    Input.update
    step = $steps.shift
    step ? step.call(self) : SceneManager.exit
  end
  def return_scene; SceneManager.return; end
end

# The map.
class Scene_Map < Scene_Base; end

# The game's menu scene, which shows the menu's character and steps with Q and W.
class Scene_MenuBase < Scene_Base
  attr_reader :actor
  def start; @actor = $game_party.menu_actor; end
  def next_actor; @actor = $game_party.menu_actor_next; on_actor_change; end
  def prev_actor; @actor = $game_party.menu_actor_prev; on_actor_change; end
  def on_actor_change; end
end

# The party list of the Party Formation: the party's ids, a row each, then empty rows up to the most
# the party holds.
class Window_PartyMember
  attr_reader :actors, :rows
  attr_accessor :index
  def initialize
    @actors = $game_party.all_members.map { |member| member.id }
    @rows = @actors.map { |id| $game_actors[id].name } + ["【Empty】"] * ($game_party.party_member_max - @actors.size)
    @index = 0
  end
  def select_actor; $game_actors[@actors[@index]]; end
end

# The game's Party Formation, its edits as Paradox makes them and its key help.
class Scene_PartyEdit < Scene_MenuBase
  attr_reader :party_window
  def show_key_text; ["Shift:Remove", "A:Status", "S:Sort", "D:Warp To", "Shift:Favorite"]; end
  def start; super; @party_window = Window_PartyMember.new; @party_window.index = @last_index || 0; end
  def move_member; Sound.play_equip; @party_window.actors.delete_at(@party_window.index); end
  def move_best_place; Sound.play_ok; $game_player.reserve_transfer(9, 1, 1); end
  def edit_completion; $game_party.instance_variable_set(:@actors, @party_window.actors.dup); end
  def call_scene(scene_class)
    edit_completion
    @last_index = @party_window.index
    $game_party.menu_actor = @party_window.select_actor
    SceneManager.call(scene_class)
  end
  def return_scene; edit_completion; $game_player.refresh; super; end
end

# The page of the Status screen that draws the character's jobs, which reads it by its id.
class Window_ClassStatus
  def initialize(actor_id); @actor_id = actor_id; end
  def drawn_name; $game_actors[@actor_id].name; end
end

# The game's Status screen.
class Scene_Status < Scene_MenuBase
  def start; super; @job_window = Window_ClassStatus.new(@actor.id); end
  def on_actor_change; @job_window = Window_ClassStatus.new(@actor.id); end
  def job_page; @job_window.drawn_name; end
end

# The commands of the game's Equip screen.
class Window_EquipCommand
  attr_reader :list
  def initialize; make_command_list; end
  def make_command_list; @list = [:equip, :optimize, :clear].map { |symbol| { :symbol => symbol, :enabled => true } }; end
end

# The game's Equip screen: a slot that cannot change buzzes on its confirm.
class Scene_Equip < Scene_MenuBase
  attr_reader :command_window
  def start; super; @command_window = Window_EquipCommand.new; end
  def confirm_slot(slot); @actor.equip_change_ok?(slot) ? :item_list : Sound.play_buzzer; end
end

# The game's key help entries as the game writes them, each naming its key.
module ShowKey_Help
  def self.lr_actor; "Q/W:Switch Character"; end
  def self.ability_shift_all; "Shift:Remove all Abilities"; end
  def self.ability_shift; "Shift:Remove Ability"; end
  def self.ability_form_call; "D:Ability Set Function"; end
end

# The game's Abilities screen: A removes the worn ability under the cursor or, on the type list,
# every one of the type, and Z opens the saved setups.
class Scene_Ability < Scene_MenuBase
  attr_reader :setups
  def process_equip_ability_remove(index); @actor.remove_ability_index(1, index); end
  def process_ability_type_remove; @actor.remove_ability_type(1); end
  def on_ability_type_z; @setups = :open; end
  def show_key_text; [ShowKey_Help.ability_shift_all, ShowKey_Help.ability_form_call, ShowKey_Help.lr_actor]; end
end

load_scripts "logging", "hooks", "frame_times", "run", "bridge", "engine", "input", "roots", "game", "game_look_only", "scenes"
Mod_Framework::Log.define_singleton_method(:write) { |line| $log << line }
# The keybinds' wrap of the key help entries, as the framework's game hotkeys put it on them, which
# hides how many arguments each takes.
ShowKey_Help.singleton_methods.each do |name|
  Mod_Framework::Hooks.around(ShowKey_Help.singleton_class, name, "Game hotkey help") { |_help, args, original| original.call(*args) }
end
game = Mod_Framework::UI::Game

$game_actors = Game_Actors.new
$game_party = Game_Party.new([1, 2, 3])
$game_party.menu_actor = $game_actors[2]
$game_player = Game_Player.new
Mod_Framework::Hooks.after(Graphics.singleton_class, :update, "A mod's HUD") { $hud << [$game_actors[2].name, $game_party.members.size] }
# The framework drawing the party list anew at the size of the part that draws it.
Mod_Framework::Hooks.after(Graphics.singleton_class, :update, "The framework's part") { $redrawn = Mod_Framework::UI::Engine::LookOnly.as_scene { Window_PartyMember.new.rows } }

granberia = Game_Actor.new(5, "Granberia (Tester B)")
alice = Game_Actor.new(2, "Alice (Tester B)")
tamamo = Game_Actor.new(7, "Tamamo (Tester B)")
shown = []
opened = []

$steps = [
  lambda do |_map|
    opened << game.open_scene(Scene_PartyEdit, :actors => [granberia, alice, tamamo], :party => true, :look_only => true) { |last| shown << last.name }
    opened << game.open_scene(Scene_Status, :actors => [granberia])
  end,
  lambda do |edit|
    check("the Party Formation lists the three characters as the party, with no empty row", edit.party_window.rows, ["Granberia (Tester B)", "Alice (Tester B)", "Tamamo (Tester B)"])
    check("a HUD reads the player's own party meanwhile, the party list the framework redraws the shown one", [$hud.last, $redrawn], [["Alice", 3], edit.party_window.rows])
    check("the key help names only what works", edit.show_key_text, ["A:Status", "S:Sort"])
    edit.party_window.index = 1
    edit.move_member
    edit.move_best_place
    check("Remove from Party and Warp To change nothing and buzz once for the press", [edit.party_window.actors.size, $game_player.transfer, $buzzes], [3, nil, 1])
    edit.call_scene(Scene_Status)
  end,
  lambda do |status|
    first = [status.actor.name, status.job_page]
    status.next_actor
    second = status.job_page
    status.prev_actor
    status.prev_actor
    check("the Status screen shows the picked character, its job page reads the listed one by id, and Q/W step the list, wrapping",
          first + [second, status.job_page], ["Alice (Tester B)", "Alice (Tester B)", "Tamamo (Tester B)", "Granberia (Tester B)"])
    status.return_scene
  end,
  lambda do |edit|
    check("back in the Party Formation its cursor stays on the row it left from", edit.party_window.index, 1)
    edit.call_scene(Scene_Equip)
  end,
  lambda do |equip|
    enabled = equip.command_window.list.map { |command| command[:enabled] }
    buzzes = $buzzes
    equip.confirm_slot(0)
    equip.actor.change_equip(0, nil)
    $game_party.lose_item(:potion, 1)
    check("the Equip screen greys Optimize and Clear, a slot's confirm buzzes, and the refused gear and bag changes buzz once more",
          [enabled, $buzzes - buzzes, alice.equips, $game_party.items], [[true, false, false], 2, [:sword, :shield], { :potion => 3 }])
    equip.return_scene
  end,
  lambda { |edit| edit.call_scene(Scene_Ability) },
  lambda do |abilities|
    check("the Abilities screen's key help leaves out Remove all Abilities and Ability Set Function", abilities.show_key_text, ["Q/W:Switch Character"])
    buzzes = $buzzes
    abilities.process_equip_ability_remove(0)
    abilities.process_ability_type_remove
    abilities.on_ability_type_z
    check("the Abilities screen keeps every worn ability, opens no saved setups and buzzes once for the frame",
          [alice.equip_abilities, abilities.setups, $buzzes - buzzes], [{ 1 => [10, 11] }, nil, 1])
    abilities.return_scene
  end,
  lambda { |edit| edit.return_scene },
  lambda do |_map|
    check("back on the map the block ran once with the character shown last, and nothing is look only any more", [opened, shown, game.look_only?], [[true, false], ["Alice (Tester B)"], false])
    check("the party, the player's place and look and the menu's character are as before",
          [$game_party.actors, $game_player.transfer, $game_player.look, $game_party.menu_actor.name, $game_actors[2].name], [[1, 2, 3], nil, "Luka", "Alice", "Alice"])
    check("the log names the opening, each refusal once and the way back",
          $log.grep(/opened on|refused|back from|already runs/).map { |line| line.sub(/ in Scene_\w+: look only| by .*/, "").sub(%r{ for .*[/\\]}, " for ") },
          ["game: look-only scene Scene_PartyEdit opened on 3 characters at Granberia (Tester B)",
           "game: scene Scene_Status refused for look_only_scene_test.rb: Scene_PartyEdit already runs on other characters",
           "game: refused move_member on the formation", "game: refused move_best_place on the formation", "game: refused edit_completion on the formation",
           "game: refused change_equip on Alice (Tester B)", "game: refused lose_item on the party",
           "game: refused remove_ability_index on Alice (Tester B)", "game: refused remove_ability_type on Alice (Tester B)",
           "game: refused on_ability_type_z on the saved abilities", "game: back from Scene_PartyEdit: last shown Alice (Tester B)"])
  end
]

SceneManager.goto(Scene_Map)
SceneManager.scene.main while SceneManager.scene
