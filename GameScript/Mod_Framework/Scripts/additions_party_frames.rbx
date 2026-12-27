#----------------------------------------------------------------
#  additions_party_frames.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Gave the holder of each frame and each line of the tooltip its key, as parts made in a loop
#      Paulinchen  2026-12-24: Read the HP and MP of the party's characters from the kept values
#      Paulinchen  2026-12-21: Drew a frame as one framed box as high as a slot, the HP and MP bars touching the face and each other
#                            - Moved into the Mod Framework's UI Additions, the frontline read from the Bar's party source or the own party
#                            - Left the own lead out while the Leader HUD shows and put it first while it does not
#                            - Drew the HP and MP bars through the framework's bar
#                            - Drew a frame as wide as the cell C#'s shapes count it with and offered the percent of a share to party sources
#                            - Rendered the frames anew by a count of their changes rather than a copy of them at every read
#                            - Set the frames the gap C#'s shapes count in pixels, at any spacing unit of the look
#      Paulinchen  2026-12-15: Told the state's fields as bare values in the names' order
#      Paulinchen  2026-11-16: Showed the frontline of a joined battle without the player's own lead character
#                            - Wrapped the frames in rows as wide as the Bar's shape gives them
#                            - Named the lead character alone in the tooltip
#      Paulinchen  2026-11-15: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Additions
    # The party frames at the right of the Bar: the frontline a mod hands the Bar's party source
    # (Bar.party_source), else the player's own party, the first four characters that exist. While
    # the Leader HUD shows, the own lead it shows is left out and the next three fill the frames;
    # while it does not, the own lead takes the first frame and the others follow in battle order.
    # Each frame is one framed box of a character's whole face and two thin bars of its HP and MP
    # right against it; the tooltip names the player where the source names one, the character and
    # its level. A place whose player is away shows greyed, and a place without a character an empty
    # frame.
    #
    # It must never interrupt the game, so every entry point rescues.
    module PartyFrames
      # The most frames: the frontline's four places less one.
      MOST = 3

      # The places of the own party the frames read without a source.
      FRONTLINE = 4

      # How often the frames read the places again, as the party box reads.
      READ_FRAMES = 15

      # The frame's border, in pixels. A frame is as high as a slot and as wide as the frame cell
      # C#'s shapes count; inside its border the face is as high as the frame and the two bars take
      # the width it leaves.
      BORDER = 1

      # The bars beside a face: HP and MP.
      BARS = 2

      # The tooltip's line of the character's level.
      LEVEL_TEXT = "Level %d"

      # The tooltip's last line while the player is away.
      AWAY_TEXT = "Away"

      # The keys a place of the party source may hold.
      PLACE_KEYS = [:key, :player, :color, :name, :face, :level, :hp, :mp, :away, :own_lead]

      # The frames read last, nil before the first read, and the frame of the game they were read in.
      @frames = nil
      @read_at = nil

      # Counts every change of the frames read.
      @serial = 0

      # The faces whose file was found, by file.
      @faces = {}

      extend Logging

      # What starts this script's lines in the log.
      LOG_TAG = "party frames"

      # A frame.
      #
      # @!attribute key [String] Which it is among the frames.
      # @!attribute player [String, nil] The player's name, nil where the source names none.
      # @!attribute color [Symbol, nil] The color of the player's name in the tooltip.
      # @!attribute name [String, nil] The character's name, nil for a place without a character.
      # @!attribute face [Array, nil] The character's face file and index.
      # @!attribute level [Integer] The character's level.
      # @!attribute hp [Integer] The character's HP in percent.
      # @!attribute mp [Integer] The character's MP in percent.
      # @!attribute away [Boolean] Whether the player is away.
      # @!attribute own_lead [Boolean] Whether it is the player's own lead character.
      Frame = Struct.new(*PLACE_KEYS)

      # Lists the frames, read again at most every READ_FRAMES frames; logs who they show once it
      # changes.
      #
      # @return [Array<Frame>] The frames, at most MOST; the same list while they stay.
      def self.frames
        now = UI::Engine::Key.frame
        return @frames if @read_at && now - @read_at < READ_FRAMES && now >= @read_at

        @read_at = now
        fresh = read
        return @frames if fresh == @frames

        note(fresh)
        @serial += 1
        @frames = fresh
      end

      # Counts the changes of the frames, read as frames reads them.
      #
      # @return [Integer] The count.
      def self.serial
        frames
        @serial
      end

      # Reads the frames, see frames.
      #
      # @return [Array<Frame>] The frames.
      def self.read
        places = Bar.party_places || own_places
        picked(places.each_with_index.map { |place, index| frame_of(place, index) })
      rescue => e
        log_once(:frames, "reading the frontline failed: #{Logging.failure(e)}")
        []
      end
      private_class_method :read

      # Picks the frames of the places: the own lead left out while the Leader HUD shows it, else
      # first, the others in their order, at most MOST.
      #
      # @param frames [Array<Frame>] Every place's frame, in battle order.
      # @return [Array<Frame>] The frames shown.
      def self.picked(frames)
        lead = frames.find { |frame| frame.own_lead }
        others = frames.reject { |frame| frame.equal?(lead) }
        hud = Additions.leader_hud?
        log("own lead #{hud ? 'left out, the Leader HUD shows it' : 'first, the Leader HUD is off'}") unless hud == @hud
        @hud = hud
        (hud || lead.nil? ? others : [lead] + others).first(MOST)
      end
      private_class_method :picked

      # Lists the player's own party as places: the first FRONTLINE characters that exist, the first
      # the own lead.
      #
      # @return [Array<Hash>] The places.
      def self.own_places
        return [] unless $game_party

        $game_party.all_members.select { |actor| actor.exist? }.first(FRONTLINE).each_with_index.map do |actor, place|
          { :key => "own/#{actor.id}", :name => actor.name.to_s, :face => [actor.face_name.to_s, actor.face_index], :level => actor.base_level.to_i,
            :hp => percent(UI::Game.hp_rate(actor)), :mp => percent(UI::Game.mp_rate(actor)), :own_lead => place.zero? }
        end
      end
      private_class_method :own_places

      # Makes the frame of a place, kept within what a frame shows.
      #
      # @param place [Hash] The place, see Bar.party_source.
      # @param index [Integer] Its place in the order, its key where it gives none.
      # @return [Frame] The frame.
      def self.frame_of(place, index)
        Frame.new((place[:key] || index).to_s, place[:player] && place[:player].to_s, place[:color], place[:name] && place[:name].to_s,
                  place[:face], place[:level].to_i, place[:hp].to_i, place[:mp].to_i, place[:away] ? true : false, place[:own_lead] ? true : false)
      end
      private_class_method :frame_of

      # Writes a share as whole percent, as a place's :hp and :mp take it.
      #
      # @param rate [Float] The share, 0.0 to 1.0.
      # @return [Integer] 0 to 100.
      def self.percent(rate)
        [[(rate.to_f * 100).round, 0].max, 100].min
      end

      # Logs who the frames show once it changes.
      #
      # @param frames [Array<Frame>] The frames.
      def self.note(frames)
        names = frames.map { |frame| [frame.player, frame.name].compact.join(" ") }
        line = "showing #{names.empty? ? 'none' : names.join(', ')}"
        log(line) unless line == @shown
        @shown = line
      end
      private_class_method :note

      # Tells whether a face file is there to draw, logging a missing one once.
      #
      # @param file [String] The face file.
      # @return [Boolean] Whether it is.
      def self.face?(file)
        return @faces[file] if @faces.key?(file)

        @faces[file] = begin
          Cache.face(file)
          true
        rescue StandardError
          log("the face file #{file} is missing, its frame shows an empty face")
          false
        end
      end

      # Lists a frame's tooltip lines: the player's name in their color where the source names one,
      # the character's name and level, and "Away" while the player is away.
      #
      # @param frame [Frame] The frame.
      # @return [Array<Array>] Each line's text and color.
      def self.tooltip_lines(frame)
        lines = frame.player ? [[frame.player, frame.color || :text]] : []
        lines.push([frame.name, :text], [format(LEVEL_TEXT, frame.level), :text]) if frame.name
        lines << [AWAY_TEXT, :dim] if frame.away
        lines
      end

      # The frames from the left, wrapping in rows a line of the Bar apart as wide as its shape gives them,
      # read again every READ_FRAMES frames.
      class FrameRow < UI::Component
        # The width of the frames' rows.
        param :across

        watch(:every => READ_FRAMES) { Mod_Framework::Additions::PartyFrames.serial }

        # Describes the frames, each in a holder as high as a slot, so with the gap between them their
        # rows lie as far apart as the slots' rows.
        def render
          shown = Additions::PartyFrames.frames
          stack id: Bar::PARTY_ID, row: true, wrap: true, gap: Bar.measure("cell_gap"), width: across do
            shown.each { |frame| stack(height: Bar.measure("slot"), justify: :center, key: frame.key) { party_frame member: frame } }
          end
        end
      end

      # A frame: one framed box of the character's whole face and its two bars right against it, with
      # the tooltip; an empty face and empty bars for a place without a character. A right click on it
      # does nothing, since the player aimed at the Bar, not the map.
      class PartyFrame < UI::Component
        # The frame, see Frame.
        param :member

        # Describes the frame.
        def render
          frame = member
          lines = Additions::PartyFrames.tooltip_lines(frame)
          tooltip content: -> { lines.each_with_index { |(line, color), index| text line, color: color, key: :"line_#{index}" } } do
            height = Bar.measure("slot")
            side = height - 2 * BORDER
            paper width: Bar.measure("frame"), height: height, padding: 0, border: :track, border_width: BORDER, background: false, disabled: frame.away,
                  on_right_click: -> {} do
              stack row: true, spacing: 0 do
                if frame.name && frame.face && Additions::PartyFrames.face?(frame.face[0].to_s)
                  avatar face: [frame.face[0].to_s, frame.face[1].to_i], shape: :box, width: side, height: side, scale: :auto, sampling: :smooth, border: false
                else
                  paper width: side, height: side, padding: 0, background: :field, border: false
                end
                bars(frame, side)
              end
            end
          end
        end

        private

        # Describes the HP and the MP bar right against the face and against each other, split from one
        # box so they touch wherever they lie, filled from the bottom in the Leader HUD's colors, grey
        # while the player is away.
        #
        # @param frame [Frame] The frame.
        # @param side [Integer] The face's side.
        def bars(frame, side)
          width = Bar.measure("frame") - 2 * BORDER - side
          stack layered: true, spacing: 0, width: width, height: side do
            [[frame.hp, :lh_hp_right, :lh_hp_left], [frame.mp, :lh_mp_right, :lh_mp_left]].each_with_index do |(share, top, bottom), place|
              progress value: frame.name ? share : 0, colors: frame.away ? [:dim] : [top, bottom], vertical: true, fill_from: :bottom,
                       border: false, background: :field, width: width, height: side, split: [place, BARS]
            end
          end
        end
      end
    end
  end
end
