#----------------------------------------------------------------
#  layer_shadow_test.rb
#
#  Changelog:
#      Paulinchen  2026-11-15: Checked that the items a menu opens cast their shadow above the parts of that menu
#                            - Checked that a hud casts its shadow again after its strips were freed outside the framework
#                            - Checked that a popover of a window pinned to Legacy casts no shadow and takes Legacy's colors
#                            - Created
#
#----------------------------------------------------------------

# Covers the shadows of the UI layer's roots (Theme gaps section 5) in a booted game against
# FakeTree and C#'s theme topics as a stand-in answers them for Monarch and Legacy: an inn's window
# casts its shadow down and right of it as it shows whole, the items a menu of it opens one above
# that menu's parts, a popover over it a deeper one above the window's parts, a question the
# deepest, a framed hud a window's shadow that fades with it, a hud without a frame and one with a
# background of its own none, Legacy none at all, a closed window frees its strips, and a popover
# of a window pinned to Legacy draws in Legacy.

require_relative "layer_support"

INN = <<-RUBY
  module Camp_Inn
    UI = Mod_Framework::UI

    class Inn < UI::Component
      state :asking, false

      def render
        window "Inn", id: :inn, shown_in: [Scene_Map] do
          text "A bed for the night"
          button "Rest", id: :inn_rest, on_click: -> { self.asking = true }
          menu "More", id: :inn_more, items: ["Wait", { text: "Trade", items: ["Gold"] }]
          popover target: "#inn_rest", side: :right, bind: :asking do
            text "50 G"
          end
        end
      end
    end

    class Cellar < UI::Component
      state :asking, false

      def render
        window "Cellar", id: :cellar, theme: "Legacy", shown_in: [Scene_Map] do
          button "Taste", id: :cellar_taste, on_click: -> { self.asking = true }
          popover target: "#cellar_taste", side: :right, bind: :asking do
            text "Old wine"
          end
        end
      end
    end

    class Day < UI::Component
      def render
        hud anchor: :top_left, id: :inn_day, hide_while: -> { $inn_quiet } do
          text "Day 3"
        end
      end
    end

    class Gold < UI::Component
      def render
        hud anchor: :top_left, id: :inn_gold, frame: false do
          text "120 G"
        end
      end
    end

    class Purse < UI::Component
      def render
        hud anchor: :top_right, id: :inn_purse, background: "#203040" do
          text "Purse"
        end
      end
    end
  end
RUBY

# Adds C#'s theme topics with the built-in Monarch and Legacy, each with the colors and the shadow
# depths the framework ships it with.
#
# @param fake [FakeBridge] The DLL's side.
# @return [FakeBridge] The same.
def shadow_looks(fake)
  fake.answer("ui.theme.preset") { |_request| nil }
  fake.answer("ui.theme.names") { |_request| [["Monarch", "Legacy"], []] }
  fake.answer("ui.theme.pick") { |name| [name == "Legacy" ? "Legacy" : "Monarch", nil] }
  fake.answer("ui.theme.look") { |_request| nil }
  fake.answer("ui.theme.resolve") do |name|
    built_ins = Mod_Framework::UI::Engine::Theme::BUILT_INS
    entry = built_ins.find { |each| each["name"] == name }
    built_ins.first.merge("name" => name, "elevation" => entry["elevation"], "palette" => built_ins.first["palette"].merge(entry["palette"]))
  end
  fake
end

# Tells the strips of a root's shadow as their sprites show them.
#
# @param root [Mod_Framework::UI::Engine::Root] The root.
# @return [Array<Sprite>] The sprites, none without a shadow.
def strips_of(root)
  shadow = root.instance_variable_get(:@shadow)
  shadow ? shadow.instance_variable_get(:@surfaces).map { |surface| surface.instance_variable_get(:@sprite) } : []
end

