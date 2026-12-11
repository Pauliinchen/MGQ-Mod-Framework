#----------------------------------------------------------------
#  theme_presets.rbx
#
#  Changelog:
#      Paulinchen  2026-12-11: Gave Monarch a red primary, a muted red secondary, a gold tertiary and MudBlazor's blue info, and Legacy
#                              a muted blue secondary and a lavender tertiary
#      Paulinchen  2026-11-15: Gave Legacy and the game's own look no shadows
#                            - Set the motion of every built-in look
#                            - Gave each built-in look a description
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The looks the framework adds, which theme.rbx draws with.
      module Theme
        # The name of the look that follows the game's window and its window color.
        GAME_LOOK = "Game's Default"

        # The presets the framework adds, in the order the player's row offers them: Monarch, maroon
        # with a gold edge in a black rim, which holds every value the others start from: its primary
        # the red of its backs, its secondary the same red muted and its tertiary gold, its info
        # MudBlazor's dark blue, and black and white as the texts a filled part picks from; Legacy,
        # black glass with a grey edge, its primary its heading's blue, its secondary that blue muted
        # and its tertiary a lavender; and the game's own look, whose primary is the game's heading.
        # Each sets its motion itself, so a window pinned to it keeps its pace;
        # Monarch's elevation holds the depths of its shadows, and Legacy and the game's own look cast
        # none. A mod adds a look of its own with one line, `UI.preset "Name", from: "Monarch",
        # palette: { ... }`, in its own script (docs/ui/themes.md). It never edits this file and never
        # builds the DLL, which ships built.
        BUILT_INS = [
          { "name" => "Monarch", "from" => nil, "description" => "Maroon with a gold edge in a black rim.",
            "palette" => { "back" => [36, 10, 14, 235], "plate" => [36, 10, 14, 200], "picked" => [120, 36, 52, 235], "field" => [20, 6, 8, 255],
                           "heading" => [240, 204, 130, 255], "edge" => [200, 164, 96, 230], "track" => [84, 50, 38, 240], "rim" => [0, 0, 0, 255],
                           "title" => [255, 224, 140, 255], "well" => [36, 10, 14, 235], "tab" => [100, 78, 40, 235], "text" => [255, 255, 255, 255],
                           "dim" => [176, 176, 176, 255], "success" => [92, 184, 92, 255], "warning" => [255, 224, 96, 255], "error" => [255, 96, 96, 255],
                           "info" => [50, 153, 255, 255], "own" => [255, 225, 110, 255],
                           "primary" => [214, 112, 128, 255], "secondary" => [182, 129, 135, 255], "tertiary" => [255, 200, 64, 255],
                           "text_dark" => [0, 0, 0, 255], "text_light" => [255, 255, 255, 255] },
            "typography" => { "h6" => 20, "subtitle1" => 18, "subtitle2" => 16, "body1" => 18, "body2" => 16, "caption" => 14, "overline" => 14 },
            "spacing" => 4, "rows" => [24, 20], "motion" => [12, 8], "elevation" => [0, 1, 2, 4] },
          { "name" => "Legacy", "from" => "Monarch", "description" => "Black glass with a grey edge.",
            "palette" => { "back" => [0, 0, 0, 170], "plate" => [0, 0, 0, 150], "picked" => [48, 96, 176, 220], "field" => [12, 16, 28, 255],
                           "heading" => [160, 200, 255, 255], "edge" => [140, 140, 140, 220], "track" => [48, 48, 48, 200], "rim" => [0, 0, 0, 0],
                           "title" => [255, 255, 255, 255], "well" => [0, 0, 0, 220], "tab" => [64, 64, 64, 170],
                           "primary" => [160, 200, 255, 255], "secondary" => [178, 199, 231, 255], "tertiary" => [215, 188, 226, 255] },
            "motion" => [12, 8], "elevation" => [0, 0, 0, 0] },
          { "name" => GAME_LOOK, "from" => "Monarch", "game" => true, "description" => "The game's own window in its Window Color.", "motion" => [12, 8],
            "elevation" => [0, 0, 0, 0] }
        ]
      end
    end
  end
end
