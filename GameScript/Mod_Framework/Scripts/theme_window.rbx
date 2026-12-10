#----------------------------------------------------------------
#  theme_window.rbx
#
#  Changelog:
#      Paulinchen  2026-12-10: Opened on the parts, made the theme select, the parts and the buttons areas of their own and
#                              moved the focus back to the parts on cancel before the window closes
#      Paulinchen  2026-12-03: Showed the twelve parts, each example drawn in the part its arrow points at
#                            - Drew the chips and buttons of the Examples in the colors shown
#                            - Left the Examples out of the window's own back, so they are as see-through as the window
#      Paulinchen  2026-12-02: Named in the help line only the part picked and what it colors
#                            - Pointed the arrow of Background at the window back of the Examples
#                            - Moved the focus to the parts after a click on an example, Apply or Reset, so no example stays lit
#                            - Told the opener once the window closed
#                            - Marked the picker and the Examples as areas the jump keybind moves between
#                            - Widened the columns by the room 640x480 leaves, so the help line under the hive and the middle column takes two lines
#                            - Gave the Examples the room the hive and the middle column leave, so the chips of the alerts fit inside them
#                            - Showed the colors picked only in the Examples until Apply puts them on every window, Reset loading the theme again
#                            - Showed the game's window as an example of Background, which the game's windows follow
#                            - Pointed an arrow at the example of the part picked, the Examples wider for its room
#                            - Keyed the columns and the rows of chips, so the log no longer takes them for a loop
#                            - Widened the middle column so Saturation fits beside its number field at its own size
#                            - Put the help line under the hive and the middle column, so the window fits the screen
#                            - Left the window color to the game's window of the Examples, which follows it each frame
#                            - Put the help line under New and Reset, where the window has room for it at 640x480
#                            - Drew the Examples' texts in the smaller body font, so the game's window fits under them at 640x480
#                            - Widened the middle column for the names of the number fields
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The Theme window, the framework's own design window that the Display tab's Theme row opens: on
  # the left the hive with the Recent and Saved rows, in the middle the theme in use, the parts and
  # the picker of Windows 11, the help line under both, on the right the Examples of every part in
  # its colors, an arrow pointing at the part picked. The two pickers share one state, so they
  # always show the same color. A theme or a color picked shows only in the Examples; Apply puts the
  # theme to use with the colors shown, in every window at once and kept for every save, Reset loads
  # the theme in use again, and closing without Apply leaves everything as it was. It opens on the
  # parts; the arrows stay inside an area and the jump keybind moves between the areas; cancel and
  # Numpad 0 move the focus back to the parts, and close the window there.
  class ThemeWindow < UI::Component
    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "theme"

    # The id of its window.
    ID = :mf_theme

    # Its title.
    TITLE = "Theme"

    # The width of its three columns together: the hive's, the middle one and the Examples, which
    # take what the other two leave; with its padding just inside the screen at 640x480 and UI Size
    # Large.
    COLUMNS = 668

    # The width of its middle column, which holds Saturation at its own size beside its number field
    # and gives the help line under it and the hive room for two lines.
    MIDDLE = 256

    # The units of spacing between two examples side by side, whose arrow's room parts them already.
    EXAMPLE_SPACING = 0.5

    # The units of spacing between its columns.
    COLUMN_SPACING = 2

    # The parts' rows the list shows before it scrolls.
    PART_ROWS = 7

    # What marks a part or a theme with colors of the player's own.
    CHANGED = " *"

    # The examples that show the parts without one of their own: the outline round the window, with
    # its frame.
    SHOWN_IN = { "Outline" => "Frame" }

    # The part the window opens on.
    FIRST_PART = "Primary"

    # The part whose shades the windows' backs, the Examples' name field and the game's window show.
    BACK_PART = "Primary"

    # The part of the windows' border, whose arrow points at the Examples' window.
    FRAME_PART = "Frame"

    # The id of the parts' list, which takes the focus once a click picked a part or Apply or Reset
    # took it.
    PARTS_ID = :mf_theme_parts

    # The part picked.
    state(:picked_part) { UI::Engine::ThemeColors.part(FIRST_PART) }

    # The look the window shows, the look in use until another is picked.
    state(:look_name) { UI::Engine::Theme.current.name }

    # The look the theme select shows, which picks the look shown.
    state(:look_picked) { UI::Engine::Theme.current.name }

    # The own colors the window shows for that look, {role => "#RRGGBB"}, those applied until a
    # color is picked.
    state(:edits) { UI::Engine::ThemeColors.edits_of(UI::Engine::Theme.current.name) }

    # The color the pickers show, the part's color.
    state(:color) { UI::Engine::ThemeColors.color_of(UI::Engine::ThemeColors.part(FIRST_PART)) }

    # The tab the example's tab bar shows, the first.
    state :example_tab, 0

    watch { UI::Engine::Theme.serial }

    # Opens the window, as the Display tab's Theme row does.
    #
    # @yield Runs once the window closed.
    # @return [Object, nil] The window's handle, nil when it did not open.
    def self.open(&closed)
      log("the Theme window opens in #{UI::Engine::Theme.current.name}")
      UI.open(ThemeWindow, {}, &closed)
    end

    # Describes the window: the hive and the middle column with the help line under both, and the
    # Examples beside them, which the window's own back leaves out, so they look as the colors
    # shown would once applied.
    def render
      window TITLE, id: ID, cancel_home: true, on_close: ->(why) { ThemeWindow.log("the Theme window closed (#{why})") } do
        stack row: true, spacing: COLUMN_SPACING do
          stack width: left_width + MIDDLE + UI::Engine::Builtins.spacing(COLUMN_SPACING) do
            stack row: true, spacing: COLUMN_SPACING do
              stack width: left_width, key: :hive do
                color_picker bind: :color, swatches: :hive, sliders: false, id: :mf_theme_hive, on_change: ->(picked) { take(picked) }
              end
              stack width: MIDDLE, key: :picker do
                picker_column
              end
            end
            text help_text, color: :dim, wrap: true, id: :mf_theme_help
          end
          UI::Engine::Builder.build(:shown_colors, [{ :palette => shown_palette }], lambda do
            paper width: COLUMNS - left_width - MIDDLE, id: :mf_theme_examples, area: true, cutout: true do
              examples
            end
          end, self)
        end
      end
    end

    private

    # Tells the width of the left column: the hive's own, so the Examples have the room it does not
    # take.
    #
    # @return [Integer] The pixels.
    def left_width
      UI::Engine::Hive.size[0]
    end

    # Describes the middle column: the theme select, the parts, the picker of Windows 11, New, Reset
    # and Apply, each an area of its own but for the buttons, which share one.
    def picker_column
      select bind: :look_picked, id: :mf_theme_look, area: true, on_change: ->(name) { pick_look(name) } do
        UI::Engine::Theme.names.each { |name| select_item look_text(name), value: name, key: name }
      end
      list part_items, row: ->(item) { part_row(item) }, bind: :picked_part, most_rows: PART_ROWS, id: PARTS_ID, area: true, autofocus: true,
                       on_change: ->(item) { pick_part(item) }
      color_picker bind: :color, swatches: false, spectrum: true, recent: false, saved: false, id: :mf_theme_picker, area: true,
                   on_change: ->(picked) { take(picked) }
      stack row: true, spacing: 1, area: true do
        button "New", variant: :outlined, id: :mf_theme_make, on_click: -> { make_theme }
        button "Reset", variant: :outlined, id: :mf_theme_reset, disabled: !pending?, on_click: -> { reset_theme }
        button "Apply", variant: :filled, id: :mf_theme_apply, disabled: !pending?, on_click: -> { apply_theme }
      end
    end

    # Hands out the module that keeps the player's own colors.
    #
    # @return [Module] UI::Engine::ThemeColors.
    def colors
      UI::Engine::ThemeColors
    end

    # Lists the parts under a heading of their group.
    #
    # @return [Array] The headings and the parts.
    def part_items
      items = []
      colors.parts.each do |part|
        items << { :heading => part.group } unless items.any? { |item| item.is_a?(Hash) && item[:heading] == part.group }
        items << part
      end
      items
    end

    # Tells a part's row: its name, marked while it has a color of the player's own; a heading is
    # its own row.
    #
    # @param part [UI::Engine::ThemeColors::Part, Hash] The part, or a heading.
    # @return [Hash] The row.
    def part_row(part)
      return part if part.is_a?(Hash)

      { :text => edits.key?(part.role) ? part.name + CHANGED : part.name }
    end

    # Tells the text of a look in the theme select, marked while it has colors of the player's own.
    #
    # @param name [String] The look's name.
    # @return [String] The text.
    def look_text(name)
      (name == look_name ? edits : colors.edits_of(name)).empty? ? name : name + CHANGED
    end

    # Tells whether the window shows another look or other colors than those in use.
    #
    # @return [Boolean] Whether it does.
    def pending?
      look_name != UI::Engine::Theme.current.name || edits != colors.edits_of(look_name)
    end

    # Hands out the look the window shows with the colors it shows, asked of C# once per change; its
    # buttons and chips ask C# for their looks in those colors.
    #
    # @return [UI::Engine::Theme::Preset] The look.
    def shown_look
      key = [look_name, edits, UI::Engine::Theme.serial]
      return @shown[1] if @shown && @shown[0] == key

      answer = colors.preview(look_name, edits)
      look = answer && answer["resolved"] ? UI::Engine::Theme.preset_from(answer["resolved"]) : UI::Engine::Theme.current
      look.shown = edits.empty? ? nil : edits if answer && answer["resolved"]
      @shown = [key, look, UI::Engine::Palette.of(look)]
      look
    end

    # Hands out the colors the Examples draw in, those of the look shown.
    #
    # @return [UI::Engine::Palette] The colors.
    def shown_palette
      shown_look
      @shown[2]
    end

    # Tells a part's color in the look shown.
    #
    # @param part [UI::Engine::ThemeColors::Part] The part.
    # @return [String, nil] The color as "#RRGGBB".
    def shown_color(part)
      rgba = shown_look.roles[part.role.to_sym]
      rgba ? UI::Engine::ColorPicker.hex(rgba[0, 3]) : colors.color_of(part)
    end

    # Tells the help line: the part picked and what it colors.
    #
    # @return [String] The help.
    def help_text
      part = picked_part
      part ? "#{part.name}: #{part.help}" : ""
    end

    # Picks a part: the pickers show its color.
    #
    # @param part [UI::Engine::ThemeColors::Part, Hash, nil] The part, or a heading the cursor passes.
    def pick_part(part)
      return unless part.is_a?(UI::Engine::ThemeColors::Part)

      self.picked_part = part
      self.color = shown_color(part)
    end

    # Shows a look with the own colors it has, in the Examples only.
    #
    # @param name [String] The look's name.
    def pick_look(name)
      return if name.nil? || name == look_name

      show(name, colors.edits_of(name))
    end

    # Shows a look and own colors in the Examples, the pickers showing the part's color.
    #
    # @param look [String] The look's name.
    # @param roles [Hash{String => String}] The own colors by role.
    def show(look, roles)
      self.look_name = self.look_picked = look
      self.edits = roles
      self.color = shown_color(picked_part) if picked_part
    end

    # Gives the part picked a color the player picked, in the Examples only.
    #
    # @param picked [String] The color as "#RRGGBB".
    def take(picked)
      part = picked_part
      return unless part && picked && picked != shown_color(part)

      self.edits = edits.merge(part.role => picked)
    end

    # Puts the look shown to use with the colors shown, in every window at once; the focus goes to
    # the parts' list, as Apply takes no input then.
    def apply_theme
      look = look_name
      ThemeWindow.log("applied #{look} with #{edits.size} own color(s)")
      colors.pick(look) unless look == UI::Engine::Theme.current.name
      colors.apply(look, edits)
      show(UI::Engine::Theme.current.name, colors.edits_of(UI::Engine::Theme.current.name))
      part(PARTS_ID).focus
    end

    # Opens the New dialog, which makes a theme of the look and the colors shown.
    def make_theme
      UI.open(ThemeNameDialog, :look => look_name, :roles => edits, :on_made => ->(name) { made(name) })
    end

    # Shows the theme made, which is in use now.
    #
    # @param name [String] The theme's name.
    def made(name)
      show(name, colors.edits_of(name))
    end

    # Loads the theme in use again into the pickers and the Examples, dropping the colors shown; the
    # focus goes to the parts' list, as Reset takes no input then.
    def reset_theme
      ThemeWindow.log("reset to #{UI::Engine::Theme.current.name}, #{edits.size} color(s) shown dropped")
      show(UI::Engine::Theme.current.name, colors.edits_of(UI::Engine::Theme.current.name))
      part(PARTS_ID).focus
    end

    # Describes the Examples: every part in its colors, each a part a click or confirm picks in the
    # list, in a window whose border the arrow points at while Frame or Outline is picked.
    def examples
      text "Examples", color: :heading, typo: :body2
      stack row: true, spacing: 0.5, tooltip: FRAME_PART, key: :window do
        pointer(FRAME_PART, :window)
        paper grow: 1, key: "window back" do
          window_examples
        end
      end
      stack row: true, spacing: EXAMPLE_SPACING, key: :accents do
        example("Secondary") { chip_set { chip "New", color: :secondary } }
        example("Tertiary") { chip_set { chip "Rare", color: :tertiary } }
      end
      stack row: true, spacing: EXAMPLE_SPACING, key: :alerts do
        example("Info") { chip_set { chip "Info", color: :info } }
        example("Success") { chip_set { chip "Success", color: :success } }
      end
      stack row: true, spacing: EXAMPLE_SPACING, key: :warnings do
        example("Warning") { chip_set { chip "Warning", color: :warning } }
        example("Error") { chip_set { chip "Error", color: :error } }
      end
      example(BACK_PART, "Game window", false) do
        UI::Engine::Builder.build(:game_sample, [{ :tone => UI::Engine::ThemeTone.tone_for(UI::Engine::ColorPicker.hex(:back, shown_palette)) }], nil, self)
      end
    end

    # Describes the examples inside the Examples' window, its name field and buttons among them
    # with the part whose shades or fill they show.
    def window_examples
      example("Title") { text "Inn", color: :title, typo: :subtitle1 }
      example("Title", "Heading", false) { text "Party", color: :heading, typo: :body2 }
      example(FRAME_PART, "Tabs", false) do
        tabs pages: false, bind: :example_tab do
          tab "Items"
          tab "Skills"
        end
      end
      example("Highlight") do
        stack background: :picked do
          text "Alice  Lv 99", typo: :body2
        end
      end
      example("Primary") { progress value: 60, label: "HP", color: :primary }
      example("Text") { text "Rest for 50 G?", typo: :body2 }
      example("Text", "Faint text", false) { text "Saves on rest.", color: :dim, typo: :body2 }
      example(BACK_PART, "Name field", false) { text_field placeholder: "Name" }
      example(BACK_PART, "Buttons", false) do
        stack row: true, spacing: 1 do
          button "Leave", variant: :outlined
          button "Rest", variant: :filled
        end
      end
    end

    # Describes one example: what it holds, as one part a click or confirm picks in the list, with
    # the room before it where the arrow points at it while it shows the part picked.
    #
    # @param name [String] The part's name.
    # @param key [String] What tells it from another example of the same part.
    # @param points [Boolean] Whether the arrow points at it, false for another example of a part
    #   that has one the arrow points at, such as the name field in a shade of Primary.
    # @yield The markup of what it shows.
    def example(name, key = name, points = true, &block)
      paper clickable: true, border: false, background: false, padding: 0, key: key, tooltip: name, on_click: -> { picked_by_click(name) } do
        stack row: true, spacing: 0.5, key: "#{key} row" do
          pointer(points ? name : nil, key)
          stack grow: 1, key: "#{key} shown", &block
        end
      end
    end

    # Describes the room before an example where the arrow points at it while it shows the part
    # picked.
    #
    # @param name [String, nil] The part it shows, nil for one the arrow never points at.
    # @param key [Object] What tells it from the room of another example.
    def pointer(name, key)
      stack width: pointer_room, justify: :center, key: "#{key} pointer" do
        arrow color: :primary if name && pointed?(name)
      end
    end

    # Picks the part of an example clicked, the focus going to the parts' list that shows it, so no
    # example stays lit as the part with the focus.
    #
    # @param name [String] The part's name.
    def picked_by_click(name)
      pick_part(colors.part(name))
      part(PARTS_ID).focus
    end

    # Tells whether an example shows the part picked.
    #
    # @param name [String] The example's part.
    # @return [Boolean] Whether it does.
    def pointed?(name)
      part = picked_part
      part ? (SHOWN_IN[part.name] || part.name) == name : false
    end

    # Tells the width of the arrow, which the room before each example keeps.
    #
    # @return [Integer] The width, 0 without the DLL.
    def pointer_room
      arrow = UI::Engine::Markers.arrow(0)
      arrow ? arrow[2] : 0
    end
  end

  module UI
    module Engine
      module Builtins
        Declarations.define(:shown_colors,
                            :summary => "A column whose parts draw in colors of their own, such as a look the Theme window shows before it is applied.", :hidden => true,
                            :content => true,
                            :params => { :palette => { :doc => "the colors its parts draw in" } },
                            :make => lambda { |options| Stack.new(options) },
                            :options => lambda { |params| common(params).merge(:theme => params[:palette]) })
      end
    end
  end
end
