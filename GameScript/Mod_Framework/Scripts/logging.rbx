#----------------------------------------------------------------
#  logging.rbx
#
#  Changelog:
#      Paulinchen  2026-12-21: Told where the scripts of UI Additions lie among the framework's own, whose places in a backtrace count as a mod's
#      Paulinchen  2026-12-20: Told the file the lines go into
#                            - Wrote a crash report into a file of its own and read the last lines of the log
#                            - Split a frame of a backtrace into its file, its line and its method, which site reads
#      Paulinchen  2026-12-02: Added site, which tells the place in a mod's code a backtrace starts from
#      Paulinchen  2026-10-29: Let a mod write a line into the framework's log
#      Paulinchen  2026-10-28: Moved into the Mod Framework from core_log.rbx, with the log writer of Multiplayer.rb
#      Paulinchen  2026-10-10: Made log and log_once return nil
#      Paulinchen  2026-10-07: Added failure
#                            - Added short and named
#      Paulinchen  2026-10-04: Renamed from mp_log.rbx
#      Paulinchen  2026-10-03: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Writes a line of a mod into the framework's log, as a mod without a log of its own does.
  #
  # @param message [String] The line.
  # @return [nil] Always.
  def self.log(message)
    Log.write(message.to_s)
    nil
  end

  # The framework's log: each line goes to the DLL's log of the day, Logs/Mod Framework
  # <day>.log, which holds the DLL's lines too, through the bridge, staged with the rest of the
  # frame. Lines written before the bridge opens wait for it; without the DLL the scripts write
  # them into that file themselves.
  #
  # Writing a line never raises, since the log must never interrupt the game.
  module Log
    # The topic of one line, [time of day, line], see ScriptLog.cs.
    TOPIC = "log.write"

    # The topic that writes every line handed over at once.
    FLUSH_TOPIC = "log.flush"

    # The topic that tells the DLL's log file, see ScriptLog.cs.
    FILE_TOPIC = "log.file"

    # How the time of day starts each line.
    TIME = "%H:%M:%S"

    # The most lines kept while the bridge has not opened yet.
    EARLY_LINES = 1000

    # The file the scripts write without the DLL, named after the day as the DLL names it.
    OWN_FILE = "Mod Framework %s.log"

    # How the day shows in OWN_FILE.
    STAMP = "%Y-%m-%d"

    # The folder in the game folder that holds the logs of every mod.
    FOLDER = "Logs"

    # The folder in FOLDER that holds a file of each crash report.
    CRASHES = "Crashes"

    # How the time a crash report was written names its file.
    CRASH_STAMP = "%Y-%m-%d %H-%M-%S"

    # How much of the end of the log tail reads, in bytes.
    TAIL_BYTES = 16384

    # What starts each line in OWN_FILE, as the DLL starts the scripts' lines (ScriptLog.Mark).
    MARK = "[script] "

    # The encodings a line crosses the bridge in as text; any other crosses as its bytes.
    # Named, since the Encoding constants are missing in the game.
    TEXT_ENCODINGS = [Encoding.find("UTF-8"), Encoding.find("US-ASCII")]

    # The lines written before the bridge opened, each [time, line]; nil once handed over.
    @early = []

    # The path of OWN_FILE without the DLL, nil while the lines go to the DLL.
    @own_file = nil

    # Appends a line, stamped with the time of day.
    #
    # @param message [String] The line to append.
    # @return [nil] Always.
    def self.write(message)
      line = [Time.now.strftime(TIME), plain(message.to_s)]
      if @early
        @early << line if @early.size < EARLY_LINES
      elsif @own_file
        append(line)
      else
        Mod_Framework.bridge.stage(TOPIC, line)
      end
      nil
    rescue
      nil
    end

    # Hands the lines written so far over once the start decided: to the DLL when the bridge
    # opened, else into OWN_FILE, where every later line goes too. Only the first call acts.
    #
    # @param open [Boolean] Whether the bridge opened.
    def self.settle(open)
      lines = @early
      return unless lines

      @early = nil
      if open
        lines.each { |line| Mod_Framework.bridge.stage(TOPIC, line) }
      else
        Dir.mkdir(FOLDER) unless File.directory?(FOLDER)
        @own_file = "#{FOLDER}/#{format(OWN_FILE, Time.now.strftime(STAMP))}"
        lines.each { |line| append(line) }
      end
    rescue
      nil
    end

    # Hands every line over at once and has the DLL write them, as the game closes or stops on an
    # error.
    def self.flush
      return settle(false) if @early
      return if @own_file

      Mod_Framework.bridge.flush
      Mod_Framework.bridge.call(FLUSH_TOPIC)
      nil
    rescue
      nil
    end

    # Tells the file the lines go into, relative to the game folder: OWN_FILE without the DLL, else
    # the DLL's.
    #
    # @return [String, nil] Such as "Logs/Mod Framework 2026-12-20.log"; nil before the start decided
    #   or when the DLL does not tell.
    def self.file
      return @own_file if @own_file || @early

      Mod_Framework.bridge.call(FILE_TOPIC)
    rescue StandardError
      nil
    end

    # Writes a crash report into a file of its own in FOLDER/CRASHES, named after the time; a
    # second report of the same second gets a number.
    #
    # @param lines [Array<String>] The report's lines, each written as its bytes.
    # @return [String, nil] The file, relative to the game folder; nil when it could not be written.
    def self.write_crash(lines)
      folder = "#{FOLDER}/#{CRASHES}"
      [FOLDER, folder].each { |each| Dir.mkdir(each) unless File.directory?(each) }
      base = "#{folder}/#{Time.now.strftime(CRASH_STAMP)}"
      path = "#{base}.txt"
      number = 1
      path = "#{base} #{number += 1}.txt" while File.exist?(path)
      File.open(path, "wb") { |file| lines.each { |line| file.write(line.to_s.dup.force_encoding("ASCII-8BIT")); file.write("\r\n") } }
      path
    rescue StandardError
      nil
    end

    # Reads the last lines of the log, once every line handed over was written.
    #
    # @param count [Integer] How many.
    # @return [Array<String>] The lines, as bytes; none when the log cannot be read.
    def self.tail(count)
      flush
      path = file
      return [] unless path && File.file?(path)

      text = File.open(path, "rb") do |log|
        log.seek([log.size - TAIL_BYTES, 0].max)
        log.read
      end
      text.split(/\r*\n/).last(count)
    rescue StandardError
      []
    end

    # Appends a line to OWN_FILE.
    #
    # @param line [Array<String>] The time and the line.
    def self.append(line)
      File.open(@own_file, "ab") { |file| file.write("#{line[0]}  #{MARK}#{line[1]}\r\n") }
    end

    # Makes a line one that crosses the bridge.
    #
    # @param text [String] The line.
    # @return [String] The line, or its bytes when it is no valid text, such as one built from
    #   bytes the DLL handed over.
    def self.plain(text)
      TEXT_ENCODINGS.include?(text.encoding) && text.valid_encoding? ? text : text.dup.force_encoding("ASCII-8BIT")
    end
  end

  # Writes a module's lines into the framework's log. A script's module extends this and starts
  # each of its lines with its LOG_TAG, such as "settings".
  #
  # Writing a line never raises, since the log must never interrupt the game.
  module Logging
    # Where the framework's own scripts lie, which the place in a mod's code leaves out.
    OWN_FILES = %r{(\A|[/\\])Mod_Framework[/\\]}

    # Where the scripts of the framework's UI Additions lie, among its own: its Additions folder and
    # its additions scripts.
    ADDITIONS_FILES = %r{(\A|[/\\])Mod_Framework[/\\](#{ADDITIONS_DIR}[/\\]|#{SCRIPTS_DIR}[/\\]additions(_\w+)?\.rbx)}

    # What was logged once already, by the module and its key.
    @logged = {}

    # Notes that a module logs a line it logs only once.
    #
    # @param owner [Module] The module.
    # @param key [Object] What tells the line from the module's other lines.
    # @return [Boolean] Whether this is the first time.
    def self.first_time?(owner, key)
      return false if @logged[[owner, key]]

      @logged[[owner, key]] = true
    end

    # Shortens a text for a line of the log, keeping it on one line.
    #
    # @param text [Object] The text.
    # @param length [Integer] The most characters kept.
    # @return [String] The text, cut with "..." when longer.
    def self.short(text, length = 80)
      text = text.to_s.gsub(/[\r\n]+/, " ")
      text.length > length ? "#{text[0, length - 3]}..." : text
    rescue
      "?"
    end

    # Names an entry of the game's database with its id, such as "517 Puruel", for a line of the
    # log.
    #
    # @param table [Array, nil] The database, such as $data_actors.
    # @param id [Integer, nil] The entry's id.
    # @return [String] The id and the entry's name, the id alone when the database lacks a name.
    def self.named(table, id)
      entry = table && id.is_a?(Integer) && id >= 0 ? table[id] : nil
      name = entry && entry.respond_to?(:name) ? entry.name.to_s : ""
      name.empty? ? id.to_s : "#{id} #{name}"
    rescue
      id.to_s
    end

    # Tells whether a frame of a backtrace lies in the framework's own scripts, those of UI Additions
    # left out, which are written like a mod's and named like one.
    #
    # @param frame [String] The frame, such as "Patch/Mod_Framework/Scripts/hooks.rbx:12".
    # @return [Boolean] Whether it does.
    def self.own_frame?(frame)
      frame =~ OWN_FILES && frame !~ ADDITIONS_FILES ? true : false
    end

    # Tells the file and line of the first frame of a backtrace outside the framework's own scripts.
    #
    # @param trace [Array<String>] The backtrace, such as caller.
    # @return [String, nil] Such as "Camp_Notes.rb:20", nil when every frame is the framework's.
    def self.site(trace)
      frame = Array(trace).find { |line| !own_frame?(line) }
      file, line = frame && frame_parts(frame)
      line && line > 0 ? "#{File.basename(file)}:#{line}" : nil
    end

    # Splits a frame of a backtrace into its file, its line and its method.
    #
    # @param frame [String] The frame, such as "Patch/Camp_Notes.rb:12:in `block in update'".
    # @return [Array(String, Integer, String)] The file with forward slashes, the line and the
    #   method's name (nil for none), such as ["Patch/Camp_Notes.rb", 12, "update"]; the frame, 0 and
    #   nil for a frame of no file and line.
    def self.frame_parts(frame)
      found = frame.to_s.match(/\A(.+?):(\d+)(?::in `(?:block (?:\(\d+ levels\) )?in )?([^']+)'|:|\z)/)
      found ? [found[1].tr("\\", "/"), found[2].to_i, found[3]] : [frame.to_s, 0, nil]
    end

    # Describes an error for a line of the log, adding the pictures in memory to an RGSSError.
    #
    # The count tells a leak of pictures from a single picture too large to make.
    #
    # @param error [Exception] The error.
    # @return [String] Its class and message, "?" when it cannot be described.
    def self.failure(error)
      text = "#{error.class}: #{error.message}"
      text << " (#{bitmaps_alive} pictures in memory)" if defined?(RGSSError) && error.is_a?(RGSSError)
      text
    rescue
      "?"
    end

    # Counts the pictures the game holds in memory.
    #
    # @return [Integer, String] How many are not disposed, "?" where they cannot be counted.
    def self.bitmaps_alive
      ObjectSpace.each_object(Bitmap).count { |bitmap| !bitmap.disposed? }
    rescue
      "?"
    end

    # Writes a line to the log, after the module's LOG_TAG.
    #
    # Many methods give nothing through `return log(...)`, so a log must never hand back what
    # writing returned.
    #
    # @param message [String] The line.
    # @return [nil] Always.
    def log(message)
      Mod_Framework::Log.write("#{self::LOG_TAG}: #{message}")
      nil
    rescue
      nil
    end

    # Writes a line the first time only, for what would otherwise fail every frame.
    #
    # @param key [Object] What tells the line from the module's other lines.
    # @param message [String] The line.
    # @return [nil] Always, see log.
    def log_once(key, message)
      log(message) if Mod_Framework::Logging.first_time?(self, key)
      nil
    end
  end
end
