#----------------------------------------------------------------
#  crash_defeat.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module CrashGuard
    # The way on from a defeat scene that failed or never began: the rest of the scene after its last
    # question, which sets the story back to before the fight and leads where every defeat leads,
    # usually Hades. It is what the game plays for a player who skips the scene and picks Reincarnate.
    #
    # @remarks The game's defeat scenes show no text of their own after that question, so an error in
    #   a scene's text does not come again on the way.
    module AfterDefeat
      # The commands that show something to read or answer: text, choices, the input of a number, the
      # choice of an item and scrolling text, and the lines and answers that belong to them.
      SHOWN = [101, 102, 103, 104, 105, 401, 402, 403, 404, 405]

      # The command that ends an event.
      EXIT_EVENT = 115

      # How long the picture under the way takes to go dark, in frames.
      DARK_FRAMES = 1

      extend Logging

      # What starts this script's lines in the log.
      LOG_TAG = CrashGuard::LOG_TAG

      # Whether the way of a scene that failed plays.
      @under_way = false

      # Tells whether a screen plays the scene of a battle lost for good, or the way on from it, which
      # may fail right after another rescue: each time it does, less of it is left to play.
      #
      # @param scene [Scene_Base] The screen.
      # @return [Boolean] Whether it does.
      def self.defeat_scene?(scene)
        CrashGuard.novel_scene?(scene) && $game_novel.event_id == $game_temp.lose_event_id && !$game_map.interpreter.running?
      end

      # Notes that the way ended, as the map starts or the game goes to the title.
      def self.over
        @under_way = false
      end

      # Finds what is left to play of the defeat scene a rescue ends.
      #
      # @param scene [Scene_Base] The screen the error ended.
      # @param interpreter [Game_Interpreter, nil] The event that failed with it.
      # @param raised [Boolean] Whether the event's own run raised the error, rather than its screen.
      # @return [Array<RPG::EventCommand>, nil] The commands; nil for another screen, for a way whose
      #   screen failed, and where nothing is left.
      def self.after_scene(scene, interpreter, raised)
        return nil unless defeat_scene?(scene) && interpreter && interpreter.equal?(CrashGuard.novel_interpreter)
        return nil if @under_way && !raised

        event = $game_novel.event_id
        list = scene_list(event)
        list && rest(event, list, standing(interpreter, list))
      end

      # Finds what to play for a battle lost for good whose defeat scene never began.
      #
      # @return [Array<RPG::EventCommand>, nil] The commands, nil for none.
      def self.after_battle
        event = $game_temp.respond_to?(:lose_event_id) ? $game_temp.lose_event_id : nil
        list = event && scene_list(event)
        list && rest(event, list, nil)
      end

      # Puts a new screen for the way in place of the failed one, over the map, as the game opens a
      # defeat scene.
      def self.open
        ::SceneManager.push(::Scene_Map)
        ::SceneManager.goto(::Scene_Novel)
      end

      # Hands the way to its screen, once the failed one let go of what both use.
      #
      # @remarks A way that begins inside a branch of a condition goes on in it, so the branches of the
      #   conditions around it count as taken, or the other branch would run as well.
      # @param commands [Array<RPG::EventCommand>] The commands.
      def self.play(commands)
        $game_novel.setup($game_temp.lose_event_id)
        $game_novel.bg_data = {}
        $game_novel.screen.start_fadeout(DARK_FRAMES)
        $game_novel.interpreter.setup(commands)
        (0..commands.first.indent).each { |indent| $game_novel.interpreter.instance_variable_get(:@branch)[indent] = true }
        @under_way = true
      end

      # Finds a defeat scene's own commands: those of the scene it stands for where it shows nothing
      # itself and only calls another enemy's.
      #
      # @remarks The game's indirect_check takes the event a fixed party's defeat ends with (3999) for
      #   such a scene too, so one that shows something is never looked up.
      # @param event [Integer] The common event the game plays for the defeat.
      # @return [Array<RPG::EventCommand>, nil] The commands, nil for a common event the game lacks.
      def self.scene_list(event)
        common_event = $data_common_events[event]
        return nil unless common_event

        shows?(common_event.list) ? common_event.list : CrashGuard.novel_interpreter.indirect_check(common_event.list)
      end

      # Tells whether a list shows something to read or answer.
      #
      # @param list [Array<RPG::EventCommand>] The commands.
      # @return [Boolean] Whether it does.
      def self.shows?(list)
        list.any? { |command| SHOWN.include?(command.code) }
      end

      # Finds the command of a scene that ran as it failed. A skipped scene plays a shorter list of the
      # same commands, so the command itself tells its place.
      #
      # @param interpreter [Game_Interpreter] The scene's interpreter.
      # @param list [Array<RPG::EventCommand>] The scene's own commands.
      # @return [Integer, Symbol, nil] Its place; nil before the first, :unknown for one in a common
      #   event that is gone.
      def self.standing(interpreter, list)
        commands = CrashGuard.failed_events(interpreter).map { |each| CrashGuard.command_of(each) }.compact
        place = commands.map { |command| list.index { |each| each.equal?(command) } }.compact.first
        place || (commands.last && commands.last.code == Report::CALL_COMMON_EVENT ? :unknown : nil)
      end

      # Tells what is left of a scene after its last question, and after the command that failed where
      # that came later, so no step runs twice.
      #
      # @param event [Integer] The scene's common event, for the log.
      # @param list [Array<RPG::EventCommand>] The scene's own commands.
      # @param failed [Integer, Symbol, nil] The place of the command that failed, see standing.
      # @return [Array<RPG::EventCommand>, nil] The commands, nil where nothing is left.
      def self.rest(event, list, failed)
        return log("where the defeat scene #{event} failed cannot be told, so it does not go on") if failed == :unknown

        from = (list.rindex { |command| SHOWN.include?(command.code) } || -1) + 1
        after = "its last question"
        if failed && failed >= from
          from = failed + 1
          from += 1 while list[from] && list[from].indent > list[failed].indent
          after = "the command that failed"
        end
        left = list[from..-1].to_a
        following = left.find { |command| command.code != 0 }
        return log("nothing is left of the defeat scene #{event} after #{after}") if following.nil? || following.code == EXIT_EVENT

        log("the defeat scene #{event} goes on after #{after}, at command #{from} of #{list.size}")
        left
      end
    end
  end
end
