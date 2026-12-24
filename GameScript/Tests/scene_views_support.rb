#----------------------------------------------------------------
#  scene_views_support.rb
#
#  Changelog:
#      Paulinchen  2026-12-02: Made the target list first and as large as the game does, and opened it beside the narrowed item windows
#      Paulinchen  2026-11-18: Stood in for the scale layer running, as on the PC, or not, as on JoiPlay
#                            - Took the background's snapshot unblurred while $unblurred_snapshot is set, as the English translation does
#                            - Drew each member's name in the target list, which the framework now draws as the game does
#                            - Created
#
#----------------------------------------------------------------

# The game's item screen for the tests of UI.redraw_scene: the scenes' start and the menu's
# background, the item screen's windows, whose item list draws each item's name and its count as
# ":99" and whose target list each member's name, the target list opened and closed as the game
# does, the key help line, and the frames the tests run with the pointer.

require_relative "game_lists_support"
require_relative "layer_support"
require_relative "equip_support"

# The tick's bits of the left button held and gone down.
LEFT_CLICK = 1 | 4

# Defines what the item screen of the game runs on: the scenes' start and the menu's background,
# its windows, the key help line and the blur of the background's snapshot, left out while
# $unblurred_snapshot is set.
def define_item_scene
  Object.class_eval <<-RUBY
    class Scene_Base; def start; end; def post_start; end; end
    class Color; def set(red, green, blue, alpha); @red, @green, @blue, @alpha = red, green, blue, alpha; self; end; end
    class Sprite; def color; @color ||= Color.new(0, 0, 0, 0); end; end
    class Bitmap; def blur; @blurred = true; end; def blurred?; @blurred == true; end; end
    module SceneManager
      def self.snapshot_for_background; @background_bitmap = Bitmap.new(640, 480); @background_bitmap.blur unless $unblurred_snapshot; end
      def self.background_bitmap; @background_bitmap; end
    end
    class Sprite_ShowKey; def set_text(text); $key_line = text; end; end
    class Window_Help < Window_Base
      def initialize; super(0, 0, 640, 72); end
      def set_text(text); @text = text; end
    end
    class Window_ItemCategory < Window_Command
      def make_command_list; add_command("Item", :item); add_command("Weapons", :weapon); add_command("Key Items", :key_item, false); end
    end
    class Window_ItemList < Window_Selectable
      def initialize(*args); super; @data = $bag; create_contents; refresh; end
      def item_max; @data.size; end
      def col_max; 2; end
      def item_width; (width - padding * 2 + 16) / col_max - 16; end
      def item; @data[index]; end
      def enable?(item); item.name != "Seed"; end
      def draw_item(index)
        rect = item_rect(index)
        draw_text(rect.x, rect.y, rect.width, rect.height, @data[index].name)
        draw_text(rect.x + rect.width - 40, rect.y, 40, rect.height, format(":%2d", $counts[@data[index].name]))
      end
    end
    class Window_MenuActor < Window_Selectable
      def initialize; super(0, 0, 480, 480); self.visible = false; create_contents; refresh; end
      def item_max; $game_party.members.size; end
      def draw_item(index); rect = item_rect(index); draw_text(rect.x, rect.y, rect.width, rect.height, $game_party.members[index].name); end
    end
    class Scene_MenuBase < Scene_Base
      def start
        @viewport = Viewport.new
        @viewport.z = 200
        @background_sprite = Sprite.new
        @background_sprite.bitmap = SceneManager.background_bitmap
        @background_sprite.color.set(16, 16, 16, 128)
      end
    end
    class Scene_Item < Scene_MenuBase
      def start
        super
        @actor_window = Window_MenuActor.new
        @actor_window.set_handler(:ok, lambda { $used << (@actor_window.cursor_all ? :all : @actor_window.index) })
        @help_window = Window_Help.new
        @category_window = Window_ItemCategory.new(0, 72)
        @item_window = Window_ItemList.new(0, 120, 640, 96)
        @item_window.set_handler(:ok, lambda { $used << @item_window.item.name })
        [@help_window, @category_window, @item_window].each { |window| window.viewport = @viewport }
      end
      def show_sub_window(window)
        width_remain = 640 - window.width
        left = @item_window.index % 2 == 0
        window.x = left ? width_remain : 0
        @viewport.rect.x = @viewport.ox = left ? 0 : window.width
        @viewport.rect.width = width_remain
        window.visible = true
        window.activate
      end
      def hide_sub_window(window)
        @viewport.rect.x = @viewport.ox = 0
        @viewport.rect.width = 640
        window.visible = false
        window.deactivate
        @item_window.activate
      end
    end
    class Scene_Storehouse < Scene_Item; end
  RUBY
end

# Starts a game scene as SceneManager does, its start and then its post_start, and lets a frame
# pass.
#
# @param klass [Class] The scene's class.
# @return [Scene_Base] The scene.
def start_scene(klass)
  scene = klass.new
  $scene_now = scene
  scene.start
  scene.post_start
  frame
  scene
end

# Has the scale layer run, as on the PC, where a screen whose declared size is larger than 640x480
# is drawn by the framework, or not, as on JoiPlay, where the game draws it.
#
# @param runs [Boolean] Whether it runs.
def scale_layer_runs(runs = true)
  Mod_Framework::Screen.instance_variable_set(:@classes, runs ? true : nil)
end

# Runs one frame with the pointer at a place and mouse buttons gone down in it, then a window's update.
#
# @param window [Window] The window.
# @param at [Array<Integer>] The pointer on the screen.
# @param buttons [Integer] The tick's mouse bits.
def mouse_frame(window, at, buttons = 0)
  $mouse_at = at
  $mouse_buttons = buttons
  frame
  $mouse_buttons = 0
  window.update
end

# Lists the texts drawn on a window's picture.
#
# @param window [Mod_Framework::UI::Engine::Component] The window.
# @return [Array<String>] The texts.
def window_texts(window)
  window.surface.bitmap.texts.map { |_x, _y, text| text.strip }
end
