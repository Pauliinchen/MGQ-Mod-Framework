#----------------------------------------------------------------
#  theme_window_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-10: Expected the theme select, the parts, the buttons and each of the Recent and Saved rows as areas, the
#                              parts marked for the focus to start on and the window to move the focus back home on cancel
#      Paulinchen  2026-12-03: Walked every part, its arrow pointing at the example that draws in the color picked for it
#                            - Opened on Primary, whose shade the window backs and the game's windows show
#                            - Checked that the game's window of the Examples is drawn with sprites
#                            - Checked that the window's own back leaves the Examples out
#      Paulinchen  2026-12-02: Expected the help line to name the part and what it colors alone
#                            - Checked that the arrow of Background points at the window back of the Examples and that a click on an
#                              example or Apply moves the focus to the parts
#                            - Checked the areas of the jump keybind the window marks
#                            - Checked the colors shown only in the Examples until Apply, Reset loading the theme in use again
#                            - Checked that the game's windows follow Background, the part of their own gone
#                            - Picked parts by a click on their examples, and checked the arrow that points at the part picked
#                            - Checked that the game's window of the Examples shows once its window opened whole and hides with it
#                            - Created
#
#----------------------------------------------------------------

# Covers the Theme window in a booted game against FakeTree and a fake of C#'s looks, as a player
# uses it: it opens on Primary in the look in use, both pickers showing its color, and the game's
# window of the Examples shows from the frame its window opened whole and hides with it, the
# window's own back leaves the Examples out, an arrow points at the bar of the Examples, and the
# Recent row, the Saved row, the theme select, the parts, the picker, the buttons and the Examples
# are areas, the parts where the focus starts and cancel goes back to; every part
# picked points the arrow at one example, which draws in the color the player picks for that part
# there, the chips and buttons too; a hexagon picked gives Primary that color in the Examples only,
# and Apply in every window and in the game's windows, kept for every save and logged; a theme
# picked shows in the Examples only until Apply, the game's windows then following its window back;
# a click on an example picks its part, the arrow following, the game's window among the Examples
# picking Primary, the focus going to the parts as after Apply; Reset loads the theme in use again;
# New makes a theme of the look and the colors shown, kept for every save and put back as the game
# starts; and closing the window without Apply leaves everything as it was.

require_relative "layer_support"
require_relative "game_support"

# The fake looks: each role's color [r, g, b, a], Monarch's every role the Examples draw with.
LOOKS = { "Monarch" => { "back" => [36, 10, 14, 235], "plate" => [36, 10, 14, 200], "well" => [36, 10, 14, 235], "field" => [20, 6, 8, 255],
                         "picked" => [120, 36, 52, 235], "edge" => [200, 164, 96, 230], "tab" => [100, 78, 40, 235], "rim" => [0, 0, 0, 255],
                         "title" => [255, 224, 140, 255], "heading" => [240, 204, 130, 255], "text" => [255, 255, 255, 255], "dim" => [176, 176, 176, 255],
                         "primary" => [200, 160, 80, 255], "secondary" => [255, 200, 64, 255], "tertiary" => [214, 112, 128, 255],
                         "info" => [240, 204, 130, 255], "success" => [92, 184, 92, 255], "warning" => [255, 224, 96, 255], "error" => [255, 96, 96, 255] },
          "Legacy" => { "back" => [0, 0, 0, 170], "picked" => [48, 96, 176, 220], "primary" => [160, 200, 255, 255] } }

# The parts as C# lists them.
PARTS = [["Accents", "Primary", "primary", "Bars, filled buttons and the window backs."], ["Accents", "Secondary", "secondary", "Badges and update marks."],
         ["Accents", "Tertiary", "tertiary", "A third accent color."], ["Alerts", "Info", "info", "Messages that inform you."],
         ["Alerts", "Success", "success", "Messages about a success."], ["Alerts", "Warning", "warning", "Warning messages."],
         ["Alerts", "Error", "error", "Error messages."], ["Windows", "Frame", "edge", "The window border and the tabs."],
         ["Windows", "Outline", "rim", "The dark line around the border."], ["Windows", "Highlight", "picked", "The color of the selected row."],
         ["Windows", "Title", "title", "Window titles and headings."], ["Windows", "Text", "text", "The text and the faint text."]]

