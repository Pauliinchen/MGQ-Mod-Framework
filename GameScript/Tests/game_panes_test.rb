#----------------------------------------------------------------
#  game_panes_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-09: Created
#
#----------------------------------------------------------------

# Covers the game windows the UI layer watches, in a booted game against FakeTree: a mod shows two
# game help windows, each through a text part in a window of its own. The game drops one of them
# without freeing it once its window closed, as a game script that never frees a window does: the
# watch lets go of it and the collector takes it, while the other help window stays watched and its
# part still shows each new text.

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
