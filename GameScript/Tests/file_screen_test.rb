#----------------------------------------------------------------
#  file_screen_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Expected the wheel to scroll the files without the scene's cursor
#                            - Checked that a click on a file far from the cursor takes it in the same frame
#      Paulinchen  2026-12-02: Checked that Gem Equip keeps the room of the sockets of no gear left of the gems
#                            - Covered the Gem screens' sockets as one list, an empty socket window left out
#      Paulinchen  2026-11-20: Covered Save and Autosave Load in the screen frame, the files at the game's size
#      Paulinchen  2026-11-18: Created
#
#----------------------------------------------------------------

# Covers Save, Autosave Load and the Gem screens in the screen frame (layer_scene_views.rbx) with
# the framework's rows (game_screens.rbx) in a booted game against FakeTree: contents game_windows:
# over the game's 99 save files, of which only the three in sight draw, at the game's size, the edge
# of the fourth that the game shows under them left out; the pointer framing a file, the wheel scrolling the
# files without the scene's cursor, which confirm only brings back and a click moves; rows:, which draws the autosave alone over the two empty files the game puts under it; and
# the Gem screens' sockets in sight as one list, though the scene keeps each in a variable of its
# own too, an empty socket window under the gear's last left out.

require_relative "scene_views_support"

# Defines the game's save screens as far as the framework reaches into them: the menu's Save term,
# a file window that draws its name and has its cursor on its name while picked, and the scenes of
# Save and Autosave Load, which lay the files out under a one-line help in a viewport the three
# files do not fill whole, as at UI Size Large, move the cursor with Up and Down and scroll so the
# cursor stays in sight. Autosave Load keeps its cursor on the autosave.
def define_file_scenes
  Object.class_eval <<-RUBY
    module Vocab; def self.save; "Save"; end; def self.continue; "Continue"; end; end
    module SaveData; AutoCommandName = "Load Autosave"; end

    class Window_SaveFile < Window_Base
      attr_reader :file
      def initialize(height, file); super(0, file * height, 640, height); @file = file; create_contents; refresh; end
      def cursor_rect; @cursor_rect ||= CursorRect.new; end
      def selected=(on); on ? cursor_rect.set(Rect.new(164, 0, 60, 24)) : cursor_rect.empty; end
      def refresh; contents.clear; draw_text(164, 0, 200, 24, "File \#{@file + 1}"); end
      def update; end
    end

    class Scene_Save < Scene_MenuBase
      def start
        super
        @help_window = Window_Help.new
        @help_window.height = 48
        @help_window.set_text(help_window_text)
        @savefile_viewport = Viewport.new(0, 48, 640, 430)
        @savefile_windows = Array.new(item_max) { |file| Window_SaveFile.new(savefile_height, file).tap { |window| window.viewport = @savefile_viewport } }
        @index = 0
        @savefile_windows[0].selected = true
      end
      def help_window_text; "Save to which file?"; end
      def item_max; 99; end
      def visible_max; 3; end
      def savefile_height; @savefile_viewport.rect.height / visible_max; end
      def index; @index; end
      def top_index; @savefile_viewport.oy / savefile_height; end
      def top_index=(index); @savefile_viewport.oy = [[index, item_max - visible_max].min, 0].max * savefile_height; end
      def bottom_index; top_index + visible_max - 1; end
      def ensure_cursor_visible; self.top_index = [[@index - visible_max + 1, top_index].max, @index].min; end
      def update
        @savefile_windows.each(&:update)
        return $taken << @index if Input.trigger?(:C)
        last = @index
        @index = (@index + 1) % item_max if Input.repeat?(:DOWN)
        @index = (@index - 1) % item_max if Input.repeat?(:UP)
        ensure_cursor_visible if @index != last
        @savefile_windows[last].selected = false
        @savefile_windows[@index].selected = true
      end
    end

    class Scene_Load < Scene_Save; def help_window_text; "Load from which file?"; end; end

    class Scene_AutoSave_Load < Scene_Load
      def help_window_text; "Choose an autosave to load"; end
      def item_max; 3; end
      def update; @savefile_windows.each(&:update); end
    end
  RUBY
