#----------------------------------------------------------------
#  party_screens_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Checked that a list the game gets back as the Party Formation opens is drawn on its own contents
#                            - Checked that the question of the Party Formation and of Load Ability Set shows its text, its Yes and its No
#                            - Checked that a component a mod redraws the Party Formation with draws it only while its gate holds, a menu
#                              beside a row of its list opening where the list is drawn
#                            - Checked that the detail pane a mod replaces under a gate lies in the screen frame while the gate does not hold
#      Paulinchen  2026-12-02: Checked that Job Change going to its jobs is laid out only once each window has its place
#                            - Checked that the key help of Job Change lies over the corner of its panes
#                            - Checked that the key help of the Party Formation lies in a row of its own under the detail pane
#                            - Checked that Skill Erase shows the rows decided for its skills and abilities
#                            - Checked that the game window of Job Change's box stays hidden as the box opens over the characters
#      Paulinchen  2026-11-20: Covered Party Formation in the screen frame
#      Paulinchen  2026-11-18: Covered the game's drawing kept for a placed party list from before the scene makes its windows
#                            - Ran the scale layer, which the windows taller than 640x480 need
#                            - Created
#
#----------------------------------------------------------------

# Covers Party Formation in the screen frame (layer_scene_views.rbx) and Job Change's result line
# (game_screens.rbx) in a booted game against FakeTree: the Party Formation drawn as one window, and
# the game's own screen kept where a mod places its party list, as MGQ Online's party view does,
# decided before the scene makes its windows, so none of them is recorded; its detail pane, which a
# mod replaces under a gate, in that window while the gate does not hold, else the mod's, and the
# whole screen through a component a mod redraws it with under a gate, as MGQ Online's party view
# does; Job Change's box over the
# characters, its game window hidden as it first opens, and its jobs in place of the characters,
# laid out only once each window has its place; Skill Erase's lists at their decided rows; the game's question box,
# whose text and answers two windows inside it draw, whole the first time it shows;
# and Job Change's result
# line, which reads only confirm, closed with cancel through UI.patch set cancel: :ok.

require_relative "scene_views_support"

