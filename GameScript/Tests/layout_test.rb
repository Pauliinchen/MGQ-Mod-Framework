#----------------------------------------------------------------
#  layout_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-21: Checked that a message box the player moves lands where it went, at the top, in the middle, low and on the bar
#      Paulinchen  2026-12-20: Checked UI.default_place of a window beside a bar at the left, at its least width and with a smaller one
#      Paulinchen  2026-12-15: Checked that the handle of a shown bar tells its place as UI.place does, shown, hidden, closed and shown anew
#      Paulinchen  2026-12-14: Checked that the game's message a mod puts on the room above a bar draws flush on the bar at a UI share below 1,
#                              its name box joined to it
#                            - Ran the map as the game's screen at the game's share while the room above the bar is told, and
#                              checked the room at a share below Large
#                            - Checked that a mod's hud lies under the game's windows the framework draws, even at a higher z:
#      Paulinchen  2026-11-16: Checked that a docked bar listing its sizes takes no least size below them
#                            - Checked a hud that reads its own size: it renders again once per size it snaps to, never for a move,
#                              hears on_resize, and hands its sizes to C# as it opens and once they change
#                            - Checked UI.place of a docked bar: its place and edge as C# moves it, shown and hidden, none for another mod
#                            - Checked UI.free_rect: the whole screen before C# tells one, then the room beside a bar at the left
#      Paulinchen  2026-11-06: Called the engine's classes by their names under UI::Engine
#                            - Checked that UI.arranging? tells a mod whether the boxes are arranged
#      Paulinchen  2026-11-04: Kept a few flows of a box the player arranges and checked each outcome on its own
#                            - Rewrote the checks as flow tests of a box the player arranges
#                            - Checked that a place C# turned from pixels into its zone and offset is kept once, and that
#                              Default puts back the places of boxes not open too
#      Paulinchen  2026-10-28: Moved into the Mod Framework from the layout part of ui_layout_test.rb
#                            - Checked the most size and how a box resizes handed to C#
#                            - Checked the places kept in the framework's ini
#                            - Checked forget and reset_all, and nothing without the DLL
#                            - Checked that a reserved or unregistered box stays out of drags
#      Paulinchen  2026-10-23: Checked what the script does with the layout in C#, its rules gone there
#      Paulinchen  2026-10-11: Created
#
#----------------------------------------------------------------

# Covers layout.rbx in a booted game against FakeBridge, which plays C#'s LayoutModel (whose rules
# ModFramework.Tests covers): a box registered, placed where C# answers, handed over at the tick,
# dragged while Alt is held and kept in the ini, the Interface Positions row, F12, and nothing
# without the DLL; and against FakeTree a mod's hud that reads its own size as the player resizes it.

require_relative "layer_support"

STANDALONE = "Patch/Mod_Framework"
INI = "Patch/Mod_Framework/Mod_Framework.ini"

# The tick's bit of the mouse while the left Alt is held to arrange the boxes.
ALT_BIT = 128

# Mod Config Remake, which reads the value of a row a mod keeps.
module ModConfigRemake; def self.mod_stored?(entry); entry[:mod_stored] ? true : false; end; end

# Boots the framework in the current game folder, with Mod Config Remake.
#
# @param fake [FakeBridge] The DLL's side.
# @param options [Hash] :dll (false for a copy without its DLL).
def boot_layout(fake, options = {})
  new_session
  Object.send(:remove_const, :NWConst) if defined?(NWConst)
  Object.class_eval <<-RUBY
    module NWConst; module Config; MOD_CONTENTS = [{ :key => :return }]; end; end
  RUBY
  $dll = fake
  install_stub
  install_copy(STANDALONE, "0.1.0", :real => true, :dll => options[:dll])
  run_patch_loader
end

# Runs one frame as the game does: the frame before ends, Input reads the frame's buttons and the
# tick goes over, then the scene runs.
#
# @param alt [Boolean] Whether the left Alt is held at this frame's tick.
# @param posts [Array<Array>] The events C# posts at this frame's tick, each [topic, payload].
def frame(alt = false, posts = [])
  $alt = alt
  $posts = posts
  Graphics.update
  Input.update
