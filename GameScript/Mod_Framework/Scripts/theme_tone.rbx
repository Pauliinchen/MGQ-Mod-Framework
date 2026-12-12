#----------------------------------------------------------------
#  theme_tone.rbx
#
#  Changelog:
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
      # The game's window color, which follows the window back of the look in use: the color a game
      # window's back shows in the game's skin, which the window color is worked out from as the
      # inverse of Theme.toned, so the game's windows show the same back as the framework's. It
      # follows each look put to use and each new game's settings. Settings keeps the window color
      # for every save, as the game's own settings.
      module ThemeTone
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "theme"

        # The most a part of the window color moves the skin's color, either way.
        MOST = 255

        # Tells the color a game window's back shows in the window color now.
        #
        # @return [String] The color as "#RRGGBB".
        def self.color
          ColorPicker.hex(Theme.toned(back, Theme.window_tone))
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

        # Gives the game's windows the window color that shows the window back of the look in use,
        # kept for every save, unless they show it already or the game's settings are not made yet.
        #
        # @return [Boolean] Whether it was put on.
        def self.follow
          conf = Theme.game_options
          color = ColorPicker.hex(:back)
          return false unless conf && color

          tone = tone_for(color)
          return false if Theme::COLOR_KEYS.each_with_index.all? { |key, at| conf[key] == tone[at] }

          before = self.color
          Theme::COLOR_KEYS.each_with_index { |key, at| conf[key] = tone[at] }
          SettingsValues.keep(Hash[Theme::COLOR_KEYS.zip(tone)]) if defined?(SettingsValues)
          Theme.wear_window_color(tone)
          log("the game's windows follow the window back #{color} (were #{before}), window color #{tone.join(', ')}")
          true
        rescue => e
          log_once(:follow, "putting the window color on FAILED: #{e.class}: #{e.message}")
          false
        end

        # Follows the window back once the game made its settings anew, as for a new game or a save
        # loaded. Called after every Graphics.update.
        def self.follow_new_game
          return if $game_system.equal?(@system_seen)

          @system_seen = $game_system
          follow
        end

        # Follows every look put to use and every new game's settings.
        def self.start
          Hooks.after(Theme.singleton_class, :apply, LOG_TAG) { Mod_Framework::UI::Engine::ThemeTone.follow }
          Hooks.after(Theme.singleton_class, :notice_window_color, LOG_TAG) { Mod_Framework::UI::Engine::ThemeTone.follow_new_game }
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
