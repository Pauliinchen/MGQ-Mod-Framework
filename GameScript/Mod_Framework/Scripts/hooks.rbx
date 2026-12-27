#----------------------------------------------------------------
#  hooks.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Listed the definitions of a method past its hooks
#                            - Kept the hooks of methods whose code the framework replaces
#                            - Handed the method's block to a wrap that runs it itself
#      Paulinchen  2026-12-27: Had a hook of a method its class inherits run the method the parent has at the call, not at the hook
#      Paulinchen  2026-12-27: Told where the definitions and the hooks of a method begin
#                            - Had a hook of a method its class inherits run the method the parent has at the call, not at the hook
#                            - Kept the hooks of methods whose code the framework replaces
#      Paulinchen  2026-12-26: Ran a method's original from its wrapped code itself, which leaves one call of the hooks open around it
#                            - Let an after block end what the block before the method began, however the call ends
#      Paulinchen  2026-12-25: Named who changes a method: the tags that hook it and the mods that define it
#      Paulinchen  2026-12-24: Let code run in a game method itself, before and after it, and answer for the methods inside it while they are the game's own
#                            - Let a guard be code, which a wrapped method asks without calling its wrap
#                            - Noted the hooked methods the error of a full stack passed
#      Paulinchen  2026-12-21: Logged a failing guard once in its tag's log, as a failing block
#                            - Wrote the call a guard sends to the original with the code that writes the original's calls
#      Paulinchen  2026-12-20: Listed the hooks that run before or around the methods of a name, with where their own code begins
#                            - Told where a method's own code begins past its hooks
#      Paulinchen  2026-12-15: Kept every wrap in its method while scripts load, whatever its gate, so a plugin that wraps the method then keeps it
#                            - Logged what the scripts of one load hook as one line per tag
#                            - Let a block turn a gate off without the method's other blocks missing a call
#                            - Named the code a tag's hook of a method wraps
#      Paulinchen  2026-12-09: Timed each mod's blocks on the methods the game calls once a tick and the game's own Graphics.update
#                            - Let a lending wrap keep nothing of a call past it, so the object and arguments of its last call are still collected
#      Paulinchen  2026-12-03: Refused a guard on a tag whose first wrap of a method took none, logged
#                            - Let around take a guard that sends the calls it refuses straight to the original
#      Paulinchen  2026-12-02: Kept a later definition between two wraps in the method when the wraps are linked anew
#                            - Ran the blocks before and after a method as methods of its class and lent their wrap its list of arguments
#                            - Left a method a gate does not change alone, its later definition unlogged
#                            - Lent a wrap of a method with optional arguments its arguments one by one, making no list of them
#                            - Put the original of a method back while the gate of its hooks is off
#                            - Told whether a method is the original a wrap keeps
#                            - Kept the wraps where the methods a first load wrapped reach them after a second load
#                            - Wrapped a method in code that takes its arguments one by one, making no list of them
#                            - Let around lend its original and arguments to every call where asked
#                            - Ran a block that takes no arguments with instance_eval
#                            - Kept a wrapped protected method protected
#      Paulinchen  2026-11-07: Ran the original of around through a plain object instead of a lambda made at every call
#      Paulinchen  2026-10-30: Counted the hooks on a method
#                            - Added outermost blocks
#                            - Logged a registration after the run at once
#      Paulinchen  2026-10-28: Moved into the Mod Framework from core_hooks.rbx
#                            - Logged a failing block in the log of the mod that registered it
#                            - Checked in report that every wrap is still in place
#                            - Left holding the player to MGQ Online
#      Paulinchen  2026-10-12: Let around run the original with other arguments
#      Paulinchen  2026-10-08: Counted and named the distinct methods in report
#                            - Kept a wrap of around only once the method was wrapped
#                            - Logged the hooks as one line per script through report
#      Paulinchen  2026-10-07: Gave around the script that registers
#                            - Logged each hook, each wrap and who holds the player
#      Paulinchen  2026-10-06: Kept the map's menu shut through MGQ_MpGame
#      Paulinchen  2026-10-04: Renamed from mp_hooks.rbx
#      Paulinchen  2026-10-03: Added around and hold_player
#                            - Logged through MGQ_MpLog
#                            - Kept each method's blocks ready in their order
#      Paulinchen  2026-10-02: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Wraps the game methods several mods follow, such as Scene_Map#update, once each, and runs the
  # blocks the mods register before, after or around them.
  #
  # Mods register here instead of wrapping a method themselves, so none depends on how the others
  # wrapped it. A failing block is logged in the log of the mod that registered it: a log is any
  # object with a log(message) method, such as a mod's own module.
  module Hooks
    # The arguments of every call of a method that takes none, so such a call makes no list of them.
    NO_ARGS = [].freeze

    # Every wrap by its number, which the code of its wrapped method names.
    #
    # The wrapped methods are made from code, as only such a method takes a fixed number of arguments
    # without a list of them, and such code reaches the wrap through this list. The list is a global,
    # since a game method a first load of the framework's scripts wrapped keeps its code after a
    # second load, whose list would number other wraps.
    WRAPS = ($mod_framework_wraps ||= [])

    # Whether the code of each wrap of inline runs now, by the wrap's place in it, which that code
    # asks itself; a global, as WRAPS is.
    ANSWERING = ($mod_framework_answering ||= [])

    # What starts the name of every original a wrap keeps, see original_name.
    ORIGINAL = "mod_framework_"

    # The names original_name gives.
    ORIGINAL_NAME = /\A#{ORIGINAL}[a-z]+_\d+_/

    # What a lending wrap's code takes for an optional argument the call did not give; a global, as
    # WRAPS is, since the wrapped methods' code names it.
    UNSET = ($mod_framework_unset ||= Object.new.freeze)

    # The code that names UNSET in the code of the wrapped methods.
    UNSET_CODE = "::Mod_Framework::Hooks::UNSET"

    # What changers names a definition of a method that came after its hooks.
    LATER_CODE = "later code"

    # The code that names this module in the code of the wrapped methods.
    HOOKS_CODE = "::Mod_Framework::Hooks"

    # The code that names FrameTimes in the code of the originals and the wrapped methods.
    TIMES_CODE = "::Mod_Framework::FrameTimes"

    # How many of the hooked methods the error of a full stack passed are noted, the innermost.
    OVERFLOW_METHODS = 3

    # The seconds past which a hooked method the error of a full stack passes counts for a new one.
    OVERFLOW_SECONDS = 1

    # The kind and the number of a name original_name gave.
    ORIGINAL_KIND, ORIGINAL_NUMBER = /\A#{ORIGINAL}([a-z]+)_/, /\A#{ORIGINAL}[a-z]+_(\d+)_/

    # The original of a method around wrapped, for one call, which the wrap's block runs.
    #
    # A plain object, since a lambda made at every call of a hot method carries the whole call along.
    # A lending wrap gives a running call one no other call holds, so fibers that wait inside the
    # method never share one.
    class Original
      # @return [Object] The object the method runs on.
      attr_reader :object

      # @return [Array] The method's arguments.
      attr_reader :args

      # @return [Proc, nil] The method's block, for a wrap that runs it itself in place of the original.
      attr_reader :block

      # @return [Exception, nil] What the original raised, so the wrap does not log it as its block's
      #   failure.
      attr_reader :raised

      # @return [Integer] How many arguments the call gave, of a method with optional ones.
      attr_accessor :given

      # @return [Integer, nil] The account that called the timed method, which runs the original
      #   again, see FrameTimes; nil for a method that is not timed.
      attr_accessor :outer

      # The class of the originals of a method of each fixed number of arguments, by that number.
      @sized = {}

      # Keeps the original's name and the list its calls' arguments go into.
      #
      # @param name [Symbol] The original's name.
      # @param args [Array, nil] The list of a method of a fixed number of arguments, nil for one whose
      #   every call brings its own.
      def initialize(name, args)
        @name = name
        @args = args
      end

      # Starts a call.
      #
      # @param object [Object] The object the method runs on.
      # @param block [Proc, nil] The method's block.
      # @param args [Array, nil] The call's own arguments, nil to keep the list the wrap fills.
      # @return [Original] Itself.
      def start(object, block, args)
        @object = object
        @block = block
        @raised = nil
        @args = args if args
        self
      end

      # Lets go of what the call ran on and with, once it ended.
      #
      # @remarks A lending wrap keeps its original for the next call, which would else keep this
      #   call's object and arguments from the collector, such as a window the game dropped.
      # @return [Original] Itself.
      def finish
        @object = nil
        @block = nil
        @raised = nil
        @outer = nil
        if instance_of?(Original)
          @args = nil
        elsif !@args.frozen?
          @args.fill(nil)
        end
        self
      end

      # Runs the original with the method's arguments, or with those it is given.
      #
      # @param given [Array] Other arguments; none for the method's own.
      # @return [Object] What the original returns.
      def call(*given)
        around = @outer && FrameTimes.enter(@outer)
        @object.__send__(@name, *(given.empty? ? @args : given), &@block)
      rescue Exception => raised
        @raised = raised
        raise
      ensure
        FrameTimes.enter(around) if around
      end

      # Tells the class of the originals of a method of a number of arguments: for a fixed number one
      # whose call takes each argument on its own, the method's own where none is given, so a call
      # without arguments makes no list of them.
      #
      # @param arity [Integer] The method's arity, negative for a method of a varying number.
      # @return [Class] Original or the class made for the number.
      def self.sized(arity)
        return self if arity < 0
        return @sized[arity] if @sized[arity]

        params = (0...arity).map { |each| "a#{each} = @args[#{each}]" }.join(", ")
        passed = (0...arity).map { |each| ", a#{each}" }.join
        sized = Class.new(self)
        sized.class_eval(<<-RUBY, __FILE__, __LINE__ + 1)
          def call(#{params})
            around = @outer && #{TIMES_CODE}.enter(@outer)
            @object.__send__(@name#{passed}, &@block)
          rescue Exception => raised
            @raised = raised
            raise
          ensure
            #{TIMES_CODE}.enter(around) if around
          end
        RUBY
        @sized[arity] = sized
      end

      # Tells the class of the originals of a method of required and optional arguments, whose call
      # takes each on its own and runs the original with as many as the call gave, or as it is given.
      #
      # @param required [Integer] The required arguments.
      # @param total [Integer] The arguments in all.
      # @return [Class] The class made for the numbers.
      def self.optional(required, total)
        key = [required, total]
        return @sized[key] if @sized[key]

        params = (0...total).map { |each| "a#{each} = #{UNSET_CODE}" }.join(", ")
        taken = (0...total).map { |each| "a#{each} = @args[#{each}] if a#{each}.equal?(#{UNSET_CODE}) && @given > #{each}\n" }.join
        sized = Class.new(self)
        sized.class_eval(<<-RUBY, __FILE__, __LINE__ + 1)
          def call(#{params})
            around = @outer && #{TIMES_CODE}.enter(@outer)
            #{taken}#{nested_call((0...total).map { |each| "a#{each}" }, required) { |given| "@object.__send__(#{['@name', *given, '&@block'].join(', ')})" }}
          rescue Exception => raised
            @raised = raised
            raise
          ensure
            #{TIMES_CODE}.enter(around) if around
          end
        RUBY
        @sized[key] = sized
      end

      # Writes a call of the original with the arguments up to the last one given.
      #
      # @param names [Array<String>] The names of all the arguments.
      # @param required [Integer] The required arguments.
      # @yieldparam given [Array<String>] The names of the arguments one of the calls passes.
      # @yieldreturn [String] That call's code.
      # @return [String] The code.
      def self.nested_call(names, required)
        total = names.size
        calls = (required..total).map { |count| yield names.first(count) }
        code = calls[total - required]
        (total - 1).downto(required) { |index| code = "(#{names[index]}.equal?(#{UNSET_CODE}) ? #{calls[index - required]} : #{code})" }
        code
      end
    end

    # What a wrap of either kind keeps for Hooks.relink.
    module Linked
      # @return [Symbol] The name the wrap's own code is kept under, see Hooks.define.
      attr_accessor :own_name

      # @return [Boolean] Whether the code the wrap wrapped is a later definition of the method,
      #   such as a plugin's, which relink keeps in place.
      attr_accessor :over_foreign

      # Writes the wrapped method's own call of its original.
      #
      # @remarks Its name and not a send of it, since each call open around an event's commands takes
      #   of the small stack the game gives an event.
      # @param given [Array<String>] The names of the arguments it passes.
      # @return [String] The code.
      def original_call(given)
        "#{@original}(#{[*given, '&block'].join(', ')})"
      end
    end

    # The wrap of a method that runs the blocks registered before and after it.
    #
    # The wrapped method's code runs the blocks and the original itself, so while the original runs
    # no call of the hooks is open but the method's own. Each list of blocks is replaced whole by
    # list_ready, so a block that turns a gate leaves the running list as it is.
    #
    # A call of a method of a fixed number of arguments borrows the list of them the call before gave
    # back, so no block may keep it past the call; each block gets the arguments one by one.
    class Follow
      include Linked

      # @return [Boolean] Whether the wrap ran.
      attr_accessor :ran

      # @return [Array<Array>] The blocks that run before the method, see Hooks.listed.
      attr_reader :before

      # @return [Array<Array>] The blocks that run after it, once it returned.
      attr_reader :after

      # @return [Array<Array>] The blocks that end what a block before it began, however it ends.
      attr_reader :paired

      # @return [String] The moment before the method, for the log.
      attr_reader :before_label

      # @return [String] The moment after the method, for the log.
      attr_reader :after_label

      # @return [Symbol] The name the method's code before the wrap is kept under.
      attr_reader :original

      # Keeps what the wrap runs.
      #
      # @param original [Symbol] The original's name.
      # @param label [String] The method, such as "Scene_Map#update", for the log.
      # @param arity [Integer] The method's arity.
      def initialize(original, label, arity)
        @original = original
        @arity = arity
        @spare = nil
        place([], [], [])
        @before_label = "before #{label}"
        @after_label = "after #{label}"
        @timed_as = FrameTimes.original_account(label)
        @ran = false
      end

      # Puts the lists of blocks in place, which a registration and a gate replace.
      #
      # @param before [Array<Array>] The blocks before the method in the order they run.
      # @param after [Array<Array>] Those after it.
      # @param paired [Array<Array>] Those that end what a block before it began.
      def place(before, after, paired)
        @before = before
        @after = after
        @paired = paired
      end

      # Tells whether the wrap runs: while a block whose gate is on is registered, see Hooks.gate,
      # and always while it times the method's original, see FrameTimes.original_account.
      #
      # @return [Boolean] Whether it does.
      def on?
        @timed_as || !(@before.empty? && @after.empty? && @paired.empty?)
      end

      # Gives a call of a method of a fixed number of arguments the list of them: the one the call
      # before gave back, else a new one.
      #
      # @return [Array] The list.
      def lend
        args = @spare || Array.new(@arity)
        @spare = nil
        args
      end

      # Takes a call's list of arguments back for the next call.
      #
      # @param args [Array] The list lend gave.
      def give_back(args)
        @spare = args.fill(nil)
      end

      # Enters the original's account: for the game's own Graphics.update the tick's drawing, see
      # FrameTimes.drawing.
      #
      # @return [Integer] The account that ran before.
      def enter_original
        @timed_as == FrameTimes::ENGINE ? FrameTimes.drawing : FrameTimes.enter(@timed_as)
      end

      # Writes the body of the wrapped method, which runs the blocks before it, the original and the
      # blocks after it.
      #
      # @remarks The paired blocks are read before the first block runs, so a gate that turns during
      #   the call leaves none out whose block before the method ran.
      # @param wrap [String] The code that reaches the wrap.
      # @param params [Array<String>] The names of a fixed number of arguments, nil for a varying
      #   number, which the method then takes as args.
      # @return [String] The code.
      def code(wrap, params)
        lending = params && !params.empty?
        taken = if lending then "args = wrap.lend\n#{params.each_with_index.map { |param, index| "args[#{index}] = #{param}\n" }.join}"
                elsif params then "args = #{HOOKS_CODE}::NO_ARGS\n"
                end
        <<-RUBY
          wrap = #{wrap}
          wrap.ran = true
          paired = wrap.paired
          #{taken}
          begin
            #{HOOKS_CODE}.run(self, wrap.before, wrap.before_label, args) unless wrap.before.empty?
            #{result_code(original_call(params || ['*args']))}
            #{HOOKS_CODE}.run(self, wrap.after, wrap.after_label, args) unless wrap.after.empty?
            result
          ensure
            #{HOOKS_CODE}.run(self, paired, wrap.after_label, args) unless paired.empty?
            #{'wrap.give_back(args)' if lending}
          end
        RUBY
      end

      # Writes the line that keeps what the original returns, run under its account where the method
      # is timed.
      #
      # @param call [String] The code of the original's call.
      # @return [String] The code.
      def result_code(call)
        return "result = #{call}" unless @timed_as

        "outer = wrap.enter_original\nbegin\nresult = #{call}\nensure\n#{TIMES_CODE}.enter(outer) if outer\nend"
      end
    end

    # The wrap of a method that runs a tag's code before and after it, in the method itself, see
    # Hooks.inline.
    #
    # @remarks The method asks ANSWERING itself whether its code runs, since a script that aliased it
    #   keeps the method as it was compiled, which no link reaches.
    class Inline
      include Linked

      # @return [Symbol] The name the method's code before the wrap is kept under.
      attr_reader :original

      # @return [String] Who registered.
      attr_reader :tag

      # Keeps the code and the methods it answers for as they are now.
      #
      # @param original [Symbol] The original's name.
      # @param tag [String] Who registered.
      # @param options [Hash] :before, :after and :answers, see Hooks.inline.
      def initialize(original, tag, options)
        @place = ANSWERING.size
        @original = original
        @tag = tag
        @before = options[:before]
        @after = options[:after]
        @answers = (options[:answers] || []).map { |owner, name| [owner, name, owner.instance_method(name)] }
        look_at_answers
      end

      # Has the code run while every method it answers for is as it found it.
      def look_at_answers
        ANSWERING[@place] = @answers.all? { |owner, name, method| owner.instance_method(name) == method }
      end

      # Tells that the method keeps the wrap, which leaves its code out by itself.
      #
      # @return [Boolean] Always true.
      def on?
        true
      end

      # Tells that it ran, as a later definition without it does all the method did.
      #
      # @return [Boolean] Always true.
      def ran
        true
      end

      # Writes the body of the method: the code before, the original and the code after.
      #
      # @param _wrap [String] The code that reaches the wrap.
      # @param params [Array<String>, nil] The names of the arguments, nil for a varying number.
      # @return [String] The code.
      def code(_wrap, params)
        call = "__send__(#{@original.inspect}#{(params || ['*args']).map { |param| ", #{param}" }.join}, &block)"
        "#{runs(@before)}#{@after ? "answer = #{call}\n#{runs(@after)}answer" : call}"
      end

      # Writes a part of the code so it runs while it answers.
      #
      # @param part [String, nil] The part, nil for none.
      # @return [String] The code.
      def runs(part)
        return "" unless part

        @answers.empty? ? "#{part}\n" : "if $mod_framework_answering[#{@place}]\n#{part}\nend\n"
      end
      private :runs
    end

    # The wrap of a method that runs a tag's block in place of the method.
    class Around
      include Linked

      # @return [Boolean] Whether the wrap ran.
      attr_reader :ran

      # @return [Symbol] The name the method's code before the wrap is kept under.
      attr_reader :original

      # @return [String] Who registered.
      attr_reader :tag

      # @return [Proc] The tag's block.
      attr_reader :body

      # @return [String, nil] The gate the wrap runs behind, nil for none.
      attr_reader :gate

      # @return [Proc, nil] What a guarded wrap asks before every call, nil for none or one as code.
      attr_reader :guard

      # @return [Array<Integer>, nil] The required and all arguments of a method with optional ones
      #   whose code takes them one by one, nil for any other.
      attr_reader :optional

      # @return [Integer, nil] The account the block's time goes to, see FrameTimes; nil for a method
      #   that is not timed.
      attr_accessor :account

      # @return [Boolean, String] Whether the method's code asks a guard before every call, or the code
      #   it asks.
      attr_reader :guarded

      # Keeps what the wrap runs.
      #
      # @param original [Symbol] The original's name.
      # @param arity [Integer] The method's arity.
      # @param tag [String] Who registered.
      # @param label [String] "around" and the method, for the log.
      # @param optional [Array<Integer>, nil] The required and all arguments of a method with optional
      #   ones whose code takes them one by one, nil for any other.
      # @param guarded [Boolean, String] Whether the method's code asks a guard before every call, or
      #   the code it asks.
      def initialize(original, arity, tag, label, optional = nil, guarded = false)
        @original = original
        @arity = arity
        @optional = optional
        @guarded = guarded
        @sized = optional ? Original.optional(*optional) : Original.sized(arity)
        @tag = tag
        @label = label
        @ran = false
      end

      # Puts the tag's block in place, which a registration of the tag again replaces.
      #
      # A lending wrap hands every call the original and list of arguments the call before gave back,
      # so its block must keep neither past the call.
      #
      # @param body [Proc] The block.
      # @param logger [#log, nil] Where the block's failure is logged.
      # @param lending [Boolean] Whether every call borrows the original and the arguments.
      # @param gate [String, nil] The gate the wrap runs behind, nil for none.
      # @param guard [Proc, nil] What a guarded wrap asks before every call, nil to run the block for
      #   every call.
      def place(body, logger, lending, gate = nil, guard = nil)
        @body = body
        @logger = logger
        @lending = lending
        @gate = gate
        @guard = guard
        @spare = nil
      end

      # Tells whether the guard refuses a call, which then runs the original at once.
      #
      # @param object [Object] The object the method runs on.
      # @return [Boolean] Whether the guard answered false or nil.
      def refuses?(object)
        @ran = true
        @guard ? !@guard.call(object) : false
      rescue => error
        Hooks.failed(@logger, @guard, "#{@tag} failed the guard of #{@label}: #{error.class}: #{error.message}")
        raise
      end

      # Tells whether the wrap runs: always without a gate, else while its gate is on.
      #
      # @return [Boolean] Whether it does.
      def on?
        @gate.nil? || Hooks.gate_on?(@gate)
      end

      # Gives a call its original: the one the call before gave back while lending, else a new one.
      #
      # @param object [Object] The object the method runs on.
      # @param block [Proc, nil] The method's block.
      # @param args [Array, nil] The arguments of a method of a varying number, nil for the original's
      #   own list, which the method's code fills.
      # @return [Original] The original.
      def lend(object, block, args)
        original = @spare || @sized.new(@original, @arity == 0 ? NO_ARGS : @arity > 0 ? Array.new(@arity) : (@optional && Array.new(@optional[1])))
        @spare = nil
        original.start(object, block, args)
      end

      # Runs a call through the tag's block, or the original alone while the wrap's gate is off and a
      # later definition of the method still calls the wrap, see Hooks.gate.
      #
      # The block's errors reach the game as the method's own would, logged once in the block's log
      # when the block itself failed.
      #
      # @param original [Original] The call's original, see lend.
      # @return [Object] What the block returns.
      def run(original)
        @ran = true
        return original.call unless on?

        original.outer = FrameTimes.enter(@account) if @account
        @body.call(original.object, original.args, original)
      rescue => error
        Hooks.failed(@logger, @body, "#{@tag} failed #{@label}: #{error.class}: #{error.message}") unless error.equal?(original.raised)
        raise
      ensure
        FrameTimes.enter(original.outer) if original.outer
        @spare = original.finish if @lending
      end

      # Writes the body of the wrapped method, which hands each call to the wrap.
      #
      # An optional argument the call did not give is nil in the block's args.
      #
      # @param wrap [String] The code that reaches the wrap.
      # @param params [Array<String>] The names of a fixed number of arguments, nil for a varying
      #   number, which the method then takes as args.
      # @return [String] The code.
      def code(wrap, params)
        return "#{opening(wrap, params)}wrap.run(wrap.lend(self, block, args))" if params.nil?
        return code_of_optional(wrap, params) if @optional

        filled = params.each_with_index.map { |param, index| "original.args[#{index}] = #{param}\n" }.join
        "#{opening(wrap, params)}original = wrap.lend(self, block, nil)\n#{filled}wrap.run(original)"
      end

      # Writes the lines that reach the wrap and, for a guarded one, run the original at once for a
      # call its guard refuses, before the call borrows anything.
      #
      # @param wrap [String] The code that reaches the wrap.
      # @param params [Array<String>, nil] The names of the arguments, nil for a varying number.
      # @return [String] The code.
      def opening(wrap, params)
        reach = "wrap = #{wrap}\n"
        return reach unless @guarded

        names = params || ["*args"]
        refusal = "return #{Original.nested_call(names, @optional ? @optional[0] : names.size) { |given| original_call(given) }}"
        @guarded.is_a?(String) ? "#{refusal} unless #{@guarded}\n#{reach}" : "#{reach}#{refusal} if wrap.refuses?(self)\n"
      end

      # Writes the body of a wrapped method with optional arguments, which tells the original how
      # many the call gave.
      #
      # @param wrap [String] The code that reaches the wrap.
      # @param params [Array<String>] The names of all the arguments.
      # @return [String] The code.
      def code_of_optional(wrap, params)
        required, total = @optional
        filled = params.each_with_index.map do |param, index|
          index < required ? "original.args[#{index}] = #{param}\n" : "original.args[#{index}] = #{param}.equal?(#{UNSET_CODE}) ? nil : #{param}\n"
        end.join
        given = total.to_s
        (total - 1).downto(required) { |index| given = "(#{params[index]}.equal?(#{UNSET_CODE}) ? #{index} : #{given})" }
        "#{opening(wrap, params)}original = wrap.lend(self, block, nil)\n#{filled}original.given = #{given}\nwrap.run(original)"
      end
    end

    # The blocks by method, then by when they run (:before, :after or :paired), then by the tag that
    # registered them: each [block, log, whether it stays outermost, gate, runner, account], see
    # listed.
    @blocks = {}

    # The wrap of each method that runs its blocks before and after it, by method.
    @follows = {}

    # How many methods got code of their own by inline, which names each one's original.
    @inlines = 0

    # The wraps of inline by the name of each method their code answers for, see look_at_answers.
    @answering = {}

    # The names of the hooked methods the error of the last full stack passed, the innermost first,
    # and when it passed one last, see overflowed.
    @overflow, @overflow_at = [], nil

    # How many methods around wrapped, which names each one's original.
    @arounds = 0

    # Each tag's around wrap by method and tag, so a tag registering again replaces its block
    # instead of wrapping the method once more.
    @bodies = {}

    # The methods each tag followed and wrapped since report last wrote them, by the tag: two
    # hashes whose keys name each method once, such as "Scene_Map#update".
    @installed = {}

    # The newest wrap of each method by method, which report compares the method with: the
    # wrapped method and the wrap, which tells whether it ran.
    @wraps = {}

    # The methods report found defined again after their wrap, so each is logged once.
    @replaced = {}

    # Whether the run's report was written, after which each registration is logged at once.
    @live = false

    # The wraps of each method by method, from the one nearest the game's code outward.
    @chains = {}

    # The gates turned off, each true; every other gate is on.
    @gates_off = {}

    # How many loads run now, one inside the other, see loading.
    @loading = 0

    # The methods whose wrap a later definition replaced, which a gate leaves alone, each true.
    @foreign = {}

    # The name whose code each method was last given, by method, see relink.
    @linked = {}

    # The method each block runs as, by method, moment and tag, see runner_of.
    @runners = {}

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "hooks"

    # Runs a block before a game method, on the object the method runs on and with its arguments.
    #
    # The blocks run as nested wraps would, so the first tag to register stays closest to the
    # game's method: before blocks run from the last registered to the first.
    #
    # @param owner [Module] The class that has the method, the singleton class for a module's
    #   method.
    # @param name [Symbol] The method.
    # @param tag [String] Who registers, such as the mod's name; a second registration of the same
    #   tag replaces the first.
    # @param logger [#log, nil] Where a failing block is logged, such as the mod's module; nil for
    #   the framework's log.
    # @param options [Hash] :gate (a name: the block runs only while that gate is on, see gate).
    # @yield [*args] Runs with the object as self and the method's arguments.
    def self.before(owner, name, tag, logger = nil, options = {}, &block)
      register(owner, name, :before, tag, logger, block, false, options[:gate])
    end

    # Runs a block after a game method, on the object the method runs on and with its arguments.
    # The method's result is returned unchanged.
    #
    # After blocks run from the first registered to the last, see before.
    #
    # A block with :paired ends what the tag's block before the method began, such as a note of what
    # runs: it runs after the others for every call that began while its gate was on, also one that
    # raised, whose blocks before the method may then not all have run.
    #
    # @param owner [Module] The class that has the method, the singleton class for a module's
    #   method.
    # @param name [Symbol] The method.
    # @param tag [String] Who registers; a second registration of the same tag replaces the first.
    # @param logger [#log, nil] Where a failing block is logged; nil for the framework's log.
    # @param options [Hash] :gate (a name: the block runs only while that gate is on, see gate);
    #   :paired (true for a block that ends what the tag's block before the method began).
    # @yield [*args] Runs with the object as self and the method's arguments.
    def self.after(owner, name, tag, logger = nil, options = {}, &block)
      register(owner, name, options[:paired] ? :paired : :after, tag, logger, block, false, options[:gate])
    end

    # Runs a block before or after a game method outside every block of the other tags, however
    # late they register: an outermost before block runs first, an outermost after block last.
    #
    # The framework's frame work follows Graphics.update this way, so a mod loaded after the game
    # started still runs its hooks inside the framework's frame.
    #
    # @param owner [Module] The class that has the method, the singleton class for a module's
    #   method.
    # @param name [Symbol] The method.
    # @param moment [Symbol] :before or :after.
    # @param tag [String] Who registers; a second registration of the same tag replaces the first.
    # @param logger [#log, nil] Where a failing block is logged; nil for the framework's log.
    # @yield [*args] Runs with the object as self and the method's arguments.
    def self.outermost(owner, name, moment, tag, logger = nil, &block)
      register(owner, name, moment, tag, logger, block, true)
    end

    # Wraps a game method in a block that decides when the original runs and what the method
    # returns, for a hook that changes what the method does. A tag registering again replaces its
    # block instead of wrapping the method a second time, and keeps how the first wraps: a guard
    # where the first took none is refused, logged, as that wrap never asks one.
    #
    # The block's errors reach the game as the method's own would, logged once in the block's log
    # when the block itself failed; a method not defined yet raises and keeps nothing, so a later
    # try wraps it.
    #
    # A guard suits a method the game calls for every object every frame, such as
    # Game_Event#update, that a mod changes for a few objects alone: where the guard answers false
    # the original runs at once and runs no block; with :lend on a method of a fixed number of
    # arguments or of optional ones, the call makes no object either way. A guard may also be code,
    # which the wrapped method asks itself with the object as self and without a call, such as
    # "active"; that guard stays the first's as the tag registers again.
    #
    # @param owner [Module] The class that has the method, the singleton class for a module's
    #   method.
    # @param name [Symbol] The method.
    # @param tag [String] Who registers; a second registration of the same tag replaces the first.
    # @param logger [#log, nil] Where a failing block is logged; nil for the framework's log.
    # @param options [Hash] :lend (true for a method the game calls every frame: every call borrows
    #   the args and the original the call before gave back, so a call of a method of a fixed number
    #   of arguments makes no object, and the block keeps neither past the call); :gate (a name: the
    #   wrap runs only while that gate is on, see gate); :guard (a proc that runs first with the
    #   object, or a condition as code: where it answers false or nil the original runs at once, else
    #   the block runs).
    # @yieldparam object [Object] The object the method runs on.
    # @yieldparam args [Array] The method's arguments.
    # @yieldparam original [Original] Its call runs the original with the arguments, or with those it
    #   is given in place of the first ones, and returns its result.
    # @yieldreturn [Object] What the method returns.
    def self.around(owner, name, tag, logger = nil, options = {}, &body)
      key = [owner, name, tag]
      lending = options[:lend] == true
      guard = options[:guard]
      if (wrap = @bodies[key])
        refused = guard && (guard.is_a?(String) || wrap.guarded.is_a?(String) ? guard != wrap.guarded : !wrap.guarded)
        wrap.place(body, logger, lending, options[:gate], refused ? wrap.guard : (guard.is_a?(String) ? nil : guard))
        wrap.account = account_of(owner, name, body, tag)
        relink(owner, name)
        log("#{tag} wrapped #{named(owner, name)} again")
        log("#{tag} REFUSED a guard on #{named(owner, name)}: its first wrap took #{wrap.guarded ? 'another, which stays' : 'none, so its block runs for every call'}") if refused
        return
      end

      original = original_name("around", @arounds + 1, name)
      arity = owner.instance_method(name).arity
      optional = lending && arity < 0 ? optional_of(owner, name) : nil
      wrap = Around.new(original, arity, tag, "around #{named(owner, name)}", optional, guard.is_a?(String) ? guard : (guard ? true : false))
      wrap.place(body, logger, lending, options[:gate], guard.is_a?(String) ? nil : guard)
      wrap.account = account_of(owner, name, body, tag)
      define(owner, name, original, arity, wrap)
      @arounds += 1
      @bodies[key] = wrap
      relink(owner, name) unless wrap.on?
      count(tag, 1, owner, name)
    end

    # Puts code before and after a game method into the method itself, for one the game calls
    # hundreds of times every frame, where a block would cost more than the method. The code runs
    # with the object as self; a return in the code before answers the call without the method.
    #
    # Where the code before answers for the methods the game's own calls inside it, name them in
    # :answers: once one is hooked or defined anew the code is left out, so that hook runs as before.
    #
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    # @param tag [String] Who registers; a second registration of the same tag is refused, logged.
    # @param options [Hash] :before and :after (the code), :answers (the methods the code before
    #   answers for, each [class, method]).
    # @return [Boolean] Whether the code was put there.
    def self.inline(owner, name, tag, options)
      if (@chains[[owner, name]] || []).any? { |wrap| wrap.is_a?(Inline) && wrap.tag == tag }
        log("#{tag} REFUSED code in #{named(owner, name)}: it put some there before")
        return false
      end

      original = original_name("inline", @inlines + 1, name)
      wrap = Inline.new(original, tag, options)
      define(owner, name, original, owner.instance_method(name).arity, wrap)
      @inlines += 1
      (options[:answers] || []).each { |_owner, inner| (@answering[inner] ||= []) << wrap }
      count(tag, 1, owner, name)
      true
    end

    # Has the code of inline that answers for methods look at them again.
    #
    # @param name [Symbol, nil] The name of the methods, nil for all.
    def self.look_at_answers(name = nil)
      (name ? @answering[name] || [] : @answering.values.flatten.uniq).each { |wrap| wrap.look_at_answers }
    end

    # Tells the required and all arguments of a method that takes optional ones and nothing else of
    # a varying number.
    #
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    # @return [Array<Integer>, nil] The numbers, nil for a method that takes more, such as *args.
    def self.optional_of(owner, name)
      kinds = owner.instance_method(name).parameters.map { |kind, _name| kind }
      return nil unless kinds.include?(:opt) && (kinds - [:req, :opt, :block]).empty?

      [kinds.count(:req), kinds.count(:req) + kinds.count(:opt)]
    end

    # Turns a gate on or off: while it is off, every block and wrap registered behind it is left
    # out, and a method none of whose wraps runs has its original back, so its calls cost nothing.
    # A gate nobody turned off is on.
    #
    # @remarks A method a later definition replaced keeps that definition, which calls the wrap it
    #   found there; that wrap then runs the method alone.
    # @param name [String] The gate, such as "Mod Framework map zoom steps".
    # @param on [Boolean] Whether it is on.
    # @return [Boolean] Whether the gate changed.
    def self.gate(name, on)
      return false if gate_on?(name) == (on ? true : false)

      on ? @gates_off.delete(name) : @gates_off[name] = true
      @blocks.each_key { |owner, method| list_ready(owner, method) }
      relinked = relink_all
      log("the gate #{name} is #{on ? 'on' : 'off'}: #{relinked.size} method(s) #{on ? 'wrapped again' : 'back to their originals or fewer wraps'}" \
          "#{relinked.empty? ? '' : ": #{relinked.map { |owner, method| named(owner, method) }.join(', ')}"}")
      true
    end

    # Tells where a method's own code begins, past every hook of it.
    #
    # @param owner [Module] The class that defines the method, as UnboundMethod#owner tells it.
    # @param name [Symbol] The method.
    # @return [Array(String, Integer), nil] The file and line; nil for a method of the engine or one
    #   the class does not have.
    def self.code_location(owner, name)
      chain = @chains[[owner, name]]
      location = owner.instance_method(chain ? chain[0].original : name).source_location
      return location unless chain && location && location[0] == __FILE__

      parent = parent_with(owner, name)
      parent && code_location(parent, name)
    rescue NameError
      nil
    end

    # Finds where a class inherits a method from.
    #
    # @param owner [Module] The class.
    # @param name [Symbol] The method.
    # @return [Module, nil] The nearest class or module above that has the method itself, nil for none.
    def self.parent_with(owner, name)
      above = owner.ancestors - [owner] + (owner.respond_to?(:superclass) ? [owner.superclass] : [])
      above.compact.find { |each| (each.method_defined?(name) || each.private_method_defined?(name)) && own?(each, name) }
    end

    # Tells whether a class has a method itself and does not only inherit it.
    #
    # @param owner [Module] The class.
    # @param name [Symbol] The method.
    # @return [Boolean] Whether it has.
    def self.own?(owner, name)
      owner.instance_method(name).owner == owner
    end

    # Tells whether a method was defined again after its newest wrap came.
    #
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    # @return [Boolean] Whether it was; false for a method without a wrap.
    def self.defined_again?(owner, name)
      placed = @wraps[[owner, name]]
      placed ? owner.instance_method(name) != placed[0] : false
    end

    # Names who changes a method: the tags that hook it, the mods whose files define it, and
    # LATER_CODE for a definition that came after its hooks.
    #
    # @param owner [Module] The class that defines the method, as UnboundMethod#owner tells it.
    # @param name [Symbol] The method.
    # @return [Array<String>] The names, empty for a method of the game nobody changes.
    def self.changers(owner, name)
      chain = @chains[[owner, name]] || []
      blocks = @blocks[[owner, name]] || {}
      tags = chain.select { |wrap| wrap.respond_to?(:tag) }.map { |wrap| wrap.tag } + blocks.values.map { |each| each.keys }.flatten
      mods = defined?(Mods) ? places(owner, name)[0].map { |place| Mods.mod_at(place) }.compact : []
      (tags + mods + (defined_again?(owner, name) ? [LATER_CODE] : [])).uniq
    end

    # Lists the definitions of a method past every hook, those of the class it is inherited from too.
    #
    # @param owner [Module] The class that has the method, as UnboundMethod#owner tells it.
    # @param name [Symbol] The method.
    # @return [Array<UnboundMethod>] The definitions.
    def self.definitions(owner, name)
      chain = @chains[[owner, name]] || []
      inner = chain.empty? ? name : chain[0].original
      originals = [inner] + chain.select { |wrap| wrap.over_foreign }.map { |wrap| wrap.original } + (defined_again?(owner, name) ? [name] : [])
      above = passed_from(owner, name)
      found = originals.map { |each| owner.instance_method(each) }
      above ? definitions(above, name) + found.drop(1) : found
    end

    # Finds the class a hooked method that only runs the one it inherits is inherited from, see
    # pass_up.
    #
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    # @return [Module, nil] The class; nil for a method of the class itself.
    def self.passed_from(owner, name)
      chain = @chains[[owner, name]]
      place = chain && owner.instance_method(chain[0].original).source_location
      place && place[0] == __FILE__ ? parent_with(owner, name) : nil
    end

    # Tells where the definitions of a method and the blocks that hook it begin, those of the class it
    # is inherited from too.
    #
    # @param owner [Module] The class that has the method, as UnboundMethod#owner tells it.
    # @param name [Symbol] The method.
    # @return [Array(Array, Array)] The [file, line] of each definition and of each block.
    def self.places(owner, name)
      chain = @chains[[owner, name]] || []
      blocks = (@blocks[[owner, name]] || {}).values.map { |each| each.values.map { |entry| entry[0] } }.flatten
      hooks = (blocks + chain.select { |wrap| wrap.is_a?(Around) }.map { |wrap| wrap.body }).compact.map { |block| block.source_location }.compact
      above = passed_from(owner, name)
      [definitions(owner, name).map { |each| each.source_location }.compact, (above ? places(above, name)[1] : []) + hooks]
    end

    # Lists the hooks of the methods of a name that run before or around its own code: each
    # method's class, where its own code past every hook begins, its before blocks and its wraps'
    # blocks, those behind a gate that is off left out.
    #
    # @param name [Symbol] The method's name.
    # @return [Array<Array>] Each [class, [file, line] (nil for a method of the engine), before
    #   blocks, wraps' blocks].
    def self.hooks_named(name)
      @chains.select { |(_owner, method), _chain| method == name }.map do |(owner, method), _chain|
        location = code_location(owner, method)
        moments = @blocks[[owner, method]]
        befores = moments ? moments[:before].values.select { |entry| gate_on?(entry[3]) }.map { |entry| entry[0] } : []
        wraps = @bodies.select { |(each_owner, each_method, _tag), wrap| each_owner == owner && each_method == method && wrap.on? }.values.map { |wrap| wrap.body }
        [owner, location, befores.compact, wraps.compact]
      end
    end

    # Tells whether a gate is on.
    #
    # @param name [String, nil] The gate, nil for none.
    # @return [Boolean] Whether it is: always for none.
    def self.gate_on?(name)
      name.nil? || !@gates_off[name]
    end

    # Runs a block that loads scripts. Every wrap is in its method meanwhile, also one whose gate is
    # off, and what the scripts hook is logged as one line per tag once the block ends.
    #
    # @remarks A script that wraps a method itself keeps what the method runs at that moment, so a
    #   wrap its gate left out would never come back into that method.
    # @yield Loads the scripts.
    # @return [Object] What the block returns.
    def self.loading
      @loading += 1
      relink_all if @loading == 1
      yield
    ensure
      @loading -= 1
      if @loading == 0
        relink_all
        report if @live
      end
    end

    # Runs a block that puts new code in the place of the game's, as the screen's drawing classes do.
    # Every hook is out of its method meanwhile and goes over the new code afterwards, so what the new
    # code keeps of the game's is the game's alone and each hook runs once a call.
    #
    # @remarks A method a script defined again between or over its hooks is left as it is, since its
    #   code cannot be told from the game's.
    # @yield Defines the methods.
    # @return [Object] What the block returns.
    def self.replacing
      placed = @chains.reject { |(owner, name), chain| defined_again?(owner, name) || chain.any? { |wrap| wrap.over_foreign } }
      placed.each { |(owner, name), chain| owner.send(:alias_method, name, chain[0].original) }
      yield
    ensure
      (placed || {}).each do |(owner, name), chain|
        owner.send(:alias_method, chain[0].original, name)
        owner.send(:alias_method, name, @linked[[owner, name]])
        @wraps[[owner, name]] = [owner.instance_method(name), @wraps[[owner, name]][1]]
      end
      look_at_answers
    end

    # Tells whether scripts load now, see loading.
    #
    # @return [Boolean] Whether they do.
    def self.loading?
      @loading > 0
    end

    # Links the wraps of every hooked method anew, see relink, and has the code of inline look at the
    # methods it answers for, which a script may have defined anew.
    #
    # @return [Array<Array(Module, Symbol)>] The methods whose code changed.
    def self.relink_all
      changed = @chains.keys.select { |owner, name| relink(owner, name) }
      look_at_answers
      changed
    end

    # Names the code a tag's innermost hook of a method wraps, which runs the method past that hook
    # and every hook around it.
    #
    # The blocks before and after a method share one wrap, so the code past a tag's block is past
    # every other tag's too.
    #
    # @param owner [Module] The class that has the method, the singleton class for a module's
    #   method.
    # @param name [Symbol] The method.
    # @param tag [String] Who registered.
    # @return [Symbol] The name the code is kept under; the method's own name for a tag that does not
    #   hook it.
    def self.inside(owner, name, tag)
      blocks = @blocks[[owner, name]]
      followed = blocks && blocks.values.any? { |moment| moment.key?(tag) }
      wrapped = @bodies[[owner, name, tag]]
      wrap = (@chains[[owner, name]] || []).find { |each| each.is_a?(Follow) ? followed : each.equal?(wrapped) }
      wrap ? wrap.original : name
    end

    # Tells how many tags follow or wrap a method, which grows as a mod hooks it.
    #
    # @param owner [Module] The class that has the method, the singleton class for a module's
    #   method.
    # @param name [Symbol] The method.
    # @return [Integer] The before, after and around registrations together.
    def self.hooked(owner, name)
      blocks = @blocks[[owner, name]]
      followed = blocks ? blocks.values.map { |moment| moment.size }.inject(:+) : 0
      followed + @bodies.keys.count { |each_owner, each_name, _tag| each_owner == owner && each_name == name }
    end

    # Keeps a block, wrapping the method the first time.
    #
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    # @param moment [Symbol] :before, :after or :paired.
    # @param tag [String] Who registers.
    # @param logger [#log, nil] Where the block's failure is logged.
    # @param block [Proc] What runs.
    # @param outer [Boolean] Whether it stays outside the blocks of the other tags.
    # @param gate [String, nil] The gate the block runs behind, nil for none.
    def self.register(owner, name, moment, tag, logger, block, outer = false, gate = nil)
      follow(owner, name)
      blocks = @blocks[[owner, name]] ||= { :before => {}, :after => {}, :paired => {} }
      again = blocks[moment].key?(tag)
      blocks[moment][tag] = [block, logger, outer, gate, runner_of(owner, name, moment, tag, block), account_of(owner, name, block, tag)]
      list_ready(owner, name)
      relink(owner, name)
      again ? log("#{tag} follows #{named(owner, name)} (#{moment}, registered again)") : count(tag, 0, owner, name)
    rescue => e
      log("#{tag} could not follow #{named(owner, name)}: #{e.class}: #{e.message}")
    end

    # Replaces the lists of a method's wrap with new ones of its blocks whose gate is on.
    #
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    def self.list_ready(owner, name)
      wrap = @follows[[owner, name]]
      blocks = @blocks[[owner, name]]
      return unless wrap && blocks

      wrap.place(listed(blocks[:before], true).reverse + listed(blocks[:before], false).reverse,
                 listed(blocks[:after], false) + listed(blocks[:after], true), listed(blocks[:paired], false))
    end

    # Lists the outermost blocks of a moment, or the others, in the order they registered, those
    # behind a gate that is off left out.
    #
    # @param blocks [Hash] Each tag's [block, log, outer, gate, runner, account], in the order they
    #   registered.
    # @param outer [Boolean] Whether to list the outermost blocks.
    # @return [Array<Array>] Each [tag, block, log, runner, whether the runner takes the arguments,
    #   account] in that order.
    def self.listed(blocks, outer)
      blocks.select { |_tag, entry| entry[2] == outer && gate_on?(entry[3]) }.map { |tag, entry| [tag, entry[0], entry[1], entry[4], entry[0].arity != 0, entry[5]] }
    end

    # Tells the account a block's time goes to, see FrameTimes.
    #
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    # @param block [Proc] The block.
    # @param tag [String] Who registers.
    # @return [Integer, nil] The account; nil for a method the game does not call once a tick.
    def self.account_of(owner, name, block, tag)
      FrameTimes.timed?(named(owner, name)) ? FrameTimes.account_of(block, tag) : nil
    end

    # Makes a block a private method of the class that has the method it runs before or after, which
    # the wrap calls on the object, where the block takes no arguments or as many as the method.
    #
    # @remarks In the game's Ruby instance_exec and instance_eval make objects at every call and a
    #   singleton class for every object they first run on, which a method's call does not.
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    # @param moment [Symbol] :before, :after or :paired.
    # @param tag [String] Who registers.
    # @param block [Proc] The block.
    # @return [Symbol, nil] The method's name, see original_name; nil for a block that takes another
    #   number of arguments, which runs with instance_exec.
    def self.runner_of(owner, name, moment, tag, block)
      arity = owner.instance_method(name).arity
      return nil unless block.arity == 0 || (arity >= 0 && block.arity == arity)

      runner = @runners[[owner, name, moment, tag]] ||= original_name("block", @runners.size + 1, name)
      owner.send(:define_method, runner, &block)
      owner.send(:private, runner)
      runner
    end

    # Wraps a method once for its before and after blocks, and for the timing of its original
    # where FrameTimes times it.
    #
    # The original's name counts the wraps, since a subclass's method of the same name may be wrapped
    # too, and a shared name would then call the subclass's original from the superclass's wrap.
    #
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    def self.follow(owner, name)
      return if @follows[[owner, name]]

      original = original_name("hooks", @follows.size + 1, name)
      arity = owner.instance_method(name).arity
      wrap = Follow.new(original, named(owner, name), arity)
      define(owner, name, original, arity, wrap)
      @follows[[owner, name]] = wrap
    end

    # Names the original a wrap keeps a method under, by a name the wrapped code can call as it is,
    # also for a method such as []=.
    #
    # @param kind [String] "around" for a wrap of around, "hooks" for one of before and after, "inline"
    #   for code in the method.
    # @param number [Integer] The wrap's number among those of its kind.
    # @param name [Symbol] The method.
    # @return [Symbol] Such as mod_framework_around_3_update.
    def self.original_name(kind, number, name)
      :"#{ORIGINAL}#{kind}_#{number}_#{name.to_s.gsub(/\W/, '_')}"
    end

    # Tells whether a method is the original a wrap keeps, which a script that wraps every method of
    # a class leaves out, since its wrap would add a call to every call of the wrapped method.
    #
    # @param name [Symbol, String] The method's name.
    # @return [Boolean] Whether it is.
    def self.original?(name)
      ORIGINAL_NAME =~ name.to_s ? true : false
    end

    # Defines a method anew as code that runs each call as its wrap says, keeping the original under a
    # name of its own and the method private or protected as it was. The error of a full stack that
    # passes the method notes it, see overflowed.
    #
    # The code takes a fixed number of arguments one by one, so a call makes no list of them.
    #
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    # @param original [Symbol] The original's name.
    # @param arity [Integer] The method's arity.
    # @param wrap [Follow, Inline, Around] The wrap.
    def self.define(owner, name, original, arity, wrap)
      optional = wrap.is_a?(Around) ? wrap.optional : nil
      params = if optional then (1..optional[1]).map { |each| "a#{each}" }
               elsif arity >= 0 then (1..arity).map { |each| "a#{each}" }
               end
      hidden = if owner.private_method_defined?(name) then :private
               elsif owner.protected_method_defined?(name) then :protected
               end
      signature = params ? params.each_with_index.map { |param, index| optional && index >= optional[0] ? "#{param} = #{UNSET_CODE}" : param } : ['*args']
      wrap.over_foreign = defined_again?(owner, name)
      pass_up(owner, name, signature, params, optional, hidden) unless own?(owner, name)
      owner.send(:alias_method, original, name)
      WRAPS << wrap
      body = wrap.code("$mod_framework_wraps[#{WRAPS.size - 1}]", params)
      noted = "rescue ::SystemStackError\n#{HOOKS_CODE}.overflowed(#{named(owner, name).inspect})\nraise"
      owner.class_eval("def #{name}(#{(signature + ['&block']).join(', ')})\n#{body}\n#{noted}\nend", __FILE__, __LINE__)
      owner.send(hidden, name) if hidden
      wrap.own_name = original_name(original.to_s[ORIGINAL_KIND, 1] + "wrap", original.to_s[ORIGINAL_NUMBER, 1].to_i, name)
      owner.send(:alias_method, wrap.own_name, name)
      (@chains[[owner, name]] ||= []) << wrap
      @linked[[owner, name]] = wrap.own_name
      @foreign.delete([owner, name])
      note_wrap(owner, name, wrap)
      look_at_answers(name)
    end

    # Gives a class a method that runs the one it inherits, which its hooks then wrap.
    #
    # @remarks An alias of an inherited method keeps the parent's code as it is at that moment, so what
    #   a script loaded later puts in the parent's method would never run in this class.
    # @param owner [Module] The class.
    # @param name [Symbol] The method it inherits.
    # @param signature [Array<String>] Its arguments as the wrapped method takes them.
    # @param params [Array<String>, nil] The names of its arguments, nil for a varying number.
    # @param optional [Array<Integer>, nil] The required and all of them where the wrap leaves out
    #   optional ones the call did not give.
    # @param hidden [Symbol, nil] :private or :protected for a method that is.
    def self.pass_up(owner, name, signature, params, optional, hidden)
      names = params || ["*args"]
      call = Original.nested_call(names, optional ? optional[0] : names.size) { |given| "super(#{[*given, '&block'].join(', ')})" }
      owner.class_eval("def #{name}(#{[*signature, '&block'].join(', ')})\n#{call}\nend", __FILE__, __LINE__)
      owner.send(hidden, name) if hidden
    end

    # Links a method's wraps anew from the game's code outward, leaving out each that does not run
    # but while scripts load, see loading, so the method runs its original wherever none does.
    #
    # Each wrap calls the code inside it by its original's name, so that name takes the code of the
    # nearest running wrap inside, or the game's code, and the method itself the outermost's. An
    # alias copies the code as it is, so the names are set from the inside out.
    #
    # @remarks A later definition between two wraps calls the code it replaced under a name of its
    #   own, so the wrap over it keeps it as its original and the walk goes on from there.
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    # @return [Boolean] Whether the method's code changed.
    def self.relink(owner, name)
      chain = @chains[[owner, name]]
      return false unless chain

      inner = chain[0].original
      chain.each do |wrap|
        inner = wrap.original if wrap.over_foreign
        next unless loading? || wrap.on?

        owner.send(:alias_method, wrap.original, inner) unless owner.instance_method(wrap.original) == owner.instance_method(inner)
        inner = wrap.own_name
      end
      return false if @linked[[owner, name]] == inner

      if defined_again?(owner, name)
        log("#{named(owner, name)} was defined again after its hooks were installed, so a gate leaves it as it is") unless @foreign[[owner, name]]
        @foreign[[owner, name]] = true
        return false
      end
      return false if owner.instance_method(name) == owner.instance_method(inner)

      owner.send(:alias_method, name, inner)
      @linked[[owner, name]] = inner
      @wraps[[owner, name]] = [owner.instance_method(name), @wraps[[owner, name]][1]]
      look_at_answers(name)
      true
    end

    # Keeps a method's newest wrap, which report compares the method with.
    #
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    # @param wrap [Follow, Around] The wrap, which tells whether it ran.
    def self.note_wrap(owner, name, wrap)
      @wraps[[owner, name]] = [owner.instance_method(name), wrap]
      @replaced.delete([owner, name])
    end

    # Notes a method a tag followed or wrapped, for report; once the run's report was written, it
    # writes the line at once, since no later report comes, but while scripts load, see loading.
    #
    # @param tag [String] Who registered.
    # @param kind [Integer] 0 for a method followed, 1 for one wrapped.
    # @param owner [Module] The class that has the method.
    # @param name [Symbol] The method.
    def self.count(tag, kind, owner, name)
      (@installed[tag] ||= [{}, {}])[kind][named(owner, name)] = true
      report if @live && !loading?
    end

    # Names a method for the log, a module's own method as Graphics.update and a class's instance
    # method as Scene_Map#update.
    #
    # @param owner [Module] The class that has the method, the singleton class for a module's
    #   method.
    # @param name [Symbol] The method.
    # @return [String] The name.
    def self.named(owner, name)
      single = owner.inspect[/\A#<Class:([\w:]+)>\z/, 1]
      single ? "#{single}.#{name}" : "#{owner}##{name}"
    end

    # Writes how many methods each tag followed and wrapped since the last report, and which, one
    # line per tag; asked to check, also logs each method defined again after its wrap, once.
    #
    # The game's plugins load after the mods, and some define a method again with a plain def, which
    # drops the wraps the mods put on it; the framework checks for that as the game starts running.
    #
    # @param check [Boolean] Whether to check that each wrap is still in place, as the run's report
    #   does.
    def self.report(check = false)
      @live = true if check
      look_at_answers if check
      @installed.each do |tag, (followed, wrapped)|
        named = [["follows", followed], ["wraps", wrapped]].reject { |_, methods| methods.empty? }
        log("#{tag}: follows #{followed.size}, wraps #{wrapped.size} game method(s): " +
            named.map { |verb, methods| "#{verb} #{methods.keys.join(', ')}" }.join("; "))
      end
      @installed.clear
      check_wraps if check
    rescue => e
      log("hook report failed: #{e.class}: #{e.message}")
    end

    # Logs each wrapped method that a later definition replaced or wrapped again, once, unless its
    # wrap ran since, which shows the later definition calls it.
    #
    # A wrap that ran only before the later definition replaced it is taken for one still in place.
    def self.check_wraps
      @wraps.each do |(owner, name), (_method, wrap)|
        next if @replaced[[owner, name]] || wrap.ran || !defined_again?(owner, name)

        @replaced[[owner, name]] = true
        log("#{named(owner, name)} was defined again after its hooks were installed; they run only if the new definition calls the old one")
      end
    end

    # Notes a hooked method the error of a full stack passes, the innermost OVERFLOW_METHODS of them.
    #
    # @remarks The game's Ruby gives such an error one line of trace at most, and one object to every
    #   such error, so only the time tells a new one from the last.
    # @param label [String] The method, such as "Scene_Map#update".
    def self.overflowed(label)
      now = Time.now
      @overflow = [] if @overflow_at && now - @overflow_at > OVERFLOW_SECONDS
      @overflow_at = now
      @overflow << label unless @overflow.size == OVERFLOW_METHODS || @overflow.include?(label)
    end

    # Hands over the hooked methods the error of a full stack passed, see overflowed.
    #
    # @return [Array<String>] The methods, the innermost first; empty for none.
    def self.take_overflow
      taken = @overflow
      @overflow = []
      taken
    end

    # Runs the blocks registered for a moment of a method, logging a failing one once in its log.
    #
    # @param object [Object] The object the method runs on.
    # @param hooks [Array<Array>] Each tag, block, log, runner, whether the runner takes the
    #   arguments and account, in the order they run, see listed.
    # @param label [String] The moment and the method, for the log.
    # @param args [Array] The method's arguments.
    def self.run(object, hooks, label, args)
      outer = nil
      hooks.each do |tag, block, logger, runner, takes, account|
        if account
          entered = FrameTimes.enter(account)
          outer ||= entered
        end
        begin
          if runner
            takes ? object.__send__(runner, *args) : object.__send__(runner)
          else
            object.instance_exec(*args, &block)
          end
        rescue => e
          failed(logger, block, "#{tag} failed #{label}: #{e.class}: #{e.message}")
        end
      end
    ensure
      FrameTimes.enter(outer) if outer
    end

    # Logs a block's failure once, in the log it was registered with, else in the framework's.
    #
    # @param logger [#log, nil] The block's log.
    # @param block [Proc] The block, which tells its failure from others.
    # @param message [String] The line.
    def self.failed(logger, block, message)
      return unless Logging.first_time?(self, block)

      logger.respond_to?(:log) ? logger.log(message) : log(message)
    rescue
      log(message)
    end
  end
end
