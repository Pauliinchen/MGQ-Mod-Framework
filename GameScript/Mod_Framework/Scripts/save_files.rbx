#----------------------------------------------------------------
#  save_files.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Keeps a save whole when saving fails: whatever the game's save writers write goes into its
  # file for tries, is checked, and only then takes the place of the save from before. A game that
  # runs out of memory while it saves goes on, as after any save that failed.
  module SaveFiles
    # The game's save writers, each with whether its file is forced onto the drive before it takes
    # its place; the system save has two files by turns and is written at every scene change, where
    # the wait would show.
    WRITERS = {
      :save_game_without_rescue => true,
      :auto_save_game_without_rescue => true,
      :save_game_backup_without_rescue => true,
      :save_system_without_rescue => false,
      :save_system_backup_without_rescue => false
    }

    # The writer of the copy the game makes of a save once that is written.
    BACKUP = :save_game_backup_without_rescue

    # What the player reads by why a save failed.
    TEXTS = {
      :memory => "The game could not be saved, because it ran out of memory.\n\nYour save from before is unchanged. Please save again. If it keeps failing, the game needs a restart.",
      :drive => "The game could not be saved, because its file could not be written:\n%s\n\nYour save from before is unchanged. Please check that the drive has room, then save again."
    }

    # What the player reads by why a save's backup failed, the save itself written.
    BACKUP_TEXTS = {
      :memory => "The game was saved, but its backup could not be written, because the game ran out of memory.\n\nYour save is fine. If this keeps happening, the game needs a restart.",
      :drive => "The game was saved, but its backup could not be written:\n%s\n\nYour save is fine. Please check that the drive has room."
    }

    # What a file's name ends in until it takes its place, where the game has no file for tries for it.
    NEW = ".new"

    # Raised in place of an error the game's save does not catch, so it fails as any other.
    class NotSaved < StandardError; end

    # The writer that runs now, nil for none.
    @writer = nil

    # The text for the player of the save that failed last, until it is told.
    @failure = nil

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "save files"

    # Tells whether a save writer runs now.
    #
    # @return [Boolean] Whether one does.
    def self.writing?
      !@writer.nil?
    end

    # Runs a save writer, once more after freeing memory where it ran out.
    #
    # @param writer [Symbol] The writer.
    # @param original [Hooks::Original] Runs it.
    # @return [Object] What it answered.
    def self.write(writer, original)
      outer = @writer
      @writer = writer
      @failure = nil
      tried = false
      begin
        original.call
      rescue NoMemoryError => e
        raise not_saved(writer, e) if tried

        tried = true
        log("#{writer} ran out of memory; freeing some and trying once more")
        CrashGuard.free_memory
        retry
      rescue SystemStackError => e
        raise not_saved(writer, e)
      rescue SystemCallError, IOError => e
        @failure = format(texts(writer)[:drive], e.message)
        raise
      end
    ensure
      @writer = outer
    end

    # Makes the error of a save without the memory for it, and its text for the player.
    #
    # @param writer [Symbol] The writer.
    # @param error [Exception] What it raised.
    # @return [NotSaved] The error.
    def self.not_saved(writer, error)
      @failure = texts(writer)[:memory]
      log("#{writer} gave up: #{Logging.failure(error)}")
      NotSaved.new(error.message)
    end
    private_class_method :not_saved

    # Tells what the player reads as a writer fails.
    #
    # @param writer [Symbol] The writer.
    # @return [Hash{Symbol => String}] The text by why it failed.
    def self.texts(writer)
      writer == BACKUP ? BACKUP_TEXTS : TEXTS
    end
    private_class_method :texts

    # Opens a save file for a writer, its block's data checked as written before the file takes its
    # place; any other file opens as before.
    #
    # @remarks The game's Ruby tells nothing of a write that failed, such as on a full drive, unless
    #   the file is flushed, and the game would put the cut file in the save's place.
    # @param args [Array] The arguments of File.open.
    # @param original [Hooks::Original] Opens the file.
    # @return [Object] What the block answered.
    def self.open(args, original)
      path = args[0].to_s
      tries = ::DataManager.make_temp_filename
      return original.call unless original.block && args[1].to_s.start_with?("w") && File.extname(path) == File.extname(tries)

      # The game moves its file for tries itself; any other file may be written while that one is open.
      return write_whole(path, args, original.block) if path == tries

      beside = path + NEW
      begin
        answer = write_whole(beside, args, original.block)
        File.rename(beside, path)
        answer
      rescue Exception
        discard { File.delete(beside) if File.exist?(beside) }
        raise
      end
    end

    # Writes a file and checks that all of it was written.
    #
    # @param path [String] The file.
    # @param args [Array] The arguments of File.open.
    # @param block [Proc] Writes into the file.
    # @return [Object] What the block answered.
    def self.write_whole(path, args, block)
      file = File.new(path, *args[1..-1])
      begin
        answer = block.call(file)
        file.flush
        file.fsync if WRITERS[@writer]
        answer
      ensure
        file.close unless file.closed?
      end
    end
    private_class_method :write_whole

    # Removes the file of a save that failed; one another program holds open stays, and the next
    # save writes over it.
    #
    # @yield Deletes the file.
    def self.discard
      yield
    rescue SystemCallError => e
      log("the file of the failed save stays: #{Logging.failure(e)}")
    end

    # Tells the player that the save failed for want of memory or by the drive; the game tells any
    # other cause itself, with the part of the save it lies in.
    #
    # @param kind [String] Which save, as the game names it.
    # @param original [Hooks::Original] Shows the game's own message.
    def self.failed(kind, original)
      text = @failure
      @failure = nil
      return original.call unless text

      log("told the player that the save (#{kind}) failed: #{text.inspect}")
      msgbox(text)
    end

    # Hooks the game's save writers, the files they open, the end of a failed save's file and the
    # message of it once the game runs, every plugin loaded.
    def self.install
      manager = defined?(::DataManager) ? ::DataManager.singleton_class : nil
      return log("the game has no file for tries, so its saves are written as it writes them") unless manager && manager.method_defined?(:make_temp_filename)

      WRITERS.each_key do |writer|
        next unless manager.method_defined?(writer)

        Hooks.around(manager, writer, LOG_TAG) { |_manager, _args, original| Mod_Framework::SaveFiles.write(writer, original) }
      end
      Hooks.around(::File.singleton_class, :open, LOG_TAG, nil, :guard => "Mod_Framework::SaveFiles.writing?") do |_file, args, original|
        Mod_Framework::SaveFiles.open(args, original)
      end
      if manager.method_defined?(:delete_temp_file)
        Hooks.around(manager, :delete_temp_file, LOG_TAG) { |_manager, _args, original| Mod_Framework::SaveFiles.discard { original.call } }
      end
      return unless manager.method_defined?(:process_save_failure1)

      Hooks.around(manager, :process_save_failure1, LOG_TAG) { |_manager, args, original| Mod_Framework::SaveFiles.failed(args[0], original) }
    end

    Run.on_start(LOG_TAG) { Mod_Framework::SaveFiles.install }
  end
end