end

# Defines the game's Gem screen of a character and of one piece of gear as far as the screen frame
# reaches into them: a socket window that draws its gem, the sockets in a viewport under the help,
# four in sight, each kept in the scene's list and in a variable of its own, and at least four
# windows, those past the gear's sockets empty.
def define_gem_scenes
  Object.class_eval <<-RUBY
    class Window_Socket < Window_Base
      def initialize(y, height, stone); super(0, y, 640, height); @stone = stone; create_contents; refresh; end
      def cursor_rect; @cursor_rect ||= CursorRect.new; end
      def refresh; contents.clear; draw_text(0, 0, 200, 24, @stone) if @stone; end
      def update; end
    end

    class Scene_EquipStoneActor < Scene_MenuBase
      def start
        super
        @help_window = Window_Help.new
        @socket_viewport = Viewport.new(0, 72, 640, 408)
        @socket_windows = []
        [stones.size, 4].max.times do |socket|
          window = Window_Socket.new(socket * 102, 102, stones[socket])
          window.viewport = @socket_viewport
          instance_variable_set("@w\#{socket}", window)
          @socket_windows << window
        end
      end
      def stones; (1..6).map { |socket| "Gem \#{socket}" }; end
    end

    class Scene_EquipStoneItem < Scene_EquipStoneActor
      def stones; (1..3).map { |socket| "Gem \#{socket}" }; end
    end

    class Window_EquipStone < Window_Base
      def initialize; super(0, 312, 320, 168); create_contents; end
    end
    class Window_StoneList < Window_Base
      def initialize; super(320, 312, 320, 168); create_contents; draw_text(0, 0, 200, 24, "Gem of HP"); end
    end
    class Scene_EquipStone < Scene_MenuBase
      def start
        super
        @help_window = Window_Help.new
        @item_window = Window_Socket.new(168, 144, "Pulse Rifle")
        @stone_list_window = Window_StoneList.new
        @equip_stone_window = Window_EquipStone.new
      end
    end
  RUBY
end

