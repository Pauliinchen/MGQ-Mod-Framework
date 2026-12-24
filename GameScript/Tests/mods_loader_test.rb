#----------------------------------------------------------------
#  mods_loader_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Covered the common events packed once where the entry reads the database again
#      Paulinchen  2026-12-21: Covered the message naming an old script removed because its mod is part of the framework now
#      Paulinchen  2026-12-15: Covered a title part told whether the player is in the game, in a session without its mod
#      Paulinchen  2026-12-02: Covered the old read of the database let go once entering reads it again
#      Paulinchen  2026-11-18: Covered the titles that come back without a restart, the mods kept running
#                            - Covered each mod's tag read from its code without the DLL, whatever Mods.ini says
#                            - Stated the tags of the mods in their code instead of Mods.ini
#      Paulinchen  2026-11-11: Covered a script an update renamed, which moved in after the game's loader listed Patch
#                            - Covered scripts loaded late through Mods.load_late
#                            - Had Level_Cap wrap load_normal_database, as the Unified Bugfix Module does
#      Paulinchen  2026-11-09: Covered a script in Patch/Patch, which is logged and named in a message
#                            - Covered a release folder extracted into Patch, which is no mod
#      Paulinchen  2026-11-06: Covered a mod that calls the old UI, which stops at its NameError and is named in a message
#      Paulinchen  2026-11-04: Kept a few flows of loading the mods and checked each outcome on its own
#                            - Rewrote the checks as flow tests of loading the mods
#      Paulinchen  2026-11-01: Wrote the lines of Mods.ini without the mark of a tag the player gave
#      Paulinchen  2026-10-30: Took its helpers from mods_loader_support.rb and had its whole Title mod name the title calls
#                            - Covered the title part and the rest of a Title mod
#                            - Covered a folder mod under either loader
#                            - Created
#
#----------------------------------------------------------------

# Covers mods_loader.rbx in a booted game without the DLL, the order coming from Mods.ini: a game
# session from the boot through the title to New Game with the traps of a late load and a script
# loaded late after it, a folder mod under the Russian translation's loader, a world that leaves
# the other mods out, a Title mod that embeds the framework, a script an update renamed at the
# start, a mod that calls a name the framework no longer has, and mods extracted into Patch/Patch
# and into a release folder's Patch inside Patch.

require_relative "mods_loader_support"
require_relative "tree_support"

# The mods of the first game, each script's path in Patch and its code.
MODS = {
  "Core.rb" => <<-RUBY,
    $order << "Core"
    module Core
      MOD_TAG = :framework
    end
  RUBY
  "Menu.rb" => <<-RUBY,
    module Menu
      MOD_TAG = :title
    end
    $order << "Menu"
    $menu_folder = Mod_Framework::Mods.folder
    Mod_Framework::Mods.title_command("Menu") do |_window|
      $part = Mod_Framework::Mods.load_part("Parts/heavy.rbx")
      $part_again = Mod_Framework::Mods.load_part("Parts/heavy.rbx")
    end
    Mod_Framework::Mods.on_enter("Menu") { $order << "Menu entered"; $later_folder = Mod_Framework::Mods.folder }
  RUBY
  "Menu/Parts/heavy.rbx" => <<-RUBY,
    $order << "Menu part"
  RUBY
  "Broken.rb" => <<-RUBY,
    raise "broken on purpose"
  RUBY
  "Hero.rb" => <<-RUBY,
    $order << "Hero"
    $hero_file = __FILE__
    class Scene_Title
      alias hero_command_new_game command_new_game
      def command_new_game; $hero_chosen = true; hero_command_new_game; end
    end
  RUBY
  "Hero/hero_data.rb" => <<-RUBY,
    $order << "Hero data"
  RUBY
  "Level_Cap.rb" => <<-RUBY
    $order << "Level_Cap"
    class << SceneManager
      alias level_cap_run run
      def run; $level_cap_set_up += 1; level_cap_run; end
    end
    class << DataManager
      alias level_cap_load_normal_database load_normal_database
      def load_normal_database; level_cap_load_normal_database; $level_cap_notes = true; end
    end
  RUBY
}

