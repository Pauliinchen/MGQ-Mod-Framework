#----------------------------------------------------------------
#  name_screen_test.rb
#
#  Changelog:
#      Paulinchen  2026-11-18: Created
#
#----------------------------------------------------------------

# Covers the framework's Name Entry (game_screens.rbx) in a booted game against FakeTree, through
# UI.replace_scene's stand-in, which takes the character and the most letters the event command
# Name Input hands the scene's prepare: the window opens with the character's name typing at once,
# the field taking the game's letters and the most letters; Enter on an empty field puts the old
# name back, Enter again keeps it, a name typed is kept and the scene returns; cancel while typing
# puts the old name back and the next cancel closes the window with the name as it was.

require_relative "scene_views_support"

# A character the event names: a name the player changes and a face.
NamedHero = Struct.new(:id, :name, :face_name, :face_index)

# Defines what the event command Name Input reaches: the game's name entry with its letter pages,
# its scene with prepare, the scene manager's call and the scene's return, and the faces.
def define_name_scene
  Object.class_eval <<-RUBY
    class Window_NameInput < Window_Selectable
      def table; [%w[A B C a b c Page OK], ["\\u00E9", " ", "Page", "OK"]]; end
    end
    class Scene_Name < Scene_MenuBase
      def prepare(actor_id, max_char); @actor_id = actor_id; @max_char = max_char; end
    end
    class Scene_Base; def return_scene; $returned << self; end; end
    module SceneManager
      def self.call(klass); $scene_now = klass.new; end
      def self.goto(klass); $scene_now = klass.new; end
    end
    module Cache; def self.face(_name, _hue = 0); Bitmap.new(384, 192); end; end
  RUBY
end

# Calls Name Input as the event command does and starts the scene that runs.
#
# @param actor_id [Integer] The character.
# @param most [Integer] The most letters.
# @return [Scene_Base] The scene.
def name_input(actor_id, most)
  SceneManager.call(Scene_Name)
  SceneManager.scene.prepare(actor_id, most)
  scene = SceneManager.scene
  scene.start
  scene.post_start
  frame
  scene
end

# Tells the field what its text box typed.
#
# @param opened [Array] The text boxes opened.
# @param text [String] The text in the box.
# @param outcome [String] What typing did, such as "typed" or "enter".
def typed(opened, text, outcome)
  $dll.post("ui.edit", "id" => opened.size, "text" => text, "cursor" => text.size, "shown" => true, "outcomes" => [outcome], "keys" => 1, "chars" => 1)
  frame
  frame
end

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  opened = []
  fake.answer("ui.edit.open") { |request| opened << request; opened.size }
  fake.answer("ui.edit.close") { |_id| nil }
  fake.answer("ui.edit.set") { |_request| nil }
  fake.answer("ui.edit.view") { |_request| { "id" => opened.size, "text" => "", "cursor" => 0, "shown" => true, "view" => { "line" => [0, 0, 0] } } }
  boot_tree(fake, :game => lambda { define_game_lists }, :plugins => lambda { define_item_scene; define_name_scene }) do
    ui = Mod_Framework::UI
    # The game defines its scenes before the framework loads; here the stand-ins come after it.
    Mod_Framework::GameScreens.install
    $returned = []
    hero = NamedHero.new(1, "Lukas", "Actor1", 0)
    $game_actors = { 1 => hero }
    SceneManager.snapshot_for_background
    frame

    # Name Input for the hero with at most four letters: the field holds the name cut to four.
    scene = name_input(1, 4)
    2.times { frame }
    window = ui::Engine::Layer.tops.last.root.engine
    field = ui::Engine::Tree.component(nodes_of(tree, "text_field").last)
    tell(tree, [[field.node, "focus"]])
    request = opened.last
    allowed = Regexp.new(request["allowed"][0])
    check("Name Input opens Name Entry in the stand-in, the hero's name cut to the most letters in the field typing at once, " \
          "which takes the game's letters only, at most four",
          [scene.is_a?(Mod_Framework::UI::Engine::Scenes::StandIn), window.title, field.text, request["max_chars"],
           ["a", "é", " ", "z"].map { |letter| !(allowed =~ letter).nil? }],
          [true, "Name Entry", "Luka", 4, [true, true, true, false]])

    # Enter on an empty field puts the old name back; Enter again keeps it.
    typed(opened, "", "enter")
    back = [field.text, hero.name, window.open?]
    typed(opened, "Luka", "enter")
    check("Enter on an empty field puts the old name back and keeps the window, Enter again gives the hero that name and returns the scene",
          [back, hero.name, window.open?, $returned.size], [["Luka", "Lukas", true], "Luka", false, 1])

    # A name typed is kept.
    scene = name_input(1, 6)
    2.times { frame }
    field = ui::Engine::Tree.component(nodes_of(tree, "text_field").last)
    tell(tree, [[field.node, "focus"]])
    typed(opened, "Bloody", "typed")
    typed(opened, "Bloody", "enter")
    check("a name typed and Enter give the hero that name and return the scene", [hero.name, $returned.size], ["Bloody", 2])

    # Cancel while typing puts the old name back; the next cancel leaves the name as it was.
    scene = name_input(1, 6)
    2.times { frame }
    window = ui::Engine::Layer.tops.last.root.engine
    field = ui::Engine::Tree.component(nodes_of(tree, "text_field").last)
    tell(tree, [[field.node, "focus"]])
    typed(opened, "Bl", "typed")
    tell(tree, [[field.node, "rest"], [field.node, "cancelled"]])
    stopped = [field.text, window.open?]
    tell(tree, [[window.node, "cancel"]])
    check("cancel while typing puts the old name back, the next cancel closes the window with the name as it was",
          [stopped, window.open?, hero.name, $returned.size, $logged.grep(/Name Entry closed/).size], [["Bloody", true], false, "Bloody", 3, 1])
  end
end
