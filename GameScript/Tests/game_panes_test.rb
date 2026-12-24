#----------------------------------------------------------------
#  game_panes_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Checked that a message being typed draws again without rendering its view
#                            - Checked that a window shown again shows what changed while it was hidden
#      Paulinchen  2026-12-09: Created
#
#----------------------------------------------------------------

# Covers the game windows the UI layer watches, in a booted game against FakeTree: a mod shows two
# game help windows, each through a text part in a window of its own. The game drops one of them
# without freeing it once its window closed, as a game script that never frees a window does: the
# watch lets go of it and the collector takes it, while the other help window stays watched and its
# part still shows each new text. And a message window the framework draws types its text and waits
# with its pause sign, which draws its part again without rendering the view; hidden it is looked at
# no further, and shown again its view shows in that same step what changed meanwhile.

require_relative "scene_views_support"

# A mod that shows a game help window through a text part, in a window named by the mod.
HELP_VIEW = <<-RUBY
  module Help_View
    UI = Mod_Framework::UI

    class HelpBox < UI::Component
      param :help
      param :name

      def render
        window nil, id: name do
          text game_window: help, id: :help_view_text
        end
      end
    end
  end
RUBY

# Defines the game's item screen and a help window of the game that the test drops, of its own
# class so a count finds no other.
def define_help_windows
  define_item_scene
  Object.class_eval("class DroppedHelp < Window_Help; end")
end

# Shows a help window through a window of its own for a few frames, closes that window and drops
# the help window without freeing it, as the game does; nothing of this frame keeps it.
#
# @param ui [Module] Mod_Framework::UI.
# @return [Array] The help window's object id and whether the watch held it while it showed.
def show_and_drop_help(ui)
  help = DroppedHelp.new
  help.set_text("Left behind.")
  handle = ui.open(Help_View::HelpBox, :help => help, :name => :help_view_dropped)
  2.times { frame }
  id = help.object_id
  watched = ui::Engine::GamePanes.instance_variable_get(:@watched).key?(id)
  handle.close
  2.times { frame }
  [id, watched]
end

# A mod's view of the message window, which counts its renders.
SAID_VIEW = <<-RUBY
  module Said_View
    class MessageBox < Mod_Framework::UI::Engine::WindowView
      def render
        $said_renders += 1
        super
      end
    end
  end
  Mod_Framework::UI.replace_window Window_Said, Said_View::MessageBox
RUBY

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists }, :plugins => lambda { define_help_windows }) do
    ui = Mod_Framework::UI
    load_mod("Patch/Help_View.rb", HELP_VIEW)
    frame

    kept = Window_Help.new
    kept.set_text("Restores HP to one ally.")
    ui.open(Help_View::HelpBox, :help => kept, :name => :help_view_kept)
    2.times { frame }
    shown = lambda { ui::Engine::Layer.tops.find { |top| top.id == "help_view_kept" }.root.engine.find(:help_view_text).text }
    check("the part shows the kept help window's text", shown.call, "Restores HP to one ally.")

    # The game drops a help window its closed window showed, without freeing it.
    id, watched = show_and_drop_help(ui)
    3.times { GC.start(full_mark: true, immediate_sweep: true) }
    frame
    check("the dropped help window was watched while it showed, then leaves the watch and the collector takes it [watched, still watched, left]",
          [watched, ui::Engine::GamePanes.instance_variable_get(:@watched).key?(id), ObjectSpace.each_object(DroppedHelp).count],
          [true, false, 0])

    # The kept help window changes its text: its part shows the new one at the next frames.
    kept.set_text("Cures poison.")
    2.times { frame }
    check("the kept help window stays watched and its part shows its new text [watched, text]",
          [ui::Engine::GamePanes.instance_variable_get(:@watched).key?(kept.object_id), shown.call], [true, "Cures poison."])
  end
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists; Object.class_eval("class Window_Said < Window_Base; attr_accessor :pause; end") }) do
    engine = Mod_Framework::UI::Engine
    drawing = engine::GameDrawing
    $said_renders = 0
    load_mod("Patch/Said_View.rb", SAID_VIEW)
    said = Window_Said.new(0, 0, 320, 96)
    said.create_contents
    3.times { said.update; frame }
    part = engine::GamePanes.pane_of(said)
    redraws = 0
    part.define_singleton_method(:redraw) { redraws += 1; super() }
    # Runs a block and tells how often the view rendered and its part was drawn again meanwhile.
    counted = lambda do |&block|
      renders = $said_renders
      redraws = 0
      block.call
      [$said_renders - renders, redraws]
    end

    typed = counted.call do
      "Hello".each_char.with_index do |letter, place|
        said.draw_text(place * 12, 0, 24, 24, letter)
        drawing.typed(said, engine::Key.frame)
        frame
      end
    end
    faded = counted.call { drawing::FADE_FRAMES.times { frame } }
    said.pause = true
    frame
    waited = counted.call { (2 * drawing::PAUSE_STEP).times { frame } }
    said.pause = false
    answered = counted.call { 2.times { frame } }
    check("letters typed, their fade and the pause sign draw the part again and render nothing [renders, drawn again]",
          [typed, faded.first, faded.last > 0, waited, answered], [[0, 5], 0, true, [0, 2], [0, 1]])

    said.visible = false
    frame
    hidden = counted.call do
      said.width = 480
      said.contents.clear
      said.draw_text(0, 0, 200, 24, "Goodbye")
      3.times { frame }
    end
    said.visible = true
    shown = counted.call { frame }
    check("a hidden window renders and draws nothing, and shown again its view takes its new size in the same step [hidden, rendered, shown, window size]",
          [hidden, shown.first, part.shown?, part.instance_variable_get(:@options)[:area][0]], [[0, 0], 1, true, [480, 96]])
  end
end
