#----------------------------------------------------------------
#  layer_placement.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Gave the view of a game window its window, at whose depth it lies
#      Paulinchen  2026-12-26: Let a column's spot count from the middle or the right edge of the screen (anchor: of UI.column)
#      Paulinchen  2026-12-24: Began a hud with at: :game_window at the parts it shows, as large as they are
#                            - Put a window with layer: :dialogs in the dialogs' band
#      Paulinchen  2026-12-23: Placed a bubble that stands at at: as a hud, at its own depth among the bubbles
#      Paulinchen  2026-12-22: Kept no place of a root with save_place: false
#      Paulinchen  2026-12-21: Told where the game's screen puts a game window a view lays in the band so its box lands at a place
#      Paulinchen  2026-12-14: Told the room in the places the game's windows take on the screen their game screen opened at, the
#                              framework's own below Large
#                            - Laid a game window whose edge touches an edge of the room the docks leave flush on the docked part there,
#                              its joined boxes moving with it, and told a room in the places the game's windows take (game_room)
#                            - Put a hud that draws a game window in the band of the game's windows, above the HUD parts
#      Paulinchen  2026-12-11: Put a window or a dialog beside a map character's sprite, hidden while the sprite does not show and
#                              closed once the character left its map
#      Paulinchen  2026-11-19: Forgot the windows laid on the art as their scene ends
#                            - Laid a hud with at: :game_window and box: :art over the whole screen as the game's art lies, each window
#                              keeping its place on the art
#                            - Laid a hud with at: :game_window and box: :bottom as the game's whole screen at the bottom middle of the framework's
#                            - Cut a hud with at: :game_window to the viewport its replaced window lies in
#                            - Laid a hud with at: :game_window over the screen, each part in it where the game places the window it draws,
#                              moved into the band of the framework's screen
#      Paulinchen  2026-11-18: Hid and showed the window of a redrawn game scene again at once, as the game's windows
#                            - Put the window of a redrawn game scene under the game's windows, without keys or cancel
#                            - Put a window or a dialog with cover: "#id" exactly over that part of another root
#      Paulinchen  2026-11-16: Found a game window by a class name nested in modules, such as a plugin's
#                            - Put a window or a dialog beside a place [x, y, width, height], lined up with its start by start:
#                            - Docked a hud with edges: at its own length, moved by the player along its edge and to those edges
#      Paulinchen  2026-11-15: Told the layer the part a popover or a drawer over the rest lies in
#      Paulinchen  2026-11-09: Moved the shown huds of a column defined anew, and let a hud refused for an unknown column join once it is defined
#                            - Added UI.column, a named column of huds stacked down from a spot, and put a hud in the column it names
#                            - Placed a root at the spot its live at: answers now
#      Paulinchen  2026-11-06: Kept a root that opens from a part at the depth it opened at, under the popups opened from it
#                            - Closed and moved a popover at the pointer with the part it lies in
#                            - Put a root that opens from a part, such as a menu of UI.menu, in the popups' band
#                            - Put a window in the layer :hud or :over in that layer's band
#      Paulinchen  2026-11-05: Put a hud in the notices' layer in the notices' band
#                            - Put a window or a dialog with cover: a game window exactly over that window, which it hides
#                            - Put a hud that follows a map character in the map's band, outside every zone
#                            - Put a dialog with cover: in the place of the window that opened it, which it hides
#      Paulinchen  2026-11-04: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # Where the roots of the new UI layer go: it turns a root's placement params into what the
      # engine's root hands C#'s tree, which works the places out (Docks in C#): the zone, edge,
      # spot or part it sits at, the band of depths of its layer, its mod's load order and the
      # setting its place is kept under. It also finds what a root lies beside, opens and closes
      # popovers and keeps the columns of huds that mods define.
      module Placement
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "UI"

        # How the huds of a column line up with its spot across, Docks.ColumnAligns in C#.
        COLUMN_ALIGNS = [:left, :center, :right]

        # The pixels between two huds of a column whose UI.column gives no gap:, as between two parts of a zone.
        COLUMN_GAP = 4

        # The params UI.column takes besides the column's name.
        COLUMN_PARAMS = [:at, :gap, :align, :anchor]

        # The zones a column's spot counts from, Docks.ColumnAnchors in C#, each with how its huds
        # line up unless told and what the log calls the spot's x.
        COLUMN_ANCHORS = { :top_left => [:left, "from the left edge"], :top => [:center, "from the middle"], :top_right => [:right, "from the right edge"] }

        # The columns of huds the mods defined, by name: [name, x, y, gap, align, anchor] as C#'s tree takes it.
        @columns = {}

        # The game windows parts of a hud with box: :art draw, each true, which a window under one
        # of them stays joined to.
        @on_art = {}

        # The roots this module places, by their markup names.
        ROOTS = [:window, :dialog, :hud, :popover]

        # Each root's band of depths of BANDS and where in it a root with z: 0 lies.
        BAND = { :window => [:windows, 0], :dialog => [:dialogs, 0], :popover => [:dialogs, 0], :hud => [:hud, 10], :over => [:over, 0], :notices => [:notices, 0],
                 :map => [:map, 0], :game_window => [:game_windows, 0] }

        # What names a game window: its class name, also one nested in modules, such as
        # "Foo::PTEdit::Window_PartyMember".
        GAME_WINDOW = /\A(?:[A-Z]\w*::)*Window_\w+\z/

        # Finds what a root lies beside each frame: once found, the same part or game window until it
        # is gone; before that, a look every Root::BESIDE_RETRY frames.
        class Target
          # Makes the finder of a selector.
          #
          # @param text [String] The selector or the game window's class name.
          def initialize(text)
            @text = text
            @target = nil
            @found = false
            @looked = nil
          end

          # @return [String] The selector.
          attr_reader :text

          # Tells what the root lies beside now.
          #
          # @return [Object, nil] An engine part or a game window, nil for none.
          def current
            if @target && Root.beside_gone?(@target)
              @lost_reason = Root.gone_reason(@target)
              @target = nil
            end
            return @target if @target || (@found && @lost_reason)

            frame = Key.frame
            return nil if @looked && frame - @looked < Root::BESIDE_RETRY

            @looked = frame
            @target = Placement.find(@text)
            @found ||= !@target.nil?
            @target
          end

          # Tells whether what it found once is gone.
          #
          # @return [Boolean] Whether it is.
          def lost?
            @found && @target.nil? ? true : false
          end

          # Tells why the root closes once what it lay beside is gone.
          #
          # @return [Symbol] :scene for a game window, :script for a part.
          def lost_reason
            @lost_reason || :script
          end
        end

        # Finds the place a map character's sprite takes on the screen each frame, for a root beside
        # it, and tells once the character left the map it was on.
        class CharacterPlace
          # Makes the finder of a character on the map shown now.
          #
          # @param character [Game_Character] The character.
          def initialize(character)
            @character = character
            @map_id = CharacterPlace.map_id
          end

          # @return [Game_Character] The character.
          attr_reader :character

          # Tells the place of the character's sprite now.
          #
          # @return [Array<Integer>, nil] [x, y, width, height], nil while the sprite does not show
          #   (see Game.anchor_of).
          def current
            anchor = Game.anchor_of(@character)
            anchor && [anchor[:x] - anchor[:width] / 2, anchor[:y] - anchor[:height], anchor[:width], anchor[:height]]
          end

          # Tells whether the character is gone: the game shows another map, or a map whose events
          # are made anew, such as after a transfer to the same map.
          #
          # @remarks A gone character never shows again, so a root beside it would stay hidden and
          #   open for good.
          # @return [Boolean] Whether it is.
          def lost?
            return true if CharacterPlace.map_id != @map_id
            return false unless defined?(::Game_Event) && @character.is_a?(::Game_Event) && $game_map.respond_to?(:events)

            !$game_map.events[@character.id].equal?(@character)
          end

          # Tells why a root beside a gone character closes.
          #
          # @return [Symbol] :script.
          def lost_reason
            :script
          end

          # Tells the id of the map the game shows.
          #
          # @return [Integer, nil] The id, nil without a map.
          def self.map_id
            $game_map.respond_to?(:map_id) ? $game_map.map_id : nil
          end
        end

        # Adds what places a root to the engine options its params give: a bubble's only where it
        # stands at at:, at the depth its own options name. A bubble and a hud under the game's windows
        # name the game window they draw, at whose depth they lie.
        #
        # @param part [Layer::Part] The root's part.
        # @param options [Hash] The engine options.
        # @param params [Hash] Its params with their live values read, such as a live at:.
        # @return [Hash] The options with the place.
        def self.apply(part, options, params = part.node.params)
          type = part.node.type
          return options.merge(:at => game_window_spot(part)) if game_window_part?(part)

          options = options.merge(:game_window => viewed_window(part)) if type == :bubble || (type == :hud && options[:under_windows])
          return options unless ROOTS.include?(type) || (type == :bubble && params[:at])

          z = if type == :bubble then options[:z]
              elsif !params[:opened_from] then depth(type, params, part)
              elsif part.engine then part.engine.z
              else Popup.depth(params[:opened_from])
              end
          placed = { :center => false, :z => z, :load_order => load_order(Layer.mod_of(part)) }
          placed.update(type == :popover ? popover_place(part) : spot(part, params))
          placed.update(storage(part, params)) unless type == :popover
          placed.update(scene_view(params, options)) if type == :window && part.top && part.top.scene_view
          options.merge(placed)
        end

        # Tells whether a part lies directly in a hud with at: :game_window, which lays it where the
        # game places the window it draws.
        #
        # @param part [Layer::Part] The part.
        # @return [Boolean] Whether it does.
        def self.game_window_part?(part)
          holder = part.parent
          holder.is_a?(Layer::Part) && holder.node.type == :hud && holder.node.params[:at] == Builtins::GAME_WINDOW_PLACE
        end

        # Tells where a part of a hud with at: :game_window lies in the framework's pixels: where the
        # game places the window it draws, moved into the band of the framework's screen. Across,
        # the band lies in the middle of both screens. Down, a window the game lays against the
        # screen's top or bottom edge keeps to that edge, such as the gold over a message at the
        # bottom; every other window moves as the replaced window moves, by its share of the room above
        # and below it, so a box the game joins to the message stays joined to it. A window whose edge
        # touches an edge of the room the docks leave lies flush on the docked part there instead, see
        # flush_down and game_room.
        #
        # @remarks The framework's screen is taller than the game's where the framework draws at a
        #   smaller share than the game's screens, as at UI Size Large.
        # @param part [Layer::Part] The part.
        # @return [Array<Integer>] Its left and its top inside the hud, see game_window_root.
        def self.game_window_spot(part)
          hud = part.parent
          left, top = window_spot(part.node, hud)
          at = hud.options[:at]
          [left - at[0], top - at[1]]
        end

        # Tells where a part of a hud with at: :game_window lies on the framework's screen, see
        # game_window_spot.
        #
        # @param node [Node] The part's node.
        # @param hud [Layer::Part] The hud's part.
        # @param corner [Array<Integer>, nil] Where one that draws no window lies, nil to work it out
        #   (game_window_room).
        # @return [Array<Integer>] Its left and its top.
        def self.window_spot(node, hud, corner = nil)
          window = node.type.is_a?(Symbol) ? drawn_window(node) : nil
          return corner || game_window_room(hud)[0, 2] unless GamePanes.live?(window)

          left, top = GamePanes.screen_place(window)
          right, down = shift_in_screen(window, replaced_window(hud) || window, hud.node.params[:box], top)
          [left + right, top + down]
        end
        private_class_method :window_spot

        # Tells where a hud with at: :game_window lies: from the corner of the parts it shows, as large
        # as they are, inside its room (game_window_room), so what they draw is cut to it.
        #
        # @remarks The engine paints every pixel of a root's picture, so one that began at the screen's
        #   corner took the time of the empty room before its parts.
        # @param part [Layer::Part] The hud's part.
        # @param params [Hash] Its params.
        # @return [Hash] The engine options.
        def self.game_window_root(part, params)
          room = game_window_room(part)
          shown = part.node.children.select { |child| child.respond_to?(:params) && child.params[:visible] != false }
          spots = shown.map { |child| window_spot(child, part, room[0, 2]) }
          own = params[:max_size] || []
          at, most = [0, 1].map do |side|
            start = [[spots.map { |spot| spot[side] }.min || room[side], room[side + 2] - 1].min, room[side]].max
            [start, [room[side + 2] - start, own[side]].compact.min]
          end.transpose
          { :at => at, :max_size => most }
        end
        private_class_method :game_window_root

        # Tells the room of a hud with at: :game_window: the rectangle of the viewport its replaced window
        # lies in, as the game's viewport cuts its windows, else the framework's screen.
        #
        # @param hud [Layer::Part] The hud's part.
        # @return [Array<Integer>] Its left, top, right and bottom.
        def self.game_window_room(hud)
          cut = viewport_box(hud)
          cut ? [cut[0], cut[1], cut[0] + cut[2], cut[1] + cut[3]] : [0, 0] + Screen::Layer.screen(true, Screen::Layer.share)
        end
        private_class_method :game_window_room

        # Tells the part of the game's screen the viewport the replaced window of a hud with at:
        # :game_window lies in shows, in the framework's pixels and moved as the window is.
        #
        # @remarks A viewport may reach past the game's screen, as the battle's band does by the rows
        #   of its bench, which would have the hud kept on the screen higher up.
        # @param hud [Layer::Part] The hud's part.
        # @return [Array<Integer>, nil] Its x, y, width and height, nil for a window in no viewport.
        def self.viewport_box(hud)
          window = replaced_window(hud)
          viewport = GamePanes.live?(window) ? window.viewport : nil
          return nil if viewport.nil? || UI.freed?(viewport)

          rect = viewport.rect
          game = Screen::Layer.screen(true, Screen::Layer.share_of(window))
          left = [rect.x, 0].max
          top = [rect.y, 0].max
          width = [[rect.x + rect.width, game[0]].min - left, 0].max
          height = [[rect.y + rect.height, game[1]].min - top, 0].max
          return art_box([left, top, width, height], game) if hud.node.params[:box] == :art

          right, down = shift_in_screen(window, window, hud.node.params[:box], top)
          [left + right, top + down, width, height]
        end
        private_class_method :viewport_box

        # Tells how far a window the game places moves into the framework's screen: with box:
        # :bottom, as the game's whole screen does, laid at the bottom middle of the framework's;
        # with box: :art to its place on the art, see art_place; else into the band in its middle,
        # see game_window_spot.
        #
        # @param window [Window_Base] The window.
        # @param replaced [Window_Base] The window UI.replace_window draws.
        # @param box [Symbol, nil] The hud's box:.
        # @param top [Integer] The window's top on the game's screen.
        # @param replaced_top [Integer, nil] The replaced window's top on the game's screen, nil for
        #   where it lies now.
        # @return [Array<Integer>] The pixels right and down.
        def self.shift_in_screen(window, replaced, box, top, replaced_top = nil)
          layer = Screen::Layer
          game = layer.screen(true, layer.share_of(window))
          ui = layer.screen(true, layer.share)
          if box == :art
            left, top = GamePanes.screen_place(window)
            x, y = art_place(window, game, ui)
            return [x - left, y - top]
          end

          room = ui[1] - game[1]
          right = band_left(game, ui)
          return [right, room] if box == :bottom

          down = flush_down(top, window.height)
          down ||= if room <= 0 || top <= 0 then 0
                   elsif top + window.height >= game[1] then room
                   else
                     replaced_top ||= GamePanes.screen_top(replaced)
                     flush_down(replaced_top, replaced.height) || moved_down(replaced_top, replaced.height, game[1], room)
                   end
          [right, down]
        end

        # Tells where the game's screen puts a game window so the view that draws it, a hud with at:
        # :game_window it replaces, lays its box at a place: the inverse of game_window_spot.
        #
        # The band moves a window down by its share of the room, so the top is solved for each way
        # shift_in_screen moves it and the one that lands nearest is kept.
        #
        # @param window [Window_Base] The window.
        # @param left [Integer] Where its box goes, in the framework's pixels.
        # @param top [Integer] Its top.
        # @return [Array<Integer>] The window's left and top on the game's screen.
        def self.game_window_place(window, left, top)
          layer = Screen::Layer
          box = GamePanes.view_box(window)
          room = layer.screen(true, layer.share)[1] - layer.screen(true, layer.share_of(window))[1]
          free = layer.screen(true, layer.share_of(window))[1] - window.height
          middle = free > 0 && room > 0 ? (top * free / (free + room).to_f).round : top
          lands = lambda { |each| (each + shift_in_screen(window, window, box, each, each)[1] - top).abs }
          best = [top, top - room, middle - 1, middle, middle + 1].min_by(&lands)
          [left - shift_in_screen(window, window, box, best, best)[0], best]
        end

        # Tells how far the band the game's windows lie in sits from the left of the framework's screen:
        # in its middle.
        #
        # @param game [Array<Integer>] The game's screen.
        # @param ui [Array<Integer>] The framework's screen.
        # @return [Integer] The pixels.
        def self.band_left(game, ui)
          (ui[0] - game[0]) / 2
        end
        private_class_method :band_left

        # Tells a room of the framework's pixels in the places the game's windows take, so a mod that
        # places them in it hands them edges that draw flush on the docked parts. While the framework
        # draws the game's windows, at its own scale in the middle of its screen, across the room lies
        # as far left as the screen of the game's windows is narrower and is as wide, so a window's left
        # or right edge on the room's draws on it; down its edges lie at their share of that screen's
        # height, which flush_down lays on the docked parts. That screen is the one the game's screen
        # open now opened at (Layer.screen_share): the game's 640x480 at Large, the framework's own
        # below it. While the game draws them, the room is in the game's pixels.
        #
        # @param rect [Array<Integer>] The room's [x, y, width, height] in the framework's pixels.
        # @return [Array<Integer>] [x, y, width, height] in the places of the game's windows.
        def self.game_room(rect)
          layer = Screen::Layer
          return layer.box(rect[0], rect[1], rect[2], rect[3], layer.share) unless UI.new_look?

          game = layer.screen(true, layer.screen_share)
          ui = layer.screen(true, layer.share)
          top = layer.box(0, rect[1], 0, rect[3], game[1] / ui[1].to_f)
          [rect[0] - band_left(game, ui), top[1], rect[2], top[3]]
        end

        # Tells how far a game window moves down so its top or bottom that touches the room the docks
        # leave lies flush on the docked part above or below it, in the framework's pixels: the window's
        # share of the taller screen would leave it a pixel off the part.
        #
        # @param top [Integer] The window's top on the game's screen.
        # @param height [Integer] Its height.
        # @return [Integer, nil] The pixels down, nil for a window touching no docked part.
        def self.flush_down(top, height)
          free = Tree.free_rect
          return nil unless free

          room = game_room(free)
          if free[1] > 0 && touches?(top, room[1])
            free[1] - top
          elsif free[1] + free[3] < Screen::Layer.screen(true, Screen::Layer.share)[1] && touches?(top + height, room[1] + room[3])
            free[1] + free[3] - top - height
          end
        end
        private_class_method :flush_down

        # Tells whether a game window's edge touches an edge of the room the docks leave: lies on the
        # same pixel of the game's screen as that edge in game_room, where a mod that keeps the window in
        # that room puts it; a window only near the edge, such as one centered in a room a little wider,
        # keeps its own place.
        #
        # @param edge [Integer] The window's edge on the game's screen.
        # @param room_edge [Integer] The room's edge in the places of the game's windows.
        # @return [Boolean] Whether it does.
        def self.touches?(edge, room_edge)
          edge == room_edge
        end
        private_class_method :touches?

        # Tells where a game window lies in the framework's pixels with the game's whole screen laid at
        # the bottom middle of the framework's, as box: :bottom lays it, for a part placed by hand
        # beside such a hud's parts.
        #
        # @param window [Window_Base] The window.
        # @return [Array<Integer>] Its left and its top.
        def self.in_bottom_box(window)
          left, top = GamePanes.screen_place(window)
          right, down = shift_in_screen(window, window, :bottom, top)
          [left + right, top + down]
        end

        # Forgets the windows laid on the art as their scene ends; the next scene's windows join as
        # they are placed.
        def self.scene_ended
          @on_art.clear
        end

        # Tells where a window lies with box: :art, the game's whole screen laid over the
        # framework's as the game's art is: along each axis it keeps its place on the art by how the
        # game lines it up (on_art), and one whose top lies on the foot of another window drawn so
        # stays joined under it, such as the hands of the battle's poker under its help.
        #
        # @param window [Window_Base] The window.
        # @param game [Array<Integer>] The game's screen the window lies in.
        # @param ui [Array<Integer>] The framework's screen.
        # @return [Array<Integer>] Its left and its top in the framework's pixels.
        def self.art_place(window, game, ui)
          @on_art[window] = true
          left, top = GamePanes.screen_place(window)
          above = joined_above(window, left, top)
          y = above ? art_place(above, game, ui)[1] + above.height : on_art(top, window.height, game[1], ui[1])
          [on_art(left, window.width, game[0], ui[0]), y]
        end
        private_class_method :art_place

        # Tells where a window's start lies on the art along one axis: one flush with both edges of
        # the game's screen or in its middle stays in the middle, one flush with an edge stays flush
        # with it, any other keeps the place of its start on the art.
        #
        # @param start [Integer] Its start on the game's screen.
        # @param length [Integer] Its length.
        # @param game [Integer] The game's screen's length.
        # @param ui [Integer] The framework's screen's length.
        # @return [Integer] Its start in the framework's pixels.
        def self.on_art(start, length, game, ui)
          ending = start + length
          return (ui - length) / 2 if (start <= 0 && ending >= game) || (start * 2 + length - game).abs <= 1
          return start if start <= 0
          return start + ui - game if ending >= game

          (start * ui / game.to_f).round
        end
        private_class_method :on_art

        # Finds the window drawn with box: :art whose foot the top of a window lies on, side by side
        # with it, while the game shows it.
        #
        # @param window [Window_Base] The window.
        # @param left [Integer] Its left on the game's screen.
        # @param top [Integer] Its top.
        # @return [Window_Base, nil] The window above, nil for none.
        def self.joined_above(window, left, top)
          @on_art.delete_if { |each, _on| each.disposed? }
          @on_art.each_key do |each|
            next if each.equal?(window) || !GamePanes.shown?(each)

            x, y = GamePanes.screen_place(each)
            return each if y + each.height == top && x < left + window.width && left < x + each.width
          end
          nil
        end
        private_class_method :joined_above

        # Tells the place of a viewport's part of the game's screen laid over the framework's with
        # box: :art: as much larger as the framework's screen is.
        #
        # @param box [Array<Integer>] Its x, y, width and height on the game's screen.
        # @param game [Array<Integer>] The game's screen.
        # @return [Array<Integer>] Its x, y, width and height in the framework's pixels.
        def self.art_box(box, game)
          ui = Screen::Layer.screen(true, Screen::Layer.share)
          [(box[0] * ui[0] / game[0].to_f).round, (box[1] * ui[1] / game[1].to_f).round,
           (box[2] * ui[0] / game[0].to_f).round, (box[3] * ui[1] / game[1].to_f).round]
        end
        private_class_method :art_box

        # Tells how far the replaced window moves down into the framework's taller screen: by its share
        # of the room the game's screen leaves above and below it, all of the room at the bottom.
        #
        # @param top [Integer] The replaced window's top on the game's screen.
        # @param window_height [Integer] Its height.
        # @param height [Integer] The game's screen's height.
        # @param room [Integer] How much taller the framework's screen is.
        # @return [Integer] The pixels.
        def self.moved_down(top, window_height, height, room)
          free = height - window_height
          return 0 if free <= 0

          UI.within((room * top / free.to_f).round, 0, room)
        end
        private_class_method :moved_down

        # Finds the game window a part draws: its own game_window:, or the first one inside it.
        #
        # @param node [Node] The part's node.
        # @return [Window_Base, nil] The window, nil for none.
        def self.drawn_window(node)
          window = node.params[:game_window]
          return window if window

          node.children.each do |child|
            found = child.respond_to?(:params) ? drawn_window(child) : nil
            return found if found
          end
          nil
        end
        private_class_method :drawn_window

        # Finds the window UI.replace_window draws that the component of a part's root got as its
        # game_window:.
        #
        # @param part [Layer::Part] The part.
        # @return [Window_Base, nil] The window, nil for none.
        def self.replaced_window(part)
          component = part.top && part.top.mount && part.top.mount.component
          handle = component ? component.__send__(:__params)[:game_window] : nil
          handle.respond_to?(:__window) ? handle.__window : nil
        end
        private_class_method :replaced_window

        # Tells a root's depth: z: within the band of its layer, the map's for a hud that follows a
        # character, that of the game's windows for a hud that draws one (game_view?), that of :over or
        # :notices for a hud in one and that of :hud, :over or :dialogs for a window in one.
        #
        # @param type [Symbol] The root's markup name.
        # @param params [Hash] Its params.
        # @param part [Layer::Part, nil] The root's part, nil where only its params tell it.
        # @return [Integer] The depth.
        def self.depth(type, params, part = nil)
          layer = if type == :hud && params[:follow] then :map
                  elsif type == :hud && game_view?(params, part) then :game_window
                  elsif type == :hud && [:over, :notices].include?(params[:layer]) then params[:layer]
                  elsif type == :window && [:hud, :over].include?(params[:layer]) then params[:layer]
                  elsif type == :window && params[:layer] == :dialogs then :dialog
                  else type
                  end
          band, start = BAND[layer]
          range = BANDS[band]
          UI.within(range.first + start + params[:z].to_i, range.first, range.last)
        end

        # Tells whether a hud draws one of the game's windows, which lie over the HUD parts as the game
        # draws them: laid where the game places its windows (at: :game_window), the component
        # UI.replace_window draws in a window's place, or a hud whose parts draw a game window, such as
        # the battle's popups.
        #
        # @param params [Hash] The hud's params.
        # @param part [Layer::Part, nil] Its part, nil where only its params tell it.
        # @return [Boolean] Whether it does.
        def self.game_view?(params, part)
          return true if params[:at] == Builtins::GAME_WINDOW_PLACE

          part && viewed_window(part) ? true : false
        end
        private_class_method :game_view?

        # Finds the game window a root draws: the one it draws in place of, else the first one a part
        # of it draws.
        #
        # @param part [Layer::Part] The root's part.
        # @return [Window_Base, nil] The window, nil for none.
        def self.viewed_window(part)
          replaced_window(part) || drawn_window(part.node)
        end
        private_class_method :viewed_window

        # Tells a mod's place in the load order: the managed mods in the order they loaded, every
        # other mod after them.
        #
        # @param mod [String] The mod, such as "Camp Notes".
        # @return [Integer] The place.
        def self.load_order(mod)
          loaded = defined?(Mod_Framework::Mods) && Mod_Framework::Mods.respond_to?(:loaded) ? Array(Mod_Framework::Mods.loaded) : []
          key = plain(mod)
          index = loaded.index { |name| plain(name) == key }
          index || loaded.size
        end

        # Tells what the window of a redrawn game scene takes besides its place: the band under the
        # game's windows, neither the keys nor cancel, which stay the scene's, the look of the
        # game's windows unless it names one, and hiding and showing again at once, as the game's
        # windows do, unless it names a fade.
        #
        # @param params [Hash] The window's params.
        # @param options [Hash] Its engine options.
        # @return [Hash] The options.
        def self.scene_view(params, options)
          range = BANDS[:scene]
          view = { :z => UI.within(range.first + params[:z].to_i, range.first, range.last), :captures => false, :joined => true, :closable => false, :scene_view => true }
          view[:fade] = false if options[:fade].nil?
          options[:theme].nil? ? view.merge(:theme => Theme::GAME_WINDOWS) : view
        end
        private_class_method :scene_view

        # Tells where a window, a dialog or a hud sits by default: beside the character it follows (a
        # hud, which the engine moves there from the screen's corner each frame), in the column it
        # names (a hud, which neither the player nor its own place moves), along an edge,
        # beside a part, a place [x, y, width, height] or a map character's sprite, at a spot, stacked in a zone (a hud), exactly over a game window, which it
        # hides (cover: a game window or its class name), in the place of the window that opened it,
        # which it hides (cover: true), over that window (a dialog without a zone) or alone at a zone.
        #
        # @param part [Layer::Part] The root's part.
        # @param params [Hash] Its params.
        # @return [Hash] The engine options.
        def self.spot(part, params)
          return { :at => [0, 0] } if part.node.type == :hud && params[:follow]
          return game_window_root(part, params) if part.node.type == :hud && params[:at] == Builtins::GAME_WINDOW_PLACE

          column = part.node.type == :hud && params[:column] ? column_place(part, params[:column]) : nil
          return { :column => column, :movable => false, :resizable => false } if column
          return { :edge => params[:dock], :edges => part.node.type == :hud ? params[:edges] : nil } if params[:dock]

          covered = covered_window(params[:cover])
          return { :over => covered } if covered

          covered = params[:cover].is_a?(String) && params[:cover].start_with?("#") ? find(params[:cover]) : nil
          return { :over => covered } if covered.is_a?(Component)
          if params[:beside]
            target = params[:beside].is_a?(Array) ? params[:beside].dup : beside(part, params[:beside])
            return { :beside => target, :beside_side => params[:side] || :right, :beside_start => params[:start] == true }
          end
          return { :at => params[:at] } if params[:at]
          return { :dock => params[:anchor] || :top_left, :dock_order => params[:order].to_i } if part.node.type == :hud

          opener = part.top && part.top.opener
          return { :over => opener } if params[:cover] == true && opener
          return { :beside => opener, :beside_side => :over } if part.node.type == :dialog && params[:anchor].nil? && opener

          { :anchor => params[:anchor] || :center }
        end

        # Finds the game window a cover: names: the window itself, or the window of the scene of that
        # class name.
        #
        # @param cover [Object] The cover: param.
        # @return [Window_Base, nil] The window, nil for none or for cover: true and false.
        def self.covered_window(cover)
          return (cover =~ GAME_WINDOW ? game_window(cover) : nil) if cover.is_a?(String)

          defined?(::Window_Base) && cover.is_a?(::Window_Base) && !cover.disposed? ? cover : nil
        end

        # Tells where a popover sits: beside its target, or beside the pointer as it opened, lined up
        # with its left or top as MudPopover lines up.
        #
        # @param part [Layer::Part] The popover's part.
        # @return [Hash] The engine options.
        def self.popover_place(part)
          target = part.node.params[:target]
          return { :beside => part.beside, :beside_start => true } if target == :pointer && part.beside.is_a?(Array)
          return { :beside => pointer_spot, :beside_start => true } if target == :pointer

          { :beside => beside(part, target), :beside_start => true }
        end

        # Tells the setting a root's place is kept under: its mod and id, or for a root without an id
        # its mod and its component's class.
        #
        # @param part [Layer::Part] The root's part.
        # @param params [Hash] Its params.
        # @return [Hash] The engine options.
        def self.storage(part, params)
          mod = Layer.mod_of(part)
          id = params[:id]
          kept = params[:save_place] != false
          return { :place_key => Layout.place_key(mod, id), :stores_place => kept } if id

          owner = part.top ? part.top.mount.component.class.name : part.node.owner.class.name
          { :place_key => Layout.place_key(mod, owner), :stores_place => kept }
        end

        # Hands out a root's finder of what it lies beside, the same while the selector or the map
        # character stays.
        #
        # @param part [Layer::Part] The root's part.
        # @param target [String, Game_Character] The selector or the map character.
        # @return [Target, CharacterPlace] The finder.
        def self.beside(part, target)
          if Game.character?(target)
            part.beside = CharacterPlace.new(target) unless part.beside.is_a?(CharacterPlace) && part.beside.character.equal?(target)
          else
            part.beside = Target.new(target.to_s) unless part.beside.is_a?(Target) && part.beside.text == target.to_s
          end
          part.beside
        end

        # Finds what a selector names: a game window of the scene by its class name, a part of the
        # layer, or a root of the old names by its id.
        #
        # @param text [String] The selector.
        # @return [Object, nil] The game window or the engine part, nil for none.
        def self.find(text)
          return game_window(text) if text =~ GAME_WINDOW

          item = Selector.find(Selector.parse(text)).first
          engine = item && Layer.engine_of(item)
          return engine if engine

          id = text[/\A#(\w+)\z/, 1]
          id && Tree.roots.find { |root| root.id.to_s == id && root.open? }
        rescue MarkupError => e
          log_once([:beside, text], "beside #{text.inspect} names no part: #{e.message}")
          nil
        end

        # Finds a game window of the scene by its class name.
        #
        # @param name [String] The class name, such as "Window_TitleCommand" or "Foo::PTEdit::Window_PartyMember".
        # @return [Window_Base, nil] The window, nil for none.
        def self.game_window(name)
          scene = defined?(::SceneManager) ? ::SceneManager.scene : nil
          return nil unless scene && defined?(::Window_Base)

          klass = GameWindows.class_named(name)
          scene.instance_variables.each do |ivar|
            window = scene.instance_variable_get(ivar)
            next unless window.is_a?(::Window_Base) && !window.disposed?
            return window if klass ? window.is_a?(klass) : window.class.name == name
          end
          nil
        end

        # Tells the spot of the pointer as a place one pixel large, the screen's middle while the
        # pointer is off the screen.
        #
        # @return [Array<Integer>] [x, y, 1, 1].
        def self.pointer_spot
          at = Mouse.position || [Graphics.width / 2, Graphics.height / 2]
          [at[0].to_i, at[1].to_i, 1, 1]
        end

        # Opens a popover as its open: or its bound state turns true and closes it as that turns
        # false; called after every render of what holds it.
        #
        # @param part [Layer::Part] The popover's part.
        def self.follow_popover(part)
          params = part.node.params
          bind = params[:bind]
          owner = part.node.owner
          wanted = bind ? owner.respond_to?(bind) && owner.__send__(bind) ? true : false : params[:open] == true
          was = part.open_wanted
          part.open_wanted = wanted
          engine = part.engine
          if wanted && !was && !engine.open?
            if params[:target] == :pointer
              part.beside = pointer_spot
              engine.beside = part.beside
              engine.opened_from = holder(part)
            end
            engine.open
          elsif !wanted && engine.open?
            engine.close(:script)
          end
        end

        # Tells the engine part of the nearest part a part lies in, which a popover at the pointer
        # closes and moves with, and whose look a popover or a drawer over the rest draws in.
        #
        # @param part [Layer::Part] The part.
        # @return [Component, nil] The engine part, nil for none.
        def self.holder(part)
          around = part.parent
          around = around.parent until around.nil? || around.is_a?(Layer::Part)
          around && around.engine
        end

        # Takes a popover's close: its on_close, its bound state turned false and the focus back on
        # its target.
        #
        # @param part [Layer::Part] The popover's part.
        # @param why [Symbol] Why it closed.
        def self.popover_closed(part, why)
          return if part.gone && why == :script

          target = part.beside.is_a?(Target) ? part.beside.current : nil
          target.focus if target.is_a?(Component) && target.shown?
          Layer.popover_closed(part, why)
        end

        # Defines a column of huds under a name, or defines it anew, logs it and places the shown huds
        # that name it there.
        #
        # @param name [Symbol, String] The column's name.
        # @param params [Hash] :at, :gap, :align and :anchor, see UI.column.
        # @param lines [Array<String>] The calls that led here.
        # @raise [MarkupError] A param is unknown or does not fit.
        def self.define_column(name, params, lines)
          check_column(name, params)
          x, y = params[:at]
          gap = params[:gap] || COLUMN_GAP
          anchor = params[:anchor] || :top_left
          aligned, counted = COLUMN_ANCHORS[anchor]
          align = params[:align] || aligned
          again = @columns.key?(name.to_sym)
          @columns[name.to_sym] = [name.to_s, x, y, gap, align.to_s, anchor.to_s]
          lined = align == :center ? "its middle" : "its #{align} edge"
          log("#{Root.mod_file(lines)} #{again ? 'defined anew' : 'defined'} the column #{name.inspect} at [#{x}, #{y}] #{counted}, #{gap} px apart, each hud with #{lined} there")
          Layer.place_column_again(name.to_s)
          nil
        end

        # Checks the name and the params of a column.
        #
        # @param name [Object] The column's name.
        # @param params [Object] Its params.
        # @raise [MarkupError] A param is unknown or does not fit.
        def self.check_column(name, params)
          raise MarkupError, "UI.column takes a Symbol or a text as its name, not #{Declarations.show(name)}" unless name.is_a?(Symbol) || name.is_a?(String)
          raise MarkupError, "UI.column takes its params as at:, gap:, align: and anchor:, not #{Declarations.show(params)}" unless params.is_a?(Hash)

          unknown = params.keys.find { |key| !COLUMN_PARAMS.include?(key) }
          if unknown
            near = Declarations.nearest(unknown, COLUMN_PARAMS)
            raise MarkupError, "UI.column takes no #{unknown}:#{near ? "; did you mean #{near}:?" : ''}"
          end
          at = params[:at]
          raise MarkupError, "UI.column needs at: [x, y], not #{Declarations.show(at)}" unless at.is_a?(Array) && at.size == 2 && at.all? { |each| each.is_a?(Integer) }

          gap = params[:gap]
          raise MarkupError, "UI.column takes gap: as pixels, not #{Declarations.show(gap)}" unless gap.nil? || (gap.is_a?(Integer) && gap >= 0)

          { :align => COLUMN_ALIGNS, :anchor => COLUMN_ANCHORS.keys }.each do |key, values|
            next if params[key].nil? || values.include?(params[key])

            raise MarkupError, "UI.column takes #{key}: #{values.map { |each| each.inspect }.join(', ')}, not #{Declarations.show(params[key])}"
          end
        end
        private_class_method :check_column

        # Tells the column a hud names as C#'s tree takes it; one no mod defined is refused, logged
        # once per mod and name, and the hud keeps its own place until a mod defines it.
        #
        # @param part [Layer::Part] The hud's part.
        # @param name [Symbol, String] The column's name.
        # @return [Array, nil] [name, x, y, gap, align, anchor], nil for a column no mod defined.
        def self.column_place(part, name)
          place = @columns[name.to_s.to_sym]
          return place if place

          mod = Layer.mod_of(part)
          log_once([:column, mod, name.to_s], "#{mod} put a hud in the column #{name.inspect}, refused: no UI.column defined it, so the hud shows at its own place")
          nil
        end

        # Writes a mod's name as the log does.
        #
        # @param name [String, nil] The name.
        # @return [String] The name with spaces, in lower case.
        def self.plain(name)
          name.to_s.tr("_", " ").downcase
        end
        private_class_method :plain
      end
    end

    # Defines a named column of huds that the framework stacks down from a spot by their laid-out
    # heights: a hud given column: with the name joins it as it shows, the newest on top, and the
    # older ones jump down at once; one that leaves keeps its place until its leave: ends, then the
    # ones below close up. Defining a name again moves its column with the huds shown in it, and a
    # hud shown before its column was defined joins it then.
    #
    # @param name [Symbol, String] The column's name, such as :battle_left.
    # @param params [Hash] at: [x, y], the spot of its newest hud's top; anchor: :top_left (the
    #   default), :top or :top_right, where x counts from: right from the screen's left edge or its
    #   middle, or left from its right edge, at every size of the screen; gap:, the pixels between two
    #   huds, 4 by default; align: :left, :center or :right, which edge of each hud lies at x, its
    #   middle with :center, by default the one of the anchor's side.
    # @return [nil] Always.
    # @raise [Engine::MarkupError] A param is unknown or does not fit.
    def self.column(name, params = {})
      Engine::Placement.define_column(name, params, caller)
    rescue Engine::MarkupError => e
      raise Engine::MarkupError, Engine::Errors.placed(e.message, caller)
    end
  end
end