# The order of the first game's mods.
MODS_INI = "Core=on\nMenu=on\nBroken=on\nHero=on\nLevel_Cap=on\n"

# A script loaded once the game runs, outside the framework's loading, that wraps SceneManager.run
# and the database's read as Level_Cap does.
LATE_SCRIPT = <<-RUBY
  $late_set_up = 0
  class << SceneManager
    alias late_run run
    def run; $late_set_up += 1; late_run; end
  end
  class << DataManager
    alias late_load_normal_database load_normal_database
    def load_normal_database; late_load_normal_database; $late_notes = true; end
  end
RUBY

# A game session: the boot holds the mods back, the title loads the Framework and Title mods, a
# Title mod's command loads its part, New Game loads the rest through the traps of a late load, and
# a script loaded late afterwards goes through the same traps.
in_game_folder do
  boot_with_mods(MODS, MODS_INI)
  mods = Mod_Framework::Mods
  check("while the game's loader runs every mod is held back in its order", [$order, mods::Hold.held.first(2)], [[], %w[Patch/Broken.rb Patch/Core.rb]])
  first_read = nil
  $scenes = lambda do
    DataManager.load_database
    first_read = [$data_actors, $data_armors, $data_armors.list, $data_actors.compact]
    title = Window_TitleCommand.new
    title.call_handler(:mods_menu_menu)
    check("a Title mod's command loads its part once", [$part, $part_again], [true, false])
    $order << "New Game"
    Scene_Title.new.command_new_game
    $runs_after = Mod_Framework::Run.runs
  end
  SceneManager.run
  check("New Game runs the on_enter blocks, then loads the Regular mods with the scripts in their folders", $order,
        ["Core", "Menu", "Menu part", "New Game", "Menu entered", "Hero", "Hero data", "Level_Cap"])
  check("a failing mod is named with why while the others go on", [mods.failed["Broken"].include?("Patch/Broken.rb: RuntimeError: broken on purpose"), mods.loaded],
        [true, %w[Core Menu Hero Level_Cap]])
  check("a wrapper of SceneManager.run sets up once without counting as a run", [$level_cap_set_up, $runs_after], [1, 1])
  check("the database is read again once for a mod that wrapped load_normal_database", [$database_reads, $level_cap_notes], [2, true])
  actors, armors, armor_list, copied = first_read
  check("the first read's lists, its armors' wrapper and a copy of its actors, still held, read the new read's entries, so the old content is let go",
        [actors[1].name, armors.list[1].name, armor_list[1].name, copied[0].name, actors.equal?($data_actors), armors.equal?($data_armors)],
        ["Luka of read 2", "Robe of read 2", "Robe of read 2", "Luka of read 2", false, false])
  check("a skill every read adds stays as it is, also where another skill took its place", [$data_skills[3].equal?(REVIVE), REVIVE.name], [true, "Revive"])
  check("New Game runs again for a mod that wrapped it while the game is set up once", [$hero_chosen, $new_games], [true, 1])
  ran = false
  mods.on_enter("late") { ran = true }
  check("once entered an on_enter block runs at once and entering again does nothing", [ran, mods.enter("again")], [true, false])
  run = SceneManager.singleton_class.instance_method(:run)
  reads = $database_reads
  value = mods.load_late("a server's battle") { eval(LATE_SCRIPT, TOPLEVEL_BINDING, "Late.rb"); 1 }
  check("a script loaded late sets its SceneManager.run wrapper up once, the database is read again for its wrap, and the real run is back",
        [$late_set_up, $database_reads - reads, $late_notes, SceneManager.singleton_class.instance_method(:run) == run, value], [1, 1, true, true, 1])
end

# Under the Russian translation's loader a folder mod, a folder of scripts in Patch with no script
# of its name, loads its scripts sorted.
in_game_folder do
  boot_with_mods({ "Texts/b.rb" => "$order << 'Texts b'\n", "Texts/a/a.rb" => "$order << 'Texts a'\n", "Hero.rb" => "$order << 'Hero'\n" }, "", :russian)
  $scenes = lambda { Scene_Title.new.command_new_game }
  SceneManager.run
  check("a folder mod loads its scripts sorted by path", $order, ["Hero", "Texts a", "Texts b"])