# Notes which component draws, so a drawing can be told to an example.
module DrawnBy
  # Draws the component whole, noted as the one drawing.
  #
  # @param canvas [Object] Where it draws.
  def draw_whole(canvas)
    outer = $drawing
    $drawing = self
    super
  ensure
    $drawing = outer
  end
end

# Notes the color of each fill and text with the component drawing it.
module DrawnColors
  # Notes a fill.
  def fill_rect(*args)
    $drawn << [$drawing, (args[0].is_a?(Rect) ? args[1] : args[4]).to_a[0, 3]] if $drawing && $drawn
    super
  end

  # Notes a text in its font's color.
  def draw_text(*args)
    $drawn << [$drawing, @font.color.to_a[0, 3]] if $drawing && $drawn
    super
  end
end

Bitmap.send(:prepend, DrawnColors)

# Makes a stand-in of the game's command row, which the Examples show as the game's window.
def define_command_row
  Object.class_eval <<-RUBY
    module Vocab; def self.item; "Item"; end; def self.skill; "Skill"; end; end
    class Window_HorzCommand < Window_Base
      attr_accessor :active
      def initialize(x, y); super(x, y, window_width, 48); make_command_list; end
      def select(index); @index = index; end
      def add_command(name, symbol); (@commands ||= []) << [name, symbol]; end
    end
  RUBY
end

# Finds the game's window of the Examples.
#
# @param tree [FakeTree] The tree.
# @return [Array] The engine part of the example and its game's window, nil for none.
def sample_window(tree)
  sample = tree.nodes.keys.map { |node| Mod_Framework::UI::Engine::Tree.component(node) }.find { |part| part.is_a?(Mod_Framework::UI::Engine::GameSample) }
  [sample, ObjectSpace.each_object(Mod_Framework::UI::Engine::SampleWindow).find { |window| !window.disposed? }]
end

# Finds the examples an arrow points at.
#
# @param tree [FakeTree] The tree.
# @return [Array] Their engine parts.
def pointed_examples(tree)
  engine = Mod_Framework::UI::Engine
  tree.nodes.keys.map { |node| engine::Tree.component(node) }.grep(engine::Arrow).map do |arrow|
    part = arrow
    part = part.parent until part.nil? || part.instance_variable_get(:@options)[:tooltip]
    part
  end
end

# Names the parts of the examples an arrow points at.
#
# @param tree [FakeTree] The tree.
# @return [Array<String>] Their parts.
def pointed(tree)
  pointed_examples(tree).map { |part| part && part.instance_variable_get(:@options)[:tooltip] }
end

# Tells whether a color was drawn by a part or by anything inside it since $drawn was emptied.
#
# @param example [Object] The engine part.
# @param rgb [Array<Integer>] The color's red, green and blue.
# @return [Boolean] Whether it was.
def drawn_in?(example, rgb)
  $drawn.any? do |by, color|
    by = by.parent until by.nil? || by.equal?(example)
    by && color == rgb
  end
end

# Finds the nodes of the examples of a part.
#
# @param tree [FakeTree] The tree.
# @param name [String] The part.
# @return [Array<Integer>] The nodes.
def example_nodes(tree, name)
  tree.nodes.keys.select do |node|
    options = Mod_Framework::UI::Engine::Tree.component(node).instance_variable_get(:@options)
    options[:clickable] && options[:tooltip] == name
  end
end

# A small hive as C# lays one out: the white middle and red.
HIVE = { "size" => [3000, 4000], "side" => 5000, "cells" => [[10_000, 10_000, 0, 1000, -1], [10_000, 1000, 0, 500, -1]] }