# Tells the rectangles a root's shadow covers on the screen.
#
# @param root [Mod_Framework::UI::Engine::Root] The root.
# @return [Array<Array<Integer>>] Each strip's left, top, width and height, sorted.
def shadow_rects(root)
  strips_of(root).map { |sprite| [sprite.x, sprite.y, sprite.bitmap.width, sprite.bitmap.height] }.sort
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(shadow_looks(tree_dll(tree))) do
    ui = Mod_Framework::UI
    engine = ui::Engine
    Object.class_eval("class Scene_Map < Scene_Base; end")
    load_mod("Patch/Camp_Inn.rb", INN)
    $scene_now = Scene_Map.new
    engine::Theme.apply("Monarch", "a test")
    frame

    # The inn's window casts its shadow once it shows whole: 1 pixel right of it and below it,
    # right under its window, at a third black.
    ui.open(Camp_Inn::Inn)
    frame
    inn = engine::Tree.roots.find { |root| root.id == :inn }
    tree.rects[inn.node] = [100, 80, 240, 160]
    frame
    window = inn.base_surface.frame
    check("the window's shadow waits while the window opens", strips_of(inn).map(&:visible).uniq, [false])
    8.times { frame }
    check("the window's shadow 1 pixel right of it and below it", shadow_rects(inn), [[101, 240, 240, 1], [340, 81, 1, 159]])
    check("the shadow shows right under the window, at a third black",
          [strips_of(inn).map(&:visible).uniq, strips_of(inn).map(&:z).uniq, strips_of(inn).first.bitmap.fills.first[4]], [[true], [window.z - 1], [0, 0, 0, 80]])

    # The items Trade opens beside the window's menu cast their shadow above that menu's parts.
    more = inn.find(:inn_more)
    tree.rects[more.node] = [110, 120, 60, 20]
    frame
    tell(tree, [[more.node, "click"]])
    first = engine::Tree.roots.last
    list = first.children.find { |child| child.is_a?(engine::List) }
    tree.rects[first.node] = [110, 140, first.width, 72]
    tree.rects[list.node] = [122, 152, first.width - 24, 48]
    frame
    tell(tree, [[list.node, "change", 1], [list.node, "submit", 1]])
    trade = engine::Tree.roots.last
    tree.rects[trade.node] = [110 + first.width, 164, 60, 40]
    8.times { frame }
    check("the shadow of the items Trade opens lies above the parts of the menu it opens from", strips_of(trade).first.z > first.send(:depth_now) + 1, true)
    [trade, first].each(&:close)
    8.times { frame }

    # A popover over the window casts 2 pixels, above every part of the window.
    tell(tree, [[inn.find(:inn_rest).node, "click"]])
    frame
    popover = engine::Tree.roots.find { |root| root.respond_to?(:beside_side) && !root.equal?(inn) && root.open? }
    tree.rects[popover.node] = [344, 120, 80, 40]
    2.times { frame }
    check("the popover's shadow 2 pixels right of it and below it", shadow_rects(popover), [[346, 160, 80, 2], [424, 122, 2, 38]])
    check("the popover's shadow lies above the window's parts", strips_of(popover).first.z > inn.send(:depth_now) + 1, true)

    # A question over both casts 4.
    ui.confirm("Rest for 50 G?") { |_yes| }
    frame
    question = engine::Tree.roots.find { |root| root.id == :confirm_box }
    tree.rects[question.node] = [200, 200, 240, 80]
    8.times { frame }
    check("the question's shadow 4 pixels right of it and below it", shadow_rects(question), [[204, 280, 240, 4], [440, 204, 4, 76]])

    # A framed hud casts a window's shadow and fades with it as it hides; one without a frame casts
    # none, nor one with a background of its own.
    ui.show(Camp_Inn::Day)
    ui.show(Camp_Inn::Gold)
    ui.show(Camp_Inn::Purse)
    frame
    day = engine::Tree.roots.find { |root| root.id == :inn_day }
    tree.rects[day.node] = [8, 8, 120, 32]
    15.times { frame }
    check("the framed hud's shadow 1 pixel right of it and below it", shadow_rects(day), [[9, 40, 120, 1], [128, 9, 1, 31]])
    huds = engine::Tree.roots.select { |root| [:inn_gold, :inn_purse].include?(root.id) }
    check("no shadow under a hud without a frame or with a background of its own", huds.map { |root| strips_of(root).size }, [0, 0])
    $inn_quiet = true
    3.times { frame }
    plate = day.base_surface.instance_variable_get(:@sprite)
    check("the shadow fades with its hud [the strips as opaque as the hud, the hud halfway]",
          [strips_of(day).map(&:opacity).uniq == [plate.opacity], plate.opacity > 0 && plate.opacity < 255], [true, true])

    # Strips freed outside the framework, as at an F12 reset, neither stop the hud from hiding nor
    # from casting its shadow again once it comes back.
    strips_of(day).each(&:dispose)
    20.times { frame }
    $inn_quiet = false
    15.times { frame }
    check("the framed hud's shadow on new strips after its strips were freed outside the framework [freed, rects]",
          [strips_of(day).map(&:disposed?).uniq, shadow_rects(day)], [[false], [[9, 40, 120, 1], [128, 9, 1, 31]]])

    # Legacy casts no shadows; back in Monarch, closing the window frees its strips and their
    # pictures.
    engine::Theme.apply("Legacy", "a test")
    frame
    check("no shadow in Legacy on the open window, popover and question [open, strips]", [inn, popover, question].map { |root| [root.open?, strips_of(root).size] },
          [[true, 0], [true, 0], [true, 0]])
    engine::Theme.apply("Monarch", "a test")
    frame
    sprites = strips_of(inn)
    question.close
    inn.close
    20.times { frame }
    check("the window's strips and their pictures freed once it closed", sprites.map { |sprite| [sprite.disposed?, sprite.bitmap.disposed?] }.uniq, [[true, true]])

    # A popover of a window a mod pinned to Legacy draws in Legacy while the player keeps Monarch:
    # no shadow, and Legacy's see-through black back.
    ui.open(Camp_Inn::Cellar)
    frame
    cellar = engine::Tree.roots.find { |root| root.id == :cellar }
    tree.rects[cellar.node] = [100, 80, 240, 160]
    8.times { frame }
    before = engine::Tree.roots.select(&:open?)
    tell(tree, [[cellar.find(:cellar_taste).node, "click"]])
    frame
    wine = (engine::Tree.roots.select(&:open?) - before).first
    tree.rects[wine.node] = [344, 120, 80, 40]
    2.times { frame }
    back = wine.palette.named(:back)
    check("a popover of a window pinned to Legacy casts no shadow and takes Legacy's back [strips, back]",
          [strips_of(wine).size, [back.red, back.green, back.blue, back.alpha].map(&:to_i)], [0, [0, 0, 0, 170]])
  end
end
