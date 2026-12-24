#----------------------------------------------------------------
#  message_notices.rbx
#
#  Changelog:
#      Paulinchen  2026-12-23: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The messages of the map's events that Speech Bubbles shows as toasts: those nobody speaks that
  # tell a gain, a full heal or a locked chest and that nothing after them waits for, as C#'s
  # MessageNotices tells by the event's commands. The event runs on and the player walks on at once.
  # Every other message waits for a key where Speech places it, and with Speech Bubbles off each
  # stays the game's own.
  #
  # It must never interrupt the game, so a message whose toast fails shows as the game's.
  module MessageNotices
    UI = Mod_Framework::UI

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "message notices"

    # Who hooks the game's messages.
    TAG = "Mod Framework message notices"

    # The topics of C#'s MessageTopics.
    NOTICE_TOPIC = "ui.messages.notice"
    TEXT_TOPIC = "ui.messages.notice_text"

    # The interpreter whose command gives or takes an item now, whose message the game may add; nil
    # while none does.
    @telling = nil

    # Hooks the two places an event's message comes from: a Show Text, and the game's own message of
    # the items a command gives.
    def self.install
      return unless defined?(::Game_Interpreter) && ::Game_Interpreter.method_defined?(:item_command_popup_message)

      Hooks.around(::Game_Interpreter, :command_101, TAG) { |interpreter, _args, original| Mod_Framework::MessageNotices.told(interpreter) || original.call }
      Hooks.around(::Game_Interpreter, :item_command_popup_message, TAG) { |interpreter, _args, original| Mod_Framework::MessageNotices.gained(interpreter, original) }
      Hooks.around(::Game_Message, :add, TAG, nil, :guard => lambda { |_message| telling? }) { |_message, args, original| Mod_Framework::MessageNotices.item_told(args[0]) || original.call }
    end

    # Tells whether a command gives or takes an item now.
    #
    # @return [Boolean] Whether one does.
    def self.telling?
      @telling ? true : false
    end

    # Shows a Show Text as a toast where it is a notice, passing over its rows, once a message that
    # still shows ended.
    #
    # @param interpreter [Game_Interpreter] The interpreter that stands on it.
    # @return [Boolean] Whether it did; false leaves the message to the game.
    def self.told(interpreter)
      list = interpreter.instance_variable_get(:@list)
      at = interpreter.instance_variable_get(:@index)
      # A Show Text with a face is a line someone speaks, so its commands are not sent.
      return false unless list[at].parameters[0].to_s.empty? && notice?(interpreter) { running(interpreter) }

      interpreter.send(:wait_for_message)
      last = at
      last += 1 while list[last + 1] && list[last + 1].code == Speech::SHOW_TEXT_LINE
      text = list[at + 1..last].map { |row| row.parameters[0].to_s }.join("\n")
      return false unless show(text, [TAG, text])

      interpreter.instance_variable_set(:@index, last)
      true
    end

    # Runs the game's message of the items a command gave or took, whose texts go through item_told.
    #
    # @param interpreter [Game_Interpreter] The interpreter that runs the command.
    # @param original [Hooks::Original] The game's message.
    def self.gained(interpreter, original)
      @telling = interpreter
      original.call
    ensure
      @telling = nil
    end

    # Shows the game's message of an item in a toast of its own where it is a notice.
    #
    # @param text [String] The message.
    # @return [Boolean] Whether it did; false leaves the message to the game.
    def self.item_told(text)
      interpreter = @telling
      notice?(interpreter) { [[Marshal.dump(interpreter.instance_variable_get(:@list)[interpreter.instance_variable_get(:@index), 1]), 0]] } && show(text)
    end

    # Shows a notice as a toast. Every message that shows as a toast goes through here once, so a mod
    # that wants to hear of them hooks after this method.
    #
    #   Mod_Framework::Hooks.after(Mod_Framework::MessageNotices.singleton_class, :notice, "My Mod") { |text, icon, key| }
    #
    # @param text [String] What it says, without the game's codes.
    # @param icon [Integer, nil] Its icon in the IconSet, nil for none.
    # @param key [Object, nil] What the toast replaces an earlier one by, nil for a toast of its own.
    # @return [Boolean] Whether the toast was queued.
    def self.notice(text, icon, key)
      Mod_Framework.toast(text, :icon => icon, :key => key)
    end

    # Shows a message's text as a notice, without its codes and with its first icon.
    #
    # @param text [String] The text with the game's codes.
    # @param key [Object, nil] What the toast replaces an earlier one by, nil for a toast of its own.
    # @return [Boolean] Whether it did.
    def self.show(text, key = nil)
      plain, icon = Mod_Framework.bridge.call(TEXT_TOPIC, UI::Engine::Escapes.convert(text))
      return false if plain.to_s.empty?

      notice(plain, icon, key)
    rescue => e
      log_once([:show, e.class], "showing a message as a toast FAILED, so it shows as the game's: #{Logging.failure(e)}")
      false
    end

    # Asks C# whether the message an interpreter's command shows is a notice, and logs the answer;
    # a line someone speaks is logged by the speech.
    #
    # @param interpreter [Game_Interpreter] The interpreter.
    # @yieldreturn [Array<Array>] What runs, as running lists it.
    # @return [Boolean] Whether it is.
    def self.notice?(interpreter)
      return false unless own?(interpreter) && shown_here?

      toast, why = Mod_Framework.bridge.call(NOTICE_TOPIC, yield)
      log("#{place_of(interpreter)}: #{toast ? 'a toast' : 'the box'}, #{why}") if why
      toast ? true : false
    rescue => e
      log_once([:notice, e.class], "asking whether a message is a notice FAILED, so it shows as the game's: #{Logging.failure(e)}")
      false
    end
    private_class_method :notice?

    # Tells whether an event of the game's runs an interpreter, not one of a mod's own class or a
    # common event such a one called, whose messages a mod may take itself, such as to replay another
    # player's event.
    #
    # @param interpreter [Game_Interpreter] The interpreter.
    # @return [Boolean] Whether one does.
    def self.own?(interpreter)
      while interpreter
        return false unless interpreter.instance_of?(::Game_Interpreter)

        interpreter = Speech.caller_of(interpreter)
      end
      true
    end
    private_class_method :own?

    # Tells whether messages show as toasts now: Speech Bubbles is on and draws the message, the
    # notices show, so none is missed, and no battle runs, whose events keep the game's own messages.
    #
    # @return [Boolean] Whether they do.
    def self.shown_here?
      Speech.on? && Speech.drawn_here? && !$game_party.in_battle && UI::Engine::Notices.shown?
    end
    private_class_method :shown_here?

    # Lists what runs: the interpreter, then the one that called its common event, and so on, each
    # with its commands as Marshal, which C# reads as it reads the game's maps.
    #
    # @param interpreter [Game_Interpreter] The interpreter.
    # @return [Array<Array>] Each [commands, the place of the one that runs].
    def self.running(interpreter)
      running = []
      while interpreter
        running << [Marshal.dump(interpreter.instance_variable_get(:@list)), interpreter.instance_variable_get(:@index)]
        interpreter = Speech.caller_of(interpreter)
      end
      running
    end
    private_class_method :running

    # Tells where a message is written, for the log.
    #
    # @param interpreter [Game_Interpreter] The interpreter.
    # @return [String] The place.
    def self.place_of(interpreter)
      common = UI::Game.common_event_of(interpreter.instance_variable_get(:@list)).to_i
      "command #{interpreter.instance_variable_get(:@index)} of event #{interpreter.event_id}, map #{$game_map.map_id}#{common > 0 ? ", common event #{common}" : ''}"
    end
    private_class_method :place_of

    Run.on_start("message notices", :dll => true) { Mod_Framework::MessageNotices.install }
  end
end