# Runs one frame of the scene with the pointer at a place and the wheel turned by notches.
#
# @param scene [Scene_Base] The scene.
# @param at [Array<Integer>] The pointer on the screen.
# @param notches [Integer] The wheel's notches, positive away from the player.
def wheel_frame(scene, at, notches = 0)
  $mouse_at = at
  $wheel = notches
  frame
  scene.update
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }, :plugins => lambda { define_item_scene; define_file_scenes; define_gem_scenes }) do
    ui = Mod_Framework::UI
    # The game defines its scenes before the framework loads; here the stand-ins come after it.
    Mod_Framework::GameScreens.install
    frame

    # Save: one window titled as the menu's command, three of the 99 files drawn.
    SceneManager.snapshot_for_background
    scene = start_scene(Scene_Save)
    3.times { frame }
    view = ui::Engine::Layer.tops.last
    window = view.root.engine
    files = window.find(:mf_window_save_file)
    tree.rects[window.find(:mf_window_help).node] = [12, 40, 616, 24]
    tree.rects[files.node] = [12, 72, 616, 365]
    2.times { frame }
    texts = window_texts(window)
    check("Save opens as one window titled as the menu's command, the three files in sight drawn at the game's size, not the edge of the fourth",
          [view.id, window.title, (1..4).map { |file| texts.include?("File #{file}") }, files.measure],
          ["mf_file_screen", "Save", [true, true, true, false], [616, 3 * 119 + 2 * 4]])

    # The pointer frames the file under it and the wheel scrolls the files, the scene's cursor
    # staying on the first; confirm then only brings that one back, and a click takes the file
    # under the pointer.
    tree.post("over", window.node)
    frame
    on_files = [100, 72 + 30]
    wheel_frame(scene, on_files)
    wheel_frame(scene, on_files, -2)
    3.times { wheel_frame(scene, on_files) }
    lit = files.instance_variable_get(:@lit)
    check("the wheel scrolls the files without the scene's cursor and the pointer frames the file under it [first file, cursor, framed]",
          [scene.top_index, scene.index, lit && lit[0].file], [2, 0, 2])
    $taken = []
    $mouse_at = on_files
    2.times do
      frame([:C])
      scene.update
      frame
      scene.update
    end
    back = [scene.top_index, $taken.dup]
    $mouse_at = [100, 72 + 119 + 4 + 30]
    $mouse_buttons = 1 | 4
    frame
    $mouse_buttons = 0
    scene.update
    3.times { wheel_frame(scene, $mouse_at) }
    check("confirm brings the cursor's file back before it takes it and a click takes the file under the pointer [first file, taken, taken by the click]",
          [*back, $taken], [0, [0], [0, 1]])

    # A file far down the list is taken in the frame of the click, its page drawn, the cursor on it.
    wheel_frame(scene, on_files, -86)
    $taken = []
    $mouse_buttons = 1 | 4
    wheel_frame(scene, on_files)
    $mouse_buttons = 0
    picked = scene.instance_variable_get(:@savefile_windows).select { |file| file.cursor_rect.width > 0 }.map { |file| file.file }
    check("a click on a file far from the cursor takes it at once [taken, the scene's cursor, the files with the cursor]",
          [$taken, scene.index, picked], [[86], 86, [86]])
    scene.terminate

    # Autosave Load: the autosave alone, not the two empty files the game shows under it.
    scene = start_scene(Scene_AutoSave_Load)
    3.times { frame }
    window = ui::Engine::Layer.tops.last.root.engine
    files = window.find(:mf_window_save_file)
    tree.rects[files.node] = [12, 72, 616, 119]
    2.times { frame }
    texts = window_texts(window)
    check("Autosave Load opens titled as the title's command, the autosave alone drawn, the two empty files under it drawing nothing either",
          [window.title, files.measure, (1..3).map { |file| texts.include?("File #{file}") },
           scene.instance_variable_get(:@savefile_windows).map { |each| Mod_Framework::UI::Engine::GameWindows::Hidden.hidden?(each) }],
          ["Load Autosave", [616, 119], [true, false, false], [true, true, true]])
    scene.terminate

    # Gem: the sockets in sight as one list, though the scene keeps each in a variable of its own;
    # Gem of one piece of gear: its three sockets, not the empty window under them.
    sockets = lambda do |klass|
      gems = start_scene(klass)
      3.times { frame }
      window = ui::Engine::Layer.tops.last.root.engine
      list = window.find(:mf_window_socket)
      tree.rects[list.node] = [12, 40, 616, 324]
      2.times { frame }
      texts = window_texts(window)
      names = ui::Engine::ScreenFrame.panes(gems, Mod_Framework::GameScreens::SCREENS[klass.name]).map { |pane| pane.name }
      gems.terminate
      3.times { frame }
      [names.include?(:socket_windows), names.include?(:w0), list.measure, (1..5).map { |socket| texts.include?("Gem #{socket}") }]
    end
    check("Gem draws the four sockets in sight as one list with a line between, not each window the scene keeps on its own " \
          "[one list, a pane of the first socket, the list's size, the gems drawn]",
          sockets.call(Scene_EquipStoneActor), [true, false, [616, 4 * 78 + 3 * 4], [true, true, true, true, false]])
    check("Gem of one piece of gear draws its three sockets, not the empty window the game keeps under them",
          sockets.call(Scene_EquipStoneItem), [true, false, [616, 3 * 78 + 2 * 4], [true, true, true, false, false]])

    # Gem Equip before a piece of gear is picked: its sockets draw nothing yet and keep their room,
    # so the gems stay right of them, where the game puts them.
    equip = start_scene(Scene_EquipStone)
    3.times { frame }
    shown = ui::Engine::ScreenFrame.panes(equip, Mod_Framework::GameScreens::SCREENS["Scene_EquipStone"]).map { |pane| [pane.name, !pane.hidden] }
    check("Gem Equip keeps the room of the sockets of no gear yet left of the gems, as the game does [each pane shown]",
          shown.select { |name, _shown| [:item_window, :stone_list_window, :equip_stone_window].include?(name) },
          [[:item_window, true], [:stone_list_window, true], [:equip_stone_window, true]])
    equip.terminate
  end
end
