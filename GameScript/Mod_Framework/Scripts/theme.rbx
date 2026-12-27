#----------------------------------------------------------------
#  theme.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Worked the game's own look out from the player's own window color alone, never the one a look gives
#                            - Drew what lies on the game's own windows in the game's plain skin and the color those windows show
#      Paulinchen  2026-12-24: Worked a window's look out again only once the look or its theme changed
#                            - Named the player's pick as a theme, for a part inside one of the look of the game's windows
#      Paulinchen  2026-12-22: Painted the game's own window skin at the screen's scale above 1, and drew the pause sign and the
#                              scroll arrows of a painted skin there as shapes
#      Paulinchen  2026-12-12: Copied the parts a painted window skin keeps from the game's skin one by one
#                            - Read the system text color through the one layout of the skin's palette
#      Paulinchen  2026-12-11: Read a button's fill while it holds the keys and darkened the colors of an animated one in C#
#      Paulinchen  2026-12-10: Put the look to use again once for many presets and color names added together, not once for each
#      Paulinchen  2026-12-03: Drew a button of a look the Theme window shows in the own colors it shows
#                            - Took the look of the game's windows from Game Screens and left the look's pick to the Theme window alone
#                            - Let gold follow the secondary color the role table of C# works out, and not the other way round
#                            - Read the roles that follow another from theme_follows.json, which C# is built from too
#      Paulinchen  2026-12-02: Read the window color once a frame and told a plain game look without making objects
#                            - Put Interface Look and Look on Game Windows on the Display tab of Settings
#                            - Left keeping the window color for every save to the game settings Settings keeps, the old setting handed over once
#      Paulinchen  2026-12-02: Dressed a window after its update through a wrap that makes no object per call
#      Paulinchen  2026-11-18: Painted window skins per scale of the screen's spaces
#                            - Offered the Game Screens row right after Look on Game Windows
#      Paulinchen  2026-11-16: Gave the look without the DLL the roles Monarch leaves to C#, such as ally
#      Paulinchen  2026-11-15: Told the depth of a part's shadow by the look it draws in
#                            - Moved the built-in looks into theme_presets.rbx
#                            - Worked out every look in C# and kept Monarch as written without the DLL
#                            - Showed the look in use with its description and the other looks in the help of Interface Look
#                            - Sent C# every size a mod's preset sets
#                            - Timed the fades and slides by the look and handed C# the pace of the toasts
#      Paulinchen  2026-11-09: Calmed Monarch's success green, which every look takes
#                            - Let a window that paints a look of its own wear it after each dress
#      Paulinchen  2026-11-07: Named Options > Mods in the log texts
#                            - Kept the window color the game's options hold however the game or a plugin sets it
#      Paulinchen  2026-11-06: Handed C# the colors an animated name moves through and dropped asking it for them at a frame
#                            - Called the engine's classes by their names under UI::Engine
#                            - Wrote the help of the Options row as one text, which the help window breaks to its width
#                            - Dressed a part of theme :game as the game's own windows are dressed, in the player's preset while
#                              Look on Game Windows is On
#      Paulinchen  2026-11-05: Took the colors a filled part hands to what it holds as a theme
#                            - Took the tint off a window in a preset without making objects
#                            - Told the game's window color as the game keeps it
#                            - Handed out the greyed colors of what a game window wears
#                            - Dropped leaving the game's windows to an older MGQ Online beside the framework
#                            - Handed C# the animated color names and a color name that follows another, and asked it
#                              for an animated color's letters at a frame
#      Paulinchen  2026-11-04: Handed the presets to C#, which works out what each holds along the presets it starts
#                              from, and took the presets and color names mods add and the player's pick through it
#                            - Set the text colors and every other color name of the player's preset, besides the box
#                              colors, and kept the typography, spacing and row heights of each preset
#                            - Drew a button's variant in its color as C# tells, in a text color of the button's own
#                            - Gave every preset a primary, a secondary and a tertiary color and a dark and a light text
#                              for filled parts, and handed C# the box colors of the game's window as its window color
#                              changes
#                            - Moved the engine's classes and modules under UI::Engine
#      Paulinchen  2026-10-30: Logged a missing row of the Mod Config without naming Mod Config Remake
#                            - Kept its frame hooks outside those of every mod
#      Paulinchen  2026-10-28: Moved into the Mod Framework from ui_theme.rbx
#                            - Dressed each window by its own theme: the player's look, a preset or the game's
#                            - Painted a window skin per preset and gave each preset its palette
#                            - Kept the look and the window color in the framework's ini
#                            - Dressed the game's windows in Monarch without the DLL, storing nothing
#                            - Left the game's windows to MGQ Online releases that dress them themselves
#                            - Installed the hooks and the rows as the game starts running
#      Paulinchen  2026-10-24: Added the Game's Default look, which follows the game's window color
#                            - Kept the game's window color in Player.ini for every save of the install
#                            - Dressed the game's own windows in the look, unless turned off in the Mod Config
#      Paulinchen  2026-10-12: Gave the tabs not picked the edge's color, darkened
#                            - Added the scrollbar track's color
#      Paulinchen  2026-10-11: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The interface presets: the colors every box, frame, gauge and window is drawn in, the player's
      # pick kept in the framework's settings and offered as a row of Options > Mods. A preset sets
      # Style's colors in place, and every window takes a window skin painted in them (see dress);
      # the game's own look takes its box colors from the game's window.
      #
      # C# keeps the presets, the framework's and those mods add, with the color names mods add, and
      # works out what each holds along the presets it starts from (ThemeModel); this module hands
      # them over and draws with what C# answers. The built-in looks live in theme_presets.rbx; a mod
      # adds its own with UI.preset (docs/ui/themes.md).
      #
      # It must never interrupt the game, so every entry point rescues.
      module Theme
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "theme"

        # One preset as the scripts draw it: its name; Style's colors it sets, by the constant's name,
        # as red, green, blue and alpha (with the game's own look on its chain the box colors it leaves
        # out come from the game's window, see colors_of); every color name it holds, by name; the
        # sizes of its typography names; whether the game's own look lies on its chain; the pixels of
        # a unit of spacing; the heights of a normal and a dense row; the line that tells the player
        # what it looks like, nil for none; the frames of a fade and of a slide; the shadow depths by
        # level; whether it sets its motion itself rather than taking it from its chain; and the own
        # colors the Theme window shows in it before they are applied, {role => "#RRGGBB"}, nil for
        # none.
        Preset = Struct.new(:name, :colors, :roles, :typography, :game, :spacing, :rows, :description, :motion, :elevation, :own_motion, :shown)

        # The theme of a part that wears what the game's own windows wear, as theme: :game names it.
        GAME_WINDOWS = :game

        # The theme of a part that wears the player's pick, as theme: :player names it, also inside a
        # part of another.
        PLAYER = :player

        # Style's colors a preset sets, by their color names.
        CONSTANTS = { "back" => :BACK, "plate" => :PLATE, "picked" => :PICKED, "field" => :FIELD, "heading" => :HEADING, "edge" => :EDGE, "track" => :TRACK,
                      "rim" => :RIM, "title" => :TITLE, "well" => :WELL, "tab" => :TAB, "text" => :TEXT, "dim" => :DIM, "success" => :GOOD,
                      "warning" => :WARN, "error" => :BAD, "gold" => :GOLD, "own" => :OWN }

        # The file in the framework's folder that tells which role takes which other role's color
        # unless the look sets it, which C#'s ThemeParts is built from too.
        FOLLOWS_FILE = "theme_follows.json"

        # A role and the role it follows in FOLLOWS_FILE, a flat object of texts.
        FOLLOWS_PAIR = /"([^"\\]*)"\s*:\s*"([^"\\]*)"/

        # The topics of ThemeModel in C#.
        PRESET_TOPIC = "ui.theme.preset"
        COLOR_TOPIC = "ui.theme.color"
        NAMES_TOPIC = "ui.theme.names"
        PICK_TOPIC = "ui.theme.pick"
        RESOLVE_TOPIC = "ui.theme.resolve"
        LOOK_TOPIC = "ui.theme.look"
        FOCUSED_TOPIC = "ui.theme.focused"
        GAME_TOPIC = "ui.theme.game"

        # The topic of NoticeQueue in C# that takes the pace of the toasts.
        TOAST_MOTION_TOPIC = "notices.motion"

        # Who adds the framework's presets, for C#'s refusals.
        FRAMEWORK = "Mod Framework"

        # The setting that keeps the preset's name.
        SETTING = "ui_preset"

        # The game's window skin in Graphics/System.
        GAME_SKIN = "Window"

        # Side of a window skin, in pixels.
        SKIN_SIDE = 128

        # Where a window skin keeps the background stretched over the window, as x, y, width and height.
        SKIN_BACK = [0, 0, 64, 64]

        # Where a window skin keeps the pattern tiled over the background.
        SKIN_PATTERN = [0, 64, 64, 64]

        # Where a window skin keeps the frame's square.
        SKIN_FRAME = [64, 0, 64, 64]

        # Where a window skin keeps the cursor.
        SKIN_CURSOR = [64, 64, 32, 32]

        # Pixels of the frame's square along its sides that a window draws its borders from; its
        # middle holds the scroll arrows.
        SKIN_BORDER = 16

        # Where a window skin's palette keeps the normal text color, its first.
        SKIN_NORMAL_COLOR = [64, 96]

        # The index of the system text color in a window skin's palette.
        SKIN_SYSTEM_COLOR_INDEX = 16

        # The side of each text color's square in a window skin's palette, the squares in its row and
        # the colors it holds, the first at SKIN_NORMAL_COLOR.
        SKIN_COLOR_SIDE = 8
        SKIN_COLORS_IN_ROW = 8
        SKIN_COLOR_COUNT = 32

        # Pixels between the samples a skin's background is averaged from.
        SAMPLE_STEP = 4

        # How opaque the game draws its windows' background, which the game's look gives the boxes.
        GAME_BACK_OPACITY = 192

        # How far the game's look moves the background towards the cursor's color for a picked row,
        # from 0 to 1; a box fills the row instead of laying the see-through cursor over it.
        PICKED_LIFT = 0.3

        # The setting that kept the game's window color for every save before Settings kept every game
        # setting, which hands it over once.
        COLOR_SETTING = "window_color"

        # Where the game's options keep the window color's red, green and blue in each save.
        COLOR_KEYS = [:tone_r, :tone_g, :tone_b]

        # What a window's update runs once the game's own ran: it dresses the window, or takes the
        # tone the game set off one dressed in the look as it is now.
        KEEP_DRESSED = <<-RUBY
          if !disposed? && @mf_dressed == ::Mod_Framework::UI::Engine::Theme.serial
            tone.set(::Mod_Framework::UI::Engine::SpriteSurface.untoned) if @mf_worn
          else
            ::Mod_Framework::UI::Engine::Theme.dress(self)
          end
        RUBY

        # The preset in use.
        @preset = nil

        # The presets and color names added since the preset in use was put to use, as their count
        # and the last; nil while none waits.
        @added = nil

        # The presets C# worked out, by their names in lower case, until a preset or a color name is
        # added.
        @found = {}

        # The presets' names and the color names mods added, as C# lists them; nil until asked.
        @listed = nil

        # Whether C# holds the framework's presets.
        @handed = false

        # The colors of the color names of the player's preset that are none of Style's, by name,
        # changed in place as the player picks another preset.
        @live_roles = {}

        # The looks of a button's variants, by preset, variant and color.
        @looks = {}

        # The own colors the Theme window shows last and the looks of buttons in them, as @looks;
        # nil until it shows any.
        @shown_looks = nil

        # Monarch as written, the look without the DLL; nil until asked.
        @fallback = nil

        # Counts every change of the colors, which whoever keeps a picture drawn in them compares.
        @serial = 0

        # The window color the game's look was last worked out from, as red, green, blue and gray.
        @tone_seen = nil

        # The window color C# last had the box colors of the game's window in; nil until handed.
        @tone_handed = nil

        # The frames follow_game counted, and the window color window_tone read last with the frame
        # and the game's Tone it read it from.
        @frames = 0
        @tone_read = nil
        @tone_read_frame = nil
        @tone_read_from = nil

        # The game's system whose options' window color was last read; nil until read.
        @system_seen = nil

        # The window color that system's options held then, as red, green and blue.
        @color_seen = nil

        # The window skins painted for each preset with colors, by the scale of the screen's space they
        # were painted for, then by the preset itself, not its values.
        @skins = {}

        # The palette of each preset with colors besides the player's, by the preset itself.
        @palettes = {}.compare_by_identity

        # The palette of each preset with the game's own look on its chain besides the player's, with
        # the window color it was worked out for, by the preset itself: [tone, palette].
        @game_palettes = {}.compare_by_identity

        # The look of the game's own windows with the preset it was made from, see windows_look; nil
        # until asked.
        @windows_look = nil

        # The pace C# last had for the toasts, [fade, slide] in percent; nil until handed.
        @toast_motion = nil

        # Lists the presets' names, in the order Options > Mods cycles them.
        #
        # @return [Array<String>] The names.
        def self.names
          return [fallback.name] unless with_model?

          listed[0]
        end

        # Lists the color names added, plain and animated, the framework's built-in ones too.
        #
        # @return [Array<String>] The names, empty without the DLL.
        def self.color_names
          with_model? ? listed[1] : []
        end

        # Tells whether C#'s ThemeModel answers, which needs the DLL.
        #
        # @return [Boolean] Whether it does.
        def self.with_model?
          Mod_Framework.available? && Mod_Framework.bridge.has?(PRESET_TOPIC)
        end

        # Asks C#'s ThemeModel, handing it the framework's presets first.
        #
        # @param topic [String] The topic.
        # @param request [Object] The request.
        # @return [Object, nil] The answer, nil for none.
        def self.ask(topic, request)
          hand_built_ins unless @handed
          Mod_Framework.bridge.call(topic, request)
        end

        # Hands C# the framework's presets, once.
        def self.hand_built_ins
          @handed = true
          BUILT_INS.each do |preset|
            refused = Mod_Framework.bridge.call(PRESET_TOPIC, preset.merge("mod" => FRAMEWORK))
            log("the preset #{preset['name']} was refused: #{refused}") if refused
          end
        end

        # Lists the presets' names and the color names, once until another is added.
        #
        # @return [Array(Array<String>, Array<String>)] The names.
        def self.listed
          @listed ||= ask(NAMES_TOPIC, nil) || [BUILT_INS.map { |each| each["name"] }, []]
        end

        # Adds a mod's preset: C# checks it and keeps it.
        #
        # @param name [String] Its name.
        # @param options [Hash] What UI.preset takes: :from, the preset it starts from; :palette, the
        #   roles it sets, each a color; :description, the line that tells what it looks like; and
        #   :typography, :spacing, :rows, :motion and :elevation, its sizes.
        # @param mod [String] The mod that adds it.
        # @return [String, nil] Why it was refused, nil once added.
        def self.add_preset(name, options, mod)
          return "presets need the Mod Framework's DLL, which did not start" unless with_model?

          request = { "name" => name.to_s, "from" => options[:from].to_s, "palette" => texts(options[:palette]), "mod" => mod.to_s }
          request["typography"] = Hash[options[:typography].map { |typo, size| [typo.to_s, size] }] if options[:typography]
          [:description, :spacing, :rows, :motion, :elevation].each { |key| request[key.to_s] = options[key] unless options[key].nil? }
          added(ask(PRESET_TOPIC, request), "the preset #{name} of #{mod}")
        end

        # Adds a mod's color name: C# checks it and keeps it.
        #
        # @param name [Symbol] The name.
        # @param value [Object] Its color, or the color name it follows.
        # @param presets [Hash{String => Object}] Its color in some presets.
        # @param mod [String] The mod that adds it.
        # @return [String, nil] Why it was refused, nil once added.
        def self.add_color(name, value, presets, mod)
          return "color names need the Mod Framework's DLL, which did not start" unless with_model?

          request = { "name" => name.to_s, "value" => plain_color(value), "presets" => texts(presets), "mod" => mod.to_s }
          added(ask(COLOR_TOPIC, request), "the color name #{name} of #{mod}")
        end

        # Adds a mod's animated color name: C# checks it and keeps it with the colors it moves
        # through, which a filled part picks its text color by; Colors moves it.
        #
        # @param name [Symbol] The name.
        # @param colors [Array] The colors it moves through, each a color or a color name: a slide's
        #   or a pulse's, or what its lambda answers over a cycle.
        # @param mod [String] The mod that adds it.
        # @return [String, nil] Why it was refused, nil once added.
        def self.add_effect(name, colors, mod)
          return "color names need the Mod Framework's DLL, which did not start" unless with_model?

          request = { "name" => name.to_s, "moves" => colors.map { |each| plain_color(each) }, "mod" => mod.to_s }
          added(ask(COLOR_TOPIC, request), "the animated color name #{name} of #{mod}")
        end

        # Takes C#'s answer to an addition: once added, every preset is worked out anew, and the
        # player's pick is put to use again at the next read of the look or the next frame, see
        # apply_added.
        #
        # @param refusal [String, nil] Why it was refused, nil once added.
        # @param what [String] What was added, for the log.
        # @return [String, nil] The refusal.
        def self.added(refusal, what)
          return refusal if refusal

          forget
          log("added #{what}")
          @added = [(@added ? @added[0] : 0) + 1, what] if @preset
          nil
        end

        # Puts the player's pick to use again after presets or color names were added, which brings
        # back a preset of a mod that loaded after the settings were read.
        #
        # Once for every addition since the last time, since a mod that adds many color names one at
        # a time would have the look worked out for each.
        def self.apply_added
          count, what = @added
          @added = nil
          apply(Settings.setting(SETTING) || @preset.name, count == 1 ? "#{what} added" : "#{count} added, the last #{what}")
        end

        # Forgets what C# worked out, after a preset or a color name was added.
        def self.forget
          @found = {}
          @listed = nil
          @looks = {}
          @shown_looks = nil
          @palettes = {}.compare_by_identity
          @game_palettes = {}.compare_by_identity
        end

        # Writes a Hash for C#: its keys as texts, its colors as C# reads them.
        #
        # @param hash [Hash, nil] The Hash.
        # @return [Hash{String => Object}] The Hash.
        def self.texts(hash)
          Hash[(hash || {}).map { |key, value| [key.to_s, plain_color(value)] }]
        end

        # Writes a color for C#: "#RRGGBB" as it is, a Color or [r, g, b(, a)] as an Array, a color
        # name as a text.
        #
        # @param value [Object] The color.
        # @return [String, Array, Object] The color.
        def self.plain_color(value)
          return [value.red.to_i, value.green.to_i, value.blue.to_i, value.alpha.to_i] if value.is_a?(Color)

          value.is_a?(Symbol) ? value.to_s : value
        end

        # Makes a preset of what C# says it holds.
        #
        # @param table [Hash] What it holds, see ThemeTopics.ResolveTopic.
        # @return [Preset] The preset.
        def self.preset_from(table)
          palette = table["palette"] || {}
          colors = {}
          CONSTANTS.each { |role, constant| colors[constant] = palette[role] if palette[role] }
          roles = {}
          palette.merge(table["colors"] || {}).each { |name, rgba| roles[name.to_sym] = rgba }
          Preset.new(table["name"], colors, roles, table["typography"] || {}, table["game"] == true, table["spacing"], table["rows"], table["description"],
                     table["motion"], table["elevation"], table["own_motion"] == true)
        end

        # Tells the look in use without the DLL, and where C# answers nothing: the first built-in
        # look as written, which starts from no other, with each role it leaves out in the color of
        # the role it follows.
        #
        # @return [Preset] The preset.
        def self.fallback
          @fallback ||= begin
            monarch = BUILT_INS.first
            followed = Hash[follows.map { |role, leader| [role, monarch["palette"][leader]] }]
            preset_from(monarch.merge("palette" => followed.merge(monarch["palette"])))
          end
        end

        # Reads which role takes which other role's color unless the look sets it, from
        # FOLLOWS_FILE.
        #
        # @return [Hash{String => String}] The role each follows, by role; empty when the file
        #   cannot be read.
        def self.follows
          Hash[File.read("#{Mod_Framework::FOLDER}/#{FOLLOWS_FILE}").scan(FOLLOWS_PAIR)]
        rescue StandardError => e
          log("could not read #{FOLLOWS_FILE}, so no role follows another: #{e.class}: #{e.message}")
          {}
        end

        # Tells the colors a preset draws in: its own, and with the game's own look on its chain the
        # game's for the box colors it leaves out.
        #
        # @param preset [Preset] The preset.
        # @param tone [Array<Float>] The window color the game's are in, the player's own by default.
        # @return [Hash{Symbol => Array<Integer>}] Each color by the constant's name.
        def self.colors_of(preset, tone = window_tone)
          preset.game ? game_colors(tone).merge(preset.colors) : preset.colors
        end

        # Tells whether a preset is the game's own look as it is, drawn in the game's window skin.
        #
        # @param preset [Preset] The preset.
        # @return [Boolean] Whether it sets none of the box colors.
        def self.plain_game?(preset)
          colors = preset.colors
          preset.game && Palette::ROLES.none? { |role| colors.key?(role) }
        end

        # Finds the look the game's own windows wear, in the game's plain skin and the window color
        # they show (ThemeTone.values): the game's own look without the box colors the player gave it.
        #
        # @return [Preset] The look; the one in use where that is the same, Monarch without the DLL.
        def self.windows_look
          look = find(GAME_LOOK)
          return look if !look.game || (look.equal?(current) && plain_game?(look))
          return @windows_look[1] if @windows_look && @windows_look[0].equal?(look)

          plain = look.dup
          plain.colors = look.colors.reject { |constant, _rgba| Palette::ROLES.include?(constant) }
          @windows_look = [look, plain]
          plain
        end

        # Tells the preset in use.
        #
        # @return [Preset] The preset.
        def self.current
          apply_added if @added
          @preset || fallback
        end

        # Tells whether the game's own look is in use, which leaves the windows to the game.
        #
        # @return [Boolean] Whether it is.
        def self.game?
          current.game
        end

        # Tells whether the game's windows wear the look: while Game Screens says New Look, so the
        # game's screens and windows are either all remade in the look or all the game's own.
        #
        # @return [Boolean] Whether they do.
        def self.game_windows?
          SceneViews.new_look?
        end

        # Tells how often the colors changed, so a picture drawn in them knows to draw anew.
        #
        # @return [Integer] The count.
        def self.serial
          apply_added if @added
          @serial
        end

        # Finds a preset by its name, ignoring case, as C# works it out, anew for the game's own look
        # once the window color changed; Monarch as written without the DLL.
        #
        # @param name [String, nil] The name.
        # @return [Preset] The preset, the first for an unknown name.
        def self.find(name)
          return fallback unless with_model?

          key = name.to_s.strip.downcase
          found = @found[key]
          found = @found[key] = worked_out(name) if found.nil? || (found.game && window_tone != @tone_handed)
          found
        end

        # Asks C# for the preset of a name and what it holds; with the game's own look on its chain,
        # in the box colors of the game's window now.
        #
        # @param name [String, nil] The name.
        # @return [Preset] The preset, the first for an unknown name; Monarch as written when C#
        #   answers nothing.
        def self.worked_out(name)
          picked, refusal = ask(PICK_TOPIC, name.to_s.strip.empty? ? nil : name.to_s.strip)
          log_once([:pick, name.to_s], refusal) if refusal
          table = picked && ask(RESOLVE_TOPIC, picked)
          table = ask(RESOLVE_TOPIC, picked) if table && table["game"] && hand_game_colors
          return preset_from(table) if table

          log_once([:resolve, name.to_s], "C# worked out no look for #{name.to_s.inspect}, so it is #{fallback.name} as written")
          fallback
        end

        # Hands C# the box colors of the game's window in its window color once that changed, and
        # forgets what C# worked out in the colors before.
        #
        # @return [Boolean] Whether it handed them anew.
        def self.hand_game_colors
          tone = window_tone
          return false if tone == @tone_handed

          @tone_handed = tone
          @found.delete_if { |_key, preset| preset.game }
          @looks = {}
          @game_palettes = {}.compare_by_identity
          refused = ask(GAME_TOPIC, Hash[game_colors.map { |constant, rgba| [CONSTANTS.key(constant), rgba] }])
          log_once(:game_colors, "the game's window colors were refused: #{refused}") if refused
          true
        end

        # Puts a preset to use: sets Style's box colors to it in place and counts the change.
        #
        # @param name [String, nil] The preset's name, the first preset's for an unknown one.
        # @param why [String] What chose it, for the log.
        def self.apply(name, why)
          @added = nil
          preset = find(name)
          @preset = preset
          @tone_seen = preset.game ? window_tone : nil
          set_colors(colors_of(preset))
          set_roles(preset)
          Serials.bump(:theme) if defined?(Serials)
          log("interface look #{preset.name} (#{why})")
          hand_toast_motion
        rescue => e
          log("interface look #{name} FAILED: #{e.class}: #{e.message}")
        end

        # Sets Style's box colors in place and counts the change.
        #
        # @param colors [Hash{Symbol => Array<Integer>}] Each color by the constant's name.
        def self.set_colors(colors)
          colors.each do |constant, (red, green, blue, alpha)|
            color = Style.const_get(constant)
            color.red, color.green, color.blue, color.alpha = red, green, blue, alpha
          end
          changed
        end

        # Counts a change of what the windows and pictures wear, see serial.
        def self.changed
          @serial += 1
        end

        # Sets the colors of the player's preset's color names that are none of Style's in place and
        # lets go of those it does not hold.
        #
        # @param preset [Preset] The preset.
        def self.set_roles(preset)
          @live_roles.delete_if { |name, _color| !preset.roles.key?(name) }
          preset.roles.each do |name, (red, green, blue, alpha)|
            color = (@live_roles[name] ||= Color.new(0, 0, 0, 0))
            color.red, color.green, color.blue, color.alpha = red, green, blue, alpha
          end
        end

        # Finds the color of a color name of the player's preset that is none of Style's.
        #
        # @param name [Symbol] The name, such as :primary or a mod's :quest.
        # @return [Color, nil] The color, nil for none.
        def self.live_role(name)
          apply_added if @added
          @live_roles[name]
        end

        # Tells a size of the player's preset: of a typography name, its spacing unit or a row.
        #
        # @param typo [Symbol] The typography name, such as :h6.
        # @return [Integer, nil] The pixels, nil for none.
        def self.typo_size(typo)
          Serials.read(:theme) if defined?(Serials)
          (current.typography || {})[typo.to_s]
        end

        # Tells the pixels of one unit of spacing of the player's preset.
        #
        # @return [Integer] The pixels.
        def self.spacing
          current.spacing || 4
        end

        # Tells the height of a normal and of a dense row of the player's preset.
        #
        # @return [Array<Integer>] The two heights.
        def self.rows
          current.rows || [UI::LINE_HEIGHT, UI::SMALL_LINE_HEIGHT]
        end

        # Tells the frames a fade or a slide takes, read as a motion starts: the look's own count, or a
        # count of the built-in looks scaled by the look's against Monarch's.
        #
        # @param kind [Symbol] :fade or :slide.
        # @param base [Integer, nil] A count of frames in the built-in looks, such as a page turn's 14;
        #   nil for the look's count itself.
        # @param theme [Object] The theme of the part that moves, as preset_of takes it; see motion_of.
        # @return [Integer] The frames, at least 1.
        def self.frames(kind, base = nil, theme = nil)
          at = kind == :fade ? 0 : 1
          now = motion_of(theme)[at]
          return now unless base

          monarch = BUILT_INS.first["motion"][at]
          [(base * now + monarch / 2) / monarch, 1].max
        end

        # Tells the frames of a fade and of a slide a part moves at: those of the look it is pinned to
        # where that look sets them itself, else the player's look's; Monarch's for a look that holds
        # none.
        #
        # @param theme [Object] The part's theme, nil or true for the player's look.
        # @return [Array<Integer>] The frames of a fade and of a slide.
        def self.motion_of(theme)
          pinned = theme.nil? || theme == true ? nil : preset_of(theme)
          preset = pinned && pinned.own_motion ? pinned : current
          preset.motion || BUILT_INS.first["motion"]
        end

        # Tells how deep the shadow of a part of an elevation lies: the depth the look it draws in
        # holds for that level, 0 where the look holds none, as Legacy's.
        #
        # @param theme [Object] The part's theme, as preset_of takes it.
        # @param level [Integer] Its elevation: 1 a window, 2 a popover, 3 a dialog.
        # @return [Integer] The pixels.
        def self.shadow_depth(theme, level)
          depths = preset_of(theme).elevation
          depth = depths && depths[level]
          depth.is_a?(Integer) && depth > 0 ? depth : 0
        end

        # Hands C# the pace of the toasts once it changed: the player's look's fade and slide against
        # Monarch's in percent, or none while the Animations row is Off.
        def self.hand_toast_motion
          return unless Mod_Framework.available? && Mod_Framework.bridge.has?(TOAST_MOTION_TOPIC)

          monarch = BUILT_INS.first["motion"]
          now = motion_of(nil)
          pace = Animations.on? ? [(100.0 * now[0] / monarch[0]).round, (100.0 * now[1] / monarch[1]).round] : [0, 0]
          return if pace == @toast_motion

          @toast_motion = pace
          Mod_Framework.bridge.call(TOAST_MOTION_TOPIC, pace)
          log("the toasts move at #{pace[0]} % of Monarch's fade and #{pace[1]} % of its slide")
        rescue => e
          log_once(:toast_motion, "handing the toasts their pace FAILED: #{e.class}: #{e.message}")
        end

        # Tells the look of a button's variant in a color, as C# works it out, in a palette's preset
        # with the own colors the Theme window shows in it: each of :fill, :edge, :text and :lit a
        # color name of the palette, a Color, an animated color name lightened toward white (Lifted)
        # or nil; :focus the fill while it holds the keys, an animated one darkened (Lifted).
        #
        # @param palette [Palette] The palette.
        # @param variant [Symbol] :filled, :outlined or :text.
        # @param color [Symbol, Color, nil] The button's color.
        # @param text_color [Symbol, Color, nil] The button's own text color, nil for the preset's.
        # @return [Hash, nil] The look, nil without the DLL.
        def self.button_look(palette, variant, color, text_color = nil)
          return nil unless with_model?

          preset = palette.preset || current
          looks = preset.shown ? shown_looks(preset.shown) : @looks
          key = [preset.name, variant, look_color(color), look_color(text_color)]
          return looks[key] if looks.key?(key)

          request = [preset.name, variant.to_s, look_color(color), look_color(text_color)]
          answer = ask(LOOK_TOPIC, preset.shown ? request + [preset.shown] : request)
          looks[key] = answer && Hash[answer.map { |slot, paint| [slot.to_sym, look_paint(paint)] }]
        end

        # Hands out the looks of buttons in the own colors the Theme window shows, kept for the
        # colors shown last alone.
        #
        # @param shown [Hash{String => String}] The own colors shown by role.
        # @return [Hash] The looks by preset, variant and colors.
        def self.shown_looks(shown)
          @shown_looks = [shown, {}] unless @shown_looks && @shown_looks[0] == shown
          @shown_looks[1]
        end

        # Reads a color of a button's look as C# writes it.
        #
        # @param paint [String, Array, Hash, nil] A color name, [r, g, b, a], {"name", "lift"},
        #   {"name", "darken"} or nil.
        # @return [Symbol, Color, Lifted, nil] The color.
        def self.look_paint(paint)
          return paint.to_sym if paint.is_a?(String)
          return Lifted.new(paint["name"].to_sym, paint["lift"].to_i, paint["darken"] ? true : false) if paint.is_a?(Hash)

          paint && Color.new(*paint)
        end

        # Darkens the colors of an animated fill in this frame as C# darkens the fill of a filled
        # part that holds the keys (ThemeModel.Focused).
        #
        # @param colors [Array<Color>] The colors.
        # @return [Array<Color>] The colors darkened; as they are without the DLL.
        def self.focused(colors)
          return colors unless with_model?

          answer = ask(FOCUSED_TOPIC, colors.map { |color| plain_color(color) })
          answer.is_a?(Array) && answer.size == colors.size ? answer.map { |rgba| Color.new(*rgba) } : colors
        rescue => e
          log_once(:focused, "darkening an animated fill FAILED: #{e.class}: #{e.message}")
          colors
        end

        # Writes a button's color for C#: a color name as a text, a Color as an Array.
        #
        # @param color [Symbol, Color, nil] The color.
        # @return [String, Array, nil] The color.
        def self.look_color(color)
          color.is_a?(Symbol) ? color.to_s : plain_color(color)
        end

        # Puts the preset the player picked to use and keeps it in the settings.
        #
        # @param name [String] The preset's name.
        def self.choose(name)
          apply(name, "picked in the Theme window")
          log("the look picked is not kept") unless Settings.store(SETTING, @preset.name)
        rescue => e
          log("keeping the look picked FAILED: #{e.class}: #{e.message}")
        end

        # Puts the preset the settings keep to use, the first until the player picked one and always
        # without the DLL.
        def self.load
          stored = Settings.setting(SETTING)
          why = stored ? "kept in the settings" : Mod_Framework.available? ? "the default" : "the default without the DLL"
          apply(stored, why)
        end

        # Puts the look to use again once presets or color names were added, and works the game's look
        # out anew once the game's window color changed, through its options, a save loaded or an
        # event. Called after every Graphics.update.
        def self.follow_game
          @frames += 1
          apply_added if @added
          return unless game?
          return if window_tone == @tone_seen

          @tone_seen = window_tone
          @preset = find(@preset.name)
          set_colors(colors_of(@preset))
          set_roles(@preset)
          log("interface look follows the window color #{@tone_seen.join(', ')}")
        rescue => e
          log_once(:follow_game, "following the window color FAILED: #{e.class}: #{e.message}")
        end

        # Puts the window color of the game's options on the game's windows once it changed, as the
        # game's own options do. Called after every Graphics.update.
        #
        # A plugin's Options > Default, such as the translation's, resets the options' values without
        # the game's tone_refresh, so the options' values are read rather than one method followed.
        def self.notice_window_color
          conf = game_options
          return unless conf

          unless $game_system.equal?(@system_seen)
            @system_seen = $game_system
            @color_seen = COLOR_KEYS.map { |key| conf[key] }
            return
          end
          return unless window_color_changed?(conf)

          @color_seen = COLOR_KEYS.map { |key| conf[key] }
          color = @color_seen.map { |value| value.to_i }
          log("window color #{color.join(', ')} of the options put on") if wear_window_color(color)
        rescue => e
          log_once(:notice_color, "following the options' window color FAILED: #{e.class}: #{e.message}")
        end

        # Tells whether the window color of the game's options differs from the one last read.
        #
        # @param conf [Hash] The game's options.
        # @return [Boolean] Whether it changed.
        def self.window_color_changed?(conf)
          COLOR_KEYS.each_with_index { |key, at| return true unless conf[key] == @color_seen[at] }
          false
        end

        # Finds the game's options, which hold the window color the player set.
        #
        # @return [Hash, nil] The options, nil before the game's objects were made.
        def self.game_options
          $game_system && $game_system.respond_to?(:conf) ? $game_system.conf : nil
        end

        # Hands the window color the settings kept before Settings kept every game setting over to
        # the settings it keeps, once.
        def self.hand_over_window_color
          parts = Settings.setting(COLOR_SETTING).to_s.split(",").map { |part| part.strip }
          return unless parts.size == COLOR_KEYS.size && parts.all? { |part| part =~ /\A-?\d+\z/ }

          color = parts.map { |part| UI.within(part.to_i, -255, 255) }
          kept = SettingsValues.keep(Hash[COLOR_KEYS.zip(color)]) && Settings.forget(COLOR_SETTING)
          log("handed the window color #{color.join(', ')} kept for every save over to the game settings Settings keeps#{kept ? '' : ', which the settings could not keep'}")
        end

        # Puts a window color on the game's windows, as the game's options do.
        #
        # @param color [Array<Integer>] Red, green and blue.
        # @return [Boolean] Whether the windows wore another color before.
        def self.wear_window_color(color)
          return false if window_tone[0, 3] == color.map { |value| value.to_f }

          $game_system.window_tone = Tone.new(*color)
          true
        end

        # Reads the player's own window color, once a frame unless the game puts another Tone in place, as
        # every window dressed in the frame asks for it.
        #
        # @return [Array<Float>] Red, green, blue and gray, all 0 before the game's data loaded.
        def self.window_tone
          tone = window_tone_object
          return @tone_read if @tone_read_frame == @frames && tone.equal?(@tone_read_from)

          @tone_read_frame = @frames
          @tone_read_from = tone
          @tone_read = (tone ? [tone.red, tone.green, tone.blue, tone.gray] : [0.0, 0.0, 0.0, 0.0]).freeze
        end

        # Finds the player's own window color as the game keeps it, without reading its values, which
        # makes a Float of each in the game's Ruby.
        #
        # @return [Tone, nil] The tone, nil before the game's data loaded.
        def self.window_tone_object
          $game_system ? ThemeTone.own_tone : ($data_system && $data_system.window_tone)
        end

        # Works out Style's box colors from the game's window skin in a window color: the background
        # and its shades, the frame's line and rim, the palette's text colors.
        #
        # @param tone [Array<Float>] The window color's red, green, blue and gray, the player's own by
        #   default.
        # @return [Hash{Symbol => Array<Integer>}] Each color by the constant's name.
        def self.game_colors(tone = window_tone)
          skin = Cache.system(GAME_SKIN)
          back = toned(average(skin, *SKIN_BACK), tone)
          rim, edge = frame_line(skin)
          cursor = skin.get_pixel(SKIN_CURSOR[0] + SKIN_CURSOR[2] / 2, SKIN_CURSOR[1] + SKIN_CURSOR[3] / 2)
          picked = mix(back, [cursor.red, cursor.green, cursor.blue], PICKED_LIFT)
          heading = rgb(skin.get_pixel(*skin_color_spot(SKIN_SYSTEM_COLOR_INDEX)))
          title = rgb(skin.get_pixel(*SKIN_NORMAL_COLOR))
          { :BACK => back + [GAME_BACK_OPACITY], :PLATE => back + [GAME_BACK_OPACITY - 32], :PICKED => picked + [230], :FIELD => mix(back, [0, 0, 0], 0.6) + [255],
            :HEADING => heading + [255], :EDGE => edge + [230], :TRACK => mix(back, [255, 255, 255], 0.15) + [GAME_BACK_OPACITY + 8],
            :RIM => rim + [255], :TITLE => title + [255], :WELL => mix(back, [0, 0, 0], 0.5) + [220],
            :TAB => mix(edge, [0, 0, 0], 0.7) + [GAME_BACK_OPACITY] }
        end

        # Averages a skin's area, from samples SAMPLE_STEP apart.
        #
        # @param skin [Bitmap] The skin.
        # @param x [Integer] The area's left.
        # @param y [Integer] The area's top.
        # @param width [Integer] The area's width.
        # @param height [Integer] The area's height.
        # @return [Array<Integer>] Red, green and blue.
        def self.average(skin, x, y, width, height)
          sum = [0, 0, 0]
          count = 0
          (y...y + height).step(SAMPLE_STEP) do |row|
            (x...x + width).step(SAMPLE_STEP) do |column|
              pixel = skin.get_pixel(column, row)
              sum = [sum[0] + pixel.red, sum[1] + pixel.green, sum[2] + pixel.blue]
              count += 1
            end
          end
          sum.map { |part| (part / count).round }
        end

        # Reads the frame's rim and line down the middle of the frame square's top border: the
        # outermost pixel is the rim, the brightest the line.
        #
        # @param skin [Bitmap] The skin.
        # @return [Array(Array<Integer>, Array<Integer>)] The rim's and the line's red, green and blue.
        def self.frame_line(skin)
          column = SKIN_FRAME[0] + SKIN_FRAME[2] / 2
          pixels = (SKIN_FRAME[1]...SKIN_FRAME[1] + SKIN_BORDER).map { |row| skin.get_pixel(column, row) }.select { |pixel| pixel.alpha > 0 }
          [rgb(pixels.first), rgb(pixels.max_by { |pixel| pixel.red + pixel.green + pixel.blue })]
        end

        # Reads a pixel's red, green and blue as whole numbers, since RGSS answers Floats, which the
        # bridge refuses.
        #
        # @param pixel [Color] The pixel.
        # @return [Array<Integer>] Red, green and blue.
        def self.rgb(pixel)
          [pixel.red, pixel.green, pixel.blue].map { |part| part.to_i }
        end

        # Colors a skin's color as a window's tone does: grays it, then adds the tone's red, green and
        # blue.
        #
        # @param color [Array<Integer>] Red, green and blue.
        # @param tone [Array<Float>] The tone's red, green, blue and gray.
        # @return [Array<Integer>] The colored red, green and blue.
        def self.toned(color, tone)
          gray = color.inject(:+) / 3.0
          color.each_with_index.map do |part, index|
            grayed = part + (gray - part) * tone[3] / 255.0
            [[grayed + tone[index], 0].max, 255].min.round
          end
        end

        # Moves one color towards another.
        #
        # @param from [Array<Integer>] Red, green and blue.
        # @param to [Array<Integer>] Red, green and blue.
        # @param share [Float] How far, from 0 to 1.
        # @return [Array<Integer>] The color between.
        def self.mix(from, to, share)
          from.zip(to).map { |a, b| (a + (b - a) * share).round }
        end

        # Tells the theme a component carries for a theme: param, whose :player it carries as true.
        #
        # @param value [Symbol, String, nil] The param's value.
        # @return [Boolean, Symbol, String, nil] The theme.
        def self.carried(value)
          value == PLAYER ? true : value
        end

        # Finds the preset a theme names: nil and true name the player's, false the look of the
        # game's own windows (windows_look), and :game the look the game's windows wear now: the
        # player's while Game Screens says New Look, else that of the game's own windows.
        #
        # @param theme [nil, Boolean, Symbol, String, Preset, Palette] The theme, as a window or
        #   component carries it; a palette names its preset.
        # @return [Preset] The preset.
        def self.preset_of(theme)
          return current if theme.nil? || theme == true
          return windows_look if theme == false
          return game_windows? ? current : windows_look if theme == GAME_WINDOWS
          return theme if theme.is_a?(Preset)
          return theme.preset || current if theme.is_a?(Palette)

          find(theme)
        end

        # Hands out the colors a theme draws in, for a part drawn in another preset than the player's.
        #
        # @param theme [nil, Boolean, Symbol, String, Preset, Palette] The theme: nil and true for the
        #   player's preset, false for the game's own look, :game for the look the game's own windows
        #   wear, a preset or its name, or the colors themselves, as a filled part hands them to what
        #   it holds.
        # @return [Palette] The palette; Palette.live for the player's preset.
        def self.palette(theme)
          return theme if theme.is_a?(Palette)

          preset = preset_of(theme)
          return Palette.live if preset.equal?(current)
          return game_palette(preset) if preset.game

          @palettes[preset] ||= Palette.of(preset)
        end

        # Hands out the greyed colors of what a game window wears: its preset's, else the game's own
        # look.
        #
        # @param window [Window] The window.
        # @return [GreyedPalette] The palette.
        def self.greyed_for(window)
          palette_for(window).greyed
        end

        # Hands out the colors a game window wears: its preset's, else the game's own look.
        #
        # @param window [Window] The window.
        # @return [Palette] The palette.
        def self.palette_for(window)
          palette(worn(window.ui_theme) || false)
        end

        # Hands out a preset with the game's own look on its chain as a palette, worked out anew once
        # its window color changed: the one the game's windows show for the look of those windows,
        # else the player's own.
        #
        # @param preset [Preset] The preset.
        # @return [Palette] The palette.
        def self.game_palette(preset)
          tone = @windows_look && preset.equal?(@windows_look[1]) ? ThemeTone.values : window_tone
          kept = @game_palettes[preset]
          kept = @game_palettes[preset] = [tone, Palette.of(preset, colors_of(preset, tone))] unless kept && kept[0] == tone
          kept[1]
        end

        # Hands out the window skin of a palette's preset, painted once per preset and scale of the
        # screen's space that asks, so a game window and a framework window each wear one painted at
        # their own scale; for the game's look the game's own skin where that space draws skins at
        # scale 1 or less, as at 640x480 or with HD Text off, else the game's skin painted at its scale.
        #
        # @param palette [Palette] The palette.
        # @return [Bitmap] The skin.
        def self.skin_for(palette)
          preset = palette.preset || current
          return Cache.system(GAME_SKIN) if plain_game?(preset) && Screen::Layer.bitmap_scale(SKIN_SIDE, SKIN_SIDE) <= 1

          skins = @skins[Screen::Layer.current_factor] ||= {}.compare_by_identity
          skin = skins[preset]
          skins[preset] = skin = paint_skin(palette) if skin.nil? || skin.disposed?
          skin
        end

        # Forgets the window skins painted, so each space paints its own anew at its scale; a window
        # that wears a skin keeps it until it is dressed anew.
        def self.forget_skins
          @skins = {}
        end

        # Hands out the window skin of the player's preset.
        #
        # @return [Bitmap] The skin.
        def self.skin
          skin_for(Palette.live)
        end

        # Paints a window skin in a palette: the background opaque, since the window's back_opacity
        # carries its alpha, no pattern, the frame as a box's (Style.draw_frame) along the borders, and
        # the cursor as a picked row in its frame; the parts of kept_parts are the game's own skin,
        # above scale 1 the pause sign and the arrows drawn from it (SkinShapes.signs). The game's own
        # look, painted only above scale 1, takes its back, frame and cursor from the game's skin
        # (SkinShapes.game_look), as a preset takes them from its colors.
        #
        # @remarks Each kept part is copied alone, since a stretch of the whole skin to another scale
        #   fills a part's first line with its neighbour's pixels, such as stray lines beside the pause sign.
        # @param palette [Palette] The colors.
        # @return [Bitmap] The skin.
        def self.paint_skin(palette)
          skin = Bitmap.new(SKIN_SIDE, SKIN_SIDE)
          base = Cache.system(GAME_SKIN)
          drawn = (skin.respond_to?(:mf_scale_value) ? skin.mf_scale_value : 1) > 1
          (drawn ? color_parts : kept_parts).each { |part| Screen::SheetParts.blt(skin, part[0], part[1], base, Rect.new(*part)) }
          SkinShapes.signs(skin, base) if drawn
          if plain_game?(palette.preset || current)
            SkinShapes.game_look(skin, base)
            return skin
          end

          back = palette.back
          skin.fill_rect(*(SKIN_BACK + [Color.new(back.red, back.green, back.blue, 255)]))
          paint_frame(skin, palette)
          skin.fill_rect(*(SKIN_CURSOR + [palette.picked]))
          Style.draw_frame(skin, *(SKIN_CURSOR + [nil, palette]))
          skin
        end

        # Paints the frame's square of a window skin: clears its borders, keeping the scroll arrows in
        # its middle, and draws a box's frame along them.
        #
        # @param skin [Bitmap] The skin.
        # @param palette [Palette] The colors.
        def self.paint_frame(skin, palette)
          x, y, side = SKIN_FRAME[0], SKIN_FRAME[1], SKIN_FRAME[2]
          border = SKIN_BORDER
          skin.clear_rect(x, y, side, border)
          skin.clear_rect(x, y + side - border, side, border)
          skin.clear_rect(x, y + border, border, side - 2 * border)
          skin.clear_rect(x + side - border, y + border, border, side - 2 * border)
          Style.draw_frame(skin, x, y, side, side, nil, palette)
        end

        # Tells the parts of the game's window skin a painted skin keeps, each as x, y, width and
        # height: the signs (sign_parts) and the text colors' squares (color_parts).
        #
        # @return [Array<Array<Integer>>] The parts.
        def self.kept_parts
          sign_parts + color_parts
        end

        # Tells the signs of the game's window skin, each as x, y, width and height: the pause sign's
        # frames and the scroll arrows.
        #
        # @return [Array<Array<Integer>>] The parts.
        def self.sign_parts
          pause = Screen::DrawnWindow::PAUSE_SIZE
          @sign_parts ||= Screen::DrawnWindow::PAUSE.map { |x, y| [x, y, pause, pause] } + Screen::DrawnWindow::ARROWS.values
        end

        # Tells the text colors' squares of the game's window skin, each as x, y, width and height.
        #
        # @return [Array<Array<Integer>>] The parts.
        def self.color_parts
          @color_parts ||= (0...SKIN_COLOR_COUNT).map { |index| skin_color_spot(index) + [SKIN_COLOR_SIDE, SKIN_COLOR_SIDE] }
        end

        # Tells where a window skin's palette keeps a text color, as the game's \C[n] reads it.
        #
        # @param index [Integer] The color's index, 0 to SKIN_COLOR_COUNT - 1.
        # @return [Array<Integer>] Its x and y.
        def self.skin_color_spot(index)
          [SKIN_NORMAL_COLOR[0] + (index % SKIN_COLORS_IN_ROW) * SKIN_COLOR_SIDE, SKIN_NORMAL_COLOR[1] + (index / SKIN_COLORS_IN_ROW) * SKIN_COLOR_SIDE]
        end

        # Tells the preset a window wears by its theme, nil for the game's own skin and tone.
        #
        # @param theme [nil, Boolean, String, Preset] The window's theme.
        # @return [Preset, nil] The preset, nil for the game's own look.
        def self.worn(theme)
          return nil if theme.nil? && !game_windows?

          preset = preset_of(theme)
          plain_game?(preset) ? nil : preset
        end

        # Dresses a window by its theme (ui_theme): nil and :game wear the player's preset while Game
        # Screens says New Look, else the game's skin; true the player's preset always; false the
        # game's skin and window color; a preset or its name that preset. A preset's skin wears no tone, which would
        # tint it; a window with a theme of its own also takes its look's background alpha as its
        # back_opacity, and in the game's own look the player's own window color. The skin changes once per change of what the window wears; the tone every
        # time, since the game sets it on every update.
        #
        # A window that wears the look of the game's windows keeps the serial it was dressed at, so its
        # updates only set its tone until that changes, see KEEP_DRESSED.
        #
        # @param window [Window] The window.
        def self.dress(window)
          return if window.disposed?

          serial = self.serial
          theme = window.ui_theme
          preset = worn(theme)
          own = !(theme.nil? || theme == false || theme == GAME_WINDOWS)
          look = palette(theme) if preset || own
          wear_skin(window, preset, look)
          window.back_opacity = look.back.alpha.to_i if own
          # Tone#set makes 16 objects from four numbers in the game, none from a Tone.
          if preset
            window.tone.set(SpriteSurface.untoned)
          elsif own && (tone = window_tone_object)
            window.tone.set(tone)
          end
          dressed_itself = window.respond_to?(:wear_own_look)
          window.wear_own_look if dressed_itself
          follows = !own && theme != false && !dressed_itself && window.class.instance_method(:ui_theme).owner == ::Window_Base
          window.instance_variable_set(:@mf_dressed, follows ? serial : nil)
        rescue => e
          log_once([:dress, window.class], "dressing a #{window.class} FAILED: #{e.class}: #{e.message}")
        end

        # Gives a window the skin of what it wears, only when that changed since its last dress.
        #
        # A skin a window sets itself after its initialize stays until then, so a mod keeps its own.
        #
        # @param window [Window] The window.
        # @param preset [Preset, nil] The preset it wears, nil for the game's own look.
        # @param look [Palette, nil] The preset's palette.
        def self.wear_skin(window, preset, look)
          return if window.instance_variable_defined?(:@mf_worn) && window.instance_variable_get(:@mf_worn).equal?(preset)

          window.instance_variable_set(:@mf_worn, preset)
          window.windowskin = skin_for(preset ? look : palette(false))
        end

        # Puts the look to use as the game starts running and dresses every window from then on, with
        # the DLL or without it.
        def self.start
          load
          Hooks.after(::Window_Base, :initialize, "Mod Framework theme") { |*_args| Mod_Framework::UI::Engine::Theme.dress(self) }
          Hooks.inline(::Window_Base, :update, "Mod Framework theme", :after => KEEP_DRESSED)
          Hooks.outermost(Graphics.singleton_class, :update, :after, "Mod Framework theme") { Mod_Framework::UI::Engine::Theme.follow_game }
        end

        # Offers the Game Screens row, which also decides the look of the game's windows, and follows
        # the game's window color, which both need the DLL, since it keeps the settings.
        #
        # @remarks The look itself is picked in the Theme window alone.
        def self.start_settings
          follow_window_color
          hand_toast_motion
          SceneViews.add_option if defined?(SceneViews)
        end

        # Follows the window color the player sets in the game's options, which Settings keeps for
        # every save, and hands the one kept before over to it.
        def self.follow_window_color
          Hooks.outermost(Graphics.singleton_class, :update, :after, "Mod Framework window color") { Mod_Framework::UI::Engine::Theme.notice_window_color }
          hand_over_window_color
        end

        Run.on_start("theme") { Mod_Framework::UI::Engine::Theme.start }
        Run.on_start("Game Screens row and window color", :dll => true) { Mod_Framework::UI::Engine::Theme.start_settings }
      end

      # Marks a window class whose windows wear the player's preset whatever Game Screens says, with its background alpha as their back_opacity: include it, or set ui_theme on a
      # window.
      module Themed
        # Tells the window's theme: true unless the window was given another.
        #
        # @return [nil, Boolean, String, Theme::Preset] The theme.
        def ui_theme
          @ui_theme.nil? ? true : @ui_theme
        end
      end
    end
  end
end

# Every window carries the theme it wears, nil until a mod gives it one; see Theme.dress.
if defined?(::Window_Base)
  class ::Window_Base
    # @return [nil, Boolean, String, Mod_Framework::UI::Engine::Theme::Preset] The window's theme: nil
    #   for the game's rule, true for the player's preset, false for the game's own look, or a
    #   preset or its name.
    attr_reader :ui_theme

    # Gives the window a theme, which its next update dresses it in.
    #
    # @param theme [nil, Boolean, String, Mod_Framework::UI::Engine::Theme::Preset] The theme.
    def ui_theme=(theme)
      @ui_theme = theme
      @mf_dressed = nil
    end
  end
end
