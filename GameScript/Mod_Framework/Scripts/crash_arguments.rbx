#----------------------------------------------------------------
#  crash_arguments.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module CrashGuard
    # Finds the method of a mod that refused a call for its number of arguments, such as a method of
    # the game a mod defined anew with fewer of them.
    #
    # @remarks The game's Ruby raises such an error on the line of the call, so the method that refused
    #   it is not in the trace.
    module Refused
      # What the error says, with how many arguments the call gave.
      COUNT = /\Awrong number of arguments \((\d+) for /

      # What follows the name of a method called with arguments.
      ARGUMENTS = /\A(?:\(\s*[^\s)]|[ \t]+(?!(?:if|unless|and|or|do|then|while|until|rescue|in)\b)(?:[\w"'@$\[(]|:\w|[-*&]\S))/

      # What follows a name that is set or a hash's key, and calls nothing.
      SET = /\A(?:\s*[-+*\/|&]{0,2}=(?![=~>])|:(?!:))/

      # The pieces a line is counted by: words in quotes, names with what stands before them, a hash's
      # keys, and single characters.
      PIECES = /"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*'|=>|::|\w+:(?!:)|\.?[:@$]*[A-Za-z_]\w*[?!]?|\d+|\s+|./

      # What may hold a comma or a bracket that is none: a character, a pattern, a list by %, a text
      # that begins on the next line and the arguments of a lambda without brackets.
      UNCOUNTED = /(?<!\w)\?[^\s\w]|\/\S|(?:\A|[\s(,\[{])%\w?[^\w\s]|<<[-~]?["'A-Z]|->\s*\w/

      # The words that end a call without brackets.
      ENDS = %w[if unless and or do then while until rescue in end]

      # An argument that is itself a call without brackets, which takes the arguments after it.
      INNER_CALL = /[a-z_]\w*[?!]?[ \t]+["'@$:\w]/

      # A hash without braces, whose pairs are one argument together.
      PAIR = /=>|\A\s*\w+:(?!:)/

      # A line that goes on after its end.
      OPEN_END = /[-+*\/|&.=<>\\,?:]\s*\z/

      # The methods that hand on their arguments after the first, the name of the method they run.
      SENDING = %w[send __send__ public_send]

      # The frame found for each error looked at, by its message and the line that raised it, false
      # for none.
      @found = {}

      # Finds where the mod's method that refused a call begins.
      #
      # @param error [Exception] The error.
      # @return [String, nil] The place as a frame of a trace, such as "Patch/Quick_Fight.rb:12:in
      #   `auto_battle'"; nil for any other error and where not one mod alone defines such a method.
      def self.frame(error)
        count = error.is_a?(ArgumentError) ? error.message[COUNT, 1] : nil
        trace = Array(error.backtrace)
        return nil unless count && !own_call?(trace[0])

        raised = trace.find { |frame| !Logging.own_frame?(frame) }
        return nil unless raised

        key = [count, raised]
        @found[key] = find(raised, count.to_i) || false unless @found.key?(key)
        @found[key] || nil
      rescue StandardError => e
        CrashGuard.log("looking for the method that refused its arguments failed: #{Logging.failure(e)}")
        nil
      end

      # Finds the definition of a mod among the methods a line calls that does not take as many
      # arguments as were given.
      #
      # @param raised [String] The frame of the line.
      # @param count [Integer] How many arguments the call gave.
      # @return [String, nil] The definition's place as a frame; nil for none, and where another method
      #   of the line, or one that cannot be told, may have refused them just as well.
      def self.find(raised, count)
        path, line, _name = Logging.frame_parts(raised)
        name, begins = Code.method_at(path, line)
        owner = name && Code.owner_at(path, begins, name.to_sym)
        return nil unless owner

        scene = CrashGuard.current_scene
        own = scene.is_a?(owner) ? scene.class : owner
        text = Code.plain(Code.line(path, line))
        called = Code.calls(text, own, name.to_sym) { |each, rest| gives?(each, rest, count) }
        refusing = called.map { |holder, method, _far| [method, Hooks.definitions(holder, method).find { |each| !takes?(each, count) }] }
        places = refusing.select { |_method, definition| definition }.map { |method, definition| [method, definition.source_location] }
        mods = places.map { |_method, place| Mods.mod_at(place) }.uniq
        return nil unless mods.size == 1 && mods[0]

        method, (file, first) = places[0]
        return nil if count == 0 && places.any? { |each, _place| Code.local?(path, begins, each.to_s) }
        return nil if Code.untold_calls(text, own, name.to_sym).any? { |call| may_refuse?(call, count, path, begins) }

        "#{file.tr("\\", "/")}:#{first}:in `#{method}'"
      end
      private_class_method :find

      # Tells whether a call may give a number of arguments: that number where its text can be counted,
      # else none or some. A super without any hands on those of its method.
      #
      # @param called [String] The call's name.
      # @param rest [String, nil] The text after it, nil for a block made of the name.
      # @param count [Integer] The number.
      # @return [Boolean] Whether it may.
      def self.gives?(called, rest, count)
        return true if rest.nil?

        listed = rest =~ ARGUMENTS ? true : false
        return true if called == "super" && !listed && rest !~ /\A\(/
        return false if rest =~ SET

        number = given(rest)
        return number == count if number
        return listed if count > 0

        !listed || rest =~ /\A\(\s*[*&]/ ? true : false
      end
      private_class_method :gives?

      # Counts the arguments a call gives in its text, a block handed over by & not among them.
      #
      # @param rest [String] The text after the call's name.
      # @return [Integer, nil] The number; nil where the text does not tell it, such as for a splat or a
      #   call that goes on in the next line.
      def self.given(rest)
        return nil if rest =~ UNCOUNTED

        bracketed = rest[0, 1] == "("
        return rest =~ /\A[ \t]+(?:![^=~]|::)/ ? nil : 0 unless bracketed || rest =~ ARGUMENTS

        listed = arguments(bracketed ? rest[1..-1] : rest, bracketed)
        return nil unless listed

        listed.pop if bracketed && listed.last.strip.empty?
        return nil if listed.any? { |each| each =~ /\A\s*(?:\*|\z)/ } || listed[0...-1].any? { |each| each =~ INNER_CALL }

        pairs, others = listed.reject { |each| each =~ /\A\s*&/ }.partition { |each| each =~ PAIR }
        others.size + (pairs.empty? ? 0 : 1)
      end
      private_class_method :given

      # Splits the arguments of a call, what stands in brackets inside them left out.
      #
      # @param text [String] The text from the first argument on.
      # @param bracketed [Boolean] Whether they stand in brackets, else they end with the call.
      # @return [Array<String>, nil] The arguments; nil where they do not end on the line.
      def self.arguments(text, bracketed)
        depth = 0
        listed = [""]
        text.scan(PIECES) do |piece|
          return nil if piece =~ /\A["']/ && (piece.size == 1 || piece.count("{") != piece.count("}"))

          if depth == 0
            return bracketed && piece != ")" ? nil : listed if piece =~ /\A[)\]};]\z/ || ENDS.include?(piece)

            if piece == ","
              listed << ""
              next
            end
          end
          depth -= 1 if piece =~ /\A[)\]}]\z/
          listed.last << piece if depth == 0
          depth += 1 if piece =~ /\A[(\[{]\z/
        end
        bracketed || depth > 0 || listed.last =~ OPEN_END ? nil : listed
      end
      private_class_method :arguments

      # Tells whether a call that cannot be told may be the one that was refused: it runs another
      # method, or a method of its name somewhere does not take the arguments.
      #
      # @param call [Array(String, String, Boolean)] The call, see Code.untold_calls.
      # @param count [Integer] How many arguments the refused call gave.
      # @param path [String] The file of the line.
      # @param begins [Integer] The line its method begins on.
      # @return [Boolean] Whether it may.
      def self.may_refuse?(call, count, path, begins)
        called, rest, bare = call
        return called == "method" || gives?(called, rest, SENDING.include?(called) ? count + 1 : count) if Code::FORWARDING.include?(called)
        return false if !gives?(called, rest, count) || (bare && Code.local?(path, begins, called))

        definitions = Code.definitions(called.to_sym)
        definitions.empty? ? !bare : definitions.any? { |each| !takes?(each, count) }
      end
      private_class_method :may_refuse?

      # Tells whether the framework's own code made the call that raised an error, not its hooks, which
      # pass the arguments of another call on.
      #
      # @param frame [String] The first frame of the error's trace.
      # @return [Boolean] Whether it did.
      def self.own_call?(frame)
        Logging.own_frame?(frame) && Logging.frame_parts(frame)[0] != Mods.original_file
      end
      private_class_method :own_call?

      # Tells whether a method takes a number of arguments.
      #
      # @param method [UnboundMethod] The method.
      # @param count [Integer] The number.
      # @return [Boolean] Whether it does.
      def self.takes?(method, count)
        kinds = method.parameters.map { |kind, _name| kind }
        required = method.arity < 0 ? -method.arity - 1 : method.arity
        count >= required && (kinds.include?(:rest) || count <= required + kinds.count(:opt))
      end
      private_class_method :takes?
    end
  end
end
