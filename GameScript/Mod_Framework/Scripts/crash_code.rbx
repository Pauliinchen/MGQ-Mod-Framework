#----------------------------------------------------------------
#  crash_code.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module CrashGuard
    # Reads what the methods of the game and the mods do from their own text, for what a trace leaves
    # out: the methods they call, the method a line belongs to and the class that has it.
    module Code
      # A method as Hooks names it: its class or module, how it belongs to it, and its name.
      NAMED = /\A([\w:]+)([.#])([^.#]+)\z/

      # A call in a line of code: what it is called on, where that can be told, and the method.
      CALL = /(?<![\w.$@:])(?:(\$[a-z_]\w*|[A-Z]\w*(?:::[A-Z]\w*)*|self)\.)?([a-z_]\w*[?!]?)/

      # A call on what another call or a variable gave, or by a block made of a name, and its method.
      CHAINED = /(?:\.|::|&:)([a-z_]\w*[?!]?)/

      # The methods that run another one, which their own names do not tell.
      FORWARDING = %w[call send __send__ public_send instance_exec class_exec module_exec method new yield]

      # A method kept as an object that runs on the object of the code itself, and one kept in a variable.
      BOUND = /\.bind\(\s*self\s*\)/
      KEPT = /([$@]{0,2}[a-z_]\w*)\.(?:call\b|\()/

      # The line a method begins on, by def or by define_method, up to its name.
      OPENING = /\A\s*(?:(?:private|protected|public)\s+)?(?:def\s+(?:\w+\.)?|(?:[\w.:]+\.)?(?:define_method|define_singleton_method)[\s(]+[:"'])(\w+[?!=]?)/

      # The method each line looked at belongs to, by its file and line: [name, the line it begins on],
      # false for a line of none.
      @methods = {}

      # Whether each line looked at runs the method of the next frame on, by the places of both.
      @running_on = {}

      # Finds a method by the name Hooks gives it.
      #
      # @param label [String] Such as "BattleManager.setup" or "Game_Troop#setup".
      # @return [Array(Module, Symbol), nil] The class that has it and its name; nil for none.
      def self.method_named(label)
        holder, kind, name = label.scan(NAMED)[0]
        owner = holder && constant(holder)
        owner && having(kind == "." ? owner.singleton_class : owner, name.to_sym)
      end

      # Lists the methods a text calls on its own object, on a class or module and on what a global
      # variable holds now.
      #
      # @param text [String] The text, of a method or a line of it.
      # @param owner [Module] The class of its own object.
      # @param name [Symbol] The name of the method the text is of.
      # @yield [called, rest] Tells whether a call counts; every one does without a block.
      # @yieldparam called [String] The call's name.
      # @yieldparam rest [String] The text after it.
      # @return [Array<Array(Module, Symbol, Integer)>] Each method's class and name, and 1 for a call on
      #   another object, 0 for one on its own.
      def self.calls(text, owner, name)
        found = []
        text.scan(CALL) { |call| found << call if !block_given? || yield(call[1], $~.post_match) }
        found.uniq.map { |on, called| resolved(on, called, owner, name) }.compact
      end

      # Lists the calls of a line that cannot be told: on what another call or a variable gave, by a
      # method that runs another one, and of a method its own object is not known to have.
      #
      # @param text [String] The line.
      # @param owner [Module] The class of its own object.
      # @param name [Symbol] The name of the method the line is of.
      # @return [Array<Array(String, String, Boolean)>] Each call's name, the text after it, nil for a
      #   block made of the name, and whether it is called on nothing, as a local variable reads.
      def self.untold_calls(text, owner, name)
        told = []
        found = []
        text.scan(CALL) do |on, called|
          match = $~
          forwards = FORWARDING.include?(called) && !(called == "new" && on =~ /\A[A-Z]/)
          if !forwards && resolved(on, called, owner, name)
            told << match.begin(2)
          elsif on.nil?
            found << [called, match.post_match, true]
          end
        end
        text.scan(CHAINED) { |called,| found << [called, $~[0][0, 1] == "&" ? nil : $~.post_match, false] unless told.include?($~.begin(1)) }
        found
      end

      # Finds the method a call runs.
      #
      # @param on [String, nil] What it is called on, nil for its own object.
      # @param called [String] The call's name.
      # @param owner [Module] The class of its own object.
      # @param name [Symbol] The name of the method the call stands in.
      # @return [Array(Module, Symbol, Integer), nil] See calls; nil where it cannot be told.
      def self.resolved(on, called, owner, name)
        if on.nil? || on == "self"
          above = called == "super" ? Hooks.parent_with(owner, name) : nil
          method = above ? [above, name] : having(owner, called.to_sym)
          method && [*method, 0]
        else
          method = on[0, 1] == "$" ? having(eval(on).class, called.to_sym) : of_constant(on, called.to_sym)
          method && [*method, 1]
        end
      end
      private_class_method :resolved

      # Lists every definition of a method's name in the game, the mods and the engine.
      #
      # @param name [Symbol] The name.
      # @return [Array<UnboundMethod>] The definitions.
      def self.definitions(name)
        holders = []
        ObjectSpace.each_object(Module) do |each|
          holders << each if (each.method_defined?(name) || each.private_method_defined?(name)) && Hooks.own?(each, name)
          holders << each.singleton_class if each.singleton_methods(false).include?(name)
        end
        holders.map { |holder| Hooks.definitions(holder, name) }.flatten
      end

      # Tells whether a name may be a local variable of a method: its text sets it, or takes it as an
      # argument.
      #
      # @param path [String] The file, with forward slashes, or a section of the game's scripts.
      # @param begins [Integer] The line the method begins on.
      # @param name [String] The name.
      # @return [Boolean] Whether it may be.
      def self.local?(path, begins, name)
        lines = lines_of(path)
        text = lines[(begins - 1)..(ending(lines, begins - 1) || begins - 1)].join("\n").sub(OPENING, "")
        word = "(?<![\\w.@$:])#{Regexp.escape(name)}(?![\\w?!])"
        text =~ /\A[^\n;)]*#{word}|#{word}\s*(?:,[^=\n|]*)?[-+*\/%&|^]{0,2}=(?![=~>])|\|[^|\n]*#{word}[^|\n]*\||\bfor\s[^\n;]*#{word}|\brescue\b[^\n;]*=>\s*#{word}/ ? true : false
      end

      # Takes out of a line what would read as a call and is none: words in quotes and comments.
      #
      # @param text [String] The line.
      # @return [String] The line, a range's dots apart from its ends and a call by .() written out.
      def self.plain(text)
        text.gsub(/"[^"#\\]*"|'[^'\\]*'/, '""').sub(/(?:\A|\s)#(?!\{).*/, "").gsub(/\.{2,3}/, " .. ").gsub(".(", ".call(")
      end

      # Finds what a call on a class or module runs, a class's new running its initialize.
      #
      # @param path [String] The constant's name.
      # @param name [Symbol] The method called.
      # @return [Array(Module, Symbol), nil] The class that has the method and its name; nil for none.
      def self.of_constant(path, name)
        holder = constant(path)
        return nil unless holder

        name == :new && holder.is_a?(Class) ? having(holder, :initialize) : having(holder.singleton_class, name)
      end
      private_class_method :of_constant

      # Finds the class a method comes from.
      #
      # @param owner [Module] The class it is called on.
      # @param name [Symbol] The method.
      # @return [Array(Module, Symbol), nil] That class and the name; nil for a method it lacks.
      def self.having(owner, name)
        owner.method_defined?(name) || owner.private_method_defined?(name) ? [owner.instance_method(name).owner, name] : nil
      end
      private_class_method :having

      # Finds a class or module by its name.
      #
      # @param path [String] Its name, such as "Foo::Bar".
      # @return [Module, nil] It; nil for none.
      def self.constant(path)
        found = path.split("::").inject(Object) { |holder, part| holder.is_a?(Module) && holder.const_defined?(part) ? holder.const_get(part) : nil }
        found.is_a?(Module) ? found : nil
      end
      private_class_method :constant

      # Reads the lines of a method, from where it begins to the end at the same indent.
      #
      # @param place [Array(String, Integer)] The file and line it begins at.
      # @return [Array<String>] The lines without comment lines; empty for code whose text cannot be read.
      def self.body(place)
        lines = lines_of(place[0])
        first = place[1] - 1
        return [] unless lines[first] =~ /\bdef\s/

        last = ending(lines, first)
        return [] unless last

        last == first ? [lines[first]] : lines[(first + 1)..last].reject { |line| line =~ /\A\s*#/ }
      end

      # Reads the line of code a frame names.
      #
      # @param path [String] The file, with forward slashes, or a section of the game's scripts.
      # @param line [Integer] The line, from 1.
      # @return [String] The line without the beginning of a method on it; empty for code whose text
      #   cannot be read.
      def self.line(path, line)
        line > 0 ? lines_of(path)[line - 1].to_s.sub(OPENING, "") : ""
      end

      # Tells the method a line of code belongs to: the nearest one begun above it that ends at or
      # after it.
      #
      # @param path [String] The file, with forward slashes, or a section of the game's scripts.
      # @param line [Integer] The line, from 1.
      # @return [Array(String, Integer), nil] Its name and the line it begins on; nil for a line of
      #   none, for a method whose name is made as the code runs and for code that cannot be read.
      def self.method_at(path, line)
        known = @methods[[path, line]]
        return known || nil unless known.nil?

        lines = lines_of(path)
        first = [line, lines.size].min - 1
        first -= 1 while first >= 0 && !(lines[first] =~ OPENING && (ending(lines, first) || first) >= line - 1)
        @methods[[path, line]] = first >= 0 ? [lines[first][OPENING, 1], first + 1] : false
        @methods[[path, line]] || nil
      end

      # Finds the class that has the method that begins at a place, under its name or, once another
      # definition took that, under an alias.
      #
      # @param path [String] The file, with forward slashes, or a section of the game's scripts.
      # @param begins [Integer] The line the method begins on.
      # @param name [Symbol] Its name.
      # @return [Module, nil] The class, the singleton class for a method of a module itself; nil for none.
      def self.owner_at(path, begins, name)
        ObjectSpace.each_object(Module) do |each|
          holders = [each]
          holders << each.singleton_class if each.singleton_methods(false).include?(name)
          holders.each do |holder|
            next unless holder.method_defined?(name) || holder.private_method_defined?(name)
            return holder if (holder.instance_methods(false) + holder.private_instance_methods(false)).any? do |own|
              file, line = holder.instance_method(own).source_location
              line == begins && file.tr("\\", "/") == path
            end
          end
        end
        nil
      end

      # Tells whether a line only runs on the method it replaced, on its own object: by the alias that
      # method is kept under, by its kept method object or by super. A line that starts the method of
      # that name of another object does not.
      #
      # @param path [String] The file, with forward slashes.
      # @param line [Integer] The line, from 1.
      # @param inner [Array] The frame of the method that ran, as Logging.frame_parts gives it.
      # @param name [String] The name both have.
      # @return [Boolean] Whether it does.
      def self.runs_on?(path, line, inner, name)
        key = [path, line, inner[0], inner[1]]
        return @running_on[key] if @running_on.key?(key)

        text = plain_names(line(path, line), name)
        @running_on[key] = !starts_another?(text, name) && (text =~ BOUND || keeps?(path, text, name) || runs_own?(text, inner)) ? true : false
      end

      # Takes a method's name out of a line where it calls nothing: looking its method object up, and
      # as the variable that object is kept in.
      #
      # @param text [String] The line.
      # @param name [String] The method's name.
      # @return [String] The line.
      def self.plain_names(text, name)
        word = Regexp.escape(name)
        text.gsub(/\b(?:instance_)?method[\s(]+[:"']#{word}(?![\w?!])|(?<![\w.@$:])#{word}(?=\.bind\()/, "")
      end
      private_class_method :plain_names

      # Tells whether a line names a method to start it, a class's new for its initialize.
      #
      # @param text [String] The line.
      # @param name [String] The method's name.
      # @return [Boolean] Whether it does.
      def self.starts_another?(text, name)
        text =~ /(?<![\w@$])#{Regexp.escape(name)}(?![\w?!])/ || (name == "initialize" && text =~ /(?<![\w@$:])new\b/) ? true : false
      end
      private_class_method :starts_another?

      # Tells whether a line runs a method object its file keeps in a variable under the method's name.
      #
      # @param path [String] The file, with forward slashes.
      # @param text [String] The line.
      # @param name [String] The method's name.
      # @return [Boolean] Whether it does.
      def self.keeps?(path, text, name)
        text.scan(KEPT).flatten.any? do |variable|
          lines_of(path).any? { |each| each =~ /(?<![\w@$])#{Regexp.escape(variable)}\s*(?:\|\|)?=\s*(?:self\.|[A-Z][\w:]*\.)?method[\s(]+[:"']#{Regexp.escape(name)}(?![\w?!])/ }
        end
      end
      private_class_method :keeps?

      # Tells whether a line calls the method that ran on its own object: by super, or under a name
      # that is an alias of it.
      #
      # @param text [String] The line.
      # @param inner [Array] The frame of the method that ran.
      # @return [Boolean] Whether it does.
      def self.runs_own?(text, inner)
        path, line = inner
        hooked = path == Mods.original_file
        begun = hooked ? nil : method_at(path, line)
        text.scan(CALL).any? do |on, called|
          next false unless on.nil? || on == "self"

          called == "super" || definitions(called.to_sym).any? do |method|
            file, first = method.source_location
            file && file.tr("\\", "/") == path && (hooked || (begun && begun[1] == first))
          end
        end
      end
      private_class_method :runs_own?

      # Reads the lines of a file of code.
      #
      # @param path [String] The file or the section of the game's scripts.
      # @return [Array<String>] The lines; empty for code whose text cannot be read.
      def self.lines_of(path)
        CrashGuard.code_text(path).to_s.dup.force_encoding("ASCII-8BIT").split(/\r?\n/)
      end
      private_class_method :lines_of

      # Finds the line a method ends on: its own for one written on one line, else the first end, or
      # closing brace, at its indent.
      #
      # @param lines [Array<String>] The lines of the file.
      # @param first [Integer] The place of the line it begins on.
      # @return [Integer, nil] The place of the last line; nil for a method without an end.
      def self.ending(lines, first)
        return first if lines[first] =~ /(?:\bend|\})\s*\z/

        indent = lines[first][/\A\s*/]
        (first + 1...lines.size).find { |index| lines[index] =~ /\A#{indent}(?:end\b|\})/ }
      end
      private_class_method :ending
    end
  end
end