# Adds a fake of C#'s looks with the player's own colors to the DLL's side: each look's palette
# with its own colors over it, the window back taking the color of Primary as the shade C# works
# out, a button's look in the look's own colors and those the Theme window shows, and the edit
# topic that keeps them.
#
# @param fake [FakeBridge] The DLL's side.
# @param asked [Array] Collects each edit request.
def own_colors(fake, asked)
  own = Hash.new { |hash, look| hash[look] = {} }
  looks = LOOKS.dup
  $made = []
  rgba = lambda { |text, alpha| [text[1, 6]].pack("H*").unpack("C3") + [alpha] }
  fake.answer("ui.theme.preset") do |request|
    next nil unless looks.key?(request["from"].to_s)

    $made << request
    looks[request["name"]] = looks[request["from"]].merge(request["palette"] || {})
    nil
  end
  fake.answer("ui.theme.game") { |_colors| nil }
  fake.answer("ui.theme.names") { |_request| [looks.keys, []] }
  fake.answer("ui.theme.pick") { |name| [looks.key?(name) ? name : "Monarch", nil] }
  resolve = lambda do |name, roles|
    roles = roles["primary"] ? { "back" => roles["primary"] }.merge(roles) : roles
    palette = Hash[looks[name].map { |role, color| [role, roles[role] ? rgba.call(roles[role], color[3]) : color] }]
    { "name" => name, "palette" => palette, "colors" => {}, "typography" => {}, "spacing" => 4, "rows" => [24, 20] }
  end
  fake.answer("ui.theme.resolve") { |name| resolve.call(name, own[name]) }
  fake.answer("ui.theme.look") do |request|
    name, variant, color, _text_color, shown = request
    palette = resolve.call(name, own[name].merge(shown || {}))["palette"]
    fill = variant == "filled" ? palette[color || "primary"] : nil
    { "fill" => fill, "edge" => fill ? nil : "edge", "text" => fill ? [0, 0, 0, 255] : "text", "lit" => "picked", "focus" => "title" }
  end
  fake.answer("ui.theme.parts") { |_request| PARTS }
  fake.answer("ui.theme.edit") do |request|
    asked << request
    look = request["preset"]
    if request["preview"]
      shown = resolve.call(look, request["roles"])
      changed = Hash[request["roles"].keys.map { |role| [role, shown["palette"][role]] }]
      changed["back"] = shown["palette"]["back"] if request["roles"]["primary"]
      next { "roles" => request["roles"], "changed" => changed, "resolved" => shown }
    end

    own[look] = request["roles"] if request["roles"]
    changed = Hash[own[look].map { |role, color| [role, rgba.call(color, 255)] }]
    { "roles" => own[look], "changed" => changed, "own" => looks[look] }
  end
  fake.answer("ui.picker.hive") { |_request| HIVE }
end

