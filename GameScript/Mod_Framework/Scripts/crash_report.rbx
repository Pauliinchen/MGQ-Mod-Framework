#----------------------------------------------------------------
#  crash_report.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Listed the versions on their own, for the report of an error of the game's own program
#      Paulinchen  2026-12-20: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module CrashGuard
    # How a report writes its parts, each read on its own.
    module Parts
      # What a part that could not be read shows.
      UNREADABLE = "(could not be read: %s)"

      # The width of a summary line's name.
      LABEL_WIDTH = 14

      # The indent of a part's lines under its heading.
      INDENT = "  "

      private

      # Reads a part, or tells why it could not be.
      #
      # @yieldreturn [Object] The part.
      # @return [Object] The part, or the line that tells it could not be read.
      def read
        yield
      rescue *GUARDED => e
        format(UNREADABLE, e.class)
      end

      # Adds a line of the summary, none for a part that does not apply.
      #
      # @param out [Array<String>] The lines.
      # @param label [String] The line's name.
      # @param value [String, nil] The line.
      def summary(out, label, value)
        out << "#{label}: ".ljust(LABEL_WIDTH + 2) + value.to_s if value
      end

      # Adds a part of several lines under its heading.
      #
      # @param out [Array<String>] The lines.
      # @param heading [String] The part's name.
      # @param value [Array<String>, String, nil] The lines, or why they could not be read.
      def listed(out, heading, value)
        return summary(out, heading, value) unless value.is_a?(Array)

        out << heading
        value.each { |line| out << "#{heading[/\A */]}#{INDENT}#{line}" }
      end
    end

    # The versions of the game, the framework and every mod, as a report lists them.
    class Versions
      include Parts

      # What a mod's line shows for a mod no source knows the version of.
      NO_VERSION = "no version"

      # How the report names each platform the framework tells apart.
      PLATFORMS = { Mod_Framework::WINDOWS => "Windows", Mod_Framework::WINE => "Wine or Proton", Mod_Framework::JOIPLAY => "JoiPlay" }

      # Lists them.
      #
      # @param loaded [Boolean] Whether to list only the mods this start loaded, which checks no file.
      # @return [Array<String>] The lines, under their heading.
      def lines(loaded = false)
        out = ["Versions"]
        summary(out, "#{INDENT}Game", read { $patch_ver ? $patch_ver.to_s : nil })
        summary(out, "#{INDENT}Platform", read { PLATFORMS[Mod_Framework.platform] || Mod_Framework.platform.to_s })
        summary(out, "#{INDENT}Mod Framework", read { Mod_Framework::VERSION.to_s })
        listed(out, "#{INDENT}Mods", read { loaded ? mods_loaded : mods })
        out
      end

      private

      # Lists every installed mod with its version as the Mod List shows it and whether it is on.
      #
      # @return [Array<String>] Such as "Level_Cap 1.2.0, on" or "Camp_Notes no version, off".
      def mods
        listed = Mods.listed
        return mods_loaded if listed.empty?

        listed.map { |mod| "#{mod['name']} #{Mods.version_text(mod) || NO_VERSION}, #{mod['on'] ? 'on' : 'off'}" }
      end

      # Lists the mods this start loaded with their versions.
      #
      # @return [Array<String>] Such as "Level_Cap 1.2.0, on".
      def mods_loaded
        Array((Mods.last_plan || {})["load"]).map { |name, _tag, _place, version| "#{name} #{version || NO_VERSION}, on" }
      end
    end

    # The crash report of a script error, one file a player can paste into a bug report: a summary
    # of what failed, where and whom the trace points at, the game's state as the error left it,
    # the platform and the versions of the game, the framework and every mod, the whole trace and
    # the log's last lines before it. As crash reports of other games do, it names the suspected mod
    # with the file and line, and lists every loaded mod with its version.
    #
    # Each part is read as the error came, before the guard changes the game, and each in its own
    # guard: a part that cannot be read says so and the rest of the report stays whole.
    class Report
      include Parts

      # The first line of the report.
      TITLE = "MGQ Paradox crash report"

      # How the time the error came shows.
      TIME = "%Y-%m-%d %H:%M:%S"

      # How many of the log's last lines the report holds.
      LOG_LINES = 30

      # The code of the event command that calls a common event.
      CALL_COMMON_EVENT = 117

      # @return [Exception] The error.
      attr_reader :error

      # Reads every part of the report as the error left the game.
      #
      # @param error [Exception] The error.
      # @param scene [Scene_Base, nil] The screen it came in.
      # @param interpreter [Game_Interpreter, nil] The interpreter whose run raised it, nil for none.
      def initialize(error, scene, interpreter)
        @error = error
        @time = Time.now
        trace = Array(error.backtrace)
        @failed = read { Logging.failure(error) }
        @mod_code = read { place_of(trace[Mods.nearest_mod_frame(trace.map { |frame| Logging.frame_parts(frame) }) || trace.size], :mod) }
        @game_code = read { place_of(trace.find { |frame| CrashGuard.game_script(frame.to_s) }, :game) }
        @screens = read { screens(scene) }
        @map = read { map }
        @event = read { event(interpreter || running_event) }
        @battle = read { battle(scene) }
        @versions = Versions.new.lines
        @trace = read { CrashGuard.frames(trace) }
        @log = read { Log.tail(LOG_LINES) }
      end

      # Lists the report's lines.
      #
      # @param blame [String] Whom the trace points at, as the player reads it.
      # @param did [String] What the guard did.
      # @param notes [Array<Array(String, String)>] What mods added, each its name and a line.
      # @return [Array<String>] The lines.
      def lines(blame, did, notes)
        out = ["#{TITLE}, #{@time.strftime(TIME)}", ""]
        summary(out, "What failed", @failed)
        place(out, "Mod code", @mod_code)
        place(out, "Game code", @game_code)
        summary(out, "Blame", blame)
        summary(out, "Guard", did)
        out << ""
        out << "Context"
        summary(out, "#{INDENT}Screens", @screens)
        summary(out, "#{INDENT}Map", @map)
        summary(out, "#{INDENT}Event", @event)
        summary(out, "#{INDENT}Battle", @battle)
        notes.each { |name, line| summary(out, "#{INDENT}#{name}", line) }
        out << ""
        out.concat(@versions)
        out << ""
        listed(out, "Trace", @trace)
        out << ""
        listed(out, "Log before the error", @log)
        out
      end

      private

      # Adds a place in the code and its source line under it.
      #
      # @param out [Array<String>] The lines.
      # @param label [String] The line's name.
      # @param value [Array(String, String), String, nil] The place and its source line, or why it
      #   could not be read.
      def place(out, label, value)
        return summary(out, label, value) unless value.is_a?(Array)

        summary(out, label, value[0])
        out << " " * (LABEL_WIDTH + 2) + value[1].to_s.strip if value[1]
      end

      # Tells a frame's place and the line of code there.
      #
      # @param frame [String, nil] The frame.
      # @param kind [Symbol] :mod for a mod's file, :game for a section of the game's scripts.
      # @return [Array(String, String), nil] The place and the source line; nil for no frame.
      def place_of(frame, kind)
        return nil unless frame

        path, line, name = Logging.frame_parts(frame)
        if kind == :game
          script = CrashGuard.game_script(frame.to_s)
          ["script #{CrashGuard.section_name(script)}, line #{line}#{name ? ", in #{name}" : ''}", read { source_line(game_text(script), line) }]
        else
          ["#{path}, line #{line}#{name ? ", in #{name}" : ''}", read { source_line(File.open(path, "rb") { |file| file.read }, line) }]
        end
      end

      # Tells the text of a section of the game's scripts.
      #
      # @param script [Array] The section, as $RGSS_SCRIPTS holds it.
      # @return [String] Its text.
      def game_text(script)
        script[3].is_a?(String) ? script[3] : Zlib::Inflate.inflate(script[2])
      end

      # Finds a line of a text.
      #
      # @param text [String] The text.
      # @param line [Integer] The line, from 1.
      # @return [String, nil] The line.
      def source_line(text, line)
        line > 0 ? text.dup.force_encoding("ASCII-8BIT").split(/\r?\n/)[line - 1] : nil
      end

      # Lists the screens the game has open, the first one called first.
      #
      # @param scene [Scene_Base, nil] The screen the error came in.
      # @return [String] Such as "Scene_Map > Scene_Menu (the error came in Gear_Compare::Scene_Gear)".
      def screens(scene)
        current = ::SceneManager.scene
        open = (UI.scene_stack + [current]).compact.map { |each| each.class.name }.join(" > ")
        current.equal?(scene) || scene.nil? ? open : "#{open} (the error came in #{scene.class.name})"
      end

      # Names the map the player is on.
      #
      # @return [String, nil] Such as "7 (Iliasburg)"; nil before a game runs.
      def map
        return nil unless $game_map && $game_map.map_id.to_i > 0

        info = defined?($data_mapinfos) && $data_mapinfos ? $data_mapinfos[$game_map.map_id] : nil
        info && !info.name.to_s.empty? ? "#{$game_map.map_id} (#{info.name})" : $game_map.map_id.to_s
      end

      # Finds the event that runs on the map, when no event's run raised the error.
      #
      # @return [Game_Interpreter, nil] The map's interpreter while it runs one, nil for none.
      def running_event
        interpreter = $game_map && $game_map.interpreter
        interpreter && interpreter.running? ? interpreter : nil
      end

      # Describes an event: which it is and the command it was at, with the common event that
      # command called, in which the error may have come.
      #
      # @param interpreter [Game_Interpreter, nil] The event's interpreter.
      # @return [String, nil] Such as "map event 12, page 2, command 355 at line 4 of its list";
      #   nil for none.
      def event(interpreter)
        return nil unless interpreter

        list = interpreter.instance_variable_get(:@list)
        command = CrashGuard.command_of(interpreter)
        text = event_name(interpreter, list)
        return text unless command

        called = command.code == CALL_COMMON_EVENT ? ", calling #{common_event_name(command.parameters[0].to_i)}" : ""
        "#{text}, command #{command.code} at line #{interpreter.instance_variable_get(:@index).to_i + 1} of its list#{called}"
      end

      # Names an event: the map's event with the page the map shows, the common event with its name,
      # or the troop whose battle event it is.
      #
      # @param interpreter [Game_Interpreter] The event's interpreter.
      # @param list [Array, nil] The commands it runs.
      # @return [String] Such as "common event 114 (Camp)".
      def event_name(interpreter, list)
        id = interpreter.event_id.to_i
        return "map event #{id}#{page_of(id)}" if id > 0

        common = UI::Game.common_event_of(list)
        return common_event_name(common) if common
        return "the battle event of troop #{$game_troop.instance_variable_get(:@troop_id)}" if $game_troop && interpreter.equal?($game_troop.interpreter)

        "a list a script started, of no map event, common event or troop"
      end

      # Names a common event with its name.
      #
      # @param id [Integer] Its id.
      # @return [String] Such as "common event 114 (Camp)".
      def common_event_name(id)
        event = $data_common_events && $data_common_events[id]
        name = event ? event.name.to_s : ""
        "common event #{id}#{name.empty? ? '' : " (#{name})"}"
      end

      # Tells the page an event of the map shows.
      #
      # @param id [Integer] The event's id.
      # @return [String] Such as ", page 2"; empty when the map does not tell.
      def page_of(id)
        event = $game_map.events[id]
        page = event && event.instance_variable_get(:@page)
        number = page && event.instance_variable_get(:@event).pages.index(page)
        number ? ", page #{number + 1}" : ""
      end

      # Describes the battle that runs: its troop, its turn and who acts with what.
      #
      # @param scene [Scene_Base, nil] The screen the error came in.
      # @return [String, nil] Such as "troop 5, turn 2, Luca acts with skill 12"; nil outside one.
      def battle(scene)
        battle = CrashGuard.battle_of(scene)
        return nil unless battle || ($game_party && $game_party.in_battle)

        text = "troop #{$game_troop.instance_variable_get(:@troop_id)}, turn #{$game_troop.turn_count}"
        subject = battle && battle.instance_variable_get(:@subject)
        return text unless subject

        action = subject.respond_to?(:current_action) ? subject.current_action : nil
        item = action && action.item
        "#{text}, #{subject.name} acts#{item ? " with #{item.is_a?(RPG::Skill) ? 'skill' : 'item'} #{item.id}" : ''}"
      end
    end
  end
end
