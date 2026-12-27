#----------------------------------------------------------------
#  layer_page_view_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Checked a journal that hands its groups whole, with titles, paragraphs and folds kept from one opening to the next
#                            - Checked that Down passes an item two groups hold
#                            - Checked where a group's row and its labelled entry start
#      Paulinchen  2026-11-06: Checked that the pane keeps room for its focus frame around its text
#                            - Removed the backdrop
#                            - Checked a log whose owner lays its groups out with their folds and a none line
#                            - Checked that the list pages the pane, which takes the focus while it holds no key stop, and
#                              that the window takes no page step for it
#      Paulinchen  2026-11-05: Created
#
#----------------------------------------------------------------

# Covers page_view, page_head and page_pane of the UI layer (design v2 section 5.5) in a booted game
# against FakeTree, through a mod's quest page: the main quest in the head, the side and companion
# quests in groups that fold, the pane showing the quest picked, bound both ways, with room for its
# focus frame around its text, over a faint picture; then a journal that
# hands its groups whole and keeps its folds from one opening to the next, and a log whose owner lays
# its groups out, keeps their folds and shows a none line; and a bag whose favorites stand in a group
# of their own too, through which Down reaches the last item.

require_relative "layer_support"

CAMP_QUESTS = <<-RUBY
  module Camp_Quests
    UI = Mod_Framework::UI

    Quest = Struct.new(:title, :kind, :text)

    class Quests < UI::Component
      state(:quests) do
        [Quest.new("Find the lost ring", "Side quests", "I lost my ring near the river."),
         Quest.new("Bring herbs", "Side quests", "The healer needs three herbs."),
         Quest.new("Ana: a song for the camp", "Companion quests", "Ana wants to hear the old song.")]
      end
      state :picked
      state(:folds) { [] }

      def render
        window "Quests", id: :camp_quests, width: 480, height: 300 do
          page_view quests, group: :kind, text: :title, bind: :picked, id: :quest_page,
                    on_fold: ->(group, open) { self.folds = folds + [[group, open]] } do
            page_head pick: :main do
              text "Main quest"
              text "Go to the harpy village."
            end
            page_pane do
              text pane_text, wrap: true, id: :pane_text
              button "Track", id: :track, on_click: -> {} if picked.is_a?(Quest)
            end
          end
        end
      end

      def pane_text
        return "Go to the harpy village and speak with the elder." if picked == :main

        picked ? picked.text : ""
      end
    end
  end
RUBY

QUEST_LOG = <<-RUBY
  module Quest_Log
    UI = Mod_Framework::UI

    class QuestLog < UI::Component
      state(:shut) { ["Done"] }
      state :picked

      def render
        window "Quest log", id: :quest_log, width: 480, height: 300 do
          page_view [[:group, "Active"], "Find the lost ring", [:group, "Failed"], [:none], [:group, "Done"], "Bring herbs"],
                    row: ->(item) { row_of(item) }, bind: :picked, id: :log_page,
                    on_fold: ->(group, open) { self.shut = open ? shut - [group] : shut + [group] } do
            page_pane { text picked.to_s, id: :log_pane }
          end
        end
      end

      def row_of(item)
        return item if item.is_a?(String)
        return { none: "None right now." } if item == [:none]

        { group: item[1], text: item[1], open: !shut.include?(item[1]) }
      end
    end
  end
RUBY

JOURNAL = <<-RUBY
  module Journal
    UI = Mod_Framework::UI

    class Pages < UI::Component
      LABELS = { "To the village" => "Main", "Bring herbs" => "Ana", "The lost ring" => "Finished" }
      state :picked
      state(:folds) { [] }

      def render
        window "Journal", id: :journal, width: 480, height: 300 do
          page_view ["To the village"], id: :journal_page, bind: :picked, row: ->(name) { { text: name, label: LABELS[name] } },
                    groups: [{ title: "Open", items: ["Bring herbs"] }, { title: "Failed", items: [], none: "None right now." },
                             { title: "Done", items: ["The lost ring"], folded: true }],
                    on_fold: ->(group, open) { self.folds = folds + [[group, open]] } do
            page_head title: "Journal", note: "Day 3", framed: true do
              text "Read on below."
            end
            page_pane title: picked.to_s, texts: ["First page.", "Second page."] do
              text "Third of all."
            end
          end
        end
      end
    end
  end
