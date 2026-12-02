#----------------------------------------------------------------
#  system_save.rbx
#
#  Changelog:
#      Paulinchen  2026-12-02: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The game's system save, which it writes at every scene change into the one of its two files
  # with the lower save count: the counts are kept after the first read and after each write, so a
  # scene change writes without loading both files whole to read one number each.
  module SystemSave
    # Each file's save count by its path, with the file's size and time as the count was taken,
    # so a file another writer changed is read again.
    @counts = {}

    # The file the game's writer picked, until it wrote it.
    @target = nil

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "system save"

    # Answers the game's files with their save counts: the counts kept while no file changed since,
    # else the game's own read of them, whose counts are kept.
    #
    # @param original [Hooks::Original] Reads the files.
    # @return [Array<Array>] Each file's path and save count, -1 for a file that does not load.
    def self.counts(original)
      names = ::SaveSystemData.filename_set
      stamps = names.map { |name| stamp(name) }
      kept = names.each_with_index.map { |name, index| @counts[name] && @counts[name][0] == stamps[index] ? @counts[name][1] : nil }
      return names.zip(kept) unless kept.include?(nil)

      read = original.call
      read.each_with_index { |(name, count), index| @counts[name] = [stamps[index], count] }
      log("read the save counts of the system save's files: #{read.map { |name, count| "#{name} #{count}" }.join(', ')}")
      read
    end

    # Notes the file the game's writer picked.
    #
    # @param name [String] Its path.
    # @return [String] The path.
    def self.picked(name)
      @target = name
    end

    # Keeps the count of the file the game's writer just wrote, the game's count of system saves.
    def self.written
      name = @target
      @target = nil
      @counts[name] = [stamp(name), ::DataManager.instance_variable_get(:@system_save_count)] if name
    end

    # Tells a file's size and time, which change once anyone writes it.
    #
    # @param name [String] Its path.
    # @return [Array, nil] Its size and time, nil while it does not exist.
    def self.stamp(name)
      stat = File.stat(name)
      [stat.size, stat.mtime]
    rescue SystemCallError
      nil
    end
    private_class_method :stamp

    # Hooks the game's read of the counts, its pick of the file and its writer once the game runs,
    # every plugin loaded.
    def self.install
      manager = defined?(::DataManager) ? ::DataManager.singleton_class : nil
      files = defined?(::SaveSystemData) ? ::SaveSystemData.singleton_class : nil
      unless files && manager && [:filename_set, :filename_with_save_count, :save_filename].all? { |name| files.method_defined?(name) } &&
             manager.method_defined?(:save_system_without_rescue)
        return log("the game has no system save of two files, so its counts are read as the game reads them")
      end

      Hooks.around(files, :filename_with_save_count, LOG_TAG) { |_files, _args, original| Mod_Framework::SystemSave.counts(original) }
      Hooks.around(files, :save_filename, LOG_TAG) { |_files, _args, original| Mod_Framework::SystemSave.picked(original.call) }
      Hooks.after(manager, :save_system_without_rescue, LOG_TAG) { Mod_Framework::SystemSave.written }
    end

    Run.on_start(LOG_TAG) { Mod_Framework::SystemSave.install }
  end
end
