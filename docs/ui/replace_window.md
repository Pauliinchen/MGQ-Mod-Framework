<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Services](README.md#services)
<!-- /nav -->

# Replace window

`UI.replace_window(WindowClass, Component, if:, params:, size:)` draws a component of your own in
the place of one of the game's windows. The game still makes, opens and closes its window, so the
game's code that calls it keeps working, but the window draws nothing while your component shows.
The component's render describes a `hud` (shown as `UI.show` shows one) or a `window` (opened as
`UI.open` opens one). It shows as each window of exactly that class is made and goes as the window
is disposed, or as its scene ends where the game leaves it undisposed, such as the novel's backlog;
a class built on it keeps its drawing, so replacing `Window_Message` leaves the battle's
`Window_BattleMessage` and the novel's `Window_NovelMessage` as they were. While `if:` answers
false, the window draws as before: the game's, or the framework's view of it.

## Examples

### The map's name as a banner

<!-- example: replace_window-map-name -->
```ruby
# Once, as the mod loads:
module Map_Display
  UI = Mod_Framework::UI

  # The map's name, shown while the game's map name window would show.
  class Banner < UI::Component
    # The game's map name window, which still decides when the name shows.
    param :game_window

    def render
      hud anchor: :top_left, order: 50, id: :map_display, place_name: "Map name", enter: :slide,
          hide_while: -> { !game_window.shown? } do
        stack row: true, spacing: 2 do
          text UI::Game.map_name, typo: :subtitle1
          divider vertical: true, color: :primary, thickness: 3
        end
      end
    end
  end

  UI.replace_window Window_MapName, Banner
end

# In render: nothing; the banner shows each time the game makes its map name window.
```
![The map's name on a banner at the top left with a bar in the primary color](images/replace_window-map-name.gif)

A component that declares `param :game_window` gets a handle of the game's window: `shown?` (the
game would show it: visible, open and its contents not faded out), `open?`, `refreshes` (how
often the game drew its contents anew; a render that reads it renders again after each) and
`window`, see [the game's message](#the-games-message-and-the-boxes-it-keeps): a render that reads
it renders again once the window changes, not as it draws, since a `contents` part shows each letter
of a message by itself.
`hide_while:` hides the banner while the game would not show its window, keeping the HUD and its
place, and `enter: :slide` slides it in from the left edge and out again, as the game's own name
window fades. `order: 50` puts it after the HUD parts of order 0 and before the notices (100) in
the top left zone.

### The game's message and the boxes it keeps

```ruby
class MessageLook < UI::Component
  param :game_window

  def render
    hud at: :game_window, id: :message_look do
      [nil, :name_window, :choice_window].each do |kept|
        paper visible: game_window.shown?(kept) do
          contents game_window: game_window.window(kept)
        end
      end
    end
  end
end

UI.replace_window Window_Message, MessageLook, if: -> { UI.new_look? }
```

`game_window.window` is the game's window itself, and `game_window.window(:name_window)` a window it
keeps by the variable it keeps it in, here the name box and the choices; nil where it keeps none,
logged once; `game_window.shown?(:name_window)` tells whether the game would show it. A
[contents](contents.md#a-window-of-replace-window) part draws what such a window draws, also what
it drew before the component showed, such as Luka's HP drawn as his window is made, and the
message's pause sign while the game waits for a key.

`at: :game_window` lays each part directly in the hud where the game places the window that part
draws, so the game's own rules of where its windows go, such as the choices above a message at the
bottom and under one at the top, are never written twice. Each part lies in the band the game's
windows take in the middle of the framework's screen; where that screen is taller than the game's,
as at *UI Size* *Large*, a window the game lays against the screen's top or bottom edge keeps to it
and every other window moves with the replaced window, so the name box stays joined to the message.
The hud has no frame of its own, the player does not move it with Alt, and the pointer passes
through it but on the windows its parts draw, which it works by the game's rules.

### Only while an option is on

```ruby
UI.replace_window Window_Gold, GoldBox, if: -> { Mod_Framework::Options.value(:my_mod_gold) != 0 },
                                        params: ->(window) { { wide: window.width > 200 } }
```

`params:` gets the game's window and answers the component's other params. The last mod loaded
that replaces a class wins, and the log names both. A component that fails to open is logged once
per cause with your file and line, and the game's window draws in its place until the game makes
that window anew.

### A view larger than the game's window

```ruby
UI.replace_window Window_BattlerStates, TitledStates, if: -> { UI.new_look? }, size: [640, 500]
```

`size:` declares the component's largest [width, height], such as the game's 640x480 window with
a title row above it, so the framework's one shared scale holds it whole, as `size:` of
[Redraw scene](redraw_scene.md#a-window-that-fits-every-screen) does. Where the framework cannot
scale, on JoiPlay, a size larger than 640x480 leaves the game's own window drawing there.

### The framework's own views

While Game Screens says New Look, the framework draws the game's windows on the map, in battle, in
the novel and in Poker and Slot itself, each where the game places it; [Game windows](game_windows.md)
tells how, and lists the ids of its views for [UI.patch](patch.md). A replacement of a class wins
over the framework's view of it.

<!-- nav -->
---

← [Needed mods](needed_mods.md) · [All components](README.md) · [Game windows](game_windows.md) →
<!-- /nav -->