RUBY

BAG = <<-RUBY
  module Bag
    class Items < Mod_Framework::UI::Component
      state :picked

      def render
        window "Bag", id: :bag, width: 480, height: 300 do
          page_view id: :bag_page, bind: :picked, groups: [{ title: "Favorites", items: %w[herb ring] }, { title: "All", items: %w[apple herb ring sword] }] do
            page_pane title: picked.to_s
          end
        end
      end
    end
  end
RUBY

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree)) do
    ui = Mod_Framework::UI
    load_mod("Patch/Camp_Quests.rb", CAMP_QUESTS)
    frame

    ui.open(Camp_Quests::Quests)
    frame
    Graphics.update
    page = ui::Engine::Layer.tops.last.mount.component
    root = ui::Engine::Tree.roots.last
    view = root.find(:quest_page)
    texts = lambda { view.list.rows.map { |row| [row[:text], row[:indent]] } }
    head = view.instance_variable_get(:@head)
    check("the page as it opens [entries and their indent, head texts]",
          [texts.call, head.children.first.children.map { |shown| shown.text }],
          [[["▾ Side quests (2)", nil], ["Find the lost ring", 8], ["Bring herbs", 8], ["▾ Companion quests (1)", nil], ["Ana: a song for the camp", 8]],
           ["Main quest", "Go to the harpy village."]])

    # The cursor on Bring herbs picks it and the pane shows it; the head taking the focus picks the
    # main quest.
    tell(tree, [[view.list.node, "change", 2]])
    check("Bring herbs picked [bound, pane]", [page.picked.title, root.find(:pane_text).text], ["Bring herbs", "The healer needs three herbs."])
    tell(tree, [[head.node, "focus"]])
    check("the head picked [bound, pane, Track]", [page.picked, root.find(:pane_text).text, root.find(:track)], [:main, "Go to the harpy village and speak with the elder.", nil])

    # Confirm on the side quests folds them and tells on_fold; confirm on an entry asks the focus
    # into the pane.
    tell(tree, [[view.list.node, "submit", 0]])
    check("the side quests folded [entries, on_fold]", [texts.call.map(&:first), page.folds],
          [["▸ Side quests (2)", "▾ Companion quests (1)", "Ana: a song for the camp"], [["Side quests", false]]])
    tell(tree, [[view.list.node, "change", 2]])
    tell(tree, [[view.list.node, "submit", 2]])
    asked = tree.changes.map { |changes| changes["focus_in"] }.compact.last
    check("confirm on Ana's quest asks the focus into the pane", asked, view.pane.node)

    # The pane of text holds no key stop, so it takes the focus itself and the arrows scroll it;
    # Page Up and Page Down from the list scroll it; Q and W are left to the window's on_page.
    check("C# learns the paging of the list and the pane's keys [pages_beside, focusable, jump_only, keep_ends, the window's page step]",
          [tree.nodes[view.list.node][:props]["pages_beside"]] + tree.nodes[view.pane.node][:props].values_at("focusable", "jump_only", "keep_ends") +
          [tree.nodes[view.root.node][:props]["pages"]], [true, true, true, true, false])
    sides = tree.nodes[view.pane.node][:props]["padding"]
    check("the pane keeps room for its focus frame around its text [top, left, bottom]", sides.values_at(0, 3, 2),
          [ui::Engine::Box::FOCUS_ROOM] * 3)

    # The owner binds the lost ring: its group opens again by the player's fold only, so the cursor
    # stays; once opened, the bound quest gets the cursor.
    page.picked = page.quests[0]
    frame
    Graphics.update
    tell(tree, [[view.list.node, "submit", 0]])
    page.picked = page.quests[0]
    frame
    Graphics.update
    check("the lost ring bound by the owner once its group is open [cursor's row]", view.list.rows[view.list.index][:text], "Find the lost ring")

    # A journal hands its groups whole: Failed is empty and Done starts folded; its head and its pane
    # write their titles, their note and their paragraphs over their blocks.
    load_mod("Patch/Journal.rb", JOURNAL)
    open_journal = lambda do
      ui.open(Journal::Pages)
      frame
      Graphics.update
      [ui::Engine::Layer.tops.last.mount.component, ui::Engine::Tree.roots.last.find(:journal_page)]
    end
    journal, journal_view = open_journal.call
    shown = lambda { |part| part.respond_to?(:children) && !part.children.empty? ? part.children.map { |child| shown.call(child) }.flatten : (part.respond_to?(:text) ? [part.text] : []) }
    entries = lambda { |part| part.list.rows.map { |row| row[:text] || row[:heading] } }
    check("the journal as it opens [entries, the labels' column, head]",
          [entries.call(journal_view), journal_view.list.label_width, shown.call(journal_view.instance_variable_get(:@head))],
          [["To the village", "▾ Open (1)", "Bring herbs", "▾ Failed (0)", "None right now.", "▸ Done (1)"], %w[Main Ana Finished], ["Journal", "Day 3", "Read on below."]])
    tree.rects[journal_view.list.node] = [0, 0, 400, 144]
    journal_view.list.placed([0, 0, 400, 144])
    frame
    Graphics.update
    lefts = journal_view.list.inner_surface.bitmap.texts.each_with_object({}) { |(x, _y, text), found| found[text] = x }
    check("a group starts at the left of the list, its entry's label the indent in from it and its text after the labels' column",
          [lefts["▾ Open (1)"] - lefts["Main"], lefts["Ana"] - lefts["▾ Open (1)"], lefts["Bring herbs"] - lefts["Ana"]],
          [0, 8, ui.measured_width(%w(Main Ana Finished), ui.font_px(:normal)) + ui::Engine::Style::GAP])
    tell(tree, [[journal_view.list.node, "submit", 5]])
    tell(tree, [[journal_view.list.node, "change", 6]])
    check("the group folded at the start opened and its entry picked [bound, on_fold, pane]", [journal.picked, journal.folds, shown.call(journal_view.pane)],
          ["The lost ring", [["Done", true]], ["The lost ring", "First page.", "Second page.", "Third of all."]])
    tell(tree, [[journal_view.list.node, "submit", 1]])
    journal.close
    frame
    Graphics.update
    _again, again_view = open_journal.call
    check("the journal opened again keeps its folds", entries.call(again_view),
          ["To the village", "▸ Open (1)", "▾ Failed (0)", "None right now.", "▾ Done (1)", "The lost ring"])

    # A log whose owner lays its groups out and keeps their folds: Done starts shut, Failed shows
    # its none line; the player opens Done, which the owner keeps, and picks the herbs.
    load_mod("Patch/Quest_Log.rb", QUEST_LOG)
    ui.open(Quest_Log::QuestLog)
    frame
    Graphics.update
    log = ui::Engine::Layer.tops.last.mount.component
    log_view = ui::Engine::Tree.roots.last.find(:log_page)
    rows = lambda { log_view.list.rows.map { |row| row[:text] || row[:heading] } }
    check("the owner's groups as the log opens", rows.call, ["▾ Active", "Find the lost ring", "▾ Failed", "None right now.", "▸ Done"])
    tell(tree, [[log_view.list.node, "submit", 4]])
    check("Done opened by the player and kept by the owner [rows, shut]", [rows.call, log.shut],
          [["▾ Active", "Find the lost ring", "▾ Failed", "None right now.", "▾ Done", "Bring herbs"], []])
    tell(tree, [[log_view.list.node, "change", 5]])
    check("the herbs picked [bound, pane]", [log.picked, ui::Engine::Tree.roots.last.find(:log_pane).text], ["Bring herbs", "Bring herbs"])

    # Down moves the cursor a row each, as C# does from the row it was put on last.
    load_mod("Patch/Bag.rb", BAG)
    ui.open(Bag::Items)
    frame
    Graphics.update
    bag = ui::Engine::Layer.tops.last.mount.component
    list = ui::Engine::Tree.roots.last.find(:bag_page).list
    list.index = 1
    passed = []
    8.times do
      break if list.index + 1 >= list.rows.size

      tell(tree, [[list.node, "change", list.index + 1]])
      frame
      Graphics.update
      passed << bag.picked
    end
    check("Down reaches the sword past the herb and the ring that Favorites holds too", passed.last(4), %w[apple herb ring sword])
    bag.picked = "herb"
    frame
    Graphics.update
    check("an item the owner binds gets the cursor at its first entry", list.index, 1)
  end
end
