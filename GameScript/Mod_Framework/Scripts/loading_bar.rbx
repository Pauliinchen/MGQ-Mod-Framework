#----------------------------------------------------------------
#  loading_bar.rbx
#
#  Changelog:
#      Paulinchen  2026-12-10: Made the bar three quarters of the screen wide
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module Loading
    # The startup bar: a thin bar at the bottom of the title while the start's work runs, three
    # quarters of the screen wide and centred, in the colours of the look the title's windows wear,
    # with no text; it never takes the keys or the pointer.
    class Bar < UI::Component
      # The id a UI.patch names it by.
      ID = :mf_startup_bar

      # Its least size: none, so it is as high as the bar, where a box with no size of its own is at
      # least a floating box's.
      LEAST_SIZE = [0, 0]

      # The share of the screen's width the bar takes, at every screen size and UI size.
      WIDTH_SHARE = 0.75

      # Shows the bar on the title.
      #
      # @return [Object, nil] Its handle, nil when it did not show.
      def self.show
        UI.show(self)
      end

      # Describes the bar.
      def render
        hud id: ID, shown_in: ::Scene_Title, anchor: :bottom, min_size: LEAST_SIZE, frame: false, fade: false, movable: false, mouse: :none, theme: :game do
          progress value: -> { Loading.share }, max: 1.0, size: :small, width: (Graphics.width * WIDTH_SHARE).round
        end
      end
    end
  end
end
