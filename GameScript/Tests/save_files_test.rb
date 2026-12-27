#----------------------------------------------------------------
#  save_files_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

# Covers save_files.rbx in a booted game whose DataManager writes, moves and gives up saves as the
# game's does: a save on a full drive leaves the save from before and tells the player, one that
# runs out of memory is written at the second try or given up the same way, a value no save can
# hold keeps the game's own message, a backup that fails is told as one, a file for tries another
# program holds open ends the save only, a file a mod writes during a save gets its own place, and the
# backup of the system save, which the game writes straight into its file, survives a full drive too.
# The game's own Ruby tells of a failed write only as its file is flushed; the game test
# 137_safe_saves.rb fails real writes there.

require_relative "tree_support"

# The game's save writers and its message of a failed save.
GAME = <<-RUBY
  module DataManager
    class << self
      attr_accessor :contents
      def make_temp_filename; "Save/SaveTemp.rvdata2"; end
      def make_filename(index); format("Save/Save%02d.rvdata2", index + 1); end
      def system_backup_filename; "Save/SystemSaveBackup.rvdata2"; end
      def make_save_contents; contents.respond_to?(:call) ? contents.call : contents; end
      def save_game(index)
        save_game_without_rescue(index)
        begin
          save_game_backup_without_rescue
        rescue StandardError
          process_save_failure1("backup")
        end
        true
      rescue StandardError
        process_save_failure1("normal")
        delete_temp_file
        false
      end
      def delete_temp_file
        File.delete(make_temp_filename) if File.exist?(make_temp_filename)
      end
      def save_game_backup_without_rescue
        File.open(make_temp_filename, "wb") { |file| Marshal.dump(make_save_contents, file) }
        File.rename(make_temp_filename, "Save/SaveBackup.rvdata2")
        true
      end
      def save_game_without_rescue(index)
        File.open(make_temp_filename, "wb") { |file| Marshal.dump(make_save_contents, file) }
        File.rename(make_temp_filename, make_filename(index))
        true
      end
      def save_system_backup_without_rescue
        File.open(system_backup_filename, "wb") { |file| Marshal.dump(make_save_contents, file) }
        true
      end
      def process_save_failure1(kind); $told << "the game's own message (\#{kind})"; end
    end
  end
RUBY

# A drive without room while $full: a flush of a file tells it.
module FullDrive
  # Writes what the file holds back, or fails on the full drive.
  def flush
    raise Errno::ENOSPC if $full

    super
  end
end
File.send(:prepend, FullDrive)

# Reads what a save file holds.
#
# @param name [String] Its name in the Save folder.
# @return [Object] The value.
def held(name)
  File.open("Save/#{name}", "rb") { |file| Marshal.load(file) }
end

in_game_folder do
  game = lambda do
    Object.send(:remove_const, :DataManager) if Object.const_defined?(:DataManager)
    Object.class_eval(GAME)
  end
  Dir.mkdir("Save")
  $told = []
  boot_tree(tree_dll(FakeTree.new), :game => game) do
    files = Mod_Framework::SaveFiles
    files.define_singleton_method(:msgbox) { |text| $told << text }
    DataManager.contents = "first"
    written = ["Save01.rvdata2", "SaveBackup.rvdata2"]
    check("a save is written into its file and its backup alone", [DataManager.save_game(0), held("Save01.rvdata2"), Dir.children("Save").sort], [true, "first", written])

    DataManager.contents = "second"
    $full = true
    check("a save on a full drive fails and leaves the one from before", [DataManager.save_game(0), held("Save01.rvdata2"), Dir.children("Save").sort],
          [false, "first", written])
    check("the player reads why, and that the save from before is unchanged", [$told.size, $told[0][/No space left on device/], $told[0][/unchanged/]],
          [1, "No space left on device", "unchanged"])
    $full = false

    tries = 0
    DataManager.contents = lambda { (tries += 1) == 1 ? raise(NoMemoryError, "failed to allocate memory") : "third" }
    check("a save that ran out of memory is written at the second try", [DataManager.save_game(0), held("Save01.rvdata2"), tries], [true, "third", 3])

    $told.clear
    tries = 0
    DataManager.contents = lambda { (tries += 1) == 1 ? "fourth" : raise(NoMemoryError, "failed to allocate memory") }
    check("a backup that runs out of memory is told as one, the save written",
          [DataManager.save_game(0), held("Save01.rvdata2"), held("SaveBackup.rvdata2"), $told.map { |text| text[/\AThe game was saved, but its backup/] }],
          [true, "fourth", "third", ["The game was saved, but its backup"]])

    $told.clear
    DataManager.contents = lambda { raise NoMemoryError, "failed to allocate memory" }
    check("one that runs out again is given up, the save from before stays and the player reads it",
          [DataManager.save_game(0), held("Save01.rvdata2"), $told.map { |text| text[/unchanged/] }], [false, "fourth", ["unchanged"]])

    $told.clear
    holder = nil
    DataManager.contents = lambda { holder = File.new(DataManager.make_temp_filename, "rb"); "held" }
    check("a file for tries another program holds open fails the save alone", [DataManager.save_game(0), held("Save01.rvdata2"), $told.size], [false, "fourth", 1])
    holder.close

    DataManager.contents = lambda { File.open("Save/Side.rvdata2", "wb") { |file| Marshal.dump("side", file) }; "fifth" }
    check("a file a mod writes during a save gets its own place", [DataManager.save_game(0), held("Save01.rvdata2"), held("Side.rvdata2"), Dir.children("Save").sort],
          [true, "fifth", "side", written + ["Side.rvdata2"]])

    $told.clear
    DataManager.contents = lambda {}
    DataManager.contents = [DataManager.contents]
    check("a value no save can hold keeps the game's own message", [DataManager.save_game(0), held("Save01.rvdata2"), $told], [false, "fifth", ["the game's own message (normal)"]])

    DataManager.contents = "system"
    DataManager.save_system_backup_without_rescue
    DataManager.contents = "newer"
    $full = true
    failed = begin
      DataManager.save_system_backup_without_rescue
    rescue SystemCallError => e
      e.class
    end
    $full = false
    check("the system save's backup survives a full drive", [failed, held("SystemSaveBackup.rvdata2")], [Errno::ENOSPC, "system"])

    $full = true
    File.open("Save/notes.rvdata2", "wb") { |file| file.write("x") }
    $full = false
    check("a file opened outside a save is left to its writer", File.size("Save/notes.rvdata2"), 1)
  end
end