# Defines the game's Party Formation as far as the framework reaches into it: the party list at the
# left, twelve places of more members, the sort line over the companions at the right and the
# detail pane under them; Job Change's characters over its detail pane with the Information box over
# its corner and the box confirm on a character opens over them, and the jobs Change Job in the box
# shows in their place; Skill Erase's skills and abilities, nine and ten rows high; and the
# result line of a job change, which reads confirm alone.
def define_party_scenes
  Object.class_eval <<-RUBY
    module Foo; module PTEdit; end; module JobChange; end; end
    class Foo::PTEdit::Window_SortEval < Window_Base
      def initialize; super(180, 0, 460, 36); create_contents; draw_text(0, 0, 436, 24, "ID Order"); end
    end
    class Foo::PTEdit::Window_PartyMember < Window_Command
      def initialize; super(0, 0); end
      def window_width; 180; end
      def window_height; 312; end
      def make_command_list; %w[Luka Alice Tamamo Erubetie Granberia Alma Sylph Gnome Undine Salamander Nero Rami Rumi].each { |name| add_command(name, :ok) }; end
    end
    class Foo::PTEdit::Window_WaitMember < Window_Command
      def initialize; super(180, 36); end
      def window_width; 460; end
      def window_height; 324; end
      def make_command_list; add_command("Luka", :ok, false); add_command("Lime", :ok); end
    end
    class Foo::PTEdit::Window_ActorStatus < Window_Base
      def initialize; super(0, 360, 640, 120); create_contents; draw_text(100, 0, 170, 24, "Luka"); end
    end
    class Window_TitleSelectable < Window_Base
      def initialize(window)
        @contents_window = window
        @title = ""
        @title_window = Window_Base.new(0, 0, 1, 1)
        super(0, 0, 1, 1)
        [@title_window, @contents_window].each { |each| each.opacity = 0; each.visible = false; each.deactivate }
        self.visible = false
      end
      def refresh
        @contents_window.refresh
        self.x, self.y, self.width, self.height = 220, 200, 200, 120
        self.contents ||= Bitmap.new(1, 1)
        @title_window.x, @title_window.y, @title_window.width, @title_window.height = 220, 200, 200, 48
        @title_window.create_contents
        @title_window.draw_text(0, 0, 176, 24, @title.sub("%s", @name.to_s))
        @contents_window.x, @contents_window.y = 220, 230
      end
      def set_title(title); @title = title; refresh; end
      def set_name(name); @name = name; refresh; end
      def show; [self, @title_window, @contents_window].each { |each| each.visible = true }; self; end
      def activate; @contents_window.activate; self; end
      def select(index); @contents_window.select(index); end
    end
    class Window_PopupConfirmInner < Window_Command
      def initialize; super(0, 0); end
      def make_command_list; add_command("Yes", :ok); add_command("No", :cancel); end
    end
    class Window_PopupConfirm < Window_TitleSelectable
      def initialize; super(Window_PopupConfirmInner.new); self.z = 200; end
    end
    class Scene_LoadAbilities < Scene_MenuBase
      def start
        super
        @popup_confirm_window = Window_PopupConfirm.new
        @popup_confirm_window.set_title("Load anyway?")
        @slot_window = Foo::PTEdit::Window_SortEval.new
      end
    end
    class Scene_PartyEdit < Scene_MenuBase
      def start
        super
        @popup_confirm_window = Window_PopupConfirm.new
        @popup_confirm_window.set_title("Go to %s?")
        @sort_eval_window = Foo::PTEdit::Window_SortEval.new
        @party_member_window = Foo::PTEdit::Window_PartyMember.new
        @party_member_window.select(0)
        @party_member_window.activate
        @wait_member_window = Foo::PTEdit::Window_WaitMember.new
        @actor_status_window = Foo::PTEdit::Window_ActorStatus.new
      end
    end
    class Window_PlainCommand < Window_Command
      def initialize; super(0, 0); end
      def make_command_list; %w[Rest Trade Leave].each { |name| add_command(name, :ok) }; end
    end
    class Scene_PlainMenu < Scene_MenuBase
      def start; super; @command_window = Window_PlainCommand.new; end
    end
    class Window_Base
      def show; self.visible = true; self; end
      def hide; self.visible = false; self; end
    end
    class Foo::JobChange::Window_Information < Window_Base
      def initialize; super(520, 440, 120, 40); self.z = 150; create_contents; draw_text(0, 0, 96, 16, "S/D:Sort"); end
    end
    class Foo::JobChange::Window_Actors < Window_Command
      def initialize; super(0, 36); end
      def window_width; 640; end
      def window_height; 324; end
      def col_max; 4; end
      def make_command_list; %w[Luka Alice Tamamo Erubetie Granberia].each { |name| add_command(name, :ok) }; end
    end
    class Foo::JobChange::Window_ActorStatus < Window_Base
      def initialize; super(0, 360, 640, 120); create_contents; draw_text(100, 0, 170, 24, "Luka"); end
    end
    class Foo::JobChange::Window_Popup < Window_Command
      def initialize; super(240, 200); self.z = 500; self.visible = false; deactivate; end
      def make_command_list; add_command("Change Job", :ok); add_command("Change Race", :ok); add_command("Cancel", :cancel); end
    end
    class Foo::JobChange::Window_ClassStatus < Window_Base
      def initialize; super(160, 96, 480, 384); create_contents; 12.times { |line| draw_text(0, line * 24, 400, 24, "Line \#{line}") }; hide; end
    end
    class Foo::JobChange::Window_ClassName < Window_Command
      def initialize; super(0, 96); hide; deactivate; end
      def window_height; 384; end
      def make_command_list; %w[Warrior Monk Mage Thief Hunter].each { |name| add_command(name, :ok) }; end
    end
    class Foo::JobChange::Window_ClassType < Window_Command
      def initialize; super(0, 48); hide; deactivate; end
      def window_width; 640; end
      def window_height; 48; end
      def col_max; 5; end
      def make_command_list; %w[Basic Intermediate Advanced Sealed Forbidden].each { |name| add_command(name, :ok) }; end
    end
    class Scene_JobChange < Scene_MenuBase
      def start
        super
        @information_window = Foo::JobChange::Window_Information.new
        @actor_status_window = Foo::JobChange::Window_ActorStatus.new
        @actors_window = Foo::JobChange::Window_Actors.new
        @popup_window = Foo::JobChange::Window_Popup.new
        @class_status_window = Foo::JobChange::Window_ClassStatus.new
        @class_name_window = Foo::JobChange::Window_ClassName.new
        @class_type_window = Foo::JobChange::Window_ClassType.new
      end
      def process_popup_actor_ok
        [@information_window, @popup_window, @actor_status_window, @actors_window].each { |window| window.hide.deactivate }
        [@class_status_window, @class_type_window, @class_name_window].each { |window| window.show.activate }
      end
    end
    module SkillForget
      class Window_SkillListF < Window_Selectable
        def initialize; super(0, 240, 640, 240); @data = (1..12).map { |number| "Skill \#{number}" }; create_contents; refresh; activate; select(0); end
        def item_max; @data.size; end
        def col_max; 2; end
        def item_width; 300; end
        def draw_item(index); rect = item_rect(index); draw_text(rect.x, rect.y, rect.width, rect.height, @data[index]); end
      end
      class Window_AbilityList < Window_SkillListF
        def initialize; super; move(0, 216, 640, 264); create_contents; refresh; end
      end
      class Scene_ForgetSkill < Scene_MenuBase
        def start; super; @item_window = Window_SkillListF.new; end
      end
      class Scene_ForgetAbility < Scene_MenuBase
        def start; super; @item_window = Window_AbilityList.new; end
      end
    end
    class Foo::JobChange::Window_PopupResult < Window_Base
      def initialize; super(220, 216, 200, 48); create_contents; draw_text(0, 0, 176, 24, "Luka's job is now Warrior!"); end
      def set_ok_handler(handler); @ok_handler = handler; end
      def update; super; return unless active && Input.trigger?(:C); Input.update; @ok_handler.call; end
    end
  RUBY
