#----------------------------------------------------------------
#  game_packing.rbx
#
#  Changelog:
#      Paulinchen  2026-12-26: Found the common event of a list also for one a mod added to the database after its read
#      Paulinchen  2026-12-24: Left the common events of a read the entry replaces out of the packing
#      Paulinchen  2026-12-15: Added UI::Game.common_event_due, which tells the common event that starts by itself now from a short list, and left the game's search for it out while none is due
#      Paulinchen  2026-12-10: Named the code that unpacked the most common events in a frame in the log, not the first
#                            - Packed the common events and the tables of the start as units of the start's loading on the title
#                            - Packed for a time each frame rather than a number of bytes, longer before play than in play
#                            - Packed what is left at once as play begins, behind the covered screen, and collected the packing's garbage there
#      Paulinchen  2026-12-02: Named the code that unpacked lists or read them before their turn, first in each frame, in the log
#                            - Added UI::Game.common_event_size, which counts the commands of a common event without unpacking it
#                            - Followed the reads of the database as the framework loads, so the read before the run is packed too
#                            - Added UI::Game.common_event_of, which finds the common event of a list without unpacking the others
#                            - Packed the battle lines and gifts of each character until a read
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Keeps the game's large data that only an event, a battle or a gift reads packed as Marshal
  # bytes, so each garbage collection walks fewer live objects: each common event's commands, and
  # each character's battle lines and gifts.
  #
  # The start's packing runs on the title as units of the start's loading, a common event or a
  # table each; a database read later, such as at F12, packs a part each frame before play begins,
  # since packing everything at once would make the start of the game longer; what is left as play
  # begins packs at once behind the covered screen, so no packing and none of its collections come
  # while the player plays.
  #
  # The common events of a read the entry replaces, as the last entry with the same mods did, are
  # left out, so they pack once, after the entry's read; an entry that keeps the read after all has
  # them packed as play begins.
  #
  # A frame's part is a time rather than a number of bytes, since a byte of a table packs faster
  # than a byte of a common event.
  module Packing
    # Who the hooks are registered by.
    TAG = "Mod Framework packing"

    # What starts this script's lines in the log.
    LOG_TAG = "packing"

    # The seconds a frame packs before play begins, on the title, the save list and the load's fade,
    # which have little else to do in a frame; the rest waits for the next frame.
    FRAME_SECONDS = 0.008

    # The seconds a frame packs while the player plays, whose frames have less to spare.
    PLAY_SECONDS = 0.004

    # The most ids a line of the log names.
    LOGGED_IDS = 10

    # The end that packs everything that waits.
    NO_END = 1.0 / 0

    # What the collection as play begins names in the log.
    PLAY_BEGINS = "the start of play"

    # GC.count after the last frame that packed for the first time, so the start of play collects
    # what that packing left; nil while no such frame came since play began.
    @garbage_at = nil

    # Whether play began since the title last showed or the player last left the game.
    @playing = false

    extend Logging

    # Starts packing once the game runs: follows the dumps that may write packed data, starts
    # packing the tables, and packs a part each frame.
    def self.install
      events = CommonEvents.on?
      log("the game has no common events or DataManager, so they are not packed") unless events
      return unless Tables.install || events

      Hooks.around(::Marshal.singleton_class, :dump, TAG, nil, :lend => true) { |_marshal, args, original| Mod_Framework::Packing.dumping(args, original) }
      if ::Kernel.private_method_defined?(:save_data)
        Hooks.around(::Kernel, :save_data, TAG) { |_object, args, original| Mod_Framework::Packing.dumping(args, original) }
      end
      Hooks.after(::Graphics.singleton_class, :update, TAG) { Mod_Framework::Packing.frame }
      Hooks.before(::Scene_Base, :main, TAG) { Mod_Framework::Packing.scene_starts(self) } if defined?(::Scene_Base)
    rescue => e
      log("packing could not start: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
    end

    # Packs the next part, for FRAME_SECONDS before play and PLAY_SECONDS in play: the tables read
    # longest ago again, then what waits to be packed; and logs what was unpacked since the last
    # frame.
    def self.frame
      if (waiting? && !Loading.pending?) || Tables.too_many_unpacked?
        ends = Time.now.to_f + (@playing ? PLAY_SECONDS : FRAME_SECONDS)
        Tables.trim(ends)
        packed = CommonEvents.pack(ends) + Tables.pack(ends)
        @garbage_at = GC.count if packed > 0
      end
      CommonEvents.log_unpacked
      Tables.log_changes
    rescue => e
      log_once([:frame, e.class], "packing failed in a frame: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
    end

    # Begins play at the first map that starts once the player entered the game, such as after a
    # load or New Game, see begin_play.
    #
    # Only the map: a way into the game that fails leaves the player entered on a visible screen,
    # while every way that succeeds reaches the map behind the game's fadeout.
    #
    # @param scene [Scene_Base] The scene that starts.
    def self.scene_starts(scene)
      if !Mods.entered? || (defined?(::Scene_Title) && scene.is_a?(::Scene_Title))
        @playing = false
        return
      end
      return if @playing || !(defined?(::Scene_Map) && scene.is_a?(::Scene_Map))

      @playing = true
      begin_play
    end

    # Tells whether data of a database read or tables wait to be packed for the first time.
    #
    # @return [Boolean] Whether they do.
    def self.waiting?
      CommonEvents.waiting? || Tables.waiting?
    end

    # Packs at once what still waits and collects once what the packing left, as play begins behind
    # the screen the last scene left covered.
    def self.begin_play
      CommonEvents.take_left_out
      waiting = waiting?
      return unless waiting || @garbage_at == GC.count

      @garbage_at = nil
      UI::Engine::Collector.collect(PLAY_BEGINS) { pack_rest if waiting }
    rescue => e
      log("packing failed as play began: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
    end

    # Packs everything that waits at once and logs it.
    def self.pack_rest
      started = Time.now
      packed = CommonEvents.pack(NO_END) + Tables.pack(NO_END)
      log("packed the #{(packed / 1048576.0).round(1)} MB left at once in #{((Time.now - started) * 1000).round} ms as play began")
    end

    # Writes data as Marshal.dump or save_data does, with every packed common event and table it
    # holds written whole.
    #
    # @param args [Array] The dump's arguments, the data first.
    # @param original [Hooks::Original] Runs the dump.
    # @return [Object] What the dump returns.
    def self.dumping(args, original)
      plain = Tables.plain(args[0])
      return original.call(plain, *args[1..-1]) if plain
      return original.call unless CommonEvents.holds?(args[0])

      CommonEvents.whole(args[0]) { original.call }
    end

    # Tells where a first packing ran, for its line of the log.
    #
    # @param frames [Integer] The frames of its own it ran in.
    # @return [String] Such as "in 120 frames"; "on the start's loading" for none.
    def self.where_text(frames)
      frames > 0 ? "in #{frames} frames" : "on the start's loading"
    end

    # Names ids for a line of the log, at most LOGGED_IDS of them.
    #
    # @param ids [Array] The ids.
    # @return [String] Such as "1, 2, 3" or "1, 2, 3, ... and 40 more".
    def self.ids_text(ids)
      shown = ids.first(LOGGED_IDS).join(", ")
      ids.size > LOGGED_IDS ? "#{shown}, ... and #{ids.size - LOGGED_IDS} more" : shown
    end

    # The common events: after each read of the database the commands of each common event that
    # only runs when called are packed into the event's list as their Marshal bytes, a part each
    # frame; reading the list unpacks it into a list of its own for good.
    #
    # An unpacked list is never packed again, since mods find a common event by the identity of
    # its list.
    module CommonEvents
      # The trigger of a common event that runs only when called. Autorun and parallel ones stay
      # unpacked: the map keeps a parallel one's event in the save.
      CALLED = 0

      # The database's common events being packed, nil while none are.
      @events = nil

      # Whether @events are left out of the packing, since the entry is expected to read them again.
      @left_out = false

      # The index of the next common event to pack.
      @next = 0

      # Whether the common events are packed, which needs the game's common events and its
      # database read.
      @on = false

      # The common events whose list was read since their database's read began, which stay
      # unpacked since a reader may hold their list; nil while no read or packing runs.
      @read = nil

      # The ids of the common events left unpacked since their list was read before their turn.
      @kept = []

      # The places in the code that read lists before their turn since the database's read began,
      # each with the number of frames it was the first such reader in.
      @early_readers = {}

      # The place in the code that read a list before its turn first in this frame, nil before one.
      @early_reader = nil

      # The lists unpacked in this frame.
      @unpacks = 0

      # The count of unpacks at which the next one notes the place in the code that reads, doubling
      # with each note.
      @next_note = 1

      # The count of unpacks at the last note.
      @noted_at = 0

      # The place in the code the last note found, nil before the first.
      @last_unpacker = nil

      # The unpacks of this frame put down to each place in the code the notes found, by the place.
      @unpackers = {}

      # The command count of each common event packed, by its id, as it was packed.
      @sizes = []

      # The database's common events that @sizes counts, nil before the first packing.
      @sizes_of = nil

      # How many common events were packed since the database's read.
      @count = 0

      # The bytes they were packed into.
      @bytes = 0

      # The frames the packing ran in.
      @frames = 0

      # The milliseconds the packing took in those frames.
      @milliseconds = 0.0

      # The garbage collections the game had run as the packing began, so the log tells those of the
      # packing's frames.
      @collections = 0

      # The ids of the common events unpacked since the last frame.
      @unpacked = []

      # The database's common events that @ids and @places follow, nil before the first read.
      @ids_of = nil

      # How many common events the database held as @ids was listed.
      @ids_size = 0

      # The id of the common event each unpacked list belongs to, by the list.
      @ids = {}.compare_by_identity

      # Each common event's id, its place in $data_common_events, by the common event.
      #
      # The game's own @id of a common event often differs from its place, which is the id the
      # game calls it by.
      @places = {}.compare_by_identity

      # The ids of the common events that start by themselves, in the order the game looks for them;
      # nil before the first look and after a common event's trigger changed.
      @autoruns = nil

      # The database's common events that @autoruns lists.
      @autoruns_of = nil

      # How many common events the database held as @autoruns was listed.
      @autoruns_size = 0

      extend Logging

      # What starts this script's lines in the log.
      LOG_TAG = "packing"

      # Why the common events of a read pack or are left out, by what the entry to come does with
      # the read, see Mods::Loader.entry_database.
      REASONS = {
        :again => "since the last entry with these mods read the database again",
        :kept => "since the last entry with these mods kept the database as read",
        :unknown => "since no entry with these mods is remembered",
        :entered => "since the player entered the game already"
      }

      # Tells whether the game has common events and a database read to follow.
      #
      # @return [Boolean] Whether it does.
      def self.game?
        defined?(::RPG::CommonEvent) && defined?(::DataManager) && ::DataManager.respond_to?(:load_database) ? true : false
      end

      # Finds the common event whose commands a list is, see UI::Game.common_event_of.
      #
      # @param list [Object] The list.
      # @return [Integer, nil] The common event's id; nil for another list.
      def self.id_of(list)
        events = $data_common_events
        return nil unless list.is_a?(Array) && events.is_a?(Array)

        index(events) unless @ids_of.equal?(events) && @ids_size == events.size
        id = @ids[list]
        event = id && events[id]
        event && event.instance_variable_get(:@list).equal?(list) ? id : nil
      end

      # Tells how many commands a common event holds, see UI::Game.common_event_size.
      #
      # @param id [Integer] The common event's id, its place in $data_common_events.
      # @return [Integer, nil] How many; nil for an id without a common event or a list.
      def self.size_of(id)
        events = $data_common_events
        event = events.is_a?(Array) && id.is_a?(Integer) && id >= 0 ? events[id] : nil
        return nil unless event.is_a?(::RPG::CommonEvent)

        list = event.instance_variable_get(:@list)
        return list.size if list.is_a?(Array)
        return @sizes[id] if list.is_a?(String) && events.equal?(@sizes_of) && @sizes[id]

        list = event.list
        list.respond_to?(:size) ? list.size : nil
      end

      # Tells the common event that starts by itself now, see UI::Game.common_event_due.
      #
      # @return [Integer, nil] The common event's id; nil while none is due.
      def self.due
        events = $data_common_events
        return nil unless events.is_a?(Array)

        list_autoruns(events) unless @autoruns && @autoruns_of.equal?(events) && @autoruns_size == events.size
        @autoruns.find { |id| (event = events[id]) && event.autorun? && $game_switches[event.switch_id] }
      end

      # Lists the common events of a database that start by themselves, packed ones left as they are.
      #
      # @param events [Array] The database's common events.
      def self.list_autoruns(events)
        @autoruns_of = events
        @autoruns_size = events.size
        @autoruns = events.each_index.select { |id| events[id] && events[id].autorun? }
        log("#{@autoruns.size} common event(s) start by themselves: #{Packing.ids_text(@autoruns)}")
      end

      # Has the next look for a common event that starts by itself list them anew.
      def self.forget_autoruns
        @autoruns = nil
      end

      # Notes the id of every common event of a database and the list of each unpacked one, packed
      # ones left as they are.
      #
      # @param events [Array] The database's common events.
      def self.index(events)
        @ids_of = events
        @ids_size = events.size
        @ids = {}.compare_by_identity
        @places = {}.compare_by_identity
        events.each_with_index do |event, id|
          next unless event.is_a?(::RPG::CommonEvent)

          @places[event] = id
          noted(event, event.instance_variable_get(:@list))
        end
      end

      # Notes a common event's new list for id_of, while the lookups follow its database.
      #
      # @param event [RPG::CommonEvent] The common event.
      # @param list [Object] Its list.
      def self.noted(event, list)
        id = @places[event]
        @ids[list] = id if id && list.is_a?(Array)
      end

      # Tells a common event's id for the log.
      #
      # @param event [RPG::CommonEvent] The common event.
      # @return [Integer, String] Its place in $data_common_events; "?" for one of an older read.
      def self.id(event)
        @places[event] || "?"
      end

      # Follows the reads of the database and of a common event's commands, and the lists mods give a
      # common event, as the framework loads: the game reads its database first in the setup of its
      # Exit-EX plugin, before the run where the framework's other hooks install. Leaves the game's
      # search for a common event that starts by itself out while none is due.
      def self.install
        @on = true
        manager = ::DataManager.singleton_class
        Hooks.around(::RPG::CommonEvent, :list, TAG) { |event, _args, original| Mod_Framework::Packing::CommonEvents.read(event, original.call) }
        Hooks.before(manager, :load_database, TAG) { Mod_Framework::Packing::CommonEvents.reading }
        Hooks.after(manager, :load_database, TAG) { Mod_Framework::Packing::CommonEvents.start($data_common_events) }
        Hooks.after(::RPG::CommonEvent, :list=, TAG) { |list| Mod_Framework::Packing::CommonEvents.noted(self, list) }
        Hooks.after(::RPG::CommonEvent, :trigger=, TAG) { Mod_Framework::Packing::CommonEvents.forget_autoruns }
        return unless defined?(::Game_Map) && ::Game_Map.method_defined?(:setup_autorun_common_event)

        Hooks.around(::Game_Map, :setup_autorun_common_event, TAG, nil, :lend => true) { |_map, _args, original| Mod_Framework::Packing::CommonEvents.due ? original.call : nil }
      rescue => e
        @on = false
        log("the common events are not packed: #{Logging.failure(e)} at #{Array(e.backtrace).first}")
      end

      # Tells whether the common events are packed.
      #
      # @return [Boolean] Whether they are.
      def self.on?
        @on
      end

      # Tells whether common events of a database read wait to be packed; not those left out.
      #
      # @return [Boolean] Whether they do.
      def self.waiting?
        @events && !@left_out ? true : false
      end

      # Starts noting the common events whose list is read, as the database's read begins.
      def self.reading
        @read = {}.compare_by_identity
        @early_readers = {}
      end

      # Starts packing the common events of a database read, or leaves them out where the entry reads
      # the database again.
      #
      # @param events [Array, nil] The database's common events, $data_common_events.
      def self.start(events)
        return log("the database read gave no list of common events, so none is packed") unless events.is_a?(Array)

        index(events)
        @read ||= {}.compare_by_identity
        @events = events
        @next = 0
        @kept = []
        @sizes = []
        @sizes_of = events
        @count = @bytes = @frames = 0
        @milliseconds = 0.0
        @collections = GC.count
        entry = Mods::Loader.entry_database
        @left_out = entry == :again
        return log("leaves the #{events.compact.size} common events of the database read out of the packing until the entry, #{REASONS[entry]}") if @left_out

        loading = Loading.add(TAG, "common events", events.size) { Mod_Framework::Packing::CommonEvents.pack_unit }
        log("packs the #{events.compact.size} common events of the database read, #{loading ? "each a unit of the start's loading" : 'a part each frame'}, #{REASONS[entry]}")
      end

      # Takes the common events left out into the packing, as play begins on a read the entry was
      # expected to replace.
      def self.take_left_out
        return unless @left_out

        @left_out = false
        @collections = GC.count
        log("packs the common events left out now, since the entry kept the database as read")
      end

      # Answers a read of a common event's commands: packed ones unpack for good.
      #
      # @param event [RPG::CommonEvent] The common event.
      # @param list [Array, String, nil] What its list holds, the bytes while packed.
      # @return [Array, nil] Its commands.
      def self.read(event, list)
        if @read && !@read[event]
          @read[event] = true
          read_early if list.is_a?(Array) && event.trigger == CALLED
        end
        return list unless list.is_a?(String)

        @unpacks += 1
        note_unpacker if @unpacks == @next_note
        unpack(event, list)
      end

      # Notes the place in the code that unpacks a list and puts the unpacks since the last note
      # down to it.
      #
      # Noted at the 1st, 2nd, 4th, 8th unpack of a frame and so on, since finding the place costs a
      # backtrace and a scan may unpack thousands of lists in one frame.
      def self.note_unpacker
        @last_unpacker = reader
        credit(@last_unpacker)
        @next_note *= 2
      end

      # Puts the unpacks since the last note down to a place in the code.
      #
      # @param site [String] The place.
      def self.credit(site)
        @unpackers[site] = (@unpackers[site] || 0) + @unpacks - @noted_at
        @noted_at = @unpacks
      end

      # Notes the place in the code that read a list before its turn, once a frame.
      def self.read_early
        return if @early_reader

        @early_reader = reader
        @early_readers[@early_reader] = (@early_readers[@early_reader] || 0) + 1
      end

      # Tells the place in the code that reads a list, for the log.
      #
      # @return [String] Such as "world.rbx:120"; "the framework" when only its scripts read it.
      def self.reader
        Logging.site(caller) || "the framework"
      end

      # Unpacks a common event's commands into its list for good.
      #
      # @param event [RPG::CommonEvent] The common event.
      # @param bytes [String] Its packed commands.
      # @return [Array, String] The commands; the bytes when they do not unpack, which is logged.
      def self.unpack(event, bytes)
        list = ::Marshal.load(bytes)
        event.instance_variable_set(:@list, list)
        noted(event, list)
        @unpacked << id(event)
        list
      rescue TypeError, ArgumentError => e
        log_once([:unpack, id(event)], "common event #{id(event)} holds a text in its list that is no packed list, so it stays as it is: #{Logging.failure(e)}")
        bytes
      end

      # Packs common events until a time is reached or every one is packed.
      #
      # @param ends [Float] The time, as Time#to_f, after which no other common event starts to pack.
      # @return [Integer] The bytes packed.
      def self.pack(ends)
        return 0 unless waiting?

        started = Time.now.to_f
        return 0 unless started < ends

        spent = 0
        while @next < @events.size && Time.now.to_f < ends
          spent += pack_one(@events[@next])
          @next += 1
        end
        @frames += 1
        @milliseconds += (Time.now.to_f - started) * 1000
        finish if @next >= @events.size
        spent
      end

      # Packs the next common event, a unit of the start's loading.
      def self.pack_unit
        return unless @events && @next < @events.size

        started = Time.now.to_f
        @next += 1
        pack_one(@events[@next - 1])
        @milliseconds += (Time.now.to_f - started) * 1000
        finish if @next >= @events.size
      end

      # Packs a common event that only runs when called and whose list nobody read.
      #
      # @param event [RPG::CommonEvent, nil] The common event.
      # @return [Integer] The bytes packed, 0 when it stays as it is.
      def self.pack_one(event)
        return 0 unless event.is_a?(::RPG::CommonEvent) && event.trigger == CALLED

        list = event.instance_variable_get(:@list)
        return 0 unless list.is_a?(Array)
        if @read[event]
          @kept << id(event)
          return 0
        end

        bytes = ::Marshal.dump(list)
        event.instance_variable_set(:@list, bytes)
        place = @places[event]
        @sizes[place] = list.size if place
        @ids.delete(list)
        @count += 1
        @bytes += bytes.bytesize
        bytes.bytesize
      rescue TypeError => e
        log_once([:pack, id(event)], "common event #{id(event)} stays unpacked, its list holds what Marshal cannot write: #{Logging.failure(e)}")
        0
      end

      # Ends the packing of a database read and logs what it did.
      def self.finish
        line = "packed #{@count} common events into #{(@bytes / 1048576.0).round(1)} MB #{Packing.where_text(@frames)} (#{@milliseconds.round} ms, #{GC.count - @collections} collections meanwhile)"
        line << "; #{@kept.size} stayed unpacked, read before their turn: #{Packing.ids_text(@kept)}, first in a frame by #{readers_text}" unless @kept.empty?
        log(line)
        @events = nil
        @read = nil
        @early_readers = {}
      end

      # Names the places in the code that read lists before their turn, for the log.
      #
      # @return [String] Such as "world.rbx:120 (1 frame), Game_Interpreter:12 (3 frames)".
      def self.readers_text
        Packing.ids_text(@early_readers.map { |site, frames| "#{site} (#{frames} #{frames == 1 ? 'frame' : 'frames'})" })
      end

      # Logs the common events unpacked in the frame that ends in one line, with the place in the
      # code that unpacked the most, and starts the next frame's notes of the readers.
      def self.log_unpacked
        @early_reader = nil
        return if @unpacks == 0

        credit(@last_unpacker)
        most = @unpackers.max_by { |_site, count| count }[0]
        log("unpacked common events #{Packing.ids_text(@unpacked)} as their commands were read, #{@unpacks == 1 ? '' : 'most of them '}by #{most}") unless @unpacked.empty?
        @unpacked = []
        @unpackers = {}
        @unpacks = @noted_at = 0
        @next_note = 1
      end

      # Tells whether data a dump writes may hold packed common events: a common event, or the
      # database's list of them.
      #
      # Deeper inside other data, a packed common event is written with its bytes as its list.
      #
      # @param object [Object] The data.
      # @return [Boolean] Whether it may.
      def self.holds?(object)
        return false unless @on

        object.is_a?(::RPG::CommonEvent) || (object.equal?($data_common_events) && object.is_a?(Array))
      end

      # Runs a dump with the packed common events of its data unpacked, and packs them again
      # afterwards; nothing but the dump sees the unpacked lists.
      #
      # @param object [RPG::CommonEvent, Array] The data, see holds?.
      # @yield Runs the dump.
      # @return [Object] What the block returns.
      def self.whole(object)
        events = object.is_a?(Array) ? object : [object]
        packed = events.select { |event| event.is_a?(::RPG::CommonEvent) && event.instance_variable_get(:@list).is_a?(String) }
        bytes = packed.map { |event| event.instance_variable_get(:@list) }
        packed.each_with_index { |event, index| event.instance_variable_set(:@list, ::Marshal.load(bytes[index])) }
        yield
      ensure
        packed.each_with_index { |event, index| event.instance_variable_set(:@list, bytes[index]) } if packed && bytes
      end
    end

    # The game's tables of a character each that only a battle or a gift reads: each character's
    # battle lines and gifts are packed into their Marshal bytes, a part each frame, and the table
    # stays the same Hash, empty while packed. A table the constant hands out is unpacked in place
    # first, and so is a table read later; the frames pack the tables again once more than KEPT are
    # unpacked, those read longest ago first.
    module Tables
      # The packed tables, each the module that holds it and the constant's name.
      CONSTANTS = [["NWConst::Actor", :SKILL_WORDS], ["NWConst::Present", :SETTINGS]]

      # The most tables unpacked at once, above which the frames pack the ones read longest ago.
      KEPT = 32

      # Hash's own replace, which fills a packed table without unpacking it first.
      REPLACE = ::Hash.instance_method(:replace)

      # Hash's own clear, which empties a table as it is packed.
      CLEAR = ::Hash.instance_method(:clear)

      # Hash's own [], which reads a constant without unpacking the table it picks.
      AREF = ::Hash.instance_method(:[])

      # Hash's own each_value, which walks a constant's tables without unpacking each.
      EACH_VALUE = ::Hash.instance_method(:each_value)

      # The constants whose tables are packed, by their Hash, each with its name.
      @constants = {}.compare_by_identity

      # The packed bytes of every table packed, by the table; while unpacked, those of before.
      @bytes = {}.compare_by_identity

      # The unpacked tables, the one read longest ago first.
      @kept = {}.compare_by_identity

      # Each table's name for the log, such as "SKILL_WORDS[45]", by the table.
      @names = {}.compare_by_identity

      # The tables waiting to be packed for the first time, each [constant's Hash, key, table].
      @pending = []

      # The bytes the tables were packed into for the first time.
      @packed_bytes = 0

      # The frames the first packing ran in.
      @frames = 0

      # The milliseconds the first packing took in those frames.
      @milliseconds = 0.0

      # The garbage collections the game had run as the first packing began, so the log tells those of
      # the packing's frames.
      @collections = 0

      # The names of the tables unpacked since the last frame.
      @unpacked = []

      # The names of the tables the last frame packed again.
      @packed_again = []

      extend Logging

      # What starts this script's lines in the log.
      LOG_TAG = "packing"

      # What a packed table answers with: every method of Hash unpacks the table first, for a
      # reader that holds a table the frames packed again since it got it.
      module Table
        # Has every public method of Hash, and dup and clone, unpack the table first.
        def self.cover
          Tables.cover(self) { "::Mod_Framework::Packing::Tables.touch(self); super" }
        end
      end

      # What a constant holding packed tables answers with: each table it hands out or yields is
      # unpacked first, so a reader that passes one on as an argument, such as to merge or ==, finds
      # its content.
      module Constant
        # Hash's methods that hand out no table and stay as they are.
        KEYS = [:key?, :has_key?, :include?, :member?, :size, :length, :empty?, :keys, :each_key, :[]=, :store,
                :compare_by_identity?, :default, :default_proc]

        # Hash's methods that hand out the tables they pick, which unpack once picked.
        PICKED = [:[], :fetch, :dig, :values_at, :fetch_values]

        # Has every other public method of Hash, and dup and clone, unpack every table of the
        # constant first, and the picking ones unpack what they pick.
        def self.cover
          Tables.cover(self, KEYS) do |name|
            PICKED.include?(name) ? "::Mod_Framework::Packing::Tables.picked(super)" : "::Mod_Framework::Packing::Tables.unpack_all(self); super"
          end
        end
      end

      # Defines the public methods of Hash, and dup and clone, on a module, each with a body that
      # calls Hash's own.
      #
      # @param mod [Module] The module.
      # @param skipped [Array<Symbol>] The methods left as they are.
      # @yieldparam name [Symbol] The method.
      # @yieldreturn [String] The method's body, which calls super.
      def self.cover(mod, skipped = [])
        (::Hash.public_instance_methods(false) | [:dup, :clone]).each do |name|
          next if skipped.include?(name)

          arity = ::Hash.instance_method(name).arity
          params = arity < 0 ? ["*args"] : (1..arity).map { |index| "arg#{index}" }
          mod.module_eval("def #{name}(#{(params + ['&block']).join(', ')}); #{yield(name)}; end")
          mod.send(:ruby2_keywords, name) if arity < 0 && mod.respond_to?(:ruby2_keywords, true)
        end
      end

      # Unpacks the tables a reader picked from a constant.
      #
      # @param picked [Object] What the constant's method answered: a table, a list of them, or
      #   anything else.
      # @return [Object] It, unchanged.
      def self.picked(picked)
        picked.is_a?(Array) ? picked.each { |table| touch(table) } : touch(picked)
        picked
      end

      # Unpacks every table of a constant, before a method of it that may hand any of them out.
      #
      # @param constant [Hash] The constant's Hash.
      def self.unpack_all(constant)
        EACH_VALUE.bind(constant).call { |table| touch(table) }
      end

      # Covers Hash's methods, once the game's plugins added theirs, and starts packing the tables
      # of the constants the game has, whose readers unpack each table they hand out from then on.
      #
      # @return [Boolean] Whether the game has any of them.
      def self.install
        Table.cover
        Constant.cover
        queued = {}.compare_by_identity
        CONSTANTS.each do |owner, name|
          table = constant(owner, name)
          next unless table.is_a?(Hash)

          @constants[table] = name.to_s
          table.each do |key, value|
            # The game puts some characters' battle lines under a second id, which packs once.
            next if queued[value]

            queued[value] = true
            @pending << [table, key, value]
          end
          table.extend(Constant)
        end
        if @constants.empty?
          log("the game has none of #{CONSTANTS.map { |owner, name| "#{owner}::#{name}" }.join(", ")}, so no table is packed")
          return false
        end

        @collections = GC.count
        loading = Loading.add(TAG, "tables", @pending.size) { Mod_Framework::Packing::Tables.pack_unit }
        log("packs #{@pending.size} tables of #{@constants.values.join(' and ')}, #{loading ? "each a unit of the start's loading" : 'a part each frame'}")
        true
      end

      # Tells whether tables wait to be packed for the first time.
      #
      # @return [Boolean] Whether they do.
      def self.waiting?
        !@pending.empty?
      end

      # Finds a constant of the game.
      #
      # @param owner [String] The module that holds it, such as "NWConst::Actor".
      # @param name [Symbol] Its name.
      # @return [Object, nil] Its value, nil when the game lacks it.
      def self.constant(owner, name)
        holder = owner.split("::").inject(::Object) { |found, part| found.const_defined?(part, false) ? found.const_get(part, false) : nil }
        holder.const_defined?(name, false) ? holder.const_get(name, false) : nil
      rescue NameError, NoMethodError
        nil
      end

      # Packs the tables waiting until a time is reached or every one is packed.
      #
      # @param ends [Float] The time, as Time#to_f, after which no other table starts to pack.
      # @return [Integer] The bytes packed.
      def self.pack(ends)
        return 0 if @pending.empty?

        started = Time.now.to_f
        return 0 unless started < ends

        spent = 0
        spent += pack_one(*@pending.shift) until @pending.empty? || Time.now.to_f >= ends
        @packed_bytes += spent
        @frames += 1
        @milliseconds += (Time.now.to_f - started) * 1000
        log_packed if @pending.empty?
        spent
      end

      # Packs the next table waiting, a unit of the start's loading.
      def self.pack_unit
        return if @pending.empty?

        started = Time.now.to_f
        @packed_bytes += pack_one(*@pending.shift)
        @milliseconds += (Time.now.to_f - started) * 1000
        log_packed if @pending.empty?
      end

      # Logs the first packing of the tables once it ended.
      def self.log_packed
        log("packed #{@bytes.size} tables into #{(@packed_bytes / 1048576.0).round(1)} MB #{Packing.where_text(@frames)} (#{@milliseconds.round} ms, #{GC.count - @collections} collections meanwhile)")
      end

      # Packs a table for the first time, unless refusal names why it stays as it is.
      #
      # @param constant [Hash] The constant's Hash.
      # @param key [Object] The table's key there.
      # @param table [Object] The table.
      # @return [Integer] The bytes packed, 0 when it stays as it is.
      def self.pack_one(constant, key, table)
        name = "#{@constants[constant]}[#{key.inspect}]"
        why = refusal(constant, key, table)
        if why
          log("#{name} stays unpacked: #{why}")
          return 0
        end

        bytes = ::Marshal.dump(table)
        @bytes[table] = bytes
        @names[table] = name
        CLEAR.bind(table).call
        table.extend(Table)
        bytes.bytesize
      rescue TypeError => e
        log("#{name} stays unpacked, it holds what Marshal cannot write: #{Logging.failure(e)}")
        0
      end

      # Tells why a table stays as it is: its constant holds another by now, it is packed already,
      # or its bytes would not give it back the same.
      #
      # @param constant [Hash] The constant's Hash.
      # @param key [Object] The table's key there.
      # @param table [Object] The table.
      # @return [String, nil] Why; nil when it may be packed.
      def self.refusal(constant, key, table)
        return "it is no Hash" unless table.is_a?(Hash)
        return "a mod put another table in its place" unless AREF.bind(constant).call(key).equal?(table)
        return "it is packed under another key" if @bytes.key?(table)
        return "it compares its keys by identity" if table.compare_by_identity?
        return "it has a default block" if table.default_proc
        return "it is frozen" if table.frozen?

        nil
      end

      # Notes a read of a table: a packed one unpacks in place, and it counts as the one read last.
      #
      # @param table [Hash] The table.
      def self.touch(table)
        if @kept.key?(table)
          @kept.delete(table)
        elsif @bytes.key?(table)
          REPLACE.bind(table).call(::Marshal.load(@bytes[table]))
          @unpacked << @names[table]
        else
          return
        end
        @kept[table] = true
      end

      # Tells whether more than KEPT tables are unpacked, so the frames pack some again.
      #
      # @return [Boolean] Whether they are.
      def self.too_many_unpacked?
        @kept.size > KEPT
      end

      # Packs the unpacked tables read longest ago again, until KEPT stay or a time is reached.
      # Their bytes come anew, so what was changed in them stays.
      #
      # @param ends [Float] The time, as Time#to_f, after which no other table starts to pack.
      def self.trim(ends)
        while too_many_unpacked? && Time.now.to_f < ends
          table = nil
          @kept.each_key { |each| table = each; break }
          @bytes[table] = ::Marshal.dump({}.replace(table))
          CLEAR.bind(table).call
          @kept.delete(table)
          @packed_again << @names[table]
        end
      end

      # Logs the tables unpacked and packed again since the last frame, a line each.
      def self.log_changes
        log("unpacked #{Packing.ids_text(@unpacked)} as they were read") unless @unpacked.empty?
        log("packed #{Packing.ids_text(@packed_again)} again, the #{KEPT} read last stay unpacked") unless @packed_again.empty?
        @unpacked = [] unless @unpacked.empty?
        @packed_again = [] unless @packed_again.empty?
      end

      # Gives the data a dump writes in place of a packed table or a constant holding packed
      # tables: a plain Hash with their content, whose class and module Marshal writes as Hash's.
      #
      # @param object [Object] The data.
      # @return [Hash, nil] The plain Hash; nil for other data.
      def self.plain(object)
        return plain_table(object) if @bytes.key?(object)
        return nil unless @constants.key?(object)

        copy = {}.replace(object)
        copy.keys.each { |key| copy[key] = plain_table(copy[key]) if @bytes.key?(copy[key]) }
        copy
      end

      # Gives a packed table's content as a plain Hash, without unpacking the table.
      #
      # @param table [Hash] The table.
      # @return [Hash] Its content.
      def self.plain_table(table)
        @kept.key?(table) ? {}.replace(table) : ::Marshal.load(@bytes[table])
      end
    end

    CommonEvents.install if CommonEvents.game?
    Run.on_start(LOG_TAG) { Mod_Framework::Packing.install }
  end

  module UI
    module Game
      # Finds the common event whose commands a list is, such as the list an interpreter runs,
      # without unpacking the packed common events: only an unpacked one can be the list.
      #
      # @param list [Array] The list.
      # @return [Integer, nil] The common event's id; nil for another list, such as a map event's.
      def self.common_event_of(list)
        Mod_Framework::Packing::CommonEvents.id_of(list)
      end

      # Tells how many commands a common event holds, as the size of its list does, without
      # unpacking it while the framework keeps it packed: the packing keeps each count.
      #
      # @param id [Integer] The common event's id, its place in $data_common_events.
      # @return [Integer, nil] How many; nil for an id without a common event or a list.
      def self.common_event_size(id)
        Mod_Framework::Packing::CommonEvents.size_of(id)
      end

      # Finds the common event that starts by itself now, the first autorun one whose switch is on,
      # as the map looks for it every frame, without a search through every common event.
      #
      # @return [Integer, nil] The common event's id, its place in $data_common_events; nil while
      #   none is due.
      def self.common_event_due
        Mod_Framework::Packing::CommonEvents.due
      end
    end
  end
end