end

# A Framework mod, a Title mod that tells its title part from the rest, a Title mod that does not,
# and a Regular mod.
TITLE_MODS = {
  "Core.rb" => "$order << 'Core'\nmodule Title_Core\n  MOD_TAG = :framework\nend\n",
  "Menu.rb" => <<-RUBY,
    $order << "Menu title part"
    Mod_Framework::Mods.on_enter("Menu") { $order << "Menu rest" }
    $told = []
    Mod_Framework::Mods.on_entered("Menu") { |entered| $told << [entered, $order.include?("Plain")] }
    module Title_Menu
      MOD_TAG = :title
    end
  RUBY
  "Whole.rb" => "$order << 'Whole'\nMod_Framework::Mods.on_enter('Whole') { } if $whole_waits\nmodule Whole\n  MOD_TAG = :title\nend\n",
  "Plain.rb" => "$order << 'Plain'\n"
}

# A world that leaves the other mods out, then New Game at the title that came back, and the title
# once more.
in_game_folder do
  boot_with_mods(TITLE_MODS, "Core=on\nMenu=on\nWhole=on\nPlain=on\n")
  mods = Mod_Framework::Mods
  $scenes = lambda do
    mods.enter("a world without mods", :only => [])
    check("a world without mods loads neither a Title mod's rest nor a Regular mod", $order, ["Core", "Menu title part", "Whole"])
    check("a Title mod left out of the world is told that the player is in the game", $told, [[true, false]])
    Scene_Title.new.post_start
    Scene_Title.new.command_new_game
    Scene_Title.new.post_start
    $back_at_title = [mods.entered?, mods.running?("Plain"), mods.restart_lines([{ "name" => "Plain", "title" => "Plain", "on" => false }])]
    Scene_Title.new.command_new_game
  end
  SceneManager.run
  check("New Game at the title that came back loads the rest the world left out", $order, ["Core", "Menu title part", "Whole", "Menu rest", "Plain"])
  check("and the title and New Game are told each time, New Game before its mods load", $told[1, 2], [[false, false], [true, false]])
  check("at the next title the mods keep running, one turned off waits for the restart, and New Game loads none twice",
        [$back_at_title, $order.size, mods.entered?], [[false, true, ["Plain runs until the game starts again."]], 5, true])
end

# A Title mod that embeds the framework and boots it, between Alpha and Zed.
EMBEDDING = <<-RUBY
  $order << "Online"
  eval(File.read("Patch/Online/Mod_Framework/boot.rbx", encoding: "BOM|UTF-8"), TOPLEVEL_BINDING, "Patch/Online/Mod_Framework/boot.rbx") unless defined?(Mod_Framework)
  module Online
    MOD_TAG = :title
  end
RUBY

# A Title mod that embeds the framework boots it once, the mod before it runs once and the mod
# after it waits.
in_game_folder do
  put_mods({ "Alpha.rb" => "$order << 'Alpha'\n", "Online.rb" => EMBEDDING, "Zed.rb" => "$order << 'Zed'\n" }, "Online=on\n")
  install_copy("Patch/Online/Mod_Framework", "0.1.0", :real => true, :dll => false)
  run_patch_loader
  SceneManager.run
  check("a Title mod that embeds the framework runs once, as does the mod before it, and the mod after waits", [$order, $patch_errors], [%w[Alpha Online], []])
end

# An update that renames its script waited for Restart now; the stub moves it in after the game's
# loader listed the folder, so the loader never reads the new script and New Game loads it.
in_game_folder do
  put_mods({ "Rarity.rb" => "$order << 'Rarity 1.0'\n" }, "Rarity=on Regular\n")
  install_stub
  install_copy(STANDALONE, "0.1.0", :real => true, :dll => false)
  put_waiting(["mod\tRarity\t1.1", "file\t0\tPatch/0_Rarity.rb", "remove\tPatch/Rarity.rb"], "0" => "$order << 'Rarity 1.1'\n")
  run_patch_loader
  $scenes = lambda { Scene_Title.new.command_new_game }
  SceneManager.run
  check("a script renamed by an update moved in at the start loads at New Game, not as one the game's loader ran",
        [$order, Mod_Framework::Mods.loaded, $patch_errors], [["Rarity 1.1"], ["0_Rarity"], []])
