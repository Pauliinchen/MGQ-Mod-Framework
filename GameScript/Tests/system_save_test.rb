#----------------------------------------------------------------
#  system_save_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Created
#
#----------------------------------------------------------------

# Covers system_save.rbx in a booted game: scene changes write the system save into its two files
# by turns, as the game does, while only the first reads the files' save counts; a file another
# writer changed is read again, and the newest file still loads.

require_relative "tree_support"

# The game's system save of two files (script 231 and DataManager of script 146), counting each
# real read of the files' counts in $reads.
GAME = <<-RUBY
  module SaveSystemData
    def self.filename_set; ["Save/SystemSave.rvdata2", "Save/SystemSave2.rvdata2"]; end
    def self.load_filename; filename_with_save_count.max_by { |name_count| name_count[1] }[0]; end
    def self.save_filename; filename_with_save_count.min_by { |name_count| name_count[1] }[0]; end
    def self.filename_with_save_count
      $reads += 1
      name = filename_set
      count = []
      for i in 0..1
        begin
          File.open(name[i], "rb") { |file| count[i] = Marshal.load(file)[:system_save_count] }
        rescue
        end
        count[i] ||= -1
      end
      name.zip(count)
    end
  end
  module DataManager
    def self.save_system
      @system_save_count += 1
      save_system_without_rescue
    end
    def self.save_system_without_rescue
      File.open("Save/SaveTemp.rvdata2", "wb") { |file| Marshal.dump({ :system_save_count => @system_save_count }, file) }
      File.rename("Save/SaveTemp.rvdata2", SaveSystemData.save_filename)
      true
    end
  end
RUBY

# Tells the save count each file holds.
#
# @return [Array<Integer>] The counts.
def counts_on_disk
  ["Save/SystemSave.rvdata2", "Save/SystemSave2.rvdata2"].map { |name| File.open(name, "rb") { |file| Marshal.load(file)[:system_save_count] } }
end

in_game_folder do
  game = lambda do
    [:SaveSystemData, :DataManager].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
    Object.class_eval(GAME)
  end
  Dir.mkdir("Save")
  File.open("Save/SystemSave.rvdata2", "wb") { |file| Marshal.dump({ :system_save_count => 5 }, file) }
  File.open("Save/SystemSave2.rvdata2", "wb") { |file| Marshal.dump({ :system_save_count => 6 }, file) }
  $reads = 0
  boot_tree(tree_dll(FakeTree.new), :game => game) do
    DataManager.instance_variable_set(:@system_save_count, 6)
    4.times { DataManager.save_system }
    check("four scene changes write the two files by turns, the older each time, reading the counts only at the first",
          [counts_on_disk, $reads], [[9, 10], 1])

    File.open("Save/SystemSave2.rvdata2", "wb") { |file| Marshal.dump({ :system_save_count => 50, :written_by => "another writer" }, file) }
    DataManager.save_system
    check("a file another writer changed is read again, so the next scene change writes the other file, and the newest loads",
          [counts_on_disk, $reads, SaveSystemData.load_filename], [[11, 50], 2, "Save/SystemSave2.rvdata2"])
  end
end
