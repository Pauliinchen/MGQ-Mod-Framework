#----------------------------------------------------------------
#  layer_builtins_hud.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Took ever shorter texts for a progress bar's value, which a unit frame hands it for big HP and MP
#      Paulinchen  2026-12-24: Framed a unit frame's HP and MP bars in a darker shade of their own color, as the Leader HUD its level bars
#      Paulinchen  2026-12-23: Gave a bubble line_room:, the rows its text's lines leave round their letters, which the cut round its pin may reach into
#                            - Let a bubble stand at at: in place of following a character, moved with Alt, and stay where it was with stay:
#                            - Gave a bubble pin:, a map pin holding a picture in place of its tail
#                            - Gave a bubble preferred_side:, as a hud has
#      Paulinchen  2026-12-22: Gave a bubble color: :theme, the theme's box, and mouse:, for parts inside it that take clicks
#                            - Gave a bubble width:, its widest, and stacking:, off the bubbles and huds placed before it
#                            - Gave a bubble motion_frames:, as a hud has, and straddle:, a first part across its top edge
#                            - Gave a bubble sides:, as a hud has
#      Paulinchen  2026-12-21: Added unit_frame, a character in a frame of six steps whose look follows its width, its picture filling its square
#                            - Gave progress fill_from:, :bottom filling it upward
#                            - Gave progress split:, one of the equally thick bars its size splits into side by side
#                            - Left the colors of its bars to the Leader HUD of UI Additions
#                            - Laid a unit frame's gaps out in the pixels C# counts its steps with, at any spacing unit of the look
#                            - Closed a bubble quietly, so one whose seconds end as confirm goes down leaves that press to the game
#      Paulinchen  2026-12-03: Gave a bubble lift:, the pixels above its character's feet it lies at
#      Paulinchen  2026-11-16: Gave progress font_size:, the size of its texts in any whole pixels
#      Paulinchen  2026-11-09: Gave progress border:, a line of one pixel around it in a color of its own or a shade of its fill
#                            - Took a progress bar's border: from the params every built-in takes and removed framed:, which border: :theme,
#                              border_width: 2 draws
#                            - Took a marker's margin: from the params every built-in takes, each side its own
#      Paulinchen  2026-11-07: Wrote the plain text of a bubble in the plain text color unless it has contrast
#      Paulinchen  2026-11-06: Removed the params no mod gave: an arrow's angle: and triangle:, and follow_gap: of a bubble
#                            - Checked a progress bar's text as a text or an Array of ever shorter texts
#      Paulinchen  2026-11-05: Added bubble, a speech bubble that follows a map character and holds any parts
#                            - Added arrow, a triangle pointing along an angle, and marker, an arrow at the screen's edge
#                              toward a character or a tile off the screen
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The built-ins of the UI layer that HUDs over the map are made of: a bar of a live value, an
      # arrow, a marker at the screen's edge toward what lies off it, and a speech bubble over a
      # character. Like layer_builtins.rbx
      # this file loads without the game, so the tool writing docs/ui reads it too.
      module Builtins
        # The height of a progress bar without a text and the font of its texts, by its size:.
        PROGRESS_SIZES = { :small => [4, :tiny], :medium => [8, :small], :large => [12, :normal] }

        # Tells how full a progress bar is: its value between its min and its max.
        #
        # @param params [Hash] The params, live values read.
        # @return [Float] From 0 to 1.
        def self.progress_rate(params)
          low = (params[:min] || 0).to_f
          high = (params[:max] || 100).to_f
          return 0.0 if high <= low

          [[(params[:value].to_f - low) / (high - low), 0.0].max, 1.0].min
        end

        # Turns a progress bar's params into the engine's options: a gauge filled to its rate, its
        # colors, its texts in the font of its size and, without texts, the height of its size.
        #
        # @param params [Hash] The params, live values read.
        # @return [Hash] The options.
        def self.progress(params)
          options = common(params).merge(:rate => progress_rate(params), :trail => params[:trail] == true, :vertical => params[:vertical] == true,
                                         :indeterminate => params[:indeterminate] == true, :fill_from => params[:fill_from] == :bottom ? :bottom : :left)
          options[:split] = params[:split].map { |each| each.to_i } if params[:split]
          colors = params[:colors] || (params[:color] && [params[:color]])
          options[:colors] = colors.map { |each| color(each) } if colors
          options[:label] = params[:label].to_s unless params[:label].nil?
          { :value => params[:value_text], :text => params[:text] }.each do |option, text|
            options[option] = text.is_a?(Array) ? text.map { |each| each.to_s } : text.to_s unless text.nil?
          end
          height, font = PROGRESS_SIZES[params[:size]]
          font = [params[:font_size], 1].max if params[:font_size]
          options[:font_size] = font if font
          texts = [params[:label]] + Array(params[:value_text]) + Array(params[:text])
          options[:height] = height if height && !options[:height] && texts.all? { |each| each.to_s.empty? }
          options
        end

        Declarations.define(:progress,
                            :summary => "A bar of a value between a least and a most, such as a character's HP, with a text at its left, its value " \
                                        "at its right and a text in its middle; what it just lost can drain away.",
                            :params => { :value => { :kind => :live, :doc => "how far it is, between min: and max:; its fill drains down as it falls, a rise shows at once" },
                                         :min => { :default => 0, :doc => "the value of an empty bar" },
                                         :max => { :default => 100, :doc => "the value of a full bar" },
                                         :color => { :kind => :live, :type => :color, :doc => "its fill's color; the theme's primary color by default" },
                                         :colors => { :type => :array, :doc => "two colors its fill runs between from left to right, or with vertical: true two or three from top to bottom" },
                                         :size => { :values => PROGRESS_SIZES.keys,
                                                    :doc => "the font of its texts, tiny, small or normal, and without texts its height, 4, 8 or 12 pixels; without size: 12 pixels and the small font" },
                                         :font_size => { :type => :int,
                                                         :doc => "the size of its texts in pixels, any whole size, such as 20 for the HP of a large box; it wins over size:'s font, and the bar grows with it" },
                                         :label => { :kind => :live, :type => :text, :doc => "a text inside it at its left, such as \"HP\"" },
                                         :value_text => { :kind => :live, :type => :texts,
                                                          :doc => "a text inside it at its right, such as \"189 / 252\", or an Array of ever shorter texts of which the first that fits shows" },
                                         :text => { :kind => :live, :type => :texts, :doc => "a text in its middle, or an Array of ever shorter texts of which the first that fits shows" },
                                         :trail => { :type => :bool, :default => false,
                                                     :doc => "what the value lost in the last two seconds stays in a darker shade, then drains away; a rise shows at once" },
                                         :vertical => { :type => :bool, :default => false, :doc => "its colors: run from top to bottom" },
                                         :fill_from => { :values => [:left, :bottom], :default => :left,
                                                         :doc => "where its fill starts: :left fills it rightward, :bottom upward, such as a narrow bar beside a face" },
                                         :split => { :type => :array,
                                                     :doc => "[its place, the bars] such as [1, 2]: its size holds that many bars side by side across it, filling it from edge to edge, the last a screen pixel thicker where they cannot split evenly, and it draws the one at its place (0 first), " \
                                                             "laid out together so they touch with no seam wherever the screen's pixels fall; give each bar the same size in a layered stack, " \
                                                             "such as the HP and MP bars of a party frame" },
                                         :indeterminate => { :type => :bool, :default => false,
                                                             :doc => "a stripe sweeps along it in place of a value, for a wait whose length nobody knows" } },
                            :keys => "none", :mouse => "none; its tooltip: shows on hover",
                            :make => lambda { |options| Gauge.new(options) },
                            :options => lambda { |params| progress(params) })

        Declarations.define(:arrow,
                            :summary => "A filled triangle with a dark outline that points right.",
                            :params => { :color => { :kind => :live, :type => :color, :doc => "its fill's color; the theme's text color by default" } },
                            :keys => "none", :mouse => "none; its tooltip: shows on hover",
                            :make => lambda { |options| Arrow.new(options) },
                            :options => lambda { |params| common(params).merge(:color => color(params[:color]) || :text) })

        # The units of 4 px a marker keeps from the screen's edge unless its margin: says otherwise.
        MARGIN = 3.5

        Declarations.define(:marker,
                            :summary => "An arrow at the screen's edge that points at a map character or a tile while it lies off the screen, with a text " \
                                        "on a plate beside it, such as where a party member went; it fades out once that comes onto the screen. " \
                                        "UI.show shows a component whose top part is one.",
                            :root => :show,
                            :params => { :target => { :kind => :live, :type => :map_spot, :required => true,
                                                      :doc => "what it points at; it hides while that is gone, see-through or on another map" },
                                         :text => { :kind => :live, :type => :text, :doc => "on a plate inside the screen beside the arrow, such as \"Inn 12\"" },
                                         :color => { :kind => :live, :type => :color, :doc => "the arrow's color; the theme's text color by default" },
                                         :from => { :type => :character, :default => :player, :doc => "where the line toward the target starts, which the arrow follows" },
                                         :hide_while => { :type => :while, :doc => "asked every frame: while it answers true it fades out without closing; :top_message hides it while the game's message shows at the top of the screen" },
                                         :if => ROOT[:if],
                                         :z => { :type => :int, :doc => "which marker or hud lies above which under the game's windows, 0 by default, under the huds" } },
                            :events => ROOT_EVENTS, :keys => "none", :mouse => "none: the pointer passes through it",
                            :make => lambda { |options| Marker.new(options) },
                            :options => lambda do |params|
                              options = common(params).merge(:target => params[:target], :text => params[:text].to_s, :color => color(params[:color]) || :text,
                                                             :from => params[:from] || :player, :margin => sides(params[:margin] || MARGIN), :hide_while => hiding(params[:hide_while]),
                                                             :under_windows => true, :keep => true, :hidden_in => hud_scenes, :layer => true,
                                                             :z => UI.within(Z[:arrows] + params[:z].to_i, BANDS[:hud].first, BANDS[:hud].last))
                              options[:if] = params[:if] if params[:if]
                              options
                            end,
                            :wire => lambda { |part| wire_root(part) })

        # Turns a bubble's params into the engine's options: a speech bubble that follows its
        # character in the map's band, or stands at at: without pointing, fading in and out, never
        # taking the keys or the pointer, so no press closes it and it closes quietly.
        #
        # @param params [Hash] The params, live values read.
        # @return [Hash] The options.
        def self.bubble(params)
          options = common(params).merge(:follow => params[:follow], :side => FOLLOW_SIDES[params[:side] || :top], :sides => follow_sides(params), :preferred_side => FOLLOW_SIDES[params[:preferred_side]],
                                         :flip => params[:flip] == true, :on_screen => params[:on_screen] == true, :lift => params[:lift], :stacking => params[:stacking] == true,
                                         :seconds => params[:seconds].nil? ? nil : params[:seconds].to_f, :hide_while => hiding(params[:hide_while]),
                                         :keep => true, :hidden_in => hud_scenes, :layer => true, :aside => true, :at => [0, 0], :fade => true, :quiet_close => true,
                                         :motion_frames => params[:motion_frames], :z => UI.within(Z[:bubbles] + params[:z].to_i, BANDS[:map].first, BANDS[:map].last))
          options[:if] = params[:if] if params[:if]
          options[:color] = params[:color] == THEME_BUBBLE ? THEME_BUBBLE : color(params[:color]) if params[:color]
          options[:mouse] = HUD_MOUSE[params[:mouse]] if params[:mouse]
          options[:straddle] = true if params[:straddle]
          options[:pin] = cell_avatar(params[:pin]) if params[:pin]
          options[:line_room] = params[:line_room] if params[:line_room]
          options[:stay] = true if params[:stay]
          return options if params[:at].nil?

          options.update(:follow => nil, :point => false, :movable => params[:movable] != false)
          options[:place_name] = params[:place_name].to_s if params[:place_name]
          options
        end

        # The color: of a bubble drawn as the theme's box.
        THEME_BUBBLE = :theme

        Declarations.define(:bubble,
                            :summary => "A speech bubble that follows a map character, or stands at a spot, and holds any parts, such as a line, a face or a bar. UI.show shows a component whose top part is one.",
                            :root => :show, :content => true,
                            :one_of => [[:follow, :at]],
                            :params => { :follow => { :type => :character,
                                                      :doc => "the map character it lies beside, above the map's pictures; it hides while the character is gone, see-through or on another map, and shows over a CG; bubbles over one tile stack upward in the order they opened; it or at: is needed" },
                                         :at => { :kind => :live, :type => :point,
                                                  :doc => "a spot [x, y] on the screen it stands at in place of following a character, without a tail, a pin showing its head alone on the top corner toward the screen's middle by side:, such as the top right corner for side: :left; " \
                                                          "a lambda is read every frame and answers a spot each time; the player moves it with Alt" },
                                         :movable => ROOT[:movable], :save_place => ROOT[:save_place], :place_name => ROOT[:place_name],
                                         :stay => { :type => :bool, :default => false,
                                                    :doc => "once its character's figure no longer shows, off the screen, hidden, see-through or erased, it stays where it was instead of hiding, " \
                                                            "its pin's head without the point and no tail" },
                                         :side => FOLLOW[:side], :sides => FOLLOW[:sides], :preferred_side => FOLLOW[:preferred_side], :flip => FOLLOW[:flip], :on_screen => FOLLOW[:on_screen], :lift => FOLLOW[:lift], :stacking => FOLLOW[:stacking],
                                         :width => { :type => :int, :doc => "its widest in pixels, 240 by default; it is as wide as what it holds up to it" },
                                         :color => { :type => :color, :values => [THEME_BUBBLE], :doc => "its fill; white by default; :theme draws it as the theme's box with rounded corners, its tail of a piece with it" },
                                         :mouse => { :values => [:parts, :all, :none], :default => :none,
                                                     :doc => ":parts takes the pointer on its parts that take clicks, such as a list of choices inside it, and lets it through elsewhere; :none nowhere" },
                                         :seconds => { :doc => "the seconds of real time it shows, counted while the game is in front; then it closes with :script; without it, it shows until hidden" },
                                         :hide_while => { :type => :while, :doc => "asked every frame: while it answers true it fades out without closing; :top_message hides it while the game's message shows at the top of the screen" },
                                         :straddle => { :type => :bool, :default => false,
                                                        :doc => "with color: :theme, its frame starts at the middle of its first part, which so straddles its top edge, such as a name chip; " \
                                                                "with pin:, that part lies at the end of the top edge away from the pin" },
                                         :pin => { :doc => "an avatar's params, such as { face: [file, index], width: 29, height: 29, scale: :auto }: a map pin holding that picture in place of the tail, " \
                                                           "as the avatar's shape: :pin draws it; its head lies at the character, beside it level with its head or over or under its middle, its point aimed at its figure, " \
                                                           "and the bubble hangs from it by a corner of its body cut round the head, its text 12 pixels of a 1280x960 screen in from its sides and clear of the cut" },
                                         :line_room => { :type => :array,
                                                         :doc => "with pin:, the pixels the first and the last line of its text leave above and below their letters, [top, bottom], " \
                                                                 "which the cut round the pin's head may reach into; none by default" },
                                         :if => ROOT[:if], :motion_frames => MOTION_FRAMES,
                                         :z => { :type => :int, :doc => "which bubble lies above which among the parts that follow characters, 0 by default" } },
                            :events => ROOT_EVENTS, :keys => "none", :mouse => "as mouse: says, none by default: the pointer passes through it",
                            :make => lambda { |options| Bubble.new(options) },
                            :options => lambda { |params| bubble(params) },
                            :wire => lambda { |part| wire_root(part) })

        # The topic that tells what a unit frame draws at a width, UnitFrameTopics.LookTopic in C#.
        UNIT_FRAME_TOPIC = "ui.unit_frame.look"

        # What a unit frame's look follows: its step, or one look at every step.
        UNIT_FRAME_LOOKS = [:auto, :small, :large]

        # What a unit frame may write inside its HP and MP bars in the Large look, by texts:: the
        # numbers as UI::Game.points_texts writes them, or the share in percent.
        UNIT_FRAME_TEXTS = [:numbers, :percent]

        # How a unit frame writes the share of HP or MP in percent.
        UNIT_FRAME_PERCENT = "%d%%"

        # The steps of a bar's value, so a bar of any max fills smoothly.
        UNIT_FRAME_RESOLUTION = 1000

        # The colors of a unit frame's HP and MP bars, each from its left end to its right end, by the
        # names the Leader HUD of UI Additions gives them.
        UNIT_FRAME_BARS = { :hp => [[:lh_hp_left, [150, 20, 20]], [:lh_hp_right, [230, 60, 50]]],
                            :mp => [[:lh_mp_left, [30, 80, 170]], [:lh_mp_right, [70, 150, 240]]] }

        # The share of a bar's left color its border takes, a little darker than the fill.
        UNIT_FRAME_BORDER_SHARE = 0.8

        # What a unit frame draws at each width and look asked so far, by [width, look].
        @unit_frames = {}

        # Tells what a unit frame draws at a width, as C#'s UnitFrameSteps answers: its step, look,
        # fonts, bar heights and gaps in pixels, its default width and the six steps.
        #
        # @param width [Integer, nil] The width, nil for the default width of the look.
        # @param look [Symbol] One of UNIT_FRAME_LOOKS.
        # @return [Hash, nil] The answer, nil without the DLL.
        def self.unit_frame_facts(width, look)
          key = [width, look]
          return @unit_frames[key] if @unit_frames.key?(key)
          return nil unless Mod_Framework.available?

          @unit_frames[key] = Mod_Framework.bridge.call(UNIT_FRAME_TOPIC, "width" => width, "look" => look.to_s)
        end

        # Tells the typo that draws a font size in pixels, the first of TYPO_SIZE of that size.
        #
        # @param px [Integer] The size.
        # @return [Hash] typo: where one has that size, else font_size:.
        def self.unit_frame_font(px)
          typo = TYPO_SIZE.keys.find { |each| Style.const_get(TYPO_SIZE[each]) == px }
          typo ? { :typo => typo } : { :font_size => px }
        end

        # Tells the progress size whose texts draw in a font size in pixels.
        #
        # @param px [Integer] The size.
        # @return [Symbol, nil] The size, nil for none.
        def self.unit_frame_bar_size(px)
          PROGRESS_SIZES.keys.find { |size| UI.font_px(PROGRESS_SIZES[size][1]) == px }
        end

        # Measures the side of a unit frame's picture: as tall as the text column beside it, the
        # name's line, both bars and the room between them.
        #
        # @param facts [Hash] What the frame draws at its step.
        # @return [Integer] The pixels.
        def self.unit_frame_side(facts)
          size = unit_frame_bar_size(facts["bar_text"])
          bar = facts["large"] ? UI.line_height_of(size ? PROGRESS_SIZES[size][1] : facts["bar_text"]) : facts["bar"]
          UI.line_height_of(facts["name"]) + 2 * facts["row_gap"] + 2 * bar
        end

        # Tells the color of the border of a unit frame's bar, UNIT_FRAME_BORDER_SHARE of its left color.
        #
        # @param left [Array<Integer>] The bar's left color, red, green and blue.
        # @return [Array<Integer>] The border's.
        def self.unit_frame_border(left)
          left.map { |part| (part * UNIT_FRAME_BORDER_SHARE).round }
        end

        # Reads a value of a unit frame that may be a lambda.
        #
        # @param value [Object] The value.
        # @return [Object] What it holds.
        def self.unit_frame_read(value)
          value.respond_to?(:call) ? value.call : value
        end

        # Writes a unit frame: the picture filling a framed square at the left, the name and level
        # over the HP and MP bars beside it, and the level bars across the bottom, a unit of spacing
        # under them.
        #
        # @param markup [Object] What writes the markup.
        # @param params [Hash] The unit frame's params.
        def self.unit_frame(markup, params)
          look = params[:look] || :auto
          facts = unit_frame_facts(params[:step_width], look)
          return unless facts

          large = facts["large"] == true
          side = unit_frame_side(facts)
          markup.stack row: true, gap: facts["picture_gap"] do
            markup.paper(width: side, height: side, padding: 0) { unit_frame_picture(markup, params[:picture], large) }
            markup.stack grow: 1, gap: facts["row_gap"] do
              markup.stack row: true do
                markup.text params[:name] || "", unit_frame_font(facts["name"]).merge(:grow => 1, :color => params[:name_color] || :text, :most_lines => 1)
                level = params[:level]
                unless level.nil?
                  written = lambda { (shown = unit_frame_read(level)).nil? ? "" : UI::Game.level_text(shown) }
                  markup.text written, unit_frame_font(facts["level"]).merge(:color => :heading, :align => :end)
                end
              end
              [:hp, :mp].each { |kind| unit_frame_bar(markup, kind, params, facts, large) }
            end
          end
          bars = Array(params[:level_bars])
          unless bars.empty?
            markup.stack gap: facts["level_gap"] do
              bars.each_with_index do |bar, place|
                share = bar[:value]
                markup.progress value: lambda { (unit_frame_read(share).to_f * UNIT_FRAME_RESOLUTION).round }, max: UNIT_FRAME_RESOLUTION,
                                colors: bar[:colors], border: bar[:border], height: facts["level_bar"], key: place
              end
            end
          end
        end

        # Writes a unit frame's picture: a character's face in the Large look and its map sprite in
        # the Small look, a face file and a sprite file given apart, or an empty plate.
        #
        # @param markup [Object] What writes the markup.
        # @param picture [Object, Hash, nil] What picture: says.
        # @param large [Boolean] Whether it shows the Large look.
        def self.unit_frame_picture(markup, picture, large)
          given = picture.is_a?(Hash) ? picture[large ? :face : :sprite] : picture
          if given.nil?
            markup.paper padding: 0, background: :field, border: false, height: :fill
          elsif !picture.is_a?(Hash)
            markup.avatar character: picture, image: (large ? :face : :sprite), shape: :box, height: :fill, scale: :auto
          elsif large
            markup.avatar face: [given[0].to_s, given[1].to_i], shape: :box, height: :fill, scale: :auto
          else
            markup.avatar character: { :sprite => given[0].to_s, :index => given[1].to_i }, image: :sprite, shape: :box, height: :fill, scale: :auto
          end
        end

        # Writes a unit frame's HP or MP bar: in the Large look with its name at its left and its
        # numbers or percent inside, as tall as their line; in the Small look without text, as tall as
        # the step says; empty while its value is nil.
        #
        # @param markup [Object] What writes the markup.
        # @param kind [Symbol] :hp or :mp.
        # @param params [Hash] The unit frame's params.
        # @param facts [Hash] What the frame draws at its step.
        # @param large [Boolean] Whether it shows the Large look.
        def self.unit_frame_bar(markup, kind, params, facts, large)
          given = params[kind]
          pair = lambda { Array(unit_frame_read(given)) }
          share = lambda do
            now, most = pair.call
            most.to_f > 0 ? [[now.to_f / most.to_f, 0.0].max, 1.0].min : 0.0
          end
          left, right = UNIT_FRAME_BARS[kind]
          bar = { :value => lambda { (share.call * UNIT_FRAME_RESOLUTION).round }, :max => UNIT_FRAME_RESOLUTION, :colors => [left[0], right[0]],
                  :border => unit_frame_border(left[1]), :key => kind }
          if large
            size = unit_frame_bar_size(facts["bar_text"])
            bar.update(size ? { :size => size } : { :font_size => facts["bar_text"] })
            texts = params[:texts] || :numbers
            written = lambda do
              now, most = pair.call
              next "" if now.nil?

              texts == :percent ? format(UNIT_FRAME_PERCENT, (share.call * 100).round) : UI::Game.points_texts(now, most)
            end
            bar.update(:label => UI::Game.points_name(kind), :value_text => written)
          else
            bar[:height] = facts["bar"]
          end
          markup.progress bar
        end

        Declarations.define(:unit_frame,
                            :summary => "A character in a frame that grows in six steps, such as a hud of the party's leader: their picture in a square, their name and " \
                                        "level over their HP and MP bars, and the bars of their levels across the bottom. Narrow it shows the map sprite and the bars " \
                                        "without text, from 240 px the face and the numbers; UI.unit_frame_steps lists the steps for the sizes: of the hud it fills.",
                            :params => { :step_width => { :type => :int,
                                                          :doc => "the width whose step it draws, such as the own_size width of the hud it fills; the default width of its look by default, 240 px, or 170 px for look: :small" },
                                         :look => { :values => UNIT_FRAME_LOOKS, :default => :auto,
                                                    :doc => ":auto shows the Small look below 240 px and the Large look from it; :small and :large keep one look at every step" },
                                         :picture => { :doc => "who it shows: a character as avatar's character: takes, such as :party_leader, its face in the Large look and its map sprite in the Small look; " \
                                                               "or { face: [file, index], sprite: [file, index] } for one without an actor, either nil for an empty plate; nil an empty plate" },
                                         :name => { :kind => :live, :type => :text, :doc => "the name beside the picture" },
                                         :name_color => { :type => :color, :doc => "the name's color; the text color by default" },
                                         :level => { :kind => :live, :doc => "the level as a number, which it writes after the name as \"Lv 42\"; nil writes none" },
                                         :hp => { :kind => :live, :doc => "the HP as [value, max], such as [189, 252]; nil leaves the bar empty" },
                                         :mp => { :kind => :live, :doc => "the MP as [value, max]; nil leaves the bar empty" },
                                         :texts => { :values => UNIT_FRAME_TEXTS, :default => :numbers,
                                                     :doc => "what the Large look writes in the HP and MP bars: :numbers \"189 / 252\", :percent \"75%\"" },
                                         :level_bars => { :type => :array,
                                                          :doc => "thin bars across the bottom, each { value:, colors:, border: }: its share from 0.0 to 1.0 (a lambda is read every frame), " \
                                                                  "its two colors and its border, such as UI::Game.level_progress of a level; none by default" } },
                            :keys => "none", :mouse => "none; its tooltip: shows on hover",
                            :make => lambda { |options| Stack.new(options) },
                            :options => lambda { |params| common(params).merge(:layout => :column, :gap => spacing(1)) },
                            :filled => lambda { |params| lambda { Builtins.unit_frame(self, params) } })
      end
    end

    # Lists the steps of a unit frame for the sizes: of a hud that resizes in width around one,
    # each [width, 0, "step N"], so the player's Alt drag snaps to them.
    #
    # @return [Array<Array>] The six steps, none without the DLL.
    def self.unit_frame_steps
      facts = Engine::Builtins.unit_frame_facts(nil, :auto)
      facts ? facts["steps"] : []
    end

    # Tells the width a unit frame starts at, for the width: of the hud around it.
    #
    # @param look [Symbol] What its look follows, :auto, :small or :large.
    # @return [Integer] The pixels: step 3, or step 1 for :small.
    def self.unit_frame_width(look = :auto)
      facts = Engine::Builtins.unit_frame_facts(nil, look)
      facts ? facts["default"] : 0
    end
  end
end
