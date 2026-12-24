#----------------------------------------------------------------
#  library_screens_test.rb
#
#  Changelog:
#      Paulinchen  2026-11-20: Covered the Library and Scene Recollection in the screen frame, the game's class names patched by the framework's rows
#      Paulinchen  2026-11-19: Covered the page line counting the pages right after opening and a notch letting go once the list loses the cursor
#                            - Created
#
#----------------------------------------------------------------

# Covers the Library and Scene Recollection in the screen frame with the framework's rows (game_screens.rbx), a part's press:, key_help
# game_window: and the clicks on a scene click_scene names in a booted game against FakeTree: the
# Library opens as one window titled Library, its key help the game's line at its foot split into its
# entries, the art behind its page cut at the page's foot; a click on its page turns to the next page
# and a notch of the wheel over it scrolls the details a line, while its list has the cursor, and
# nothing while it has not, the rest of a notch let go once the list loses the cursor or the scene
# ends; Scene Recollection's page line is as wide as what it draws and counts the pages of the rows
# the names show right after opening, a notch of the wheel over the names turns a page each way,
# none while the box of a name has the cursor; a click on a CG viewer presses confirm, a right click
# cancel.

require_relative "scene_views_support"

# The tick's bits of the right button held and gone down.
RIGHT_CLICK = 2 | 8