end

# Without the DLL every box lies at its default and nothing crosses.
in_game_folder do
  fake = FakeBridge.new
  boot_layout(fake, :dll => false)
  layout = Mod_Framework::UI::Engine::Layout
  $scenes = lambda do
    layout.register(:test_box, "Test box")
    layout.offer(:test_box, 1, 2, 3, 4)
    default = Rect.new(20, 30, 300, 120)
    layout.rect(:test_box, default).equal?(default)
    check("without the DLL nothing crosses", fake.calls.map { |call| call[0] }.grep(/\Aui\./), [])
  end
  SceneManager.run
end

in_game_folder do
  fake = FakeBridge.new
  fake.build = "0.1.0"
  $files = {}
  $logged = []
  asked = []
  ticks = []
  fake.answer("log.write") { |(_time, line)| $logged << line; nil }
  fake.answer("log.flush") { |_request| nil }
  fake.answer("ini.read") { |(path)| $files[path] || {} }
  fake.answer("ini.write") { |(path, values)| $files[path] = values.dup; true }
  fake.answer("ui.layout.register") { |request| asked << [:register, request]; [request[8] == "1,2,3,4", request[8] == "1,2,3,4" ? "top_left,1,2,3,4" : nil] }
  fake.answer("ui.layout.rect") { |request| asked << [:rect, request]; [request[1] + 1, request[2], request[3], request[4], false] }
  fake.answer("ui.layout.reset") { |request| asked << [:reset, request]; [0, 0, 0, 0] }
  fake.answer("ui.tick") do |request|
    ticks << request
    fake.post("ui.input", "mouse" => [150, 100], "buttons" => 1 | 4 | ($alt ? ALT_BIT : 0), "double" => false, "wheel" => 0, "keys" => {}, "front" => true)
    $posts.each { |topic, payload| fake.post(topic, payload) }
    nil
  end
  $files[INI] = { "ui_test_box" => "1,2,3,4" }
  boot_layout(fake)
  ui = Mod_Framework::UI
  layout = ui::Engine::Layout

  $scenes = lambda do
    # A box registers in C# with its sizes, how it resizes, its place in the ini and the screen; an
    # older place C# turned into its zone and offset is kept in the ini once.
    layout.register(:test_box, "Test box", :min_size => [200, 100], :max_size => [480, nil], :resizable => :height)
    check("a box registers in C# with its sizes, how it resizes, its place and the screen",
          asked.last, [:register, ["test_box", "Test box", 200, 100, 480, 0, "height", true, "1,2,3,4", 640, 480, true]])
    Graphics.update
    check("an older place C# turned into its zone and offset is kept in the ini", $files[INI]["ui_test_box"], "top_left,1,2,3,4")

    # An id that names a setting of the framework is refused, never handed to C# nor stored.
    check("an id that names a setting is refused", layout.register(:preset, "Preset box"), false)
    frame
    ticks.clear
    layout.offer(:preset, 0, 0, 10, 10)
    frame(false, [["ui.layout", { "store" => { "preset" => "1,2,3,4" } }]])
    Graphics.update
    check("a refused box is never stored", $files[INI].key?("ui_preset"), false)

    # The box lies where C# answers, asked once per default and screen; forget asks again.
    default = Rect.new(20, 30, 300, 120)
    asked.clear
    layout.rect(:test_box, default).to_a
    layout.rect(:test_box, default)
    layout.forget(:test_box)
    layout.rect(:test_box, default)
    check("forget asks again", asked.size, 2)

    # While Alt is held the boxes are arranged, the mouse's click stays with them, and the overlay
    # above everything washes the box the mouse is on.
    layout.offer(:test_box, 20, 30, 300, 120, 10)
    frame(true, [["ui.layout", { "dragging" => true, "hot" => "test_box", "rects" => { "test_box" => [20, 30, 300, 200] } }]])
    check("while Alt is held the boxes are arranged, which UI.arranging? tells a mod", [layout.arranging?, Mod_Framework::UI.arranging?], [true, true])
    layout.offer(:test_box, 20, 30, 300, 200, 10)
    frame(true)
    overlay = layout.overlay

    # Letting go keeps the place C# stopped at the most size in the ini and hides the overlay; a box
    # C# put back on a double click is forgotten.
    frame(false, [["ui.layout", { "dragging" => false, "hot" => nil, "store" => { "test_box" => "20,30,300,240" }, "log" => ["resized Test box to 20,30 at 300x240"] }]])
    Graphics.update
    check("letting go keeps the place in the ini", $files[INI]["ui_test_box"], "20,30,300,240")
    frame(false, [["ui.layout", { "store" => { "test_box" => nil }, "log" => ["put Test box back (a double click with Alt)"] }]])
    Graphics.update
    check("a box put back on a double click is forgotten in the ini", [$files[INI].key?("ui_test_box"), layout.moved?(:test_box)], [false, false])

    # The positions row says Moved while any box was moved, and Default puts every moved box back in
    # the ini and in C#, forgetting the places of boxes not open.
    positions = NWConst::Config::MOD_CONTENTS.find { |row| row[:key] == layout::OPTION }
    layout.register(:other_box, "Other box")
    Mod_Framework::Settings.store("ui_Closed_Mod/log", "left,8,0,200,100")
    frame(false, [["ui.layout", { "store" => { "test_box" => "5,5,300,120", "other_box" => "9,9,100,50" } }]])
    asked.clear
    positions[:on_change].call("Default")
    Graphics.update
    check("Default puts every moved box back in C#", asked.map { |entry| entry[1] }, [["test_box"], ["other_box"]])
    check("Default forgets every place in the ini, of boxes not open too", $files[INI].keys.grep(/\Aui_/), [])

    # F12 drops a drag and the offers.
    layout.offer(:test_box, 0, 0, 10, 10)
    frame(false, [["ui.layout", { "dragging" => true }]])
    raise RGSSReset
  end
  begin
    SceneManager.run
  rescue RGSSReset
    nil
  end
  $scenes = lambda do
    ticks.clear
    frame
    check("F12 drops the drag and the boxes offered", [layout.arranging?, Mod_Framework::UI.arranging?, ticks.last["layout"]], [false, false, nil])
  end
  SceneManager.run