end

# A mod like MGQ Online's party view: while $framed is true, the Party Formation's party list in a
# box of its own in the middle of the screen.
PARTY_BOX = <<-'RUBY'
  Mod_Framework::UI.patch "Foo::PTEdit::Window_PartyMember" do |list|
    list.set at: [148, 112], width: 344, height: 136 if $framed
  end
RUBY

# A mod like MGQ Online's party view: while $own_pane is true, the Party Formation's detail pane
# drawn by a component.
OWN_PANE = <<-'RUBY'
  module Own_Pane
    class Pane < Mod_Framework::UI::Component
      def render
        hud(at: [0, 360], width: 640, height: 120, id: :own_pane) { text "Own pane" }
      end
    end
  end
  Mod_Framework::UI.replace_window Foo::PTEdit::Window_ActorStatus, Own_Pane::Pane, if: -> { $own_pane }
RUBY

# A mod like MGQ Online's party view: while $own_view is true, the Party Formation drawn through a
# component that holds the game's party list.
OWN_VIEW = <<-'RUBY'
  module Own_View
    class View < Mod_Framework::UI::Component
      def render
        window(nil, id: :own_view, width: 400, height: 300, frame: false) { contents game_window: scene_window(:party_member_window) }
      end
    end
  end
  Mod_Framework::UI.redraw_scene Scene_PartyEdit, Own_View::View, if: -> { $own_view }
RUBY