end

# A mod that calls the old UI stops at the NameError with the DLL running: it loads nothing, the
# others go on, and the next scene names it in a message.
in_game_folder do
  put_mods({ "Old_Ui.rb" => "Mod_Framework::UI::Window.new\n$order << 'Old UI'\n", "Hero.rb" => "$order << 'Hero'\n" }, "Old_Ui=on Regular\nHero=on Regular\n")
  Object.class_eval("module SceneManager; def self.scene; $scene_now; end; end")
  $scene_now = :map
  $dll = tree_dll(FakeTree.new)
  install_stub
  install_copy(STANDALONE, "0.1.0", :real => true)
  run_patch_loader
  $scenes = lambda do
    Scene_Title.new.command_new_game
    Scene_Base.new.post_start
    frame
  end
  SceneManager.run
  notice = Mod_Framework::UI::Engine::Placement.find("#message_box_text")
  check("a mod that calls the old UI loads nothing, its NameError is kept with its file and line, and a message names it",
        [$order, Mod_Framework::Mods.loaded, Mod_Framework::Mods.failed_last("Old_Ui").start_with?("Patch/Old_Ui.rb: NameError:"), notice && notice.text],
        [["Hero"], ["Hero"], true, "Old_Ui did not load."])
end

# Without the DLL each mod loads at the stage its code states, a folder mod's from its scripts, and a
# mod that states none, only in a comment, or a tag of no name as Regular, whatever Mods.ini says.
in_game_folder do
  boot_with_mods({ "Plain.rb" => "# MOD_TAG = :title, but only in a comment\n", "Odd.rb" => "module Odd\n  MOD_TAG = :sometimes\nend\n",
                   "Rarity.rb" => "module Rarity\n  MOD_TAG = \"Data\" # loads after the Regular mods\nend\n",
                   "Texts/a.rb" => "module Texts\n  MOD_TAG = :title\nend\n" }, "Plain=on Title\n")
  check("without the DLL each mod takes the tag its code states, else Regular",
        Mod_Framework::Mods.plan_from_ini["load"].map { |name, tag| [name, tag] }, [%w[Texts Title], %w[Plain Regular], %w[Odd Regular], %w[Rarity Data]])
end

# A mod extracted into Patch instead of the game folder sits in Patch/Patch, or in the Patch of a
# release folder there: no script of either loads or makes a mod, each is logged with its path, and
# the next scene names both folders in a message.
in_game_folder do
  put_mods({ "Patch/Hero.rb" => "$order << 'Hero'\n", "MGQ-Online-0.7/Patch/Online.rb" => "$order << 'Online'\n" }, "")
  Object.class_eval("module SceneManager; def self.scene; $scene_now; end; end")
  $scene_now = :map
  $logged = []
  $dll = tree_dll(FakeTree.new)
  install_stub
  install_copy(STANDALONE, "0.1.0", :real => true)
  run_patch_loader
  $scenes = lambda do
    Scene_Base.new.post_start
    frame
  end
  SceneManager.run
  notice = Mod_Framework::UI::Engine::Placement.find("#message_box_text")
  check("a script in Patch/Patch does not load, is logged with its path, and a message names the folder",
        [$order, $logged.any? { |line| line.include?("Patch/Patch/Hero.rb lies in a Patch folder inside Patch") }, notice && notice.text],
        [[], true, "Some files are in Patch\\MGQ-Online-0.7\\Patch, Patch\\Patch and do not load. Extract mod and framework zips into the game folder, the one with Game.exe."])
  check("a release folder whose scripts lie only in its own Patch folder is no mod", Mod_Framework::Mods.plan_from_ini["load"], [])
end

