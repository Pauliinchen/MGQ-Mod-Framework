#----------------------------------------------------------------
#  loading.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Ran what waits for the title's commands once they opened, through Loading.once_over
#      Paulinchen  2026-12-10: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The start's loading: the work the framework and the mods do once as the game starts, such as
  # packing the common events or reading every map, runs on the title behind a thin bar at its
  # bottom, and the title's commands open once the bar is full, so the title with its menu and the
  # game run none of it.
  #
  # Each owner registers its work before the title's first frame as units, countable things such as
  # a common event or a map, with a block that does one unit; the bar shows the units done over the
  # units registered, and one collection after the last unit frees the garbage they left.
  module Loading
    # What a unit's block answers while its unit is not done, such as while a thread of its own
    # works or while it does a part each frame; the block runs again in a later frame and the unit
    # counts as done once it answers anything else.
    WAIT = :wait

    # Who the hooks are registered by.
    TAG = "Mod Framework loading"

    # What starts this script's lines in the log.
    LOG_TAG = "loading"

    # The seconds of units each frame of the title runs; the rest waits for the next frame.
    #
    # Measured in the game: at 25 ms a frame runs late, so the engine drew only every 130 ms; with
    # 10 ms and the frame's own work a frame stays within its 16.7 ms.
    SLICE_SECONDS = 0.010

    # The seconds above which a unit is named in the log.
    SLOW_SECONDS = 0.05

    # The seconds a unit may wait, after which it fails and counts as done, so the title's commands
    # always open, such as after a thread that never ends.
    MOST_WAIT_SECONDS = 30

    # What the collection after the last unit names in the log.
    COLLECTION = "the end of the start's loading"

    # The moment of the collection an F12 reset runs while the start's loading holds the
    # collections, so they run again whether its title brings work back or not.
    RESET_COLLECTION = "an F12 reset during the start's loading"

    # The steps that end the start's loading, in their order.
    FINISH_STEPS = [:hide_bar, :end_pause, :open_commands, :hold_back_buttons, :run_once_over]

    # One owner's registered work: its units, the block that does one, and what they took.
    class Work
      # @return [String] Who registered it, such as "Mod Framework packing".
      attr_reader :owner

      # @return [String] What its units are, such as "common events".
      attr_reader :name

      # @return [Integer] How many units it has.
      attr_reader :count

      # @return [Integer] How many of them are done.
      attr_accessor :done

      # @return [Float] The seconds its units took.
      attr_accessor :seconds

      # @return [Array] The slowest unit, [its seconds, its index].
      attr_accessor :slowest

      # @return [Array<Array>] Its units over SLOW_SECONDS, each [its index, its seconds].
      attr_reader :slow

      # @return [Integer] Its units that failed, counted as done.
      attr_accessor :failed

      # Makes the work of an owner.
      #
      # @param owner [String] Who registers it.
      # @param name [String] What its units are.
      # @param count [Integer] How many units it has.
      # @param unit [Proc] Does one unit, given its index.
      def initialize(owner, name, count, unit)
        @owner = owner
        @name = name
        @count = count
        @unit = unit
        @done = 0
        @seconds = 0.0
        @slowest = [0.0, 0]
        @slow = []
        @failed = 0
        @waiting_since = nil
      end

      # Tells whether units are left.
      #
      # @return [Boolean] Whether they are.
      def left?
        @done < @count
      end

      # Does the next unit, timed.
      #
      # @return [Boolean] Whether the unit is done; false while it waits.
      # @raise [RuntimeError] The unit waited longer than MOST_WAIT_SECONDS.
      def run
        started = Time.now.to_f
        answer = @unit.call(@done)
        took = Time.now.to_f - started
        @seconds += took
        return waited(started) if answer == WAIT

        @waiting_since = nil
        note(took)
        @done += 1
        true
      end

      # Counts a unit that failed as done.
      def fail_unit
        @waiting_since = nil
        @failed += 1
        @done += 1
      end

      # Tells its line of the log: its owner, its units and what they took.
      #
      # @return [String] Such as "Mod Framework packing, 5122 common events: 1450 ms, the slowest 12 ms (unit 4887)".
      def summary
        line = format("%s, %d %s: %.0f ms, the slowest %.0f ms (unit %d)", @owner, @count, @name, @seconds * 1000, @slowest[0] * 1000, @slowest[1])
        line << ", #{@failed} failed" if @failed > 0
        line << ", over #{(SLOW_SECONDS * 1000).round} ms: #{@slow.map { |index, seconds| format('unit %d %.0f ms', index, seconds * 1000) }.join(', ')}" unless @slow.empty?
        line
      end

      private

      # Notes that the unit waits, and fails it once it waited longer than MOST_WAIT_SECONDS.
      #
      # @param now [Float] The time it answered WAIT.
      # @return [Boolean] false.
      # @raise [RuntimeError] It waited too long.
      def waited(now)
        @waiting_since ||= now
        raise "it waited more than #{MOST_WAIT_SECONDS} s" if now - @waiting_since > MOST_WAIT_SECONDS

        false
      end

      # Notes a unit's time for the log.
      #
      # @param took [Float] Its seconds.
      def note(took)
        @slowest = [took, @done] if took > @slowest[0]
        @slow << [@done, took] if took > SLOW_SECONDS
      end
    end

    # The work registered, in the order it was registered.
    @works = []

    # :gathering until the title starts, :running while the bar shows, :full once the bar shows
    # full and :over once the title's commands opened.
    @phase = :gathering

    # Whether the collection after the last unit ran.
    @collected = false

    # The share the bar shows, which never goes down.
    @share = 0.0

    # The title whose commands wait, nil while none does.
    @title = nil

    # The bar's handle, nil while it does not show.
    @bar = nil

    # The blocks that wait for the title's commands, see once_over.
    @once_over = []

    # The frames and the time the bar showed, and the presses of the buttons ignored meanwhile.
    @frames = 0
    @started = nil
    @ignored = 0

    extend Logging

    # Registers an owner's work of the start: as many units as count, each done by the block, which
    # gets the unit's index and answers WAIT while its unit waits. A second registration of the same
    # owner and name replaces the first, such as for the database read again.
    #
    # @remarks A registration while the bar shows is a defect: the bar holds until its share passes
    #   the share shown.
    # @param owner [String] Who registers, such as the mod's name.
    # @param name [String] What the units are, such as "maps".
    # @param count [Integer] How many units.
    # @yieldparam index [Integer] The unit's index, from 0.
    # @yieldreturn [Object] WAIT while the unit waits, anything else once it is done.
    # @return [Boolean] Whether the start's loading takes the work; false once the title's commands
    #   opened or without the DLL, when the owner does the work its own way.
    def self.add(owner, name, count, &unit)
      return false unless taking?(owner, name)

      @works.reject! { |work| work.owner == owner && work.name == name }
      @works << Work.new(owner.to_s, name.to_s, count.to_i, unit)
      @collected = false
      log("DEFECT: #{owner} registered #{count} #{name} after the bar showed; the bar holds until its share passes #{(@share * 100).round} %") if @phase == :running
      true
    end

    # Tells whether a registration is taken, logging why not once.
    #
    # @param owner [String] Who registers.
    # @param name [String] What the units are.
    # @return [Boolean] Whether it is.
    def self.taking?(owner, name)
      unless Mod_Framework.available?
        log_once(:no_dll, "without the DLL there is no bar: the start's work runs as before, #{owner} with its #{name} first")
        return false
      end
      return true if @phase == :gathering || @phase == :running

      log_once([:over, owner, name], "#{owner} registered its #{name} after the title's commands opened, so it does them its own way")
      false
    end
    private_class_method :taking?

    # Tells whether the start's loading holds work it has not finished: work was registered and the
    # title's commands did not open yet.
    #
    # @return [Boolean] Whether it does.
    def self.pending?
      @phase != :over && !@works.empty?
    end

    # Runs a block once the title's commands opened: at once when they did, else as the start's
    # loading ends.
    #
    # @yield Runs once.
    def self.once_over(&block)
      @phase == :over ? block.call : @once_over << block
    end

    # Tells the share of the units done that the bar shows, which never goes down.
    #
    # @return [Float] 0.0 to 1.0.
    def self.share
      @share
    end

    # Tells whether a unit of any work is left, or the collection after them.
    #
    # @return [Boolean] Whether one is.
    def self.left?
      @works.any? { |work| work.left? } || (!@works.empty? && !@collected)
    end

    # Follows the title and the frames once the game runs.
    def self.install
      return unless defined?(::Scene_Title) && defined?(::Scene_Base) && ::Scene_Base.method_defined?(:post_start)

      Hooks.after(::Scene_Title, :create_command_window, TAG) { Mod_Framework::Loading.commands_made(self) } if ::Scene_Title.method_defined?(:create_command_window)
      Hooks.after(::Scene_Base, :post_start, TAG) { Mod_Framework::Loading.title_started(self) if is_a?(::Scene_Title) }
      Hooks.after(::Graphics.singleton_class, :update, TAG) { Mod_Framework::Loading.frame }
    end

    # Keeps the title's commands shut and without the keys while work is left before the title
    # started: the bar shows in their place.
    #
    # @param scene [Scene_Title] The title.
    def self.commands_made(scene)
      return unless @phase == :gathering && left?

      commands = scene.instance_variable_get(:@command_window)
      return unless commands.respond_to?(:close)

      commands.close
      commands.deactivate
      @title = scene
    end

    # Starts the bar once the title's fade in ended, with the work left; with none the commands open.
    #
    # @param scene [Scene_Title] The title.
    def self.title_started(scene)
      return unless @phase == :gathering

      unless left?
        @phase = :over
        open_commands
        finish_step(:run_once_over)
        return log("no start's work waits, so the title shows no bar")
      end

      @phase = :running
      @started = Time.now.to_f
      @frames = @ignored = 0
      UI::Engine::Collector.pause
      log("the start's work: #{@works.map { |work| "#{work.owner}, #{work.count} #{work.name}" }.join('; ')}; #{total} units with the collection")
      @bar = Bar.show
      log(@bar ? "the bar shows from frame #{UI::Engine::Key.frame}" : "the bar did not show; the title's commands open once the work is done")
    rescue => e
      log("the bar failed to show, so the title's commands open once the work is done: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
    end

    # Runs a slice of the units in a frame of the title while the bar shows, and opens the title's
    # commands on the frame after the one that drew the bar full.
    def self.frame
      return unless @phase == :running || @phase == :full
      return finish if @phase == :full

      @frames += 1
      @ignored += UI::Engine::Capture.held_buttons.count { |button| UI::Engine::Capture.held_frames(button) == 0 }
      slice
      show_share
    rescue => e
      log("a frame of the start's loading failed, so the title's commands open and the work left runs its owner's own way: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
      finish unless @phase == :over
    end

    # Runs units for SLICE_SECONDS, each work with units left in turn an equal share of what is
    # left of it and at least one unit, so work that waits for a thread starts it early; a waiting
    # work is passed over until the next frame. Once no unit is left, a frame of its own runs the
    # collection.
    def self.slice
      ends = Time.now.to_f + SLICE_SECONDS
      works = @works.select { |work| work.left? }
      works.each_with_index do |work, place|
        share_ends = Time.now.to_f + (ends - Time.now.to_f) / (works.size - place)
        loop { break unless unit(work) && work.left? && Time.now.to_f < share_ends }
      end
      collect if works.empty? && !@collected
    end

    # Runs a work's next unit; a unit that fails is logged with its owner and counts as done.
    #
    # @param work [Work] The work.
    # @return [Boolean] Whether the unit is done; false while it waits.
    def self.unit(work)
      work.run
    rescue => e
      log("#{work.owner}: #{work.name} unit #{work.done} FAILED and counts as done: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
      work.fail_unit
      true
    end
    private_class_method :unit

    # Runs the collection after the last unit, which frees what the units left at once.
    def self.collect
      UI::Engine::Collector.collect(COLLECTION)
      @collected = true
    end
    private_class_method :collect

    # Tells every unit registered, the collection after them counted.
    #
    # @return [Integer] The units.
    def self.total
      @works.inject(1) { |sum, work| sum + work.count }
    end
    private_class_method :total

    # Moves the bar on to the share of the units done, never back; once all are done the bar shows
    # full on the next frame drawn.
    def self.show_share
      done = @works.inject(@collected ? 1 : 0) { |sum, work| sum + work.done }
      @share = [@share, done / total.to_f].max
      return if left?

      @share = 1.0
      @phase = :full
    end
    private_class_method :show_share

    # Ends the start's loading: the bar goes, the collections run again and the title's commands
    # open the game's way, every button held now counting only once let go; logged with what each
    # work took. Each step runs whatever the one before it raised, so the commands always open.
    def self.finish
      @phase = :over
      FINISH_STEPS.each { |step| finish_step(step) }
      log(format("the start's loading ended after %d frames in %.1f s; button presses ignored meanwhile: %d", @frames, Time.now.to_f - @started, @ignored))
      @works.each { |work| log(work.summary) }
    end
    private_class_method :finish

    # Runs a step of finish, logging a failure.
    #
    # @param step [Symbol] The step's method.
    def self.finish_step(step)
      send(step)
    rescue => e
      log("ending the start's loading, #{step} failed: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
    end
    private_class_method :finish_step

    # Runs the collection unless it ran, which lets the collections run again.
    def self.end_pause
      collect unless @collected
    end
    private_class_method :end_pause

    # Has every button held now count only once let go.
    def self.hold_back_buttons
      UI::Engine::Controls.hold_back_held
    end
    private_class_method :hold_back_buttons

    # Takes the bar off the screen at once.
    def self.hide_bar
      @bar.hide(:at_once => true) if @bar
      @bar = nil
    end
    private_class_method :hide_bar

    # Opens the title's commands the game's way and gives them the keys, if they wait.
    def self.open_commands
      title = @title
      @title = nil
      commands = title && title.instance_variable_get(:@command_window)
      return unless commands.respond_to?(:open) && !commands.disposed?

      commands.open
      commands.activate
    end
    private_class_method :open_commands

    # Runs the blocks that waited for the title's commands.
    def self.run_once_over
      waiting = @once_over
      @once_over = []
      waiting.each { |block| block.call }
    end
    private_class_method :run_once_over

    # Starts gathering again at an F12 reset, whose title carries on with the work left and shows
    # the bar again for work the reset brings back, such as the database read again.
    def self.reset
      hide_bar
      @title = nil
      UI::Engine::Collector.collect(RESET_COLLECTION) if UI::Engine::Collector.paused?
      @works.reject! { |work| !work.left? }
      @collected = @works.empty?
      @share = 0.0
      @phase = :gathering
    end

    Run.on_start(LOG_TAG) { Mod_Framework::Loading.install }
    Run.on_reset(LOG_TAG) { Mod_Framework::Loading.reset }
  end
end