in_game_folder do
  tree = FakeTree.new
  dll = tree_dll(tree)
  # Notes each arrangement of game places that C# would lay out with a place for other windows than
  # it holds, as a render half done.
  $misplaced = []
  dll.answer("ui.tree.layout") do |changes|
    tree.apply(changes)
    unless changes["lay_out"] == false
      tree.nodes.each_value { |node| $misplaced << node[:props]["game_places"].size - node[:children].size if node[:props]["game_places"] && node[:props]["game_places"].size != node[:children].size }
    end
    tree.report
  end
  boot_tree(dll, :game => lambda { define_game_lists }, :plugins => lambda { define_item_scene; define_party_scenes }) do
    ui = Mod_Framework::UI
    # The game defines its scenes before the framework loads; here the stand-ins come after it.
    Mod_Framework::GameScreens.install
    scale_layer_runs
    load_mod("Patch/Party_Box.rb", PARTY_BOX)
    $own_pane = false
    load_mod("Patch/Own_Pane.rb", OWN_PANE)
    $own_view = false
    load_mod("Patch/Own_View.rb", OWN_VIEW)
    frame

    # The player's own Party Formation: one window over the map, the game's windows drawing nothing.
    $framed = false
    SceneManager.snapshot_for_background
    scene = start_scene(Scene_PartyEdit)
    3.times { frame }
    view = ui::Engine::Layer.tops.last
    window = view.root.engine
    list = scene.instance_variable_get(:@party_member_window)
    tree.rects[window.find(:mf_foo_ptedit_window_party_member).node] = [12, 40, 156, 288]
    tree.rects[window.find(:mf_foo_ptedit_window_wait_member).node] = [172, 72, 448, 252]
    2.times { frame }
    texts = window_texts(window)
    check("the Party Formation opens as one window titled Party Formation, its party list, sort line, companions and detail pane drawn while their own windows draw nothing",
          [view.id, window.title, %w[Luka Rumi Lime ID\ Order].map { |text| texts.include?(text) },
           [list, scene.instance_variable_get(:@actor_status_window)].map { |each| ui::Engine::GameWindows::Hidden.hidden?(each) }],
          ["mf_formation_screen", "Party Formation", [true, false, true, true], [true, true]])
    Sprite_ShowKey.new.set_text(["Shift:Remove", "A:Status", "S:Sort", "D:Warp To"])
    3.times { frame }
    keys = window.find(:mf_formation_keys)
    check("the key help of the Party Formation lies in a row of its own under the detail pane, not over the pane's corner [shown, in the window's own column]",
          [keys.visible?, keys.parent.is_a?(ui::Engine::Window)], [true, true])

    # Warp To opens the question, which draws its text and its answers before it shows; Load Ability
    # Set's question drew them as the scene started.
    box_texts = lambda do |question|
      3.times { frame }
      pane = ui::Engine::GamePanes.pane_of(question)
      tree.rects[pane.node] = [220, 200, 176, 96]
      3.times { frame }
      window_texts(pane.root)
    end
    question = scene.instance_variable_get(:@popup_confirm_window)
    question.refresh
    question.show
    question.activate.set_name("Lime")
    question.select(0)
    asked = box_texts.call(question)
    scene.terminate
    3.times { frame }
    scene = start_scene(Scene_LoadAbilities)
    3.times { frame }
    question = scene.instance_variable_get(:@popup_confirm_window)
    question.show
    loading = box_texts.call(question)
    check("the game's question box shows its question, its Yes and its No the first time it opens, drawn before it shows or as the scene started [the texts missing in each]",
          [["Go to Lime?", "Yes", "No"] - asked, ["Load anyway?", "Yes", "No"] - loading], [[], []])

    # Opened again while the mod's gate holds, the screen is the game's, the detail pane the mod's.
    scene.terminate
    3.times { frame }
    $own_pane = true
    scene = start_scene(Scene_PartyEdit)
    3.times { frame }
    shown = ui::Engine::Layer.tops.reject { |top| top.closed }.select { |top| top.root.engine.visible? }.map { |top| top.id.to_s }
    check("a Party Formation whose detail pane a mod replaces under a gate that holds keeps the game's drawing, the mod's component in the pane's place " \
          "[the framework's window, the component, the game's pane hidden, its party list hidden, that list drawn on its own contents]",
          [shown.include?("mf_formation_screen"), shown.include?("own_pane"),
           *[:@actor_status_window, :@party_member_window].map { |name| ui::Engine::GameWindows::Hidden.hidden?(scene.instance_variable_get(name)) },
           scene.instance_variable_get(:@party_member_window).contents.texts.any? { |_x, _y, text| text == "Luka" }],
          [false, true, true, false, true])
    $own_pane = false
    scene.terminate
    3.times { frame }

    # Opened while the gate of a mod's own view of the screen holds, that view alone draws it.
    $own_view = true
    scene = start_scene(Scene_PartyEdit)
    3.times { frame }
    shown = ui::Engine::Layer.tops.reject { |top| top.closed }.map { |top| top.id.to_s }
    check("a Party Formation a mod redraws under a gate that holds opens through the mod's component in place of the framework's window, the game's list drawn in it",
          [shown.include?("mf_formation_screen"), shown.include?("own_view"), !ui::Engine::GamePanes.pane_of(scene.instance_variable_get(:@party_member_window)).nil?],
          [false, true, true])
    list = scene.instance_variable_get(:@party_member_window)
    pane = ui::Engine::GamePanes.pane_of(list)
    tree.rects[pane.node] = [300, 200, 104, 176]
    3.times { frame }
    menu = ui.menu(["Status", "Effects"], beside: "Foo::PTEdit::Window_PartyMember", row: 1)
    check("a menu beside the second row of the list opens at the right edge of the part that draws the list, level with the row there, not where the game keeps the window",
          [ui::Engine::Tree.roots.last.at, [list.x, list.y]], [[404, 200 + list.item_rect(1).y], [0, 0]])
    menu.close
    $own_view = false
    scene.terminate
    3.times { frame }

    # A screen the framework tunes no frame for, such as the game's Equip screen, redrawn by a mod
    # whose gate does not hold: it stays in the framework's window.
    load_mod("Patch/Own_Equip.rb", "Mod_Framework::UI.redraw_scene Scene_PlainMenu, Own_View::View, if: -> { false }")
    scene = start_scene(Scene_PlainMenu)
    check("a menu screen without a row of the framework's, which a mod redraws under a gate that does not hold, stays in the framework's window",
          ui::Engine::Layer.tops.last.id.to_s, "mf_scene_plain_menu")

    # The frame draws its commands as a list, here with rows 40 high where the game's are 24.
    3.times { frame }
    pane = ui::Engine::GamePanes.pane_of(scene.instance_variable_get(:@command_window))
    tree.rects[pane.node] = [260, 180, 120, 120]
    3.times { frame }
    menu = ui.menu(["Sell", "Buy"], beside: "Window_PlainCommand", row: 1)
    check("a menu beside a command opens level with the command as the frame's list shows it [a list, its place]",
          [pane.is_a?(ui::Engine::List), ui::Engine::Tree.roots.last.at], [true, [380, 180 + pane.line_height]])
    check("the frame's rows are higher than the game's", pane.line_height, 40)
    menu.close
    scene.terminate
    3.times { frame }

    # A mod places the party list in a box of its own: the screen stays the game's from before it
    # makes its windows, none of them recorded, logged once.
    $framed = true
    scene = $scene_now = Scene_PartyEdit.new
    ahead = ui::Engine::SceneViews.drawn?(scene)
    scene.start
    scene.post_start
    3.times { frame }
    list = scene.instance_variable_get(:@party_member_window)
    check("a Party Formation whose party list a mod places keeps the game's drawing, decided before its windows are made: no window of the framework, " \
          "the list where the mod put it, drawing itself and not recorded",
          [ahead, ui::Engine::Layer.tops.any? { |top| !top.closed && top.id.to_s == "mf_formation_screen" }, [list.x, list.y],
           ui::Engine::GameWindows::Hidden.hidden?(list), list.contents.instance_variable_get(:@mf_ops), layer_lines.grep(/keeps the game's drawing.*Window_PartyMember/).size],
          [false, false, [148, 112], false, nil, 1])
    scene.terminate
    $framed = false

    # Confirm on a character of Job Change opens the box over the characters for the first time: the
    # frame draws it in a box of its own, and the game's window stays hidden under it.
    scene = start_scene(Scene_JobChange)
    3.times { frame }
    box = scene.instance_variable_get(:@popup_window)
    box.visible = true
    box.activate
    3.times { frame }
    over = ui::Engine::ScreenFrame.panes(scene, Mod_Framework::GameScreens::SCREENS["Scene_JobChange"]).find { |pane| pane.name == :popup_window }
    check("Job Change's box opened over the characters lies over them in the frame, its game window hidden under the frame's box [over, hidden, drawn by a part]",
          [over.over, ui::Engine::GameWindows::Hidden.hidden?(box), !ui::Engine::GamePanes.pane_of(box).nil?], [true, true, true])
    Sprite_ShowKey.new.set_text("A:Use EXP Items")
    3.times { frame }
    keys = ui::Engine::Layer.tops.last.root.engine.find(:mf_job_change_keys)
    check("Job Change's key help lies over the corner of its panes, as step 3 laid it over the job sheet, taking no row of its own [shown, over the panes]",
          [keys.visible?, !keys.parent.is_a?(ui::Engine::Window)], [true, true])

    # Change Job in the box: the jobs show in place of the characters, the Information box no longer
    # over them, so the frame's windows come in a new order.
    $misplaced = []
    scene.process_popup_actor_ok
    3.times { frame }
    check("Job Change going from its characters to its jobs is laid out only once each window has its place, so the frame takes the height of the jobs alone " \
          "[layouts with places for other windows than the frame holds]", $misplaced, [])
    scene.terminate
    3.times { frame }

    # Skill on a character of Skill Erase, then Ability: the skills show the six rows and the
    # abilities the eight decided for them, not the game's nine and ten.
    shown = [SkillForget::Scene_ForgetSkill, SkillForget::Scene_ForgetAbility].map do |klass|
      erase = start_scene(klass)
      3.times { frame }
      rows = erase.instance_variable_get(:@item_window).page_row_max
      erase.terminate
      3.times { frame }
      rows
    end
    check("Skill Erase shows the rows decided for its skills and its abilities, not the game's [skills, abilities]", shown, [6, 8])

    # Job Change's result line reads confirm alone: cancel closes it as confirm does.
    closed = []
    result = Foo::JobChange::Window_PopupResult.new
    result.set_ok_handler(lambda { closed << :result })
    result.update
    frame([:B])
    result.update
    frame
    check("cancel on Job Change's result line, which reads only confirm, closes it through its confirm handler, logged once",
          [closed, layer_lines.grep(/does what confirm does/).size], [[:result], 1])
  end
end
