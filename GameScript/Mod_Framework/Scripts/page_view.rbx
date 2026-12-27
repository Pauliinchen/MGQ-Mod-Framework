#----------------------------------------------------------------
#  page_view.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Started a group folded by its :folded and kept the folds it is handed
#                            - Held the labels' column as wide as the widest label of folded entries too
#                            - Told the data of the entry under the cursor
#                            - Removed the head and the pane built from a Hash, which the UI layer's page_head and page_pane replaced
#      Paulinchen  2026-11-09: Handed :label_width on to its list
#                            - Kept the room of a picture's frame, which a padding of 0 now takes away
#      Paulinchen  2026-11-07: Removed add_page_view of the old API
#                            - Read a greyed button of the pane from :disabled
#      Paulinchen  2026-11-06: Called the engine's classes by their names under UI::Engine
#                            - Removed the page a mod filled it from, which other mods' pages through UI.patch replace
#                            - Scrolled the pane by Page Up and Page Down from the list, gave the focus to a pane that holds no
#                              key stop, where Up and Down scroll it, and left the game's L and R to the root's page step
#                              unless :root_pages
#      Paulinchen  2026-11-05: Took the parts of the UI layer's page_head and page_pane into its head and pane, and put the
#                              cursor on an entry by its data
#      Paulinchen  2026-11-04: Moved the engine's classes and modules under UI::Engine
#      Paulinchen  2026-11-01: Indented the entries under a group and drew a picture of a character beside a thing named
#                            - Gave the focus to the head or the list, whichever was picked last
#                            - Took Ctrl in the pane back to the list and told whether the focus lies in the pane
#                            - Folded and opened the groups itself
#      Paulinchen  2026-10-31: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # A page of an overview: a head, a list in folding groups and a reading pane beside it. The UI
      # layer's page_view fills it.
      #
      # head_parts and pane_parts take the parts of the head and the pane, and with a pick the head is
      # a stop of the keys above the list, telling change with it. rows= takes List rows, plus
      # { :group => key, :text, :open } (with an open or closed mark; confirm or a click folds or
      # opens it and tells fold, an :open given wins, :folded starts it closed) and { :none => text }
      # (a dim line the cursor passes). The entries under a group stand ENTRY_INDENT in from it.
      #
      # Confirm on an entry moves the focus into the pane onto its first part that takes the keys, or
      # onto the pane itself while it holds none, where Up and Down scroll it; cancel there goes back
      # to the list. Page Up and Page Down from the list scroll the pane a page, as does the paging a
      # gamepad's shoulders fall back to. The pane goes back to its top once another entry or the head
      # is picked. :label_width is the width of its entries' labels' column, as a List's.
      #
      # Events: change (the pick's data, or the head's pick), fold (key, open).
      class PageView < Stack
        # The share of its width the list takes.
        LIST_SHARE = 0.45

        # Room between the head and the body, and inside the head.
        HEAD_GAP = 8

        # Room between the list and the pane.
        BODY_GAP = 16

        # Room the entries under a group stand in from it.
        ENTRY_INDENT = 8

        # What starts an open group's row.
        OPEN_MARK = "▾ "

        # What starts a closed group's row.
        CLOSED_MARK = "▸ "

        # The head, a stop of the keys while it has a pick.
        class Head < Stack
          # @return [PageView, nil] The view it heads.
          attr_accessor :view

          # Takes an event of C#'s tree: taking the focus picks the head.
          #
          # @param name [String] The event.
          # @param values [Array] Its value, if it has one.
          def receive(name, *values)
            super
            @view.head_picked if name == "focus" && @view
          end
        end

        # Tells the defaults of the options: a column that takes the room it is given.
        #
        # @return [Hash] The defaults.
        def self.defaults
          super.merge(:layout => :column, :gap => HEAD_GAP, :grow => 1, :label_width => nil)
        end

        options :label_width

        # @return [List] The list of entries.
        attr_reader :list

        # @return [Box] The reading pane.
        attr_reader :pane

        # @return [Object, nil] What the head stands for, nil while it is no stop of the keys.
        attr_reader :head_pick

        # Makes the view with its head, list and pane.
        #
        # @param options [Hash] :label_width and the options of a container.
        def initialize(options = {})
          super
          @head = Head.new(:layout => :row, :gap => HEAD_GAP, :visible => false)
          @head.view = self
          @head.on(:click) { head_picked }
          add(@head)
          body = add_row(:grow => 1, :gap => BODY_GAP)
          @list = body.add_list(:acts => true, :rows_shown => :fill, :shoulder_pages => false, :pages_beside => true,
                                :label_width => @options[:label_width])
          body.add_divider(:direction => :vertical)
          @pane = body.add_box(:frame => false, :scroll => true, :grow => 1, :cancel_to => @list, :gap => 4, :focusable => true, :jump_only => true,
                               :keep_ends => true)
          @list.on(:change) { |row, _index| moved(row) }
          @list.on(:submit) { |row, _index| taken(row) }
          @groups_open = {}
        end

        # Puts parts into the head, which fits them; with a pick it is a stop of the keys above the
        # list that tells change with the pick as it takes the focus.
        #
        # @param parts [Array<Component>] The parts, none to hide the head.
        # @param pick [Object, nil] What the head stands for, nil for no stop of the keys.
        def head_parts(parts, pick = nil)
          keep(@head, parts)
          @head_pick = pick
          @head.visible = !parts.empty?
          @head.clickable = !pick.nil?
        end

        # Puts parts into the pane; confirm on an entry moves the focus onto the first of them that
        # takes the keys.
        #
        # @param parts [Array<Component>] The parts.
        def pane_parts(parts)
          keep(@pane, parts)
        end

        # Tells the data of the entry under the list's cursor.
        #
        # @return [Object, nil] Its :data, nil on a group's row or with the cursor on none.
        def entry
          row = @list.row_at(@list.index)
          row.is_a?(Hash) ? row[:data] : row
        end

        # Puts the cursor on the entry of some data without telling change, and the focus with it
        # once the focus comes back to the view.
        #
        # @param data [Object] The entry's :data, or the head's pick.
        def pick(data)
          return @picked = data if !data.nil? && data == @head_pick

          place = @list.rows.index { |row| row.is_a?(Hash) && !row.key?(:page_group) && row.key?(:data) && row[:data] == data }
          return unless place

          @picked = data
          @list.index = place unless @list.index == place
        end

        # Takes the folds kept for the view, which it writes the player's folds into.
        #
        # @param kept [Hash{Object => Boolean}] Whether each group is open, by its key.
        def folds=(kept)
          @groups_open = kept
        end

        # Sets the rows of the list, see the class; a group's :open given sets its fold.
        #
        # @param rows [Array<Hash, String>] The rows.
        def rows=(rows)
          rows = Array(rows)
          return if rows == @rows

          @rows = rows
          rows.each { |row| @groups_open[row[:group]] = row[:open] ? true : false if group?(row) && row.key?(:open) }
          show_rows
        end

        # Gives the focus to what was picked there last: its head while it has a pick and nothing
        # else was picked since, else its list.
        #
        # @return [PageView] Itself.
        def focus
          head = !@head_pick.nil? && (@picked.nil? || @picked == @head_pick)
          (head ? @head : @list).focus
          self
        end

        # Tells the head was picked by the keys or a click: change with its pick.
        def head_picked
          return if @head_pick.nil?

          @pane.scroll_to(0) if @picked != @head_pick
          @picked = @head_pick
          emit(:change, @head_pick)
        end

        # Takes the place C# gave it: the list takes its share of the width, the pane the rest.
        #
        # @param rect [Array<Integer>] Its left, top, width and height on the screen.
        def placed(rect)
          super
          width = (@rect.width * LIST_SHARE).round
          @list.width = width unless @list.width == width
        end

        private

        # Follows a changed option: the list takes the width of the labels' column.
        #
        # @param name [Symbol] The option.
        def changed(name)
          super
          label_rows if name == :label_width && @list
        end

        # Keeps exactly some parts in a container, in their order.
        #
        # @param container [Component] The head or the pane.
        # @param parts [Array<Component>] The parts.
        def keep(container, parts)
          return if container.children == parts

          (container.children - parts).each { |child| container.remove(child) }
          parts.each_with_index { |child, place| container.add(child, place) unless container.children[place].equal?(child) }
        end

        # Shows the rows in the list, those under a folded group left out and those under any group
        # standing in from it.
        def show_rows
          grouped = false
          open = true
          shown = []
          @rows.each do |row|
            if group?(row)
              grouped = true
              open = @groups_open.fetch(row[:group], !row[:folded])
              shown << list_row(row.merge(:open => open))
            elsif open
              made = list_row(row)
              indent = grouped && made.is_a?(Hash) && !made.key?(:heading) && !made.key?(:indent)
              shown << (indent ? made.merge(:indent => ENTRY_INDENT) : made)
            end
          end
          @list.rows = shown
          label_rows
        end

        # Sizes the labels' column by :label_width, else by the labels of every entry, those of
        # folded groups too, so folding a group never moves the texts.
        def label_rows
          labels = (@rows || []).map { |row| row.is_a?(Hash) ? row[:label] : nil }.compact
          @list.label_width = @options[:label_width] || (labels.empty? ? nil : labels)
        end

        # Tells whether a row of the view is a group's.
        #
        # @param row [Hash, String] The row.
        # @return [Boolean] Whether it is.
        def group?(row)
          row.is_a?(Hash) && row.key?(:group)
        end

        # Makes a row of the list from a row of the view.
        #
        # @param row [Hash, String] The row.
        # @return [Hash, String] The list's row.
        def list_row(row)
          return row unless row.is_a?(Hash)

          if group?(row)
            { :key => [:page_group, row[:group]], :text => (row[:open] ? OPEN_MARK : CLOSED_MARK) + row[:text].to_s, :color => :system,
              :page_group => row[:group], :open => row[:open] ? true : false }
          elsif row.key?(:none)
            { :heading => row[:none].to_s, :color => :dim }
          else
            row
          end
        end

        # Follows the cursor onto a row: change with an entry's data.
        #
        # @param row [Hash, String] The list's row.
        def moved(row)
          return if row.is_a?(Hash) && row.key?(:page_group)

          data = row.is_a?(Hash) ? row[:data] : row
          @pane.scroll_to(0) if @picked != data
          @picked = data
          emit(:change, data)
        end

        # Takes confirm or a click on a row: a group folds, an entry moves the focus into the pane.
        #
        # @param row [Hash, String] The list's row.
        def taken(row)
          row.is_a?(Hash) && row.key?(:page_group) ? fold(row) : Tree.focus_in(@pane)
        end

        # Folds or opens a group and tells fold with its key and whether it opens, for an owner who
        # keeps the folds.
        #
        # @param row [Hash] The group's row.
        def fold(row)
          key = row[:page_group]
          open = !row[:open]
          @groups_open[key] = open
          emit(:fold, key, open)
          show_rows
        end
      end
    end
  end
end
