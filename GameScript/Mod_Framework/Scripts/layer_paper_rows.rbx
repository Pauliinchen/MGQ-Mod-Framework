#----------------------------------------------------------------
#  layer_paper_rows.rbx
#
#  Changelog:
#      Paulinchen  2026-12-27: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The rows a paper with rows_from: holds: those C#'s tree asks for, which it keeps around the
      # rows in sight, each in a part with its number.
      class PaperRows < UI::Component
        # What its paper was given: how many rows there are, the lambda that hands them out and the
        # block that describes one.
        Source = Struct.new(:total, :rows_from, :row)

        # What its paper was given.
        param :source

        # The first row C#'s tree asked for and how many from it.
        state(:range) { [0, 0] }

        # Finds the rows a paper holds and has them show the rows C#'s tree asks for.
        #
        # @param part [Layer::Part] The paper's part.
        # @param first [Integer] The first row's number.
        # @param count [Integer] How many.
        def self.ask(part, first, count)
          mount = part.children.find { |child| child.is_a?(Layer::Mount) && child.component.is_a?(self) }
          mount.component.range = [first, count] if mount
        end

        # Describes the rows asked for that there still are.
        def render
          first = [range[0], source.total].min
          count = [range[1], source.total - first].min
          return if count <= 0

          Array(source.rows_from.call(first, count)).each_with_index do |row, place|
            number = first + place
            Builder.build(:paper_row, [{ :number => number, :key => number }], lambda { source.row.call(row, number) }, self)
          end
        end
      end
    end
  end
end