# The DLL removed the released old script of a mod that is part of the framework now and kept a
# changed copy of another: the next scene names the removed one in a message, the kept one in none.
in_game_folder do
  put_mods({}, "")
  Object.class_eval("module SceneManager; def self.scene; $scene_now; end; end")
  $scene_now = :map
  $dll = tree_dll(FakeTree.new)
  $dll.answer("mods.plan") do |_request|
    { "load" => [], "warnings" => [], "folded" => [["Patch/Equipment_Window.rb", true, "1.6.1.1"], ["Patch/Old_Gear.rb", false, ""]] }
  end
  install_stub
  install_copy(STANDALONE, "0.1.0", :real => true)
  run_patch_loader
  $scenes = lambda do
    Scene_Base.new.post_start
    frame
  end
  SceneManager.run
  notice = Mod_Framework::UI::Engine::Placement.find("#message_box_text")
  check("an old script removed because its mod is part of the framework now is named in a message, a changed copy kept in none",
        notice && notice.text, "The Equipment Window is part of the Mod Framework now, so its old copy Patch\\Equipment_Window.rb was removed.")
end

# Marshal.dump as it is before a session hooks it, which every session of this process starts from.
PLAIN_DUMP = Marshal.method(:dump)

# Plays a game session of a game with common events: the title, whose frames pack, New Game and the
# first map.
#
# @param stamp [String] What tells the mods and their scripts apart, as the DLL gives it.
# @param wraps [Boolean] Whether the mod wraps the read of the database, so entering reads it again.
# @return [Array] Whether the title packed the common event, whether it is packed as the player
#   plays, how often the database was read, and why, as the log tells.
def packing_session(stamp, wraps)
  $logged = []
  put_mods({ "Level_Cap.rb" => wraps ? MODS["Level_Cap.rb"] : "" }, "")
  Object.send(:remove_const, :Scene_Map) if defined?(Scene_Map)
  RPG.send(:remove_const, :CommonEvent) if defined?(RPG::CommonEvent)
  Marshal.define_singleton_method(:dump, PLAIN_DUMP)
  Object.class_eval <<-RUBY
    module RPG; class CommonEvent; attr_accessor :list, :trigger; def initialize; @trigger = 0; @list = ["Hello"]; end; def autorun?; false; end; end; end
    class Scene_Base; def main; end; end
    class Scene_Map < Scene_Base; end
    class << DataManager
      alias load_other_data load_normal_database
      def load_normal_database; load_other_data; $data_common_events = [nil, RPG::CommonEvent.new]; end
    end
  RUBY
  $dll = tree_dll(FakeTree.new)
  $dll.answer("mods.plan") { |_request| { "load" => [["Level_Cap", "Regular", "Patch", "1.0"]], "warnings" => [], "stamp" => stamp } }
  install_stub
  install_copy(STANDALONE, "0.1.0", :real => true)
  run_patch_loader
  packed = lambda { $data_common_events[1].instance_variable_get(:@list).is_a?(String) }
  on_title = nil
  $scenes = lambda do
    DataManager.load_database
    Scene_Title.new.main
    Scene_Title.new.post_start
    10.times { Graphics.update }
    on_title = packed.call
    Scene_Title.new.command_new_game
    Scene_Map.new.main
    Graphics.update
  end
  SceneManager.run
  why = $logged.map { |line| line[/packing: (packs|leaves) the \d+ common events .*, since (.*)\z/, 2] }.compact.first
  [on_title, packed.call, $database_reads, why]
end

# The common events pack once: the title leaves them out where the last entry with the same mods
# read the database again, and packs them as before for other mods and after a wrong guess.
in_game_folder do
  $files = {}
  sessions = [["one", true], ["one", true], ["one", false], ["one", false], ["two", false]].map { |stamp, wraps| packing_session(stamp, wraps) }
  check("the title packs the common events while no entry is remembered, and leaves them out once the last entry read the database again",
        sessions[0, 2], [[true, true, 2, "no entry with these mods is remembered"], [false, true, 2, "the last entry with these mods read the database again"]])
  check("common events left out of a read the entry kept after all are packed as play begins, and the title packs them the next time",
        sessions[2, 2], [[false, true, 1, "the last entry with these mods read the database again"], [true, true, 1, "the last entry with these mods kept the database as read"]])
  check("what an entry with other mods did counts for nothing", sessions[4], [true, true, 1, "no entry with these mods is remembered"])
end
