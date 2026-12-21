<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Services](README.md#services)
<!-- /nav -->

# Replace scene

`UI.replace_scene(SceneClass, Component, if:, params:, size:)` opens a component of your own in the place
of one of the game's scenes. Each time the game calls the scene while `if:` answers true, it runs a
stand-in instead that opens the component, and closing the component returns where the scene would
have returned. The component's render describes a `window`. While `if:` answers false, the game's
own scene runs as before.

Behind the window lies what lies behind the game's other screens: while the Game Screens row of
the Display tab of Settings says New Look, the map as it stood, neither blurred nor darkened, with the HUDs and
the windows on `layer: :hud` or `:over` hidden, as behind a [redrawn scene](redraw_scene.md); under
Old Look the game's blurred background.

## Examples

### The menu's Equip, on an options row

<!-- example: replace_scene-equip -->
```ruby
# Once, as the mod loads:
module Gear_Screen
  UI = Mod_Framework::UI

  # The equip screen of the character the menu picked.
  class GearWindow < UI::Component
    param :actor

    def render
      window UI::Game.actor_title(actor), id: :gear_screen do
        list UI::Equip.slot_rows(actor), id: :gear_screen_slots
      end
    end
  end

  Mod_Framework::Options.add(:gear_screen_on, "[Gear Screen] Equip Command", "Which screen the menu's Equip opens.",
                             { 1 => "Gear Screen", 0 => "Game's Screen" }, 1)
  UI.replace_scene Scene_Equip, GearWindow, if: -> { Mod_Framework::Options.value(:gear_screen_on) != 0 },
                                            params: ->(scene) { { actor: scene.actor } }
end

# In render: nothing; the menu's Equip opens the window in place of the game's equip screen.
```
![A window titled with the leader's name and level, listing the slots of the leader's gear](images/replace_scene-equip.png)

`params:` gets the stand-in scene, whose `actor` is the character the menu picked, and answers the
component's params. Keep `if:` on a row of *Settings → Mods*, so the player can have the game's screen
back; it is asked each time the game calls the scene, so a change of the row counts at the next
call. The Equipment Window replaces the equip screen this way.

### A scene an event calls with values

```ruby
UI.replace_scene Scene_Name, NameWindow, if: -> { UI.new_look? },
                                         params: ->(_scene, actor_id, most) { { actor: $game_actors[actor_id], most: most } }
```

A caller that hands the scene values through its `prepare`, as the event command Name Input hands
`Scene_Name` the character and the most letters, hands them to the stand-in, and `params:` gets
them after the stand-in scene, in the order `prepare` takes them. The framework's own Name Entry is
replaced this way: the character's face and a [text field](text_field.md) with the game's letters,
in place of the game's letter grid.

`size:` declares the window's largest `[width, height]`, so the UI's screen holds it whole, as for a
[redrawn scene](redraw_scene.md#a-window-that-fits-every-screen); the stand-in scene runs at the
framework's size. Where the framework cannot scale, on JoiPlay, with an engine file it cannot change
or without its DLL, a `size:` larger than 640x480 runs the game's own scene instead, and the log
names it once.

## Order and failures

- One component replaces a scene. The last mod loaded that replaces it wins, and the log names
  both.
- An `if:` that raises is logged once, and the game's own scene runs.
- A component that fails to open, such as one whose render raises, is logged once per cause with
  your file and line, and the game's own scene opens in its place.

<!-- nav -->
---

← [Game windows](game_windows.md) · [All components](README.md) · [Redraw scene](redraw_scene.md) →
<!-- /nav -->