in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  asked = []
  own_colors(dll, asked)
  boot_tree(dll, :game => lambda { define_command_row }) do
    ui = Mod_Framework::UI
    engine = ui::Engine
    $game_system = Struct.new(:window_tone, :conf).new(Tone.new(-34, 0, 68, 0), { :tone_r => -34, :tone_g => 0, :tone_b => 68 })
    engine::Theme.forget
    engine::Theme.apply("Monarch", "the test")
    engine::Component.send(:prepend, DrawnBy)
    # The engine's classes as the screen's sizes change them: a window's back leaves places out, a
    # window is drawn with sprites.
    Window_Base.send(:define_method, :mf_back_holes=) { |places| @back_holes = places }
    Window_Base.send(:define_method, :mf_draw_with_sprites) { @with_sprites = true }
    Mod_Framework::ThemeWindow.open
    shown = (1..8).map do
      frame
      Graphics.update
      part, sample = sample_window(tree)
      [sample && sample.visible, part && part.root.base_surface.ready?]
    end
    check("the game's window of the Examples each frame as its window opens [shows, its window opened whole]", shown.uniq,
          [[false, false], [true, true]])
    check("the game's window of the Examples drawn with sprites, as the framework's windows around it", sample_window(tree)[1].instance_variable_get(:@with_sprites), true)
    # The window hidden at once, as before the game takes a picture of the screen, and back a frame later.
    sample_window(tree)[0].root.hide_at_once
    hidden = sample_window(tree)[1].visible
    frame
    check("the game's window [as its window hid at once, a frame later]", [hidden, sample_window(tree)[1].visible], [false, true])
    window = engine::Layer.tops.last.mount.component
    pickers = nodes_of(tree, "stack").map { |node| engine::Tree.component(node) }.select { |part| part.is_a?(engine::ColorPicker) }
    tone = lambda { [:tone_r, :tone_g, :tone_b].map { |key| $game_system.conf[key] } }
    shown_back = lambda { window.send(:shown_palette).back.to_a[0, 3] }
    button = lambda { |text| nodes_of(tree, "button").find { |node| engine::Tree.component(node).respond_to?(:text) && engine::Tree.component(node).text == text } }
    focused = lambda { (change = tree.changes.reverse.find { |each| each["focus"] }) && change["focus"] }
    parts_list = nodes_of(tree, "list").find { |node| engine::Tree.component(node).id.to_s == "mf_theme_parts" }
    check("the window as it opens [part, both pickers' color, the help line, the examples pointed at, the game's window color]",
          [window.picked_part.name, pickers.map { |picker| picker.value }, nodes_of(tree, "label").map { |node| engine::Tree.component(node).text }.grep(/\APrimary:/).first,
           pointed(tree), tone.call],
          ["Primary", ["#C8A050", "#C8A050"], "Primary: Bars, filled buttons and the window backs.",
           ["Primary"], [-24, -50, -46]])
    parts = tree.nodes.keys.map { |node| engine::Tree.component(node) }
    area = lambda { |part| tree.nodes[part.node][:props]["area"] }
    by_id = lambda { |id| parts.find { |part| part.id.to_s == id } }
    rows = parts.find { |part| part.is_a?(engine::SwatchBox) }
    check("the areas [the hive picker, its Recent and Saved rows together, each row, the theme select, the parts, the picker, the buttons, the Examples]",
          [area.call(pickers[0]), area.call(rows), rows.children.map { |row| area.call(row) }, area.call(by_id.call("mf_theme_look")),
           area.call(by_id.call("mf_theme_parts")), area.call(pickers[1]), area.call(by_id.call("mf_theme_make").parent),
           area.call(by_id.call("mf_theme_examples"))], [nil, nil, [true, true], true, true, true, true, true])
    check("the parts where the focus starts, and the window moving the focus back there on cancel",
          [tree.nodes[by_id.call("mf_theme_parts").node][:props]["autofocus"], tree.nodes[sample_window(tree)[0].root.node][:props]["cancel_home"]], [true, true])
    root = sample_window(tree)[0].root
    examples = parts.find { |part| part.id.to_s == "mf_theme_examples" }.rect
    check("the place the window's own back leaves out [x, y, width, height], the Examples' in the window",
          root.base_surface.frame.instance_variable_get(:@back_holes), [[examples.x - root.rect.x, examples.y - root.rect.y, examples.width, examples.height]])

    # Each part picked points the arrow at one example, which draws in a color picked for the part.
    walked = engine::ThemeColors.parts.each_with_index.map do |part, place|
      window.send(:pick_part, part)
      frame
      Graphics.update
      color = [16 + place * 8, 100 + place * 5, 240 - place * 7]
      $drawn = []
      pickers[0].send(:pick, format("#%02X%02X%02X", *color))
      frame
      Graphics.update
      examples = pointed_examples(tree)
      drawn = examples.size == 1 && drawn_in?(examples[0], color)
      $drawn = nil
      [part.name, pointed(tree), drawn]
    end
    check("every part [its name, the example its arrow points at, drawn there in the color picked]", walked,
          [["Primary", ["Primary"], true], ["Secondary", ["Secondary"], true], ["Tertiary", ["Tertiary"], true], ["Info", ["Info"], true],
           ["Success", ["Success"], true], ["Warning", ["Warning"], true], ["Error", ["Error"], true], ["Frame", ["Frame"], true],
           ["Outline", ["Frame"], true], ["Highlight", ["Highlight"], true], ["Title", ["Title"], true], ["Text", ["Text"], true]])
    tell(tree, [[button.call("Reset"), "click"]])
    window.send(:pick_part, engine::ThemeColors.part("Primary"))
    frame

    # A press on the red hexagon shows Primary red in the Examples alone, the window back a shade of it; Apply puts it on every window.
    plane = nodes_of(tree, "plane").first
    tell(tree, [[plane, "pick", 1]])
    frame
    check("after red picked [the look's back, the Examples' back, the other picker, kept, the game's window color, the Examples' game window, Apply takes input]",
          [engine::ColorPicker.hex(:back), shown_back.call, pickers[1].value, Mod_Framework::Settings.setting("theme_colors.Monarch"), tone.call,
           sample_window(tree)[1].tone.to_a[0, 3], tree.nodes[button.call("Apply")][:props]["enabled"]],
          ["#240A0E", [255, 0, 0], "#FF0000", nil, [-24, -50, -46], [195.0, -60.0, -60.0], true])
    tell(tree, [[button.call("Apply"), "click"]])
    frame
    check("after Apply [the look's back, kept, the game's window color, Apply takes input, the focus on the parts and no example]",
          [engine::ColorPicker.hex(:back), Mod_Framework::Settings.setting("theme_colors.Monarch"), tone.call, tree.nodes[button.call("Apply")][:props]["enabled"], focused.call],
          ["#FF0000", "primary=#FF0000", [195, -60, -60], false, parts_list])
    check("the change logged", $logged.grep(/theme: Monarch Primary #FF0000 \(was #C8A050\)/).size, 1)

    # Legacy picked in the theme select shows in the pickers and the Examples, and is put to use by Apply.
    select = nodes_of(tree, "button").map { |node| engine::Tree.component(node) }.find { |part| part.is_a?(engine::Dropdown) }
    select.emit(:change, ["Legacy"])
    frame
    Graphics.update
    check("after Legacy picked [the look in use, both pickers, the Examples' back]", [engine::Theme.current.name, pickers.map { |picker| picker.value }, shown_back.call],
          ["Monarch", ["#A0C8FF", "#A0C8FF"], [0, 0, 0]])
    tell(tree, [[button.call("Apply"), "click"]])
    frame
    check("after Apply [the look in use, the game's window color]", [engine::Theme.current.name, tone.call], ["Legacy", [-60, -60, -60]])

    # A click on Highlight's example, then on the game's window among the Examples, which picks Primary again.
    tell(tree, [[example_nodes(tree, "Highlight").first, "click"]])
    frame
    check("the examples pointed at after a click on Highlight", pointed(tree), ["Highlight"])
    tell(tree, [[example_nodes(tree, "Primary").last, "click"]])
    frame
    check("after a click on the game's window [the part, the examples pointed at, the focus on the parts and no example]", [window.picked_part.name, pointed(tree), focused.call],
          ["Primary", ["Primary"], parts_list])

    # A grey for Primary, then Reset: the Examples and the pickers show Legacy as it is in use again.
    pickers[0].send(:pick, "#3C3C3C")
    frame
    tell(tree, [[button.call("Reset"), "click"]])
    frame
    check("after a grey picked and Reset [both pickers, the Examples' back, the look's back, Reset takes input]",
          [pickers.map { |picker| picker.value }, shown_back.call, engine::ColorPicker.hex(:back), tree.nodes[button.call("Reset")][:props]["enabled"]],
          [["#A0C8FF", "#A0C8FF"], [0, 0, 0], "#000000", false])
    pickers[0].send(:pick, "#3C3C3C")
    frame
    tell(tree, [[button.call("Apply"), "click"]])
    frame
    check("after a grey picked and Apply [the game's settings, the windows' tone]",
          [tone.call, [$game_system.window_tone.red, $game_system.window_tone.blue]], [[0, 0, 0], [0.0, 0.0]])

    # New with Highlight picked and not applied makes Dusk of Legacy with the colors shown: kept, in use, and Legacy has its own colors back.
    tell(tree, [[example_nodes(tree, "Highlight").first, "click"]])
    frame
    pickers[0].send(:pick, "#8F002D")
    frame
    tell(tree, [[button.call("New"), "click"]])
    frame
    dialog = engine::Layer.tops.last.mount.component
    dialog.name = "Dusk"
    dialog.send(:save)
    frame
    check("after New named Dusk [made from, its colors, kept, look, Legacy's own colors, the theme select]",
          [$made.last["from"], $made.last["palette"], Mod_Framework::Settings.setting("theme.Dusk"), engine::Theme.current.name, engine::ThemeColors.edits_of("Legacy"), window.look_name],
          ["Legacy", { "primary" => [60, 60, 60, 255], "picked" => [143, 0, 45, 220], "back" => [60, 60, 60, 170] },
           "from=Legacy,primary=60 60 60 255,picked=143 0 45 220,back=60 60 60 170", "Dusk", {}, "Dusk"])
    check("a second Dusk is refused", engine::ThemeSaves.make("dusk", "Legacy", {}), "A theme named dusk is there already.")

    # The theme kept comes back as the game starts, the look it starts from known.
    $made.clear
    engine::ThemeSaves.restore
    check("Dusk put back from the settings [from, colors]", [$made.last["from"], $made.last["palette"]],
          ["Legacy", { "primary" => [60, 60, 60, 255], "picked" => [143, 0, 45, 220], "back" => [60, 60, 60, 170] }])

    # A red Primary picked, then the window closed without Apply: Dusk stays as it was.
    pickers[0].send(:pick, "#FF0000")
    frame
    window.close
    frame
    check("after red picked and the window closed without Apply [Dusk's own colors, the look's back, kept]",
          [engine::ThemeColors.edits_of("Dusk"), engine::ColorPicker.hex(:back), Mod_Framework::Settings.setting("theme_colors.Dusk")], [{}, "#3C3C3C", nil])
  end
end
