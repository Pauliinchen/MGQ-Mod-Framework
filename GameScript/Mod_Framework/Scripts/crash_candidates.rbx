#----------------------------------------------------------------
#  crash_candidates.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module CrashGuard
    # The mods that may be part of an endless loop: those that change a method the error of the full
    # stack passed, or one that method calls. They are leads for the log, never named to the player,
    # since changing a method on the way proves nothing.
    #
    # @remarks The game's Ruby keeps one line of trace at most for a full stack, so the calls are read
    #   from the methods' own text. A call on a value only the running code knows is not followed.
    module Candidates
      # How many of the innermost methods the error passed are looked at: the innermost may be one the
      # loop only calls on its way.
      METHODS = 2

      # How many calls on another object deep the calls are followed: from a fight's start through its
      # troop to its enemies.
      DEPTH = 2

      # The most methods looked at.
      MOST = 80

      # A method as Hooks names it: its class or module, how it belongs to it, and its name.
      NAMED = /\A([\w:]+)([.#])([^.#]+)\z/

      # A call in a line of code: what it is called on, where that can be told, and the method.
      CALL = /(?<![\w.$@:])(?:(\$[a-z_]\w*|[A-Z]\w*(?:::[A-Z]\w*)*|self)\.)?([a-z_]\w*[?!]?)/

      # Lists the mods that change the methods an error passed or what those call.
      #
      # @param passed [Array<String>] The methods, the innermost first, as Hooks names them.
      # @return [Hash{String => Array<String>}] The methods each mod changes, by the mod's name.
      def self.of(passed)
        found = {}
        seen = {}
        waiting = passed.first(METHODS).map { |label| method_named(label) }.compact.map { |owner, name| [owner, name, 0] }
        until waiting.empty? || seen.size == MOST
          owner, name, depth = waiting.shift
          next if seen[[owner, name]]

          seen[[owner, name]] = true
          definitions, hooks = Hooks.places(owner, name)
          (definitions + hooks).map { |place| Mods.mod_at(place) }.compact.uniq.each { |mod| (found[mod] ||= []) << Hooks.named(owner, name) }
          definitions.each { |place| calls(place, owner, name).each { |called, each, far| waiting << [called, each, depth + far] if depth + far <= DEPTH } }
        end
        found
      end

      # Finds a method by the name Hooks gives it.
      #
      # @param label [String] Such as "BattleManager.setup" or "Game_Troop#setup".
      # @return [Array(Module, Symbol), nil] The class that has it and its name; nil for none.
      def self.method_named(label)
        holder, kind, name = label.scan(NAMED)[0]
        owner = holder && constant(holder)
        owner && having(kind == "." ? owner.singleton_class : owner, name.to_sym)
      end
      private_class_method :method_named

      # Lists the methods a method's text calls on its own object, on a class or module and on what a
      # global variable holds now.
      #
      # @param place [Array(String, Integer)] The file and line the method begins at.
      # @param owner [Module] The class that has it.
      # @param name [Symbol] Its name.
      # @return [Array<Array(Module, Symbol, Integer)>] Each method's class and name, and 1 for a call on
      #   another object, 0 for one on its own.
      def self.calls(place, owner, name)
        body(place).join("\n").scan(CALL).uniq.map do |on, called|
          if on.nil? || on == "self"
            above = called == "super" ? Hooks.parent_with(owner, name) : nil
            found = above ? [above, name] : having(owner, called.to_sym)
            found && [*found, 0]
          else
            found = on[0, 1] == "$" ? having(eval(on).class, called.to_sym) : of_constant(on, called.to_sym)
            found && [*found, 1]
          end
        end.compact
      end
      private_class_method :calls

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
        lines = CrashGuard.code_text(place[0]).to_s.split(/\r?\n/)[(place[1] - 1)..-1] || []
        return [] unless lines[0] =~ /\bdef\s/
        return lines.first(1) if lines[0] =~ /\bend\s*\z/

        indent = lines[0][/\A\s*/]
        last = (1...lines.size).find { |index| lines[index] =~ /\A#{indent}end\b/ } || 0
        lines[1..last].reject { |line| line =~ /\A\s*#/ }
      end
      private_class_method :body
    end
  end
end
