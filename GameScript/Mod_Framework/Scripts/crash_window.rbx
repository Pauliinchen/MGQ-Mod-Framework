#----------------------------------------------------------------
#  crash_window.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The window of an error that closes the game, in place of the one the game's rgss_main shows: it
  # says in plain words what happened, which mod the trace points at and where the full report lies.
  #
  # No frame is drawn from the error on, as the game's own window does first: whatever failed in a
  # frame, such as a picture without room in the memory, fails there again and ends the game without
  # a word. Every step before the window may fail; the window shows all the same.
  module CrashGuard
    # The window's title.
    WINDOW_TITLE = "MGQ Paradox"

    # The sounds the game's window stops.
    SOUNDS = [:bgm_stop, :bgs_stop, :me_stop, :se_stop]

    # The topic that starts the DLL's watch for errors of the game's own program, see CrashTopics.cs.
    WATCH_TOPIC = "crash.watch"

    # The topic that hands over the versions its report lists.
    ABOUT_TOPIC = "crash.about"

    # Whether an error closes the game, after which nothing draws a frame.
    @ends = false

    # Follows the game's error window as the framework loads, so an error of the framework's boot
    # shows plain words too.
    def self.follow_error_window
      return unless defined?(::MessageBox) && ::MessageBox.respond_to?(:fatalerror)

      Hooks.around(::MessageBox.singleton_class, :fatalerror, TAG) { |_box, args, original| Mod_Framework::CrashGuard.show_window(args[0], original) }
      Hooks.around(::Graphics.singleton_class, :safe_update, TAG) { |_graphics, _args, original| Mod_Framework::CrashGuard.ends? ? nil : original.call } if ::Graphics.respond_to?(:safe_update)
      return unless defined?(::ErrorLogWriter) && ::ErrorLogWriter.respond_to?(:write)

      # A rescue that failed wrote the error already, as it began.
      Hooks.around(::ErrorLogWriter.singleton_class, :write, TAG) { |_writer, args, original| args[0].equal?(Mod_Framework::CrashGuard.written) ? nil : original.call }
    end

    # Has the DLL watch for errors of the game's own program, such as in the engine or a graphics
    # driver, which no script can catch: it writes a crash report and shows a window before the game
    # closes, in the words handed over here.
    def self.watch_program
      quietly("starting the watch of the game's own program") do
        Mod_Framework.bridge.call(WATCH_TOPIC, "folder" => "#{Log::FOLDER}/#{Log::CRASHES}", "report_title" => Report::TITLE, "title" => WINDOW_TITLE,
                                               "closes" => TEXTS[:closes_program], "came_in" => TEXTS[:came_in],
                                               "little_memory" => TEXTS[:little_memory], "report" => TEXTS[:report])
        Run.on_start(LOG_TAG) { Mod_Framework.bridge.call(ABOUT_TOPIC, "#{Versions.new.lines(true).join("\r\n")}\r\n") }
      end
    end

    # Tells the error errors.txt holds from a rescue that has not ended well.
    #
    # @return [Exception, nil] The error, nil for none.
    def self.written
      @written
    end

    # Tells whether an error closes the game.
    #
    # @return [Boolean] Whether it does.
    def self.ends?
      @ends
    end

    # Writes errors.txt through the game's own writer, stops the sound and shows the window; where
    # it cannot show, the game's own window has its turn.
    #
    # @param error [Exception] The error, the one $! holds.
    # @param original [Hooks::Original] Shows the game's own window.
    def self.show_window(error, original)
      @ends = true
      give_room
      quietly("writing errors.txt") { ::ErrorLogWriter.write(error) } if defined?(::ErrorLogWriter)
      SOUNDS.each { |stop| quietly("stopping the sound") { ::Audio.send(stop) } }
      quietly("showing the mouse") { ::Input.mouse_show if ::Input.respond_to?(:mouse_show) }
      text = window_text(error)
      log("the error window shows")
      Log.flush
      ::MessageBox.messagebox(text, WINDOW_TITLE, ::MessageBox::MB_FATAL)
    rescue *GUARDED => e
      log("the error window failed, so the game's shows: #{Logging.failure(e)}")
      @ends = false
      original.call
    end

    # Words the error window: what happened, the mod the trace points at and where the full report
    # lies, without the trace.
    #
    # @param error [Exception] The error.
    # @return [String] The text, at least what happened.
    def self.window_text(error)
      lines = [TEXTS[error.is_a?(NoMemoryError) ? :closes_memory : :closes]]
      quietly("wording the error window") do
        blame = blame_of(error, current_scene)
        lines[0] = TEXTS[:closes_memory] if blame.memory?
        lines << TEXTS[:second] if @closing && @closing[0] == :second
        lines << from_text(blame) unless blame.memory?
        lines << where_text(error)
      end
      lines.join("\n\n")
    end

    # Tells the error window where the full report lies.
    #
    # @param error [Exception] The error.
    # @return [String] The line.
    def self.where_text(error)
      file = @closed_report && @closed_report[0].equal?(error) ? @closed_report[1] : nil
      return format(TEXTS[:where], file.tr("/", "\\")) if file

      log_file = Log.file
      log_file ? format(TEXTS[:where_log], log_file.tr("/", "\\")) : format(TEXTS[:where_folder], Log::FOLDER)
    end

    # Tells the error window whom the error came from.
    #
    # @param blame [Blame] Whom it is put down to.
    # @return [String] The line.
    def self.from_text(blame)
      return TEXTS[blame.framework? ? :from_framework : :no_mod] if blame.mods.empty?

      said = blame.hooked? ? afterword(blame) : format(TEXTS[blame.sure? ? :from_mod : :likely_from], title_of(blame.mods[0]))
      blame.mods.size == 1 ? "#{said} #{TEXTS[:help]}" : said
    end

    follow_error_window
  end
end
