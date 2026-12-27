#----------------------------------------------------------------
#  theme_tone.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Handed the color of the look in use out where the game's windows read theirs, the player's own left alone
#                            - Gave the game's default window color back where a look's color was kept as the player's own
#      Paulinchen  2026-12-03: Logged the window back the game's windows follow, a shade of Primary now
#                            - Drew the game's window with sprites, as its commands never showed where the engine drew it
#      Paulinchen  2026-12-02: Logged the window color that follows Background with the script's tag once
#                            - Showed the game's window of the Examples in a window color of its own, the one the colors shown give
#                            - Gave the game's windows the window color that shows the Background of the look in use
#                            - Showed the game's window as its root shows the parts on pictures of their own, from its first frame on
#                            - Made the game's window one row of Item and Skill, as the game's item categories, so it fits under the Examples
#                            - Left the pointer to the framework window under the game's window, so a click picks its example
#                            - Drew it again each frame until its framework window opened whole
#                            - Dressed the game's window in the game's skin as it is made, and showed it once its window opened whole
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The window color the game's windows show: the one that shows the window back of the look in
      # use on the game's skin, worked out as the inverse of Theme.toned, so the game's windows show
      # the same back as the framework's; the player's own color where the look leaves its back to
      # the game. The windows read it from Game_System#window_tone, which answers it while the look
      # is in use. The player's own color, which the game's settings and every save hold, is never
      # written for a look, and a script that puts the look's color back puts the player's back.
      module ThemeTone
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "theme"

        # The most a part of the window color moves the skin's color, either way.
        MOST = 255

        # The setting that tells that the kept window color was looked at once for one the game's own
        # look wrote, see drifted?.
        CHECKED = "window_color_checked"

        # What Game_System#window_tone runs before the game's own, which answers the player's own color
        # while own_tone asks.
        HAND_OUT = <<-RUBY
          return ::Mod_Framework::UI::Engine::ThemeTone.handed unless ::Mod_Framework::UI::Engine::ThemeTone.own_asked?
        RUBY

        # The window color of the look in use, nil where that leaves it to the player, with its red,
        # green, blue and gray, and Theme.serial it was worked out at.
        @look_tone = nil
        @look_values = nil
        @look_serial = nil

        # The one Tone every reader is handed, and the look's or the player's own it was made from.
        @handed = nil
        @handed_from = nil

        # Whether own_tone asks now.
        @own_asked = false

        # Hands out the window color the game's windows show.
        #
        # @remarks The Tone handed out is a copy set anew on each read, so a caller that changes it in
        #   place changes neither the look's color nor the player's own; another color gets a Tone of
        #   its own, so one a script kept to put back stays as it was.
        # @return [Tone] The window color.
        def self.handed
          from = look_tone || own_tone
          @handed, @handed_from = Tone.new(0, 0, 0, 0), from unless from.equal?(@handed_from)
          @handed.set(from)
          @handed
        end

        # Tells what the game keeps as the player's own window color once a script sets one: the color
        # of the game's settings where the script puts the look's color back, else a copy of the color
        # set.
        #
        # @param tone [Tone, nil] The window color set.
        # @return [Tone, nil] The window color to keep.
        def self.kept_for(tone)
          return tone unless tone.is_a?(Tone)

          values = [tone.red, tone.green, tone.blue, tone.gray]
          conf = look_tone && values == @look_values ? Theme.game_options : nil
          color = conf ? Theme::COLOR_KEYS.map { |key| conf[key] } : []
          color.any? && color.all? ? Tone.new(*color) : Tone.new(*values)
        end

        # Hands out the player's own window color as the game keeps it.
        #
        # @return [Tone, nil] The game's own Tone, only to be read.
        def self.own_tone
          @own_asked = true
          $game_system.window_tone
        ensure
          @own_asked = false
        end

        # Tells whether the player's own window color is asked for.
        #
        # @return [Boolean] Whether it is.
        def self.own_asked?
          @own_asked
        end

        # Tells the window color that shows the window back of the look in use, worked out once per
        # change of the look.
        #
        # @return [Tone, nil] The window color, nil where the look leaves its back to the game.
        def self.look_tone
          serial = Theme.serial
          return @look_tone if @look_serial == serial

          @look_serial = serial
          tone = tone_of(Theme.current)
          values = tone && (tone + [0]).map { |part| part.to_f }
          return @look_tone if values == @look_values

          @look_values = values
          @look_tone = values && Tone.new(*values)
          log("the game's windows show #{tone ? "the window back of #{Theme.current.name}, window color #{tone.join(', ')}" : "the player's own window color"}")
          @look_tone
        end

        # Tells the window color that shows a look's window back.
        #
        # @param look [Theme::Preset] The look.
        # @return [Array<Integer>, nil] Red, green and blue; nil where the look leaves its back to the
        #   game.
        def self.tone_of(look)
          back = look.colors[:BACK]
          back && tone_for(ColorPicker.hex(back[0, 3]))
        end

        # Tells the window color the game's windows show as numbers.
        #
        # @return [Array<Float>] Red, green, blue and gray.
        def self.values
          look_tone ? @look_values : Theme.window_tone
        end

        # Tells the color a game window's back shows now.
        #
        # @return [String] The color as "#RRGGBB".
        def self.color
          ColorPicker.hex(Theme.toned(back, values))
        end

        # Tells the window color that shows a color on a game window's back: each part the color's
        # less the skin's, as Theme.toned adds them without grey.
        #
        # @param color [String] The color as "#RRGGBB".
        # @return [Array<Integer>] The window color's red, green and blue.
        def self.tone_for(color)
          wanted = Colors.given(color)
          [wanted.red, wanted.green, wanted.blue].zip(back).map { |part, skin| UI.within(part.to_i - skin, -MOST, MOST) }
        end

        # Gives the game's default window color back where Settings keeps one a look wrote as the
        # player's own; the check for one the game's own look wrote runs once.
        def self.repair_kept
          kept = SettingsValues.copy
          color = Theme::COLOR_KEYS.map { |key| kept[key] }
          unchecked = Settings.setting(CHECKED).nil?
          give_back(color, "the settings") if color.all? && (written_by_look?(color) || (unchecked && drifted?(color)))
          Settings.store(CHECKED, "1") if unchecked
        rescue => e
          log("looking at the window color kept FAILED: #{e.class}: #{e.message}")
        end

        # Gives the game's default window color back to a game whose settings hold one a look wrote,
        # once the game made its settings anew, as for a new game or a save loaded. Called after every
        # Graphics.update.
        def self.repair_game
          return if $game_system.equal?(@system_seen)

          @system_seen = $game_system
          conf = Theme.game_options
          color = conf && Theme::COLOR_KEYS.map { |key| conf[key] }
          return unless color && color.all? && written_by_look?(color)

          give_back(color, "the game's settings")
          Theme.wear_window_color(default)
        rescue => e
          log_once(:repair, "looking at the game's window color FAILED: #{e.class}: #{e.message}")
        end

        # Puts the game's default window color in place of another, in the settings and in the game's.
        #
        # @param color [Array<Integer>] The color before.
        # @param where [String] Where it was found, for the log.
        def self.give_back(color, where)
          values = Hash[Theme::COLOR_KEYS.zip(default)]
          conf = Theme.game_options
          conf.update(values) if conf
          kept = SettingsValues.keep(values)
          log("gave the game's default window color #{default.join(', ')} back in #{where}, which held #{color.join(', ')} of a look#{kept ? '' : ', which the settings could not keep'}")
        end

        # Tells the window color the game starts with.
        #
        # @return [Array<Integer>] Red, green and blue.
        def self.default
          ::NWConst::Config::DEFAULT.values_at(*Theme::COLOR_KEYS)
        end

        # Tells whether a window color is the one that shows the window back of a look, which the
        # player's steps in the game's options never reach. The game's own look is left out, since its
        # back comes from the window color.
        #
        # @param color [Array<Integer>] Red, green and blue.
        # @return [Boolean] Whether it is.
        def self.written_by_look?(color)
          return false if color == default

          Theme.names.any? { |name| name != Theme::GAME_LOOK && tone_of(Theme.find(name)) == color }
        end

        # Tells whether a window color kept is one the game's own look wrote with a color of the
        # player's own its back is a shade of, which no look gives again.
        #
        # @param color [Array<Integer>] Red, green and blue.
        # @return [Boolean] Whether it is.
        def self.drifted?(color)
          color != default && Theme.current.name == Theme::GAME_LOOK && Theme.current.colors.key?(:BACK)
        end

        # Hands the look's window color out from now on, and gives the game's default back where a
        # look's was kept.
        def self.start
          if defined?(::Game_System)
            Hooks.inline(::Game_System, :window_tone, LOG_TAG, :before => HAND_OUT)
            Hooks.around(::Game_System, :window_tone=, LOG_TAG) { |_system, args, original| original.call(Mod_Framework::UI::Engine::ThemeTone.kept_for(args[0])) }
          end
          return unless defined?(SettingsValues) && defined?(::NWConst::Config::DEFAULT)

          repair_kept
          Hooks.after(Theme.singleton_class, :notice_window_color, LOG_TAG) { Mod_Framework::UI::Engine::ThemeTone.repair_game }
        end

        # Tells the color of the skin's back the window color moves, averaged once per skin.
        #
        # @return [Array<Integer>] Red, green and blue.
        def self.back
          skin = Cache.system(Theme::GAME_SKIN)
          @back = [skin, Theme.average(skin, *Theme::SKIN_BACK)] unless @back && @back[0].equal?(skin)
          @back[1]
        end

        Run.on_start("theme tone") { Mod_Framework::UI::Engine::ThemeTone.start }
      end

      # A window of the game's own, in the game's skin, its frame and its cursor, with the game's
      # Item and Skill in one row, standing where a part of a framework window lies, such as the
      # example of the game's windows in the Theme window. The game draws it, so it shows the real
      # look in the window color now; its cursor stands still, so the colors stay calm to judge. It
      # lies on a picture of its own, the game's window, which its root places and shows each frame
      # as it does the parts it holds on pictures of their own.
      class GameSample < Component
        # Its size: a row of the game's window.
        SIZE = [128, 48]

        # Tells the defaults of the options: the game's window color now.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:tone => nil)
        end

        options :tone

        # Makes it, on a picture of its own.
        #
        # @param options [Hash] The options of a component.
        def initialize(options = {})
          super
          @layered = true
        end

        # Tells its size.
        #
        # @return [Array<Integer>] Its width and height.
        def measure
          SIZE
        end

        # Hands out the picture it lies on, the game's window, made as it first shows.
        #
        # @return [SampleSurface] The picture.
        def layer_surface!
          @layer ||= SampleSurface.new(self)
        end
      end

      # The picture a GameSample lies on: the game's window itself, placed and shown as a root
      # places and shows a picture of a part. The game draws the window, so nothing paints it.
      class SampleSurface
        # Makes it without its window, which comes as it is first placed.
        #
        # @param sample [GameSample] The part it is the picture of.
        def initialize(sample)
          @sample = sample
          @window = nil
        end

        # Puts the game's window at a place, above its root, at an opacity and in its part's window
        # color, else the game's now.
        #
        # @param x [Integer] Its left on the screen.
        # @param y [Integer] Its top.
        # @param width [Integer] Its width.
        # @param height [Integer] Its height.
        # @param z [Integer] Its depth.
        # @param _clip [Rect, nil] Unused, a window shows whole.
        # @param shift [Array<Integer>, nil] How far it is drawn from its place, nil for not at all.
        # @param opacity [Integer, nil] How opaque it is drawn, nil for whole.
        def place(x, y, width, height, z, _clip, shift = nil, opacity = nil)
          window = sample(x, y)
          return unless window

          x += shift[0] if shift
          y += shift[1] if shift
          window.move(x, y, width, height) unless window.x == x && window.y == y && window.width == width && window.height == height
          window.z = z unless window.z == z
          opacity ||= Component::OPAQUE
          window.opacity = window.contents_opacity = opacity unless window.opacity == opacity
          tone = @sample.tone
          tone ? window.tone.set(tone[0], tone[1], tone[2], 0) : window.update_tone
        end

        # Shows or hides the game's window.
        #
        # @param on [Boolean] Whether it shows.
        def show(on)
          @window.visible = on if @window && !@window.disposed?
        end

        # Tells that nothing paints it: the game draws its window.
        #
        # @return [Boolean] Always false.
        def needs_paint?
          false
        end

        # Takes a part to draw anew, which the game's window draws itself.
        #
        # @param _rect [Rect] The part.
        def invalidate(_rect)
          nil
        end

        # Takes all of it to draw anew, which the game's window draws itself.
        #
        # @param _on [Boolean] Whether it draws anew.
        def dirty=(_on)
          nil
        end

        # Tells whether its window was freed.
        #
        # @return [Boolean] Whether it was.
        def disposed?
          @window.nil? || @window.disposed?
        end

        # Frees the game's window.
        def dispose
          @window.dispose if @window && !@window.disposed?
          @window = nil
        end

        private

        # Hands out the game's window, made once, hidden until its root shows it.
        #
        # @param x [Integer] Its left.
        # @param y [Integer] Its top.
        # @return [Window_Base, nil] The window, nil outside the game.
        def sample(x, y)
          return @window if @window && !@window.disposed?
          return nil unless defined?(::Window_HorzCommand)

          @window = SampleWindow.new(x, y)
          @window.visible = false
          @window
        end
      end

      if defined?(::Window_HorzCommand)
        # The game's command row with the game's Item and Skill, as its item categories draw it, worn
        # in the game's skin and window color whatever look the player picked, its first command
        # under the cursor.
        class SampleWindow < ::Window_HorzCommand
          # Makes the window, closed to the keys, drawn with sprites as the framework's windows around
          # it are.
          #
          # @param x [Integer] Its left.
          # @param y [Integer] Its top.
          def initialize(x, y)
            super(x, y)
            # Where the engine drew it, at the UI's own factor, its frame and cursor showed but never
            # its commands.
            mf_draw_with_sprites if respond_to?(:mf_draw_with_sprites)
            self.ui_theme = false
            @mf_mouse_off = true
            Theme.dress(self)
            self.active = true
            select(0)
          end

          # Tells its width.
          #
          # @return [Integer] The pixels.
          def window_width
            GameSample::SIZE[0]
          end

          # Tells how many commands stand in its row.
          #
          # @return [Integer] Both.
          def col_max
            2
          end

          # Lists the game's own commands of its menu.
          def make_command_list
            add_command(Vocab.item, :item)
            add_command(Vocab.skill, :skill)
          end
        end
      end

      module Builtins
        Declarations.define(:game_sample,
                            :summary => "A window of the game's own in the game's skin and window color, with the game's Item and Skill in one row.", :hidden => true,
                            :params => { :tone => { :doc => "the window color it shows, [red, green, blue]; the game's window color now by default" } },
                            :make => lambda { |options| GameSample.new(options) },
                            :options => lambda { |params| common(params).merge(:tone => params[:tone]) })
      end
    end
  end
end