end

# A mod's leader hud that grows in steps: it reads its own size, which C# snaps to its steps; and
# its bar docked at its own size, which the player may move to any edge.
SIZED_HUD = <<-RUBY
  module Camp_Sized
    UI = Mod_Framework::UI

    def self.place(id)
      UI.place(id)
    end

    class Bar < UI::Component
      def render
        hud dock: :bottom, edges: [:top, :bottom, :left, :right], id: :camp_bar, width: 300, hide_while: -> { $bar_hidden },
            sizes: ->(edge) { [:left, :right].include?(edge) ? [[66, 300]] : [[300, 32], [66, 300]] } do
          text "Map  Notes"
        end
      end
    end

    class Leader < UI::Component
      state :turn, 0

      def render
        $sized_renders << own_size
        hud anchor: :top_left, id: :camp_leader, resizable: :width, sizes: -> { $leader_steps }, on_resize: ->(size) { $resized << size } do
          text own_size && own_size[0] >= 240 ? "Luka  Lv 30  HP 900 / 900" : "Luka"
        end
      end
    end
  end
RUBY

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  sizes = []
  fake.answer("ui.layout.sizes") { |request| sizes << request; nil }
  boot_tree(fake) do
    ui = Mod_Framework::UI
    load_mod("Patch/Camp_Sized.rb", SIZED_HUD)
    $sized_renders = []
    $resized = []
    $leader_steps = [170, 204, 240]
    shown = lambda { Graphics.update; Input.update; Graphics.update }

    # Shown, it renders without a size, then once more as it takes its first place, which its
    # on_resize hears; its steps went to C# as it opened, plain widths with the height free.
    ui.show(Camp_Sized::Leader)
    shown.call
    leader = ui::Engine::Layer.tops.last
    first = leader.root.engine.rect
    check("the renders as it shows: without a size, then at its first place", $sized_renders, [nil, [first.width, first.height]])
    check("on_resize hears its first size", $resized, [[first.width, first.height]])
    check("its steps go to C# as it opens", sizes, [["Camp_Sized/camp_leader", { "" => [[170, 0, nil], [204, 0, nil], [240, 0, nil]] }]])

    # The player's drag snaps it to 240 wide: it renders once at that size and shows its long
    # line; a move alone renders nothing.
    $sized_renders.clear
    tree.rects[leader.root.engine.node] = [8, 8, 240, 60]
    shown.call
    shown.call
    check("the renders once it snapped to 240 wide", $sized_renders, [[240, 60]])
    check("the line it shows at 240 wide, cut to its row", leader.root.engine.base_surface.bitmap.texts.map { |text| text[2] }, ["Luka  Lv..."])
    tree.rects[leader.root.engine.node] = [20, 8, 240, 60]
    shown.call
    check("the renders after a move alone", $sized_renders, [[240, 60]])
    check("on_resize after the snap and the move", $resized.last(2), [[first.width, first.height], [240, 60]])

    # A list the lambda answers anew goes to C# at its next render; an unchanged one does not.
    $leader_steps = [170, 204]
    leader.mount.component.turn = 1
    shown.call
    leader.mount.component.turn = 2
    shown.call
    check("the steps handed to C# after the list changed, once", sizes.drop(1), [["Camp_Sized/camp_leader", { "" => [[170, 0, nil], [204, 0, nil]] }]])

    # The bar tells its mod where it lies and its edge; C# moving it to the left edge tells the
    # new edge; hidden it keeps its place, not shown; another mod learns nothing of it.
    check("the bar's place before it shows", Camp_Sized.place(:camp_bar), nil)
    check("the room the docks leave before C# tells one", ui.free_rect, [0, 0, 640, 480])
    handle = ui.show(Camp_Sized::Bar)
    shown.call
    bar = ui::Engine::Layer.tops.last.root.engine
    check("the bar docked along the bottom at its own length, its edges in C#'s tree, with no least size below its sizes",
          tree.nodes[bar.node][:props].values_at("edge", "edges", "min"), ["bottom", %w[top bottom left right], nil])
    tree.rects[bar.node] = [170, 448, 300, 32]
    shown.call
    check("the bar's place at the bottom", Camp_Sized.place(:camp_bar), [170, 448, 300, 32, :bottom, true])
    tree.rects[bar.node] = [0, 90, 66, 300]
    fake.post("ui.layout", "edges" => { "Camp_Sized/camp_bar" => "left" })
    shown.call
    check("the bar's place once moved to the left edge, as its handle tells it too", [Camp_Sized.place(:camp_bar), handle.place], [[0, 90, 66, 300, :left, true]] * 2)
    tree.post("free", [66, 0, 574, 480])
    shown.call
    check("the room the docks leave beside the bar at the left", ui.free_rect, [66, 0, 574, 480])

    # A window of a mod opens by default beside the bar; the room is narrower than its least width,
    # so it keeps that width, centered in the room; a smaller least size fills the room.
    check("a window's default place beside the bar at the left, at its least width", ui.default_place,
          { :at => [73, 32], :width => 560, :height => 404, :min_size => [560, 232] })
    check("a window's default place with a smaller least size fills the room beside the bar", ui.default_place(:min_size => [400, 232]),
          { :at => [74, 32], :width => 526, :height => 404, :min_size => [400, 232] })

    # At 640 x 480 the framework draws at a share below 1, its screen 709 x 532, and the game's
    # windows at its scale in the middle 640. A mod puts the game's message on the bottom of the
    # room above a bar docked at the bottom, in the places game_room tells, and the name box above
    # it: the message draws flush on the bar and the name box stays joined to it. The map runs as the
    # game's screen at the game's share of 1.
    layer = Mod_Framework::Screen::Layer
    layer.instance_variable_set(:@share, 0.9023)
    layer.instance_variable_set(:@screen_share, 1)
    tree.post("free", [0, 0, 709, 500])
    shown.call
    room = ui.game_room
    window = Struct.new(:x, :y, :width, :height, :viewport)
    message = window.new(room[0] + (room[2] - 640) / 2, room[1] + room[3] - 120, 640, 120, nil)
    name = window.new(message.x, message.y - 48, 120, 48, nil)
    placement = ui::Engine::Placement
    drawn = [message, name].map { |each| placement.shift_in_screen(each, message, nil, each.y)[1] + each.y }
    check("the room above the bar in the game's windows' places, the message drawn on the bar's top, the name box on the message's " \
          "[room, message top and bottom, name box bottom]", [room, drawn[0], drawn[0] + 120, drawn[1] + 48], [[-34, 0, 709, 451], 380, 500, 380])

    # The player moves the message's box with Alt: for a box at the top, in the middle, low and
    # flush on the bar, the place the game's screen gives the window lays the box where it went, in
    # one step.
    landed = [0, 200, 330, 380].map do |top|
      message.x, message.y = placement.game_window_place(message, 34, top)
      [message.x + placement.shift_in_screen(message, message, nil, message.y)[0], message.y + placement.shift_in_screen(message, message, nil, message.y)[1]]
    end
    check("a box the player moves lands where it went, its left the band's [left and top at the top, the middle, low, on the bar]",
          landed, [[34, 0], [34, 200], [34, 330], [34, 380]])

    # Below Large the game's screens open at the framework's own share, so the game's windows lie in
    # its screen of 853 x 640 at a share of 0.75: the room is the framework's own, and the message a
    # mod centers in it stands on the bar, its name box joined to it.
    layer.instance_variable_set(:@share, 0.75)
    layer.instance_variable_set(:@screen_share, 0.75)
    tree.post("free", [0, 0, 853, 608])
    shown.call
    room = ui.game_room
    screen_window = Struct.new(:x, :y, :width, :height, :viewport, :mf_share) { def mf_ui?; true; end }
    message = screen_window.new(room[0] + (room[2] - 640) / 2, room[1] + room[3] - 120, 640, 120, nil, 0.75)
    name = screen_window.new(message.x, message.y - 48, 120, 48, nil, 0.75)
    drawn = [message, name].map { |each| placement.shift_in_screen(each, message, nil, each.y)[1] + each.y }
    check("at a share of 0.75 the room above the bar is the framework's screen above it, the message centered in it on the bar's " \
          "top, the name box on the message's [room, message left, message top and bottom, name box bottom]",
          [room, message.x, drawn[0], drawn[0] + 120, drawn[1] + 48], [[0, 0, 853, 608], 106, 488, 608, 488])
    layer.instance_variable_set(:@screen_share, nil)
    layer.instance_variable_set(:@share, 1)

    # A mod's hud at the top left, such as a leader's HUD, lies under the game's message and its name
    # box the framework draws, as under the game's own windows, even with a z: of its own.
    check("a mod's hud at z: 0 and at z: 50 lies under the view of a game window",
          [0, 50].map { |z| placement.depth(:hud, :z => z) < placement.depth(:hud, :at => :game_window) }, [true, true])
    $bar_hidden = true
    shown.call
    check("the bar's place while it hides, as its handle tells it too", [Camp_Sized.place(:camp_bar), handle.place], [[0, 90, 66, 300, :left, false]] * 2)
    load_mod("Patch/Other_Mod.rb", "module Other_Mod; def self.bar; Mod_Framework::UI.place(:camp_bar); end; end")
    check("the bar's place asked by another mod", Other_Mod.bar, nil)
    handle.hide(:at_once => true)
    shown.call
    closed = [handle.shown?, Camp_Sized.place(:camp_bar), handle.place]
    $bar_hidden = false
    again = ui.show(Camp_Sized::Bar)
    shown.call
    check("closed, the handle tells where the bar lay last; shown anew, both handles tell where it lies",
          [closed, again.place == Camp_Sized.place(:camp_bar), again.place[5], handle.place == again.place],
          [[false, [0, 90, 66, 300, :left, false], [0, 90, 66, 300, :left, false]], true, true, true])
  end
end
