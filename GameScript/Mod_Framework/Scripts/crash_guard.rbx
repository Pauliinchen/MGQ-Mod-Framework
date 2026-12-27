#----------------------------------------------------------------
#  crash_guard.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Put a wrong number of arguments down to the mod whose method refused them
#                            - Went on after the last question of a defeat scene that failed, instead of back to the map
#                            - Named no mod for a full stack by the methods it hooks, and listed in the log the mods that change what the error passed
#                            - Caught every error but the game's own quit and F12 reset, running out of memory too
#                            - Said that the game ran out of memory, blamed no mod for it and freed memory before the way back
#                            - Told in the report of a rescue when the game closed right after it
#                            - Moved the error window to crash_window.rbx
#      Paulinchen  2026-12-26: Marked an event in its fiber's own block, which leaves the event's stack to the game
#                            - Named in the log the events that ran as the stack was full
#                            - Named in the log the hooked methods the error of a full stack passed
#      Paulinchen  2026-12-25: Asked the mods whose file a method or a block begins in
#      Paulinchen  2026-12-20: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The crash guard: a script error that would close the game is caught once at the game's scene
  # loop, the failing screen is left and the game goes back to the map. A battle ends as fleeing it
  # would: as an escape, or as a defeat when it cannot be fled; an end of its own the game had begun
  # ends as that. An event on the map ends, and one that would start again by itself stays held off
  # until the player leaves the map. A defeat scene that fails goes on after its last question, where
  # every defeat leads (AfterDefeat). A dialog then tells what stopped and names the mod the trace
  # points at, offering to turn it off for the next start, and to reload the map after an event. A
  # second error right after closes the game as before, and the game's error window then shows
  # plain words instead of the trace, which errors.txt and the crash report keep whole.
  #
  # The guard costs nothing on the normal path: it notes state at points that run once per screen,
  # event start, message or battle, and works only once an error comes; a short parallel event
  # starts every frame or two, and so does its note. Its own failure never closes the game: a rescue
  # it cannot finish leaves the error to the game's own error path, as without the guard.
  #
  # Mods hear of a rescue through on_rescue, once the guard finished an end of the battle the game
  # had begun and before it ends anything else (a block may end the battle by its own rules), and
  # ask rescuing? while the guard's own steps run.
  module CrashGuard
    # The UI layer, whose dialog and dead-object checks the guard uses.
    UI = Mod_Framework::UI

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "crash guard"

    # The tag of the guard's hooks.
    TAG = "Mod Framework crash guard"

    # Matches the errors the guard catches: every one but the game's quit, its F12 reset and the
    # stop of the game's own check of its debug flags.
    module AnyError
      # Tells whether a rescue takes an error.
      #
      # @param error [Exception] The error.
      # @return [Boolean] Whether it does.
      def self.===(error)
        !CrashGuard.game_exit?(error) && !(defined?(::SecurityHazard) && error.is_a?(::SecurityHazard))
      end
    end

    # The errors the guard catches, for a rescue.
    GUARDED = [AnyError]

    # The bytes kept free for the way back or the error window, which need memory where none is left.
    ROOM_BYTES = 8 * 1024 * 1024

    # What the engine's error says when no room is left for a picture.
    NO_PICTURE = /failed to create bitmap/

    # The game's classes and modules the guard follows.
    FOLLOWED = %w[Scene_Base Scene_Map Scene_Battle Game_Interpreter Game_Map BattleManager SceneManager]

    # The screens with no way back to the map: the title, the save and load screens and game over.
    UNGUARDED_SCENES = %w[Scene_Title Scene_File Scene_Gameover]

    # How long after the game is back on the map a second error closes the game, in seconds: an
    # error that comes back each frame or as the map starts comes within a fraction of a second, a
    # reload's fades within two.
    SECOND_ERROR_SECONDS = 10

    # The results BattleManager.battle_end takes for a victory, an escape and a defeat.
    WON = 0
    ESCAPED = 1
    LOST = 2

    # The game's ends of a battle, by the method that begins each.
    ENDINGS = { :victory => :process_victory, :defeat => :process_defeat, :abort => :process_abort }

    # The result each end gives BattleManager.battle_end.
    RESULTS = { :victory => WON, :abort => ESCAPED, :defeat => LOST }

    # The triggers of a map event's page that starts by itself again once it ended: autorun and
    # parallel.
    STARTS_BY_ITSELF = [3, 4]

    # The brightness of a screen no fade dims.
    FULL_BRIGHTNESS = 255

    # How long the screen an ended event left dimmed takes to come back, in frames.
    FADE_IN_FRAMES = 30

    # The most frames a repeating run of a stack overflow's trace holds.
    MOST_REPEATED_FRAMES = 40

    # How often frames must follow one another to count as repeating.
    LEAST_REPEATS = 3

    # The place id of the dialog that tells what stopped.
    QUESTION_ID = :mf_crash_guard

    # The most windows whose making failed the guard keeps for a screen's rescue.
    MOST_UNMADE = 16

    # How deep the sweep of a failed screen goes into the lists, spritesets and windows it holds.
    MOST_SWEEP_DEPTH = 2

    # The game's general windows, whose code runs for every window and so ties no error to a
    # message.
    GENERAL_WINDOWS = %w[Window_Command Window_Selectable Window_Base]

    # The key of the event an event's fiber runs, which each fiber keeps on its own.
    EVENT_KEY = :mf_crash_guard_event

    # What the player reads.
    TEXTS = {
      :battle => "the battle",
      WON => "the battle, which counts as won",
      ESCAPED => "the battle, which ended as an escape",
      LOST => "the battle, which counts as lost",
      :event => "the event",
      :map => "the map",
      :menu => "the screen",
      :story => "the story scene",
      :stopped => "A script error stopped %s.",
      :stopped_in => "A script error in %s stopped %s.",
      :stopped_likely => "A script error, likely in %s, stopped %s.",
      :involves => "It may involve %s.",
      :no_mod => "No mod could be named from it.",
      :back => "The game went back to the map.",
      :back_library => "The game went back to the Library.",
      :scene_skipped => "The defeat scene was skipped, and the game went on as after every defeat, usually to Hades.",
      :rest_skipped => "The rest of the defeat scene was skipped, and the game went on as after every defeat, usually to Hades.",
      :turn_off => "Turn off %s",
      :keep => "Keep it",
      :ok => "OK",
      :report => "The full report is in %s.",
      :report_errors => "errors.txt in the game folder has the full report.",
      :turned_off => "%s stays off from the next start.",
      :not_turned_off => "%s could not be turned off. Turn it off in the Mod List.",
      :reload => "Reload map",
      :end_event => "End event",
      :framework => "the Mod Framework",
      :no_memory => "The game ran out of memory, which stopped %s.",
      :restart_soon => "Start the game again soon, which frees the memory.",
      :closed_after => "%s The game closed right after, see %s.",
      :closes => "The game has to close because of a script error.",
      :closes_memory => "The game has to close because it ran out of memory.",
      :closes_program => "The game has to close because of an error outside its scripts.",
      :came_in => "It came in %s.",
      :little_memory => "Only %s MB of memory were left, which may be the cause.",
      :second => "It came right after the game went back to the map from an earlier error.",
      :from_mod => "It came from the mod %s.",
      :likely_from => "It likely came from the mod %s.",
      :help => "Turning it off in the Mod List may help.",
      :from_framework => "It came from the Mod Framework.",
      :where => "The full report is in %s, and errors.txt in the game folder holds the game's own.",
      :where_log => "The full report is in errors.txt in the game folder and in %s.",
      :where_folder => "The full report is in errors.txt in the game folder and in the log of the day in its %s folder."
    }

    # Raised inside a rescue that cannot leave the game in a state its own code reaches, so the
    # error closes the game as before.
    class Unsettled < StandardError; end

    # Whom an error is put down to: the mods named and the evidence that named them.
    class Blame
      # @return [Array<String>] The mods named, by their names in Patch; none for the framework and
      #   for no evidence.
      attr_reader :mods

      # @return [Symbol] What named them: :raised (a mod's code raised the error, or called the
      #   framework's code that did), :called (a mod's code called the code that raised it), :refused (a
      #   mod's method does not take the arguments of the call that raised it), :screen (it came in a
      #   screen of the mod), :hooked (the mods' hooks ran before or around a method of the trace),
      #   :framework (the framework's code raised it, no mod having called it), :memory (the game ran
      #   out of memory, which every mod and the game itself fill) or :none.
      attr_reader :evidence

      # Keeps whom an error is put down to.
      #
      # @param mods [Array<String>] The mods named.
      # @param evidence [Symbol] What named them.
      # @param method [String, nil] The method the mods hook, for :hooked, or the one that refused, for :refused.
      def initialize(mods, evidence, method = nil)
        @mods = mods
        @evidence = evidence
        @method = method
      end

      # @return [Boolean] Whether the mod surely raised it, rather than likely.
      def sure?
        @evidence == :raised
      end

      # @return [Boolean] Whether the framework's own code raised it.
      def framework?
        @evidence == :framework
      end

      # @return [Boolean] Whether the game ran out of memory.
      def memory?
        @evidence == :memory
      end

      # @return [Boolean] Whether only the mods' hooks name them, so they may be involved.
      def hooked?
        @evidence == :hooked
      end

      # @return [String] Whom it names and why, for the log.
      def to_s
        case @evidence
        when :raised then "the mod #{@mods[0]}, whose code raised it"
        when :called then "the mod #{@mods[0]}, whose code called the code that raised it"
        when :refused then "the mod #{@mods[0]}, whose #{@method} does not take the arguments it was called with"
        when :screen then "the mod #{@mods[0]}, whose screen it came in"
        when :hooked then "#{@mods.size == 1 ? 'the mod' : 'the mods'} #{@mods.join(', ')}, whose hooks run before or around #{@method}"
        when :framework then "the Mod Framework, whose code raised it"
        when :memory then "no mod: the game ran out of memory"
        else "no mod: no frame of the trace, screen or hook belongs to one"
        end
      end
    end

    # What a mod hears of a rescue, before the guard ends anything but an end the game had begun.
    class Rescue
      # @return [Exception] The error.
      attr_reader :error

      # @return [Blame] Whom the error is put down to.
      attr_reader :blame

      # @return [Symbol] Where it came: :battle (in a battle or a screen opened from one), :map or
      #   :menu.
      attr_reader :screen

      # @return [Scene_Base] The screen the error ended.
      attr_reader :scene

      # @return [Scene_Battle, nil] The battle the rescue ends: the screen the error ended, or the
      #   battle under it that opened it; nil when no battle runs.
      attr_reader :battle

      # @return [Symbol, nil] The end the guard finished before the blocks run: :victory, :defeat
      #   or :abort, the one the game had begun as the error came, or the one fleeing gives a battle
      #   whose screen is gone; nil for none.
      attr_reader :ending

      # @return [Array<Game_Interpreter>] The events the guard ends: the one whose run raised the
      #   error.
      attr_reader :ended

      # @return [Array<Array(String, String)>] What a mod adds to the crash report, each its name
      #   and a line.
      attr_reader :notes

      # @return [Integer, nil] How the battle ended, as BattleManager.battle_end takes it (WON,
      #   ESCAPED or LOST); nil outside a battle and until it ended.
      attr_accessor :battle_result

      # @return [Boolean] Whether the game goes back to the map, rather than to the screen the
      #   battle's end chose, such as game over.
      attr_accessor :to_map

      # @return [Boolean] Whether the game went back to the Library, ending a scene it replayed.
      attr_accessor :to_library

      # @return [Array<RPG::EventCommand>, nil] What is left to play of the defeat scene of a battle lost
      #   for good; nil for none.
      attr_accessor :defeat_rest

      # @return [Boolean] Whether that rest plays, in place of the way back to the map.
      attr_accessor :after_defeat

      # @return [String, nil] The file of the rescue's crash report, relative to the game folder; nil
      #   until it was written and when it could not be.
      attr_accessor :report_file

      # @return [String, nil] What stopped, in the player's words, as an on_rescue block that ended
      #   the battle by its mod's own rules tells it, such as "the duel, which you forfeited"; nil
      #   for the guard's own words.
      attr_accessor :outcome

      # @return [Boolean] Whether the error came as the screen drew a message, which is dropped.
      attr_accessor :drew_message

      # Keeps what the rescue is about.
      #
      # @param error [Exception] The error.
      # @param blame [Blame] Whom the error is put down to.
      # @param scene [Scene_Base] The screen the error ended.
      # @param battle [Scene_Battle, nil] The battle the rescue ends.
      # @param screen [Symbol] :battle, :map or :menu.
      # @param ending [Symbol, nil] The end of the battle under way.
      # @param ended [Array<Game_Interpreter>] The events the guard ends.
      def initialize(error, blame, scene, battle, screen, ending, ended)
        @error = error
        @blame = blame
        @scene = scene
        @battle = battle
        @screen = screen
        @ending = ending
        @ended = ended
        @notes = []
        @battle_result = nil
        @to_map = true
        @to_library = false
        @defeat_rest = nil
        @after_defeat = false
        @outcome = nil
        @report_file = nil
        @drew_message = false
      end

      # Adds a line to the crash report's context, such as an online mod's mode.
      #
      # @param name [String] Who adds it, such as "MGQ Online".
      # @param line [String] The line; nothing that names a person, an address or a secret.
      def note(name, line)
        @notes << [name.to_s, line.to_s]
        nil
      end

      # @return [String, nil] The mod the error is put down to first, such as "Level_Cap"; nil for
      #   none and for the framework.
      def mod
        @blame.mods.first
      end

      # @return [String] What it is, for the log.
      def inspect
        "#<CrashGuard::Rescue #{@screen} #{@error.class}, #{@ended.size} event(s) ended>"
      end
    end

    # The blocks registered with on_rescue, each [tag, block, log].
    @rescues = []

    # Whether the guard's own steps run.
    @rescuing = false

    # Whether a rescue waits for the map to start again.
    @returning = false

    # When the game was last back on the map after a rescue, nil before the first.
    @back_at = nil

    # The dialog that tells what stopped, until a screen shows it: [text, choices, the place of the
    # cancel choice, what each choice does]; nil for none.
    @telling = nil

    # The interpreter whose event failed, with the error and the interpreters of the event and of the
    # common events it was in, [interpreter, error, interpreters]; nil for none.
    @failed = nil

    # The end of the battle the game began and has not finished, :victory, :defeat or :abort; nil
    # for none.
    @ending = nil

    # The rescue whose steps run, nil while none does.
    @current = nil

    # The windows being made, the innermost last, each nil until the game's base window made it.
    @making = []

    # The windows whose making failed since the screen started, which no code holds.
    @unmade = []

    # Why the error that closes the game was not rescued, for the error window and the report:
    # [kind, why] with kind :second or :refused; nil for none.
    @closing = nil

    # The crash report of the error the guard works on, nil for none.
    @report = nil

    # The error the game closes after and the file of its crash report, [error, file or nil]; nil
    # before the game closes.
    @closed_report = nil

    # The error errors.txt holds from a rescue that has not ended, nil for none.
    @written = nil

    # Whom the error the guard works on is put down to, [error, Blame]; nil before the first.
    @blamed = nil

    # The memory kept for an error, a String; nil while it is given back.
    @room = nil

    # The crash report of the last rescue, relative to the game folder; nil before the first.
    @rescue_report = nil

    # Whether the map screen that starts next sets the map up anew, as Reload map asked.
    @reloading = false

    # The event that waits on a message, nil while none does.
    @message_waiter = nil

    # The game's map whose events the guard holds off, nil while it holds none.
    @held_map = nil

    # The map events held off, each id true.
    @held_events = {}

    # The parallel common events held off, each id true.
    @held_commons = {}

    # The common events that start by themselves held off, each [event, its own trigger].
    @held_autoruns = []

    # The events held off, by name, for the log.
    @held_names = []

    # How often a held event was kept from starting.
    @held_refusals = 0

    # Runs a block as the guard rescues the game, once it finished an end of the battle the game had
    # begun and before it ends a battle or an event and leaves the failing screen. A block may end
    # the battle itself by its mod's own rules, such as an online mod's for leaving a battle; the
    # guard then leaves that end as it is. A block that raises closes the game as before, since what
    # it left undone cannot be told.
    #
    # @param tag [String] Who registers, for the log; a second registration of the same tag replaces
    #   the first.
    # @param options [Hash] :log (where a failure is logged).
    # @yieldparam rescued [Rescue] The rescue.
    def self.on_rescue(tag, options = {}, &block)
      @rescues.reject! { |entry| entry[0] == tag }
      @rescues << [tag, block, options[:log]]
      nil
    end

    # Tells whether the guard's own steps run: ending a battle or an event, leaving the failing
    # screen, reloading the map.
    #
    # @return [Boolean] Whether they do.
    def self.rescuing?
      @rescuing
    end

    # Follows the game's scene loop, its events, their messages and battles, and the map's start,
    # once the game runs. Each hook runs once per screen, event start, message or battle and only
    # notes state.
    def self.install
      missing = FOLLOWED.reject { |name| Object.const_defined?(name) }
      return log("#{missing.join(', ')} missing, so no error is rescued") unless missing.empty?

      manager = ::BattleManager.singleton_class
      Hooks.around(::Scene_Base, :main, TAG) { |scene, _args, original| Mod_Framework::CrashGuard.guard(scene, original) }
      Hooks.around(::Game_Interpreter, :create_fiber, TAG, nil, :lend => true) { |interpreter, _args, _original| Mod_Framework::CrashGuard.create_fiber(interpreter) }
      Hooks.before(::Game_Interpreter, :wait_for_message, TAG) { Mod_Framework::CrashGuard.message_waits }
      Hooks.after(::Game_Interpreter, :wait_for_message, TAG) { Mod_Framework::CrashGuard.message_waited }
      Hooks.before(manager, :setup, TAG) { Mod_Framework::CrashGuard.ending_began(nil) }
      ENDINGS.each { |kind, name| Hooks.before(manager, name, TAG) { Mod_Framework::CrashGuard.ending_began(kind) } }
      Hooks.before(manager, :battle_end, TAG) { Mod_Framework::CrashGuard.ending_began(:end) }
      Hooks.after(manager, :battle_end, TAG) { |result| Mod_Framework::CrashGuard.battle_ended(result) }
      Hooks.after(::Scene_Base, :post_start, TAG) { Mod_Framework::CrashGuard.screen_started(self) }
      Hooks.before(::Game_Map, :setup, TAG) { |map_id| Mod_Framework::CrashGuard.map_set_up(self, map_id) }
      follow_windows
      keep_room
    end

    # Follows the making of the game's windows, so a rescue disposes a window whose making failed,
    # which neither its screen nor any other code holds.
    def self.follow_windows
      return unless defined?(::Window_Base)

      Hooks.around(::Window_Base.singleton_class, :new, TAG, nil, :lend => true) { |_class, _args, original| Mod_Framework::CrashGuard.make_window(original) }
      Hooks.after(::Window_Base, :initialize, TAG) { |*_args| Mod_Framework::CrashGuard.window_based(self) }
    end

    # Runs a scene, rescuing a script error that would end the game.
    #
    # @param scene [Scene_Base] The scene.
    # @param original [Hooks::Original] Runs its main.
    # @return [Object] What main answers.
    def self.guard(scene, original)
      reload_now if @reloading && scene.is_a?(::Scene_Map)
      @unmade.clear unless @unmade.empty?
      left_for_title if defined?(::Scene_Title) && scene.is_a?(::Scene_Title)
      original.call
    rescue *GUARDED => error
      give_room
      note_overflow if error.is_a?(SystemStackError)
      return quitting(scene, error) unless current_scene
      raise error unless rescue_from(scene, error)

      nil
    end

    # Names in the log the innermost hooked methods the error of a full stack passed, which tell where
    # an endless loop runs also outside an event, see Hooks.overflowed, and the mods that change them or
    # what they call.
    def self.note_overflow
      methods = Hooks.take_overflow
      return if methods.empty?

      log("the error of the full stack passed #{methods.join(', then ')}")
      quietly("listing the mods that change what the full stack passed") do
        mods = Candidates.of(methods).map { |mod, changed| "#{mod} (#{changed.join(', ')})" }
        log("mods that change these methods or what they call, which does not show that one of them is at fault: #{mods.empty? ? 'none' : mods.join('; ')}")
      end
    end

    # Lets the game's quit go on past an error of the screen it closes, such as one in its
    # terminate: no screen runs on, so there is no map to go back to and nothing left to show.
    #
    # @param scene [Scene_Base] The scene the error ended.
    # @param error [Exception] The error.
    def self.quitting(scene, error)
      log("#{scene.class.name} failed as the game quits, so the quit goes on: #{Logging.failure(error)} at #{Array(error.backtrace).first}")
      nil
    end

    # Starts an event's fiber as the game's Game_Interpreter#create_fiber does, with the guard's mark
    # at its root, unless the guard holds the event off.
    #
    # @remarks A fiber's block cannot be wrapped from outside, so this repeats the game's one line
    #   (41 - Game_Interpreter.rb:58) with the mark once at the root, whatever the nesting within, and
    #   in the block itself, as an event's stack is small.
    # @param interpreter [Game_Interpreter] The interpreter.
    def self.create_fiber(interpreter)
      list = interpreter.instance_variable_get(:@list)
      return unless list
      return held_off(interpreter, list) if @held_map && held?(interpreter)

      fiber = Fiber.new do
        begin
          Thread.current[EVENT_KEY] = interpreter
          interpreter.run
        rescue *GUARDED => error
          event_failed(interpreter, error)
          raise
        end
      end
      interpreter.instance_variable_set(:@fiber, fiber)
    end

    # Tells whether an interpreter starts an event the guard holds off: a map event by its id, a
    # parallel common event by its list. A common event another event calls runs all the same.
    #
    # @remarks Only a start from the list's top counts: a loaded save resumes its events through
    #   the same fiber start, before the loaded map replaces the held one.
    # @param interpreter [Game_Interpreter] The interpreter.
    # @return [Boolean] Whether it does.
    def self.held?(interpreter)
      return false unless $game_map.equal?(@held_map) && interpreter.instance_variable_get(:@index) == 0 && depth_of(interpreter).zero?

      id = interpreter.event_id
      return @held_events.include?(id) if id > 0

      !@held_commons.empty? && @held_commons.include?(UI::Game.common_event_of(interpreter.instance_variable_get(:@list)))
    rescue StandardError => e
      release("telling whether an event is held failed: #{Logging.failure(e)}")
      false
    end

    # Keeps a held event from starting: its interpreter gets no fiber and stands at its list's end,
    # as one that ran through, so a save keeps nothing of the hold.
    #
    # @param interpreter [Game_Interpreter] The interpreter.
    # @param list [Array] The list it was set up with.
    def self.held_off(interpreter, list)
      interpreter.instance_variable_set(:@index, list.size)
      @held_refusals += 1
      nil
    end

    # Notes the interpreter whose run an error left as the failed one, with the common events it was
    # in. Never raises, so the error goes on whatever fails here.
    #
    # @remarks Called as the error leaves the event, since the game keeps the interpreter of a called
    #   common event nowhere and the next collection may take it.
    # @param interpreter [Game_Interpreter] The interpreter.
    # @param error [Exception] The error.
    def self.event_failed(interpreter, error)
      @failed = [interpreter, error, [interpreter]]
      @failed[2] = nested_events(interpreter)
      note_full_stack(interpreter) if error.is_a?(SystemStackError)
    rescue Exception => e
      log("naming the events that ran as the error came failed: #{e.class}")
    end

    # Lists the interpreters of an event an error left and of the common events it was in then.
    #
    # @param interpreter [Game_Interpreter] The event's interpreter.
    # @return [Array<Game_Interpreter>] The interpreters, those that run now for an event whose own
    #   run raised nothing.
    def self.failed_events(interpreter)
      @failed && @failed[0].equal?(interpreter) ? @failed[2] : nested_events(interpreter)
    end

    # How many of the outermost and of the innermost common events of a long chain the log names.
    OUTERMOST_NAMED, INNERMOST_NAMED = 3, 2

    # Names in the log the events that ran as the stack was full.
    #
    # @param interpreter [Game_Interpreter] The interpreter whose run the error left.
    def self.note_full_stack(interpreter)
      log("the stack was full as these events ran: #{running_events(interpreter)}")
    end

    # Describes an event and the common events it was in, from outermost to innermost, one that ran
    # more than once named once with how often, and of a long chain only its ends.
    #
    # @param outermost [Game_Interpreter] The event's interpreter.
    # @return [String] Such as "map 7, event 12, common event 5 at depth 1, common event 6 97 times
    #   at depths 2 to 98", the depth as the game counts it.
    def self.running_events(outermost)
      event_id = outermost.event_id.to_i
      depths = Hash.new { |all, list| all[list] = [] }.compare_by_identity
      failed_events(outermost).each { |interpreter| depths[interpreter.instance_variable_get(:@list)] << depth_of(interpreter) }
      # The page of a map event is named by the event.
      page = outermost.instance_variable_get(:@list)
      depths.delete(page) if event_id > 0 && !UI::Game.common_event_of(page)
      lists = depths.map { |list, at| "#{list_name(list)} #{at.size > 1 ? "#{at.size} times at depths #{at.first} to #{at.last}" : "at depth #{at.first}"}" }
      between = lists.size - OUTERMOST_NAMED - INNERMOST_NAMED
      lists[OUTERMOST_NAMED, between] = "... #{between} more ..." if between > 1
      ["map #{outermost.instance_variable_get(:@map_id)}", event_id > 0 ? "event #{event_id}" : "no map event", *lists].join(", ")
    end

    # Names what an interpreter runs by its list.
    #
    # @param list [Array<RPG::EventCommand>] The list.
    # @return [String] The common event with its id, or the list's length for one the database lacks.
    def self.list_name(list)
      id = UI::Game.common_event_of(list)
      id ? "common event #{id}" : "an event list of #{list.size} commands"
    end

    # Lists the interpreters of an event and of the common events it was in, each called by the one
    # before it.
    #
    # @param outermost [Game_Interpreter] The event's interpreter.
    # @return [Array<Game_Interpreter>] The interpreters.
    def self.nested_events(outermost)
      alive = ObjectSpace.each_object(::Game_Interpreter).select { |interpreter| command_of(interpreter) }
      chain = [outermost]
      while (called = called_by(chain.last, alive))
        chain << called
      end
      chain
    end

    # Finds the interpreter of the common event another interpreter calls: one level deeper, noted as
    # called by it, else on the list of the common event called.
    #
    # @remarks A waiting parallel event may run the same common event at the same depth, so the note
    #   goes first.
    # @param interpreter [Game_Interpreter] The interpreter that calls.
    # @param alive [Array<Game_Interpreter>] The interpreters that stand on a command.
    # @return [Game_Interpreter, nil] The called one; nil where the interpreter calls none.
    def self.called_by(interpreter, alive)
      command = command_of(interpreter)
      return nil unless command && command.code == Report::CALL_COMMON_EVENT

      deeper = alive.select { |each| depth_of(each) == depth_of(interpreter) + 1 }
      deeper.find { |each| Speech.caller_of(each).equal?(interpreter) } ||
        deeper.find { |each| UI::Game.common_event_of(each.instance_variable_get(:@list)) == command.parameters[0] }
    end

    # Tells how many common events deep an interpreter runs, as the game counts it.
    #
    # @param interpreter [Game_Interpreter] The interpreter.
    # @return [Integer] The depth, 0 for an event no other called.
    def self.depth_of(interpreter)
      interpreter.instance_variable_get(:@depth).to_i
    end

    # Tells the command an interpreter stands on.
    #
    # @param interpreter [Game_Interpreter] The interpreter.
    # @return [RPG::EventCommand, nil] The command; nil without a list and past its end.
    def self.command_of(interpreter)
      list = interpreter.instance_variable_get(:@list)
      list && list[interpreter.instance_variable_get(:@index).to_i]
    end

    # Forgets what belongs to the game the player left for the title: a reset during a battle's end
    # or on the way back to the map leaves its note behind, a dialog that waits tells of a game that
    # no longer runs, and held events belong to its map.
    def self.left_for_title
      @ending = nil
      @returning = false
      @reloading = false
      AfterDefeat.over
      release("the game went to the title")
      return unless @telling

      @telling = nil
      log("the game went to the title before the dialog of the last rescue showed, so it does not show")
    end

    # Makes a game window, noting it as one whose making failed when its making raises.
    #
    # @param original [Hooks::Original] Makes the window.
    # @return [Window_Base] The window.
    def self.make_window(original)
      @making.push(nil)
      window = original.call
      @making.pop
      window
    rescue Exception
      unmade = @making.pop
      @unmade << unmade if unmade && @unmade.size < MOST_UNMADE
      raise
    end

    # Notes the window being made once the game's base window made it, so a failure of the rest of
    # its making leaves it known.
    #
    # @param window [Window_Base] The window.
    def self.window_based(window)
      @making[-1] = window if !@making.empty? && @making[-1].nil?
    end

    # Notes the end of a battle the game begins, or that a battle is set up with none under way.
    #
    # @param kind [Symbol, nil] :victory, :defeat or :abort; :end as BattleManager.battle_end begins;
    #   nil as a battle is set up.
    def self.ending_began(kind)
      @ending = kind
    end

    # Notes that the battle's last step ran through, and how the battle a rescue ends ended,
    # whoever ended it.
    #
    # @param result [Integer] The result BattleManager.battle_end takes.
    def self.battle_ended(result)
      @ending = nil
      @current.battle_result = result if @current && @current.screen == :battle
    end

    # Rescues the game from an error, or tells why not. Any failure of the rescue itself leaves the
    # error to the game's own error path.
    #
    # @param scene [Scene_Base] The scene the error ended.
    # @param error [Exception] The error.
    # @return [Boolean] Whether the game was rescued; false to let the error close it.
    def self.rescue_from(scene, error)
      return false if @rescuing

      @rescuing = true
      begin
        why = refusal(scene)
        return refuse(why) if why

        rescued = start_rescue(scene, error)
        free_memory if rescued.blame.memory?
        finish(rescued.ending, rescued) if rescued.ending
        @rescues.each { |tag, block, _logger| run_block(tag, block, rescued) }
        leave(scene, rescued)
        settled!(scene, rescued)
        finish_rescue(rescued)
        true
      rescue Exception => failure
        raise if game_exit?(failure)

        failed_rescue(failure)
        false
      ensure
        @rescuing = false
        @current = nil
      end
    end

    # Begins a rescue: names the mod, takes the crash report while the game still stands as the
    # error left it, and keeps the failed battle's screen from running again.
    #
    # @param scene [Scene_Base] The scene the error ended.
    # @param error [Exception] The error.
    # @return [Rescue] The rescue.
    def self.start_rescue(scene, error)
      write_errors(error)
      drew = drew_message?(error, scene)
      raised = failed_interpreter(error)
      failed = raised || (drew ? message_event(scene) : novel_event(scene))
      rest = nil
      quietly("finding what is left of the defeat scene") { rest = AfterDefeat.after_scene(scene, failed, raised ? true : false) }
      @failed = nil
      blame = blame_of(error, scene)
      @report = Report.new(error, scene, failed)
      log("rescuing the game from an error in #{scene.class.name}: #{Logging.failure(error)}")
      log("the trace points at #{blame}")
      battle = battle_of(scene)
      screen = screen_of(scene, battle)
      rescued = @current = Rescue.new(error, blame, scene, battle, screen, ending_of(battle, screen), failed ? [failed] : [])
      rescued.drew_message = drew
      rescued.defeat_rest = rest
      if battle
        down_to(battle)
        hush(battle)
      end
      rescued
    end

    # Keeps ROOM_BYTES of memory, given back by give_room as an error comes.
    def self.keep_room
      quietly("keeping memory for an error") { @room = "\0" * ROOM_BYTES }
    end

    # Gives the kept memory back, which takes none itself.
    def self.give_room
      return unless @room

      @room.clear
      @room = nil
    end

    # Lets go of kept pictures and collects, so the way back to the map finds room.
    def self.free_memory
      quietly("freeing memory") do
        reading = Mod_Framework.memory
        UI::Engine::MemoryGuard.trim(reading) if reading
      end
    end

    # Tells the end the guard finishes before the blocks run: the one the game had begun in the
    # battle, or the one fleeing gives a battle whose screen is gone; an end noted before a reset or
    # a load belongs to no battle that runs.
    #
    # @param battle [Scene_Battle, nil] The battle the rescue ends.
    # @param screen [Symbol] The screen the error came in.
    # @return [Symbol, nil] :victory, :defeat or :abort; nil for none.
    def self.ending_of(battle, screen)
      return @ending if battle
      return nil unless screen == :battle

      fleeable? ? :abort : :defeat
    end

    # Writes errors.txt through the game's own writer, first, as the game's error path sees the
    # error; the writer names the script sections inside the trace's own lines, so it writes copies.
    #
    # @param error [Exception] The error, the one $! holds.
    def self.write_errors(error)
      return unless defined?(::ErrorLogWriter)

      trace = error.backtrace
      quietly("writing errors.txt") do
        begin
          error.set_backtrace(trace.map { |frame| frame.dup }) if trace
          ::ErrorLogWriter.write(error)
          @written = error
        ensure
          error.set_backtrace(trace) if trace
        end
      end
    end

    # Runs a block registered with on_rescue; its failure closes the game as before.
    #
    # @param tag [String] Who registered it.
    # @param block [Proc] The block.
    # @param rescued [Rescue] The rescue.
    def self.run_block(tag, block, rescued)
      block.call(rescued)
    rescue Exception => e
      raise if game_exit?(e)

      raise Unsettled, "the on_rescue block of #{tag} failed: #{Logging.failure(e)}"
    end

    # Ends a rescue that left the game as its own code would: the report is written, and the dialog
    # that tells what stopped waits for the next screen the player sees.
    #
    # @param rescued [Rescue] The rescue.
    def self.finish_rescue(rescued)
      if rescued.to_map
        @returning = true
      else
        @back_at = Time.now
      end
      went = rescued.to_map ? "back to the map" : rescued.after_defeat ? "on as after a defeat" : "on to #{::SceneManager.scene.class.name}"
      did = "#{went}: #{stopped_what(rescued)}" \
            "#{rescued.ended.empty? ? '' : ", #{rescued.ended.size} event(s) ended"}"
      log(did)
      rescued.report_file = @rescue_report = write_report(rescued.error, "Rescued, #{did}.", stopped_sentence(rescued), rescued.notes)
      tell_player(rescued)
      Log.flush
      # A stack overflow raises the same error object each time, so the next error is judged anew.
      @blamed = nil
      @failed = nil
      @report = nil
      @written = nil
    end

    # Notes a refused rescue, whose error closes the game as before.
    #
    # @param why [String, Symbol] Why, :second for an error right after a rescue.
    # @return [Boolean] false.
    def self.refuse(why)
      text = why == :second ? "it came within #{SECOND_ERROR_SECONDS} seconds of the last rescue, or on the way back to the map" : why
      @closing = [why == :second ? :second : :refused, text]
      log("no rescue: #{text}")
      false
    end

    # Notes a rescue that failed, whose error closes the game as before.
    #
    # @param failure [Exception] What failed.
    def self.failed_rescue(failure)
      @closing = [:refused, "the rescue failed: #{Logging.failure(failure)}"]
      log("the rescue FAILED, so the error closes the game: #{Logging.failure(failure)} at #{Array(failure.backtrace).first}")
      Log.flush
    rescue Exception => e
      raise if game_exit?(e)
    end

    # Tells whether an error is the game's quit or its F12 reset, which the guard never holds up.
    #
    # @param error [Exception] The error.
    # @return [Boolean] Whether it is.
    def self.game_exit?(error)
      error.is_a?(SystemExit) || Run.reset?(error) ? true : false
    end

    # Tells why an error closes the game instead of being rescued.
    #
    # @param scene [Scene_Base] The scene the error ended.
    # @return [String, Symbol, nil] Why, :second for an error right after a rescue; nil to rescue.
    def self.refusal(scene)
      return :second if (@returning || (@back_at && Time.now - @back_at < SECOND_ERROR_SECONDS)) && !AfterDefeat.defeat_scene?(scene)
      return "the framework runs without its DLL, so no dialog could tell the player" unless Mod_Framework.available?
      return "a battle test has no map" if $BTEST
      return "#{scene.class.name} has no way back to the map" if unguarded?(scene)
      return "#{scene.class.name} was opened from the title, which has no way back to the map" if UI.scene_stack.any? { |each| each.is_a?(::Scene_Title) }
      return "it came inside the battle's last step, BattleManager.battle_end, which cannot run twice" if @ending == :end
      return "no game runs yet, so there is no map to go back to" unless $game_map && $game_map.map_id.to_i > 0

      nil
    end

    # Tells whether a screen has no way back to the map.
    #
    # @param scene [Scene_Base] The screen.
    # @return [Boolean] Whether it has none.
    def self.unguarded?(scene)
      UNGUARDED_SCENES.any? { |name| Object.const_defined?(name) && scene.is_a?(Object.const_get(name)) }
    end

    # Finds the battle a rescue ends: the screen the error ended, or the battle that opened it,
    # such as the game's Options from the battle's menu, while the battle runs or its end is under
    # way.
    #
    # @param scene [Scene_Base] The screen the error ended.
    # @return [Scene_Battle, nil] The battle, nil for none.
    def self.battle_of(scene)
      return nil unless @ending || battle_runs?
      return scene if scene.is_a?(::Scene_Battle)

      UI.scene_stack.reverse.find { |each| each.is_a?(::Scene_Battle) }
    end

    # Tells whether a battle is set up and has not ended, which holds from the battle's setup on,
    # before its screen starts it.
    #
    # @return [Boolean] Whether one is.
    def self.battle_runs?
      ::BattleManager.respond_to?(:battle_end?) ? !::BattleManager.battle_end? : ($game_party && $game_party.in_battle ? true : false)
    end

    # Tells the screen an error came in.
    #
    # @param scene [Scene_Base] The scene.
    # @param battle [Scene_Battle, nil] The battle the rescue ends.
    # @return [Symbol] :battle, :map or :menu.
    def self.screen_of(scene, battle)
      return :battle if battle || ($game_party && $game_party.in_battle)
      return :map if scene.is_a?(::Scene_Map)

      :menu
    end

    # Finds the interpreter whose run raised an error.
    #
    # @param error [Exception] The error.
    # @return [Game_Interpreter, nil] The interpreter, nil for an error no event's run raised.
    def self.failed_interpreter(error)
      @failed && @failed[1].equal?(error) ? @failed[0] : nil
    end

    # Notes the event that begins to wait on a message or choice: the event its fiber runs, also for
    # a common event it calls, which runs in its fiber.
    def self.message_waits
      @message_waiter = Thread.current[EVENT_KEY]
    end

    # Forgets the event that waited on a message once the message closed, so an event that showed
    # one earlier is not taken for the one that waits on a later.
    def self.message_waited
      @message_waiter = nil if @message_waiter.equal?(Thread.current[EVENT_KEY])
    end

    # Tells whether an error came as the map or a novel scene drew a message or choice, such as a
    # text code that fails: the screen's message windows run the text, so no event's run raised it,
    # and the message kept would draw and fail again. A battle's messages are its own.
    #
    # @param error [Exception] The error.
    # @param scene [Scene_Base] The scene it ended.
    # @return [Boolean] Whether it did.
    def self.drew_message?(error, scene)
      return false unless scene.is_a?(::Scene_Map) || novel_scene?(scene)
      return false unless $game_message && $game_message.busy?

      windows = message_windows(scene)
      !windows.empty? && through_windows?(error.backtrace, windows)
    end

    # Finds the event that waits on the message whose drawing raised an error.
    #
    # @param scene [Scene_Base] The scene the error ended.
    # @return [Game_Interpreter, nil] The event's interpreter; nil when none waits on it, and the
    #   message alone is dropped.
    def self.message_event(scene)
      waiter = @message_waiter && @message_waiter.running? ? @message_waiter : nil
      log("the error came as #{scene.class.name} drew a message, so #{waiter ? 'the event that waits on it ends with it' : 'the message is dropped'}")
      waiter
    end

    # Finds the event a novel scene that failed plays, which cannot go on without its scene.
    #
    # @param scene [Scene_Base] The scene the error ended.
    # @return [Game_Interpreter, nil] The novel scene's interpreter while it runs; nil on another
    #   screen.
    def self.novel_event(scene)
      interpreter = novel_scene?(scene) ? novel_interpreter : nil
      interpreter && interpreter.running? ? interpreter : nil
    end

    # Tells whether a screen is one of the game's novel scenes.
    #
    # @param scene [Scene_Base] The screen.
    # @return [Boolean] Whether it is.
    def self.novel_scene?(scene)
      defined?(::Scene_Novel) && scene.is_a?(::Scene_Novel) ? true : false
    end

    # Tells the interpreter of the game's novel scenes, which plays their events.
    #
    # @return [Game_Interpreter, nil] The interpreter, nil for a game without novel scenes.
    def self.novel_interpreter
      defined?($game_novel) && $game_novel.respond_to?(:interpreter) ? $game_novel.interpreter : nil
    end

    # Lists a screen's message window and the windows it holds, such as its choices.
    #
    # @param scene [Scene_Base] The screen.
    # @return [Array<Window>] The windows, none for a screen without a message window.
    def self.message_windows(scene)
      game_window = lambda { |object| defined?(::Window_Base) && object.is_a?(::Window_Base) }
      window = scene.instance_variable_get(:@message_window)
      return [] unless game_window.call(window)

      [window] + window.instance_variables.map { |name| window.instance_variable_get(name) }.select { |held| game_window.call(held) }
    end

    # Tells whether a trace passes through the code of a message's windows: a frame whose method
    # one of the windows' classes defines at the frame's file and line, below the general windows,
    # read past the method's hooks, whose own frames are any hooked method's.
    #
    # @remarks The general windows' code, such as Window_Base's drawing of text, runs for every
    #   window, so a frame of it alone does not tie the error to the message.
    # @param trace [Array<String>, nil] The trace.
    # @param windows [Array<Window>] The windows.
    # @return [Boolean] Whether it does.
    def self.through_windows?(trace, windows)
      classes = windows.map { |window| window.class }.uniq
      general = GENERAL_WINDOWS.select { |name| Object.const_defined?(name) }.map { |name| Object.const_get(name).ancestors }.flatten
      Array(trace).map { |frame| Logging.frame_parts(frame) }.any? do |path, line, name|
        name && classes.any? do |klass|
          next false unless klass.method_defined?(name) || klass.private_method_defined?(name)

          method = klass.instance_method(name)
          location = Hooks.code_location(method.owner, name.to_sym)
          location && !general.include?(method.owner) && location[0].tr("\\", "/") == path && location[1] <= line && !begins_between?(name.to_sym, path, location[1], line)
        end
      end
    end

    # Returns to the battle under the screens it opened, as their closing would, so the battle's end
    # runs where the game runs it.
    #
    # @param battle [Scene_Battle] The battle.
    def self.down_to(battle)
      return unless UI.scene_stack.any? { |each| each.equal?(battle) }

      left = []
      until ::SceneManager.scene.equal?(battle)
        left << ::SceneManager.scene.class.name
        ::SceneManager.return
      end
      log("returned to the battle under #{left.join(', ')}")
    end

    # Leaves the failing screen: ends the battle and the events the rescue ends, then lets the screen
    # go as the game lets a screen go, for the rest of a defeat scene, else for the map, unless the
    # battle's end chose another screen.
    #
    # @param scene [Scene_Base] The scene.
    # @param rescued [Rescue] The rescue.
    def self.leave(scene, rescued)
      end_battle(rescued) if rescued.screen == :battle
      rescued.ended.each { |interpreter| end_event(interpreter) }
      replay = replaying?
      clear_messages if replay || rescued.screen == :battle || rescued.drew_message || rescued.ended.any? { |interpreter| shows_messages?(interpreter) }
      current = ::SceneManager.scene
      if replay
        back_to_library(rescued)
      elsif current.nil? || current.equal?(scene) || current.equal?(rescued.battle) || (rescued.defeat_rest && current.is_a?(::Scene_Map))
        ::SceneManager.clear
        rescued.after_defeat = !rescued.defeat_rest.nil?
        rescued.after_defeat ? AfterDefeat.open : ::SceneManager.goto(::Scene_Map)
      end
      rescued.to_map = ::SceneManager.scene.is_a?(::Scene_Map)
      [:pre_terminate, :terminate].each { |step| close_step(scene, step) }
      sweep(scene)
      dispose_unmade
      AfterDefeat.play(rescued.defeat_rest) if rescued.after_defeat
    end

    # Tells whether an interpreter is the one whose messages the screen shows: the map's, or the
    # novel scene's.
    #
    # @param interpreter [Game_Interpreter] The interpreter.
    # @return [Boolean] Whether it is.
    def self.shows_messages?(interpreter)
      interpreter.equal?($game_map.interpreter) || interpreter.equal?(novel_interpreter)
    end

    # Tells whether the game replays a scene of the Library, with the player's game set aside until
    # the replay goes back to the Library.
    #
    # @return [Boolean] Whether it does.
    def self.replaying?
      defined?(::NWConst::Sw::LIBRARY_H_MEMORY) && $game_switches && $game_switches[::NWConst::Sw::LIBRARY_H_MEMORY] ? true : false
    end

    # Ends the Library's replay through the game's own way back, which a replay on the map takes as
    # its event ends; the Library's start then brings the player's game back.
    #
    # @param rescued [Rescue] The rescue.
    def self.back_to_library(rescued)
      interpreter = $game_map.interpreter
      interpreter.return_flag = true
      interpreter.return_map
      rescued.to_library = true
      log("ended the Library's replay, back to the Library")
    end

    # Drops the messages of the battle or the event the guard ended, which no window shows any more
    # and whose answer, such as whether to skip the defeat scene, would come too late; an event that
    # runs on keeps its own.
    def self.clear_messages
      return unless $game_message

      $game_message.clear
      $game_message.visible = false if $game_message.respond_to?(:visible=)
    end

    # Ends the battle as fleeing it would: as an escape when it can be fled, as a defeat through the
    # game's own defeat when it cannot; nothing when the guard finished an end the game had begun,
    # or a mod's on_rescue block ended the battle already.
    #
    # @param rescued [Rescue] The rescue.
    def self.end_battle(rescued)
      return unless battle_runs? || $game_party.in_battle

      battle = rescued.battle
      return finish(fleeable? ? :abort : :defeat, rescued) unless battle && ::SceneManager.scene.equal?(battle)

      fleeable? ? escape : lose
    end

    # Tells whether the battle can be fled, as the game's Escape command asks; a party that has
    # fallen cannot flee, as the game judges its defeat before any command.
    #
    # @return [Boolean] Whether it can.
    def self.fleeable?
      ::BattleManager.can_escape? && !$game_party.all_dead? ? true : false
    end

    # Keeps the failed battle's screen from running again: the game's ends of a battle run its end's
    # events and wait for their messages in that screen, where the error would come again.
    #
    # @param scene [Scene_Battle] The battle.
    def self.hush(scene)
      ::BattleManager.method_wait_for_message = nil if ::BattleManager.respond_to?(:method_wait_for_message=)
      scene.define_singleton_method(:process_event_on_battle_end) { |_timing| nil } if scene.respond_to?(:process_event_on_battle_end)
    end

    # Ends the battle as an escape, through the game's own abort, which goes back to the screen the
    # battle came from; hush keeps it off the failed screen.
    def self.escape
      log("the battle ends as an escape")
      ::BattleManager.process_abort
    end

    # Ends a battle that cannot be fled as a defeat, through the game's own defeat, which goes on to
    # its defeat scene or game over unless the battle may be lost; hush keeps it off the failed
    # screen.
    def self.lose
      log("the battle cannot be fled, so it ends as a defeat")
      ::BattleManager.process_defeat
    end

    # Finishes an end of the battle the game had begun, or ends a battle whose screen no longer
    # runs, with the last steps of the game's own ends: its head, which counts the battle and hands
    # out rewards, ran already or never runs. A defeat revives the party and, as the game's defeat
    # of a battle that cannot be lost does, stops the event that started it; of the defeat scene,
    # which may be what failed, only the rest after its last question plays.
    #
    # @param kind [Symbol] :victory, :defeat or :abort.
    # @param rescued [Rescue] The rescue.
    def self.finish(kind, rescued)
      log("the battle's #{kind} was under way or its screen is gone, so the guard finishes it as that")
      $game_temp.in_victory_message = false if kind == :victory && $game_temp.respond_to?(:in_victory_message=)
      if kind == :defeat
        ::BattleManager.revive_battle_members
        unless may_lose? || memory_battle?
          stop_event(rescued)
          quietly("finding the way on after the defeat") { rescued.defeat_rest = AfterDefeat.after_battle }
        end
      end
      quietly("bringing the map's music back") { ::BattleManager.replay_bgm_and_bgs }
      battle = rescued.battle
      ::SceneManager.return if battle && ::SceneManager.scene.equal?(battle) && !UI.scene_stack.empty?
      ::BattleManager.battle_end(RESULTS[kind])
    end

    # Ends the map's event that started a battle lost for good, as the game's defeat clears it, and
    # lists it with the events the rescue ends.
    #
    # @param rescued [Rescue] The rescue.
    def self.stop_event(rescued)
      interpreter = $game_map.interpreter
      return unless interpreter.running?

      end_event(interpreter)
      rescued.ended << interpreter unless rescued.ended.any? { |each| each.equal?(interpreter) }
    end

    # Tells whether the battle may be lost, after which the event that started it goes on; the game
    # keeps it in BattleManager alone, with no reader.
    #
    # @return [Boolean] Whether it may.
    def self.may_lose?
      ::BattleManager.instance_variable_get(:@can_lose) ? true : false
    end

    # Tells whether the battle is one the Library replays, which goes back to the Library.
    #
    # @return [Boolean] Whether it is.
    def self.memory_battle?
      ::BattleManager.respond_to?(:memory_battle?) && ::BattleManager.memory_battle? ? true : false
    end

    # Runs a step whose failure leaves nothing behind, logging it.
    #
    # @param what [String] The step, for the log.
    def self.quietly(what)
      yield
    rescue *GUARDED => e
      log("#{what} failed: #{Logging.failure(e)}")
    end

    # Ends an event as the map ends one that ran to its end, holding it off when it would start
    # again by itself; one cleared already has nothing left.
    #
    # @param interpreter [Game_Interpreter] The event's interpreter.
    def self.end_event(interpreter)
      event_id = interpreter.event_id
      return if event_id == 0 && !interpreter.running?

      quietly("holding the event off") { hold(interpreter) }
      interpreter.clear
      log("ended the event #{event_id} of map #{$game_map.map_id}")
      return unless interpreter.equal?($game_map.interpreter)

      $game_map.unlock_event(event_id) if event_id > 0
      screen = $game_map.screen
      screen.start_fadein(FADE_IN_FRAMES) if screen.brightness < FULL_BRIGHTNESS
    end

    # Holds an event the guard ends off on the map when it would start again by itself at once and
    # fail again: a map event's autorun or parallel page, or a parallel or autorun common event.
    #
    # @remarks A common event that starts by itself is held off through its trigger, which no save
    #   keeps, since refused at its start it would be found again at once by the game's search for
    #   one, without end.
    # @param interpreter [Game_Interpreter] The event's interpreter, before it is cleared.
    def self.hold(interpreter)
      id = interpreter.event_id
      if id > 0
        event = $game_map.events[id]
        return unless event && event.trigger_in?(STARTS_BY_ITSELF)

        hold_on_map("map event #{id}")
        @held_events[id] = true
      else
        id = UI::Game.common_event_of(interpreter.instance_variable_get(:@list))
        event = id && $data_common_events[id]
        return unless event && (event.autorun? || event.parallel?)

        hold_on_map("common event #{id}")
        if event.autorun?
          @held_autoruns << [event, event.trigger]
          event.trigger = Packing::CommonEvents::CALLED
        else
          @held_commons[id] = true
        end
      end
    end

    # Notes an event held off on the map the player is on; events held on another game's map go
    # first.
    #
    # @param name [String] The event, such as "map event 5".
    def self.hold_on_map(name)
      release("another game runs on the map") unless @held_map.nil? || $game_map.equal?(@held_map)
      @held_map = $game_map
      @held_names << name
      log("held #{name} off until the player leaves map #{$game_map.map_id}, since it would start again by itself")
    end

    # Lets the held events start again as the game starts them, each held common event that starts
    # by itself with its own trigger back.
    #
    # @param why [String] Why, for the log.
    def self.release(why)
      return unless @held_map

      autoruns = @held_autoruns
      names = @held_names
      refusals = @held_refusals
      @held_map = nil
      @held_events = {}
      @held_commons = {}
      @held_autoruns = []
      @held_names = []
      @held_refusals = 0
      autoruns.each { |event, trigger| quietly("giving a held common event its trigger back") { event.trigger = trigger } }
      log("#{why}, so #{names.join(', ')} start again as the game starts them, held off #{refusals} time(s) before")
    end

    # Lets the held events go as the player leaves their map: as another map, or the map of another
    # game, is set up; a reload of the held map keeps them held.
    #
    # @param map [Game_Map] The map being set up.
    # @param map_id [Integer] The id of the map it sets up.
    def self.map_set_up(map, map_id)
      release("the player left map #{@held_map.map_id}") if @held_map && !(map.equal?(@held_map) && map_id == map.map_id)
    end

    # Runs a step of a screen's end. One that fails runs the game's own step of every screen in its
    # place, which the framework's ends of a screen follow; when that fails too the screen's parts
    # cannot be told gone, so the error closes the game as before.
    #
    # @param scene [Scene_Base] The scene.
    # @param step [Symbol] :pre_terminate or :terminate.
    def self.close_step(scene, step)
      scene.send(step)
    rescue StandardError => e
      log("#{scene.class.name}##{step} failed as the screen closed: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
      begin
        ::Scene_Base.instance_method(step).bind(scene).call
      rescue StandardError => again
        raise Unsettled, "the game's own #{step} of #{scene.class.name} failed too: #{Logging.failure(again)}"
      end
    end

    # Disposes what a failed screen left: its windows, sprites and viewports, also those of its
    # spritesets and lists and the windows its windows hold, the viewports last, after what shows in
    # them. Pictures stay, since a
    # screen may hold one that others share, such as a cache's.
    #
    # @param scene [Scene_Base] The scene.
    # @return [Integer] How many were disposed.
    def self.sweep(scene)
      viewports = []
      count = sweep_in(scene, 0, viewports)
      viewports.uniq.each do |viewport|
        next if UI.freed?(viewport)

        viewport.dispose
        count += 1
      end
      log("disposed #{count} part(s) #{scene.class.name} left") if count > 0
      count
    rescue StandardError => e
      log("the sweep of #{scene.class.name} failed: #{Logging.failure(e)}")
      0
    end

    # Disposes the windows and sprites a scene, or a spriteset or list it holds, holds, and notes
    # its viewports.
    #
    # @param holder [Object] The scene, or a spriteset or list it holds.
    # @param depth [Integer] How deep the sweep went.
    # @param viewports [Array<Viewport>] The viewports found so far.
    # @return [Integer] How many were disposed.
    def self.sweep_in(holder, depth, viewports)
      values = holder.is_a?(Array) ? holder : holder.is_a?(Hash) ? holder.values : holder.instance_variables.map { |name| holder.instance_variable_get(name) }
      values.inject(0) do |sum, value|
        if value.is_a?(::Bitmap)
          sum
        elsif Object.const_defined?(:Viewport) && value.is_a?(::Viewport)
          viewports << value
          sum
        elsif value.respond_to?(:disposed?) && value.respond_to?(:dispose)
          disposed = value.disposed?
          value.dispose unless disposed
          sum + (disposed ? 0 : 1) + (window?(value) ? sweep_held_windows(value, depth) : 0)
        elsif depth < MOST_SWEEP_DEPTH && (value.is_a?(Array) || value.is_a?(Hash) || value.class.name.to_s.start_with?("Spriteset"))
          sum + sweep_in(value, depth + 1, viewports)
        else
          sum
        end
      end
    end

    # Disposes the windows a window holds, which its own dispose may leave, as the game's list of
    # states in a battle leaves its two description windows.
    #
    # @param window [Window] The window, disposed or not.
    # @param depth [Integer] How deep the sweep went.
    # @return [Integer] How many were disposed.
    def self.sweep_held_windows(window, depth)
      return 0 if depth >= MOST_SWEEP_DEPTH

      window.instance_variables.inject(0) do |sum, name|
        held = window.instance_variable_get(name)
        next sum unless window?(held)

        disposed = held.disposed?
        dispose_window(held) unless disposed
        sum + (disposed ? 0 : 1) + sweep_held_windows(held, depth + 1)
      end
    end

    # Tells whether an object is a window of the engine.
    #
    # @param object [Object] The object.
    # @return [Boolean] Whether it is.
    def self.window?(object)
      Object.const_defined?(:Window) && object.is_a?(::Window)
    end

    # Disposes the windows whose making failed in the failed screen: the error left each made but
    # handed to no code, so neither the screen's end nor the sweep finds it.
    def self.dispose_unmade
      left = @unmade.reject { |window| window.disposed? }
      @unmade.clear
      return if left.empty?

      left.each { |window| quietly("disposing a #{window.class.name} whose making failed") { dispose_window(window) } }
      log("disposed #{left.size} window(s) whose making failed: #{left.map { |window| window.class.name }.uniq.join(', ')}")
    end

    # Disposes a window through its own dispose, or through the engine's where that fails, as it
    # does for a window whose making failed before it had contents.
    #
    # @param window [Window_Base] The window.
    def self.dispose_window(window)
      window.dispose
    rescue StandardError
      ::Window.instance_method(:dispose).bind(window).call unless window.disposed?
    end

    # Checks that the rescue left the game as its own code leaves it: a screen runs on that is
    # neither the failed one nor its battle, neither waits under it, and the battle ended.
    #
    # @param scene [Scene_Base] The failed scene.
    # @param rescued [Rescue] The rescue.
    # @raise [Unsettled] When it did not, so the error closes the game as before.
    def self.settled!(scene, rescued)
      current = ::SceneManager.scene
      gone = [scene, rescued.battle].compact
      raise Unsettled, "no screen runs on" unless current
      raise Unsettled, "#{current.class.name}, which the error ended, would run again" if gone.any? { |each| each.equal?(current) }
      raise Unsettled, "the screens under #{current.class.name} still hold one the error ended" if UI.scene_stack.any? { |each| gone.any? { |dead| dead.equal?(each) } }
      raise Unsettled, "the battle did not end" if rescued.screen == :battle && (@ending || battle_runs? || $game_party.in_battle)
      raise Unsettled, "the Library's replay did not end" if replaying?
    end

    # Notes a screen's start: the map's after a rescue, and shows the dialog that waits; held events
    # go once another game runs, as after a load.
    #
    # @param scene [Scene_Base] The screen.
    def self.screen_started(scene)
      keep_room unless @room
      release("another game runs on the map") if @held_map && !$game_map.equal?(@held_map)
      if scene.is_a?(::Scene_Map)
        AfterDefeat.over
        back_on_map if @returning
      end
      show_dialog(scene) if @telling
    rescue StandardError => e
      log("showing what stopped failed: #{Logging.failure(e)}")
    end

    # Notes that the map started again after a rescue, from when a second error closes the game.
    def self.back_on_map
      @returning = false
      @back_at = Time.now
    end

    # Makes the dialog that tells what stopped, which waits for the next screen the player sees; one
    # that fails is logged, since the game goes on all the same.
    #
    # @param rescued [Rescue] The rescue.
    def self.tell_player(rescued)
      back = went_on(rescued)
      back = " #{back}" unless back.empty?
      file = rescued.report_file
      where = file ? format(TEXTS[:report], file.tr("/", "\\")) : TEXTS[:report_errors]
      blame = rescued.blame
      said = named_in_sentence?(blame) ? "#{stopped_sentence(rescued)}#{back}" : "#{format(TEXTS[:stopped], stopped_what(rescued))}#{back} #{afterword(blame)}"
      said = "#{said} #{TEXTS[:restart_soon]}" if blame.memory?
      choices = choices_of(rescued)
      cancel = choices[0][1][0] == :end_event ? 0 : choices.size - 1
      @telling = ["#{said} #{where}", choices.map { |text, _does| text }, cancel, choices.map { |_text, does| does }]
    rescue StandardError => e
      log("making the dialog that tells what stopped failed: #{Logging.failure(e)}")
    end

    # Tells where the game went on after a rescue, as the dialog words it.
    #
    # @param rescued [Rescue] The rescue.
    # @return [String] Such as "The game went back to the map."; empty where the battle's own end leads.
    def self.went_on(rescued)
      return TEXTS[:back] if rescued.to_map
      return TEXTS[:back_library] if rescued.to_library
      return "" unless rescued.after_defeat

      TEXTS[rescued.screen == :battle ? :scene_skipped : :rest_skipped]
    end

    # Lists the dialog's choices: after an event ended on the map, End event and Reload map; else
    # OK. Turning the mod off, and else Keep it in place of OK, comes in only for one mod named.
    #
    # @remarks Several mods named are only hooks that may be involved, and a button for each would
    #   offer to turn off mods that did nothing, so the player is left to the Mod List.
    # @param rescued [Rescue] The rescue.
    # @return [Array<Array(String, Array)>] Each choice's text and what it does.
    def self.choices_of(rescued)
      mods = rescued.blame.mods
      turn_off = mods.size == 1 ? [[format(TEXTS[:turn_off], title_of(mods[0])), [:turn_off, mods[0]]]] : []
      return [[TEXTS[:end_event], [:end_event]], [TEXTS[:reload], [:reload]]] + turn_off if rescued.to_map && rescued.screen == :map && !rescued.ended.empty?
      return [[TEXTS[:ok], [:ok]]] if turn_off.empty?

      turn_off + [[TEXTS[:keep], [:keep, mods]]]
    end

    # Shows the dialog that waits, on a screen the player sees: never the title, game over or a
    # novel scene, and the map for one that offers to reload it. While another question is open it
    # waits for the next screen.
    #
    # @param scene [Scene_Base] The screen that started.
    def self.show_dialog(scene)
      text, choices, cancel, does = @telling
      return if UI::Engine::Notices.hidden_scene?(scene)
      return if does.include?([:reload]) && !scene.is_a?(::Scene_Map)

      telling = @telling
      shown = UI.choose(text, choices, :cancel => cancel, :id => QUESTION_ID) { |index, why| Mod_Framework::CrashGuard.answered(telling, index, why) }
      return log("the dialog that tells what stopped could not open on #{scene.class.name}, so it waits for the next screen") unless shown

      @telling = nil
    end

    # Takes the dialog's close: a change of the screen before the player answered shows it again on
    # the screen that runs now, or the next one the player sees; else the choice is done.
    #
    # @param telling [Array] The dialog, as @telling holds it.
    # @param index [Integer] The place of the choice taken.
    # @param why [Symbol, String] Why it closed.
    def self.answered(telling, index, why)
      return chosen(telling[3][index]) unless why == :scene

      @telling ||= telling
      log("the screen changed before the player answered the dialog, so it shows again")
      scene = current_scene
      show_dialog(scene) if scene
    end

    # Does what the player chose in the dialog.
    #
    # @param does [Array] What the choice does: [:end_event], [:reload], [:turn_off, name],
    #   [:keep, names] or [:ok].
    def self.chosen(does)
      kind, what = does
      case kind
      when :reload then reload_map
      when :end_event then log("the player kept the map with the event ended")
      when :turn_off then turn_off(what)
      when :keep then log("the player kept #{what.join(', ')} on")
      end
    end

    # Tells what stopped and whom the trace points at, as the dialog words it.
    #
    # @param rescued [Rescue] The rescue.
    # @return [String] Such as "A script error in Gear Compare stopped the screen.".
    def self.stopped_sentence(rescued)
      what = stopped_what(rescued)
      blame = rescued.blame
      return format(TEXTS[:no_memory], what) if blame.memory?
      return "#{format(TEXTS[:stopped], what)} #{afterword(blame)}" unless named_in_sentence?(blame)
      return format(TEXTS[:stopped_in], TEXTS[:framework], what) if blame.framework?

      format(TEXTS[blame.sure? ? :stopped_in : :stopped_likely], title_of(blame.mods[0]), what)
    end

    # Tells whether the sentence of what stopped names what the error came from: the framework, the
    # one mod whose code or screen it came in, or the memory.
    #
    # @param blame [Blame] Whom it is put down to.
    # @return [Boolean] Whether it does.
    def self.named_in_sentence?(blame)
      blame.framework? || blame.memory? || (!blame.mods.empty? && !blame.hooked?)
    end

    # Tells the sentence after what stopped for a blame its sentence does not name: the mods whose
    # hooks may be involved, or that no mod could be named.
    #
    # @param blame [Blame] Whom it is put down to.
    # @return [String] Such as "It may involve Gear Compare and Camp Notes.".
    def self.afterword(blame)
      blame.hooked? ? format(TEXTS[:involves], titles_of(blame)) : TEXTS[:no_mod]
    end

    # Tells what a rescue stopped, for the player.
    #
    # @param rescued [Rescue] The rescue.
    # @return [String] Such as "the battle, which ended as an escape".
    def self.stopped_what(rescued)
      return rescued.outcome if rescued.outcome
      return TEXTS[:event] if rescued.screen == :map && !rescued.ended.empty?
      return TEXTS[rescued.battle_result] || TEXTS[:battle] if rescued.screen == :battle

      TEXTS[novel_scene?(rescued.scene) ? :story : rescued.screen]
    end

    # Reloads the map the player stands on through a new map screen, which sets the map up anew as
    # it starts, under the guard: the dialog's answer runs where errors are swallowed.
    def self.reload_map
      @reloading = true
      @returning = true
      ::SceneManager.goto(::Scene_Map)
    end

    # Sets the map up anew as the reload's map screen starts: its events start anew, the player
    # stays in place. An error here leaves the map half set, and as the way back to the map is not
    # over, it closes the game with that error as before.
    def self.reload_now
      @reloading = false
      @rescuing = true
      $game_map.setup($game_map.map_id)
      $game_player.center($game_player.x, $game_player.y)
      log("reloaded map #{$game_map.map_id}")
    ensure
      @rescuing = false
    end

    # Turns a mod off for the next start through the Mods' own turning off, which asks first when
    # other mods need it.
    #
    # @param name [String] The mod's name.
    def self.turn_off(name)
      mod = Mods.find(name)
      return told_off(name, false) unless mod

      Mods.turn_off(mod, "the crash guard's dialog") { |answer| told_off(name, Mods.written?(answer) && Array(answer["refused"]).empty?) if answer }
    rescue StandardError => e
      log("turning #{name} off failed: #{Logging.failure(e)}")
    end

    # Tells the player whether a mod stays off from the next start.
    #
    # @param name [String] The mod's name.
    # @param off [Boolean] Whether Mods.ini kept it off.
    def self.told_off(name, off)
      log("the player turned #{name} off for the next start#{off ? '' : ', which was not kept'}")
      Mod_Framework.toast(format(TEXTS[off ? :turned_off : :not_turned_off], title_of(name)), :severity => off ? :success : :warning)
    end

    # Names a mod as the Mod List shows it.
    #
    # @param name [String] The mod's name in Patch.
    # @return [String] Its title.
    def self.title_of(name)
      Mods.title_of(name)
    end

    # Tells whom an error is put down to, once per error, so the rescue, its report and the error
    # window name the same.
    #
    # @param error [Exception] The error.
    # @param scene [Scene_Base, nil] The screen it came in.
    # @return [Blame] Whom.
    def self.blame_of(error, scene)
      @blamed = [error, blame_or_none(error, scene)] unless @blamed && @blamed[0].equal?(error)
      @blamed[1]
    end

    # Tells whom an error is put down to, or no mod when that fails, since naming the mod is no step
    # of the way back.
    #
    # @param error [Exception] The error.
    # @param scene [Scene_Base, nil] The screen it came in.
    # @return [Blame] Whom.
    def self.blame_or_none(error, scene)
      return Blame.new([], :memory) if out_of_memory?(error)

      refused = Refused.frame(error)
      return Blame.new([Mods.mod_in([refused])], :refused, Logging.frame_parts(refused)[2]) if refused

      blame(error.backtrace, scene, error.is_a?(SystemStackError))
    rescue StandardError => e
      log("naming the mod failed, so none is named: #{Logging.failure(e)}")
      Blame.new([], :none)
    end

    # Tells whether an error says that the game ran out of memory.
    #
    # @remarks The engine's error for a picture without room also comes for a damaged picture file, so
    #   it counts only while memory is short.
    # @param error [Exception] The error.
    # @return [Boolean] Whether it does.
    def self.out_of_memory?(error)
      return true if error.is_a?(NoMemoryError)
      return false unless defined?(::RGSSError) && error.is_a?(::RGSSError) && error.message =~ NO_PICTURE

      memory = Mod_Framework.memory
      memory && memory["short"] ? true : false
    end

    # Puts an error down to a mod by the best evidence there is: the nearest frame of a mod's file in
    # the trace, which raised it or called the code that did; else the framework when its own code
    # raised it; else the mod whose screen it came in; else the mods whose hooks ran before or
    # around the nearest method of the trace any mod hooks so; else no mod.
    #
    # @remarks A mod's wrap that only runs the wrapped method on is no caller of what failed there,
    #   so its frame is passed over and its mod comes in by its hook; the framework's call of a
    #   wrapped method's code only passes the run on too. A stack overflow raises wherever the stack
    #   ran out, and Ruby 1.9.2 may keep that one frame alone, so no frame of its trace raised it: a
    #   mod's frame names the mod as likely, and the framework's and hooks name nobody.
    # @param trace [Array<String>, nil] The error's backtrace.
    # @param scene [Scene_Base, nil] The screen it came in.
    # @param overflow [Boolean] Whether the error is a stack overflow.
    # @return [Blame] Whom.
    def self.blame(trace, scene, overflow = false)
      parts = Array(trace).map { |frame| Logging.frame_parts(frame) }
      first = parts.index { |path, _line, _name| path !~ Logging::OWN_FILES }
      nearest = Mods.nearest_mod_frame(parts)
      return Blame.new([Mods.mod_of(parts[nearest][0])], nearest == first && !overflow ? :raised : :called) if nearest

      raiser = parts.find { |path, _line, _name| path != Mods.original_file }
      return Blame.new([], :framework) if !overflow && raiser && raiser[0] =~ Logging::OWN_FILES

      owner = screen_owner(scene)
      return Blame.new([owner], :screen) if owner

      mods, method = overflow ? nil : hooked(parts, scene)
      mods ? Blame.new(mods, :hooked, method) : Blame.new([], :none)
    end

    # Names the mod a screen is of: the one whose files hold every method its class defines.
    #
    # @param scene [Scene_Base, nil] The screen.
    # @return [String, nil] The mod's name, nil for a screen of the game.
    def self.screen_owner(scene)
      return nil unless scene

      klass = scene.class
      names = klass.instance_methods(false) + klass.private_instance_methods(false)
      places = names.map { |name| klass.instance_method(name).source_location }.compact.reject { |file, _line| file.tr("\\", "/") =~ Logging::OWN_FILES }
      mods = places.map { |place| Mods.mod_at(place) }.uniq
      mods.size == 1 ? mods[0] : nil
    end

    # Names the mods whose hooks ran before or around the nearest method of a trace any mod hooks
    # so: its before blocks, which ran before its code raised, and its wraps whose blocks are on the
    # trace around it. The method a frame names is the one of its name that begins last above the
    # frame's line in the frame's file, and its hooks ran only when the framework entered it.
    #
    # @remarks Classes that inherit one method share its code, so of their before blocks those of
    #   the screen's own classes count when there are any. A method's after blocks never ran when
    #   its code raised, so they name nobody.
    # @param parts [Array<Array>] The trace's frames, see Logging.frame_parts.
    # @param scene [Scene_Base, nil] The screen it came in.
    # @return [Array(Array<String>, String), nil] The mods and the method; nil for none.
    def self.hooked(parts, scene)
      parts.each_with_index do |(path, line, name), index|
        next unless name && entered_by_hooks?(parts, index)

        hooks = Hooks.hooks_named(name.to_sym).select { |_owner, location, _befores, _wraps| location && location[0].tr("\\", "/") == path && location[1] <= line }
        next if hooks.empty?

        begins = hooks.map { |_owner, location, _befores, _wraps| location[1] }.max
        next if begins_between?(name.to_sym, path, begins, line)

        nearest = hooks.select { |_owner, location, _befores, _wraps| location[1] == begins }
        own = nearest.select { |owner, _location, _befores, _wraps| scene.is_a?(owner) }
        next if own.empty? && runs_unhooked?(scene, name.to_sym, path, begins)

        nearest = own unless own.empty?
        befores = nearest.map { |_owner, _location, blocks, _wraps| mods_of(blocks) }.flatten
        mods = (befores + wraps_on_trace(parts, index)).uniq
        return [mods, "#{name}, a method of the trace"] unless mods.empty?
      end
      nil
    end

    # Tells whether the framework's hooks entered a frame's code, as they enter every hooked call;
    # a class beside a hooked one that shares the code is entered from its caller.
    #
    # @param parts [Array<Array>] The trace's frames, see Logging.frame_parts.
    # @param index [Integer] The frame.
    # @return [Boolean] Whether they did.
    def self.entered_by_hooks?(parts, index)
      outer = parts[index + 1]
      outer ? outer[0] == Mods.original_file : false
    end

    # Names the mods whose wraps of a method run around a frame of its code: going out from the
    # frame, each mod's frame that a hook runs around it, past the framework's own frames, up to
    # the first frame that is neither.
    #
    # @param parts [Array<Array>] The trace's frames, see Logging.frame_parts.
    # @param index [Integer] The frame of the method's code.
    # @return [Array<String>] The mods' names.
    def self.wraps_on_trace(parts, index)
      mods = []
      (index + 1...parts.size).each do |outer|
        path = parts[outer][0]
        next if path =~ Logging::OWN_FILES
        break unless Mods.hook_passes_on?(parts, outer)

        mods << Mods.mod_of(path)
      end
      mods.compact
    end

    # Names the mods whose files hold blocks.
    #
    # @param blocks [Array<Proc>] The blocks.
    # @return [Array<String>] The mods' names, the framework's blocks left out.
    def self.mods_of(blocks)
      blocks.map { |block| Mods.mod_at(block.source_location) }.compact
    end

    # Tells whether a screen runs a hooked method's code as its own method, which none of the
    # hooks wraps, so the frame is the screen's and not a hooked class's.
    #
    # @param scene [Scene_Base, nil] The screen.
    # @param name [Symbol] The method's name.
    # @param path [String] The file of the hooked code, with forward slashes.
    # @param begins [Integer] The line it begins on.
    # @return [Boolean] Whether it does.
    def self.runs_unhooked?(scene, name, path, begins)
      return false unless scene && (scene.class.method_defined?(name) || scene.class.private_method_defined?(name))

      location = scene.class.instance_method(name).source_location
      location ? location[0].tr("\\", "/") == path && location[1] == begins : false
    end

    # Tells whether a method of a name begins in a file past one line up to another, so the code a
    # frame names belongs to it rather than to a hooked method above it.
    #
    # @param name [Symbol] The method's name.
    # @param path [String] The file, with forward slashes.
    # @param from [Integer] The line the hooked method begins on.
    # @param to [Integer] The frame's line.
    # @return [Boolean] Whether one does.
    def self.begins_between?(name, path, from, to)
      ObjectSpace.each_object(Module) do |owner|
        next unless owner.method_defined?(name) || owner.private_method_defined?(name)

        location = owner.instance_method(name).source_location
        return true if location && location[0].tr("\\", "/") == path && location[1] > from && location[1] <= to
      end
      false
    end

    # Reports an error the game closes after: writes its crash report, which a rescue that failed
    # took as the error came, and names it in the log. Never raises, as the game closes all the same.
    #
    # @param error [Exception] The error.
    # @param opening [String] What happened, such as "the game closes after an error".
    def self.report(error, opening)
      log("#{opening}: #{Logging.failure(error)}")
      @report = nil unless @report && @report.error.equal?(error)
      kind, why = @closing
      blame = (from_text(blame_of(error, current_scene)) rescue nil)
      lines = []
      lines << TEXTS[:second] if kind == :second
      lines << blame if blame
      @closed_report = [error, nil]
      @closed_report[1] = write_report(error, "Closed the game as before: #{why || 'the error came outside a screen the guard follows'}.", lines.join(" "), [])
      note_closed(@closed_report[1]) if kind == :second
    rescue Exception => e
      raise if game_exit?(e)

      log("reporting the error the game closes after failed: #{e.class}")
    end

    # Adds to the report of the last rescue that the game closed right after it.
    #
    # @param closing [String, nil] The report of the error that closed it; nil when it has none.
    def self.note_closed(closing)
      return unless @rescue_report && closing

      quietly("adding the close to #{@rescue_report}") do
        text = File.open(@rescue_report, "rb") { |file| file.read }
        text = text.sub(/^Guard:[^\r\n]*/) { |line| format(TEXTS[:closed_after], line, closing.tr("/", "\\")) }
        File.open(@rescue_report, "wb") { |file| file.write(text) }
      end
    end

    # Writes the crash report of an error into its file, or the day's log when the file cannot be
    # written, and names the file in the log.
    #
    # @param error [Exception] The error.
    # @param did [String] What the guard did.
    # @param blame [String] Whom the trace points at, as the player reads it.
    # @param notes [Array<Array(String, String)>] What mods added.
    # @return [String, nil] The file, relative to the game folder; nil when it could not be written.
    def self.write_report(error, did, blame, notes)
      report = @report && @report.error.equal?(error) ? @report : Report.new(error, current_scene, failed_interpreter(error))
      lines = report.lines(blame, did, notes)
      file = Log.write_crash(lines)
      if file
        log("the crash report is in #{file}")
      else
        log("the crash report could not be written into a file, so it follows here")
        lines.each { |line| log("  #{line}") }
      end
      file
    end

    # Lists the frames of a trace for the report: the game's script sections by name, a run of
    # frames that repeats once with how often it repeats.
    #
    # @param trace [Array<String>, nil] The trace.
    # @return [Array<String>] The lines.
    def self.frames(trace)
      named = Array(trace).map { |frame| section_named(frame.to_s.dup) }
      lines = []
      index = 0
      while index < named.size
        size, times = repeat_at(named, index)
        if size
          lines.concat(named[index, size])
          lines << "the #{size} frame(s) above repeat #{times} times in a row"
          index += size * times
        else
          lines << named[index]
          index += 1
        end
      end
      lines
    end

    # Finds a run of frames that repeats from a place on.
    #
    # @param frames [Array<String>] The frames.
    # @param index [Integer] The place.
    # @return [Array(Integer, Integer), nil] The run's size and how often it follows itself; nil for
    #   none.
    def self.repeat_at(frames, index)
      (1..MOST_REPEATED_FRAMES).each do |size|
        run = frames[index, size]
        break if run.size < size

        times = 1
        times += 1 while frames[index + times * size, size] == run
        return [size, times] if times >= LEAST_REPEATS
      end
      nil
    end

    # Names a frame's script section as the game's error log does.
    #
    # @param frame [String] The frame, such as "{0119}:592:in `execute_action'".
    # @return [String] The frame, such as "(Scene_Battle):592:in `execute_action'".
    def self.section_named(frame)
      script = game_script(frame)
      script ? frame.sub(::ErrorLogWriter::ERROR_SECTION, "(#{section_name(script)}):") : frame
    end

    # Tells the name of a section of the game's scripts.
    #
    # @param script [Array] The section, as $RGSS_SCRIPTS holds it.
    # @return [String] Its name, such as "Scene_Battle".
    def self.section_name(script)
      script[1].to_s.dup.force_encoding("UTF-8")
    end

    # Reads the text of a file of code.
    #
    # @param path [String] The file, or a section of the game's scripts as a frame names it, such as
    #   "{0119}".
    # @return [String, nil] The text; nil for code that is in no file.
    def self.code_text(path)
      script = game_script("#{path}:1")
      return game_text(script) if script

      File.file?(path) ? File.open(path, "rb") { |file| file.read } : nil
    end

    # Tells the text of a section of the game's scripts.
    #
    # @param script [Array] The section, as $RGSS_SCRIPTS holds it.
    # @return [String] Its text.
    def self.game_text(script)
      script[3].is_a?(String) ? script[3] : Zlib::Inflate.inflate(script[2])
    end

    # Finds the game's script section a frame names.
    #
    # @param frame [String] The frame.
    # @return [Array, nil] The section as $RGSS_SCRIPTS holds it, nil for a frame of a file.
    def self.game_script(frame)
      return nil unless defined?(::ErrorLogWriter::ERROR_SECTION_NUM) && $RGSS_SCRIPTS && frame =~ ::ErrorLogWriter::ERROR_SECTION_NUM

      $RGSS_SCRIPTS[$1.to_i]
    end

    # Names the mods an error is put down to by their titles, as a list.
    #
    # @param blame [Blame] Whom it is put down to, at least one mod.
    # @return [String] Such as "Gear Compare and Camp Notes".
    def self.titles_of(blame)
      UI.listed(blame.mods.map { |name| title_of(name) })
    end

    # Tells the screen that runs, nil before the first.
    #
    # @return [Scene_Base, nil] The screen.
    def self.current_scene
      defined?(::SceneManager) ? ::SceneManager.scene : nil
    rescue StandardError
      nil
    end

    Run.on_start(LOG_TAG) { Mod_Framework::CrashGuard.install }
  end
end
