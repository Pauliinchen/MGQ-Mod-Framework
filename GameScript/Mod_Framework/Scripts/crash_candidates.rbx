#----------------------------------------------------------------
#  crash_candidates.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Moved the reading of the methods' text to crash_code.rbx
#                            - Created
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

      # Lists the mods that change the methods an error passed or what those call.
      #
      # @param passed [Array<String>] The methods, the innermost first, as Hooks names them.
      # @return [Hash{String => Array<String>}] The methods each mod changes, by the mod's name.
      def self.of(passed)
        found = {}
        seen = {}
        waiting = passed.first(METHODS).map { |label| Code.method_named(label) }.compact.map { |owner, name| [owner, name, 0] }
        until waiting.empty? || seen.size == MOST
          owner, name, depth = waiting.shift
          next if seen[[owner, name]]

          seen[[owner, name]] = true
          definitions, hooks = Hooks.places(owner, name)
          (definitions + hooks).map { |place| Mods.mod_at(place) }.compact.uniq.each { |mod| (found[mod] ||= []) << Hooks.named(owner, name) }
          definitions.each { |place| Code.calls(Code.body(place).join("\n"), owner, name).each { |called, each, far| waiting << [called, each, depth + far] if depth + far <= DEPTH } }
        end
        found
      end
    end
  end
end