# Defines the game's Library, Scene Recollection and CG viewer as far as the framework reaches into
# them: the Library's head and key line, its list, which reads Right, D and S itself, and its page,
# which never takes the cursor; Scene Recollection's names, which page by Q and W and are as high as
# the game's screen of 528 lets them be, its page line, which the names tell their page and pages,
# drawn from the screen's middle, and its box, as wide as it reckons; the CG viewer, which reads
# confirm and cancel itself.
def define_library_scenes
  Object.class_eval <<-RUBY
    module LibraryH; end
    class Window_Vertical_Command < Window_Command; end
    class Window_Base
      def show; self.visible = true; self; end
      def hide; self.visible = false; self; end
    end
    class Window_LibraryLine < Window_Base
      def initialize(y, width, text); super(0, y, width, 48); create_contents; set_text(text); end
      def set_text(text); @text = text; contents.clear; draw_text(0, 0, width - 24, 24, text); end
    end
    class Window_Library_RightMain < Window_Selectable
      attr_reader :page, :scrolled
      def initialize; super(250, 0, 390, 432); @page = 0; @scrolled = 0; create_contents; draw_art; end
      def draw_art; contents.stretch_blt(Rect.new(0, 208, 366, 400), Bitmap.new(183, 200), Rect.new(0, 0, 183, 200), 128); end
      def next_page; @page = (@page + 1) % 3; end
      def scroll_down; @scrolled += 6; end
    end
    class Window_Library_MainCommand < Window_Command
      def initialize; super(0, 72); end
      def window_width; 250; end
      def make_command_list; add_command("Slime Girl", :select); add_command("Mimizu Girl", :select); end
      def process_handling
        return unless open? && active
        return call_handler(:input_right) if Input.trigger?(:RIGHT)
        return call_handler(:scrolldown) if Input.press?(:Z)
        super
      end
    end
    class Scene_Library < Scene_MenuBase
      def start
        super
        @header_nav_window = Window_LibraryLine.new(0, 250, "Monster Book")
        @footer_help_window = Window_LibraryLine.new(432, 640, "↑/↓:Select　←/→:Page　Q/W:Jump")
        @main_contents_window = Window_Library_RightMain.new
        @main_command_window = Window_Library_MainCommand.new
        @main_command_window.set_handler(:input_right, lambda { @main_contents_window.next_page })
        @main_command_window.set_handler(:scrolldown, lambda { @main_contents_window.scroll_down })
      end
    end
    class LibraryH::Window_MainCommand < Window_Vertical_Command
      attr_reader :page
      def initialize; @page = 0; super(0, 0); end
      def window_width; 640; end
      def window_height; 472; end
      def make_command_list; 34.times { |number| add_command("Name \#{number + 1}", :ok) }; end
      def update_help; @help_window.page_index = index / page_row_max + 1; @help_window.page_max = item_max / page_row_max + 1; end
      def process_cursor_move
        return unless active
        @page += 1 if Input.trigger?(:R)
        @page -= 1 if Input.trigger?(:L) && @page > 0
      end
    end
    class Window_PageLine < Window_Base
      attr_reader :page_index, :page_max
      def initialize; super(0, 472, 640, 56); create_contents; end
      def page_index=(page); @page_index = page; refresh; end
      def page_max=(page_max); @page_max = page_max; refresh; end
      def refresh
        contents.clear
        return unless @page_index && @page_max
        rect = Rect.new(Graphics.width / 2 - 50, 4, 100, 24)
        contents.draw_text(rect.x, rect.y, rect.width, rect.height, "←")
        contents.draw_text(rect.x, rect.y, rect.width, rect.height, "\#{@page_index}/\#{@page_max}", 1)
        contents.draw_text(rect.x, rect.y, rect.width, rect.height, "→", 2)
      end
    end
    class LibraryH::Window_SubCommand < Window_Command
      def initialize; super(0, 0); hide; deactivate; end
      def window_width; 360; end
      def make_command_list; add_command("View CG", :cg); add_command("Request 1", :scene); end
      def refresh; super; self.width = window_width; end
    end
    class Scene_Library_H < Scene_MenuBase
      def start
        super
        @main_command_window = LibraryH::Window_MainCommand.new
        @page_window = Window_PageLine.new
        @main_command_window.help_window = @page_window
        @sub_command_window = LibraryH::Window_SubCommand.new
      end
    end
    class Scene_CGViewer < Scene_Base
      def update; $viewer << :next if Input.trigger?(:C); $viewer << :close if Input.trigger?(:B); end
    end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }, :plugins => lambda { define_item_scene; define_library_scenes }) do
    ui = Mod_Framework::UI
    # The game defines its scenes before the framework loads; here the stand-ins come after it.
    Mod_Framework::GameScreens.install
    scale_layer_runs
    frame

    # The Library: one window, its key help the game's line at its foot.
    SceneManager.snapshot_for_background
    scene = start_scene(Scene_Library)
    3.times { frame }
    view = ui::Engine::Layer.tops.last
    window = view.root.engine
    footer = scene.instance_variable_get(:@footer_help_window)
    keys = window.find(:mf_library_keys)
    check("the Library opens as one window titled Library, its key help the game's line at its foot split into its entries, the game's line drawing nothing " \
          "[id, title, the entries' keys and texts, hidden]",
          [view.id, window.title, keys.entries.map { |entry| [entry[:key], entry[:text]] }, ui::Engine::GameWindows::Hidden.hidden?(footer)],
          ["mf_library_screen", "Library", [["↑/↓", "Select"], ["←/→", "Page"], ["Q/W", "Jump"]], true])

    # The art the game draws behind the page, standing past its foot, shows cut there.
    tree.rects[window.find(:mf_window_library_right_main).node] = [260, 20, 366, 408]
    3.times { frame }
    art = window.surface.bitmap.copies.select { |_x, _y, picture| [picture.width, picture.height] == [183, 200] }
    check("the art the game draws on the page past its foot shows, cut at the page's foot [copies of the art]", art.size, 1)

    # A click on the page turns to the next page, a notch of the wheel toward the player over it
    # scrolls the details a line, while the list has the cursor.
    entries = scene.instance_variable_get(:@main_command_window)
    page = scene.instance_variable_get(:@main_contents_window)
    tree.post("over", window.node)
    frame
    mouse_frame(entries, [440, 200], LEFT_CLICK)
    turned = page.page
    $wheel = -1
    mouse_frame(entries, [440, 200])
    3.times { mouse_frame(entries, [440, 200]) }
    $wheel = 1
    mouse_frame(entries, [60, 200])
    check("a click on the page turns to the next page and a notch of the wheel toward the player over it scrolls the details a line, none beside it, logged once each " \
          "[page, scrolled, logged]", [turned, page.scrolled, $logged.grep(/the pointer on mf_window_library_right_main of Scene_Library presses/).size], [1, 24, 2])
    entries.deactivate
    mouse_frame(entries, [440, 200], LEFT_CLICK)
    check("a click on the page turns no page while the list lacks the cursor", page.page, 1)

    # The rest of a notch reaches nothing once the list loses the cursor, as to the Combat
    # Replayer's box, or the scene ends.
    entries.activate
    $wheel = -1
    mouse_frame(entries, [440, 200])
    entries.deactivate
    frame
    lost = Input.press?(:Z)
    entries.activate
    $wheel = -1
    mouse_frame(entries, [440, 200])
    tree.post("over", nil)
    scene.terminate
    frame
    check("the rest of a notch held reaches nothing once the list loses the cursor or the scene ends, logged [held, held after the end, logged]",
          [lost, Input.press?(:Z), $logged.grep(/the wheel on mf_window_library_right_main stopped holding Z/).size], [false, false, 2])
    3.times { frame }

    # Scene Recollection: the page line as wide as what it draws, counting the pages of the rows the
    # names show from the start; a notch of the wheel over the names
    # turns a page each way, none while the box has the cursor; the box keeps the game's width.
    SceneManager.snapshot_for_background
    scene = start_scene(Scene_Library_H)
    3.times { frame }
    window = ui::Engine::Layer.tops.last.root.engine
    names = scene.instance_variable_get(:@main_command_window)
    page_line = scene.instance_variable_get(:@page_window)
    check("Scene Recollection opens titled as the title's command, its page line as wide as the arrows and the page the game draws, " \
          "counting the pages of the rows the names show [title, page line, page, pages]",
          [window.title, window.find(:mf_recollection_page).measure[0], page_line.page_index, page_line.page_max], ["Scene Recollection", 100, 1, 2])
    tree.rects[window.find(:mf_library_h_window_main_command).node] = [12, 40, 616, 400]
    tree.post("over", window.node)
    frame
    $wheel = -1
    mouse_frame(names, [300, 200])
    $wheel = -1
    mouse_frame(names, [300, 200])
    $wheel = 1
    mouse_frame(names, [300, 200])
    paged = names.page
    box = scene.instance_variable_get(:@sub_command_window)
    names.deactivate
    box.show.activate
    3.times { frame }
    $wheel = -1
    mouse_frame(names, [300, 200])
    check("a notch of the wheel over the names turns a page, toward the player the next, away the one before; none while the box has the cursor [page, page with the box]",
          [paged, names.page], [1, 1])
    tree.post("over", nil)
    scene.terminate
    3.times { frame }

    # A CG viewer reads confirm and cancel itself: a click presses confirm, a right click cancel.
    $viewer = []
    $scene_now = Scene_CGViewer.new
    mouse_frame($scene_now, [320, 240], LEFT_CLICK)
    mouse_frame($scene_now, [320, 240], RIGHT_CLICK)
    # The log reaches the DLL with the next frame.
    frame
    check("on a CG viewer a click shows the next picture and a right click closes, each logged [viewer, logged]",
          [$viewer, $logged.grep(/scene click: (left at \(320, 240\) pressed C|right at \(320, 240\) pressed B)/).size], [[:next, :close], 2])
  end
end
