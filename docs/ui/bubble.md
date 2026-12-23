<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [On the map](README.md#on-the-map)
<!-- /nav -->

# Bubble

`bubble` is a speech bubble over a map character that holds any parts: a line, a face, an icon or a
bar. It is filled in its color (white by default) with a dark edge and a tail toward the character,
a little see-through while what it holds draws whole, and at most 240 pixels wide (`width:` sets the widest). It fades in as it
shows and out as it goes. Its plain text draws
in the plain text color with the black outline, or with `contrast: true` in the dark or the light
text color, whichever reads best on the fill. It
lies above the map's pictures, also over a CG, follows the character while it shows and hides while
the character is gone, see-through or on another map. It never takes the keys, and the pointer only with `mouse:`.
Show the component whose `render` describes it with `UI.show`; give each bubble that shows at the
same time its own `id:`.

## Examples

### A speech bubble in one line

<!-- example: bubble-speech -->
```ruby
Mod_Framework.bubble $game_player, "Ouch!", seconds: 2
```
![A speech bubble over the player, showing and going](images/bubble-speech.gif)

`Mod_Framework.bubble` shows a bubble that holds its text, wrapped in the small font and cut after
three lines (`most_lines:`). It works from an event's Script command and never waits, so the event
goes on at once. Its seconds are real time, counted while the game is in front; without
`seconds:` it stays until the map changes. Give an event's id on this map instead of a character,
`side: :bottom` to put it under the character, `color:` for its fill, and `key:` to replace an
earlier bubble. Outside the map it shows as a [toast](toast.md).

```ruby
Mod_Framework.bubble 12, "Help me!", side: :top, key: :help_12     # event 12 on this map
```

### A face and a line

<!-- example: bubble-face -->
```ruby
bubble follow: :player, seconds: 3 do
  stack row: true do
    image face: UI::Game.leader, width: 48, height: 48
    text "Let's rest at the inn.", typo: :body2, wrap: true, width: 120
  end
end
```
![A bubble over the player with the leader's face beside a line, fading out after three seconds](images/bubble-face.gif)

### A bar over a character

<!-- example: bubble-bar -->
```ruby
bubble follow: :player, color: :plate, id: :leader_hp do
  progress value: -> { (UI::Game.hp_rate(UI::Game.leader) * 100).round }, label: "HP", width: 100
end
```
![A dark bubble with an HP bar over the player](images/bubble-bar.gif)

`color:` takes any color name. Here the
bubble follows the player; give an event or its id on this map to put it over the event. It
stays until you hide it with the handle `UI.show` answers.

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: bubble -->
A speech bubble that follows a map character and holds any parts, such as a line, a face or a bar. UI.show shows a component whose top part is one.

Written `bubble ...` with a `do ... end` block of markup.
Opened by `UI.show`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `follow:` | :player, a map character such as an event, a sprite, or an event's id on this map |  |  | the map character it lies beside, above the map's pictures; it hides while the character is gone, see-through or on another map, and shows over a CG; bubbles over one tile stack upward in the order they opened |
| `side:` | `:top`, `:bottom`, `:middle`, `:left`, `:right` | `:top` |  | with follow:, over the character's head, under its feet, on it, or beside it at its left or right, its middle about the height of the character's head |
| `sides:` | an Array |  |  | with follow:, the sides of the character it may take, such as [:left, :right, :top, :bottom], in place of side: and flip:: it takes the one that covers the fewest other characters among those on the screen, clear of the HUDs that stay put and moved no more than 40 pixels of a 1280x960 screen, each judged where it would lie moved off the HUDs and the figures drawn there, the earlier on a tie, and keeps it while it stays so |
| `preferred_side:` | `:top`, `:bottom`, `:left`, `:right` |  |  | with sides:, the side among them it takes where that side lies clear as sides: judges it, or where no side does, such as the side the one before it took; else it picks among the clear sides as without it |
| `flip:` | true, false | `false` |  | with follow:, it takes the other side where its own leaves the screen or a HUD that stays put covers it even moved along that side by up to 40 pixels of a 1280x960 screen, or where the screen's edge and the boxes before it would push it more than 40 pixels of a 1280x960 screen from its character and the other side pushes it less: the bottom for the top, the right for the left, and back |
| `on_screen:` | true, false | `false` |  | with follow:, it slides back onto the screen whole at the screen's edges |
| `lift:` | a whole number |  |  | with follow:, the pixels of the character above its feet its side lies at, in place of the top of the character's frame, such as just above the head of a figure shorter than its frame; they grow with the map's zoom |
| `stacking:` | true, false | `false` |  | with follow:, it moves off the huds with stacking: placed before it that it would overlap, up over them on the top side, or down under them where up would leave the screen, and down under them on the bottom, as the nameplates of games stack, so each stays readable |
| `color:` | `:theme`, a color name such as :primary or :rainbow, "#RRGGBB", [r, g, b] or a game text color such as 2 |  |  | its fill; white by default; :theme draws it as the theme's box with rounded corners, its tail of a piece with it |
| `mouse:` | `:parts`, `:all`, `:none` | `:none` |  | :parts takes the pointer on its parts that take clicks, such as a list of choices inside it, and lets it through elsewhere; :none nowhere |
| `seconds:` | any value |  |  | the seconds of real time it shows, counted while the game is in front; then it closes with :script; without it, it shows until hidden |
| `hide_while:` | a lambda answering true while it hides, true, false, or :top_message |  |  | asked every frame: while it answers true it fades out without closing; :top_message hides it while the game's message shows at the top of the screen |
| `straddle:` | true, false | `false` |  | with color: :theme, its frame starts at the middle of its first part, which so straddles its top edge, such as a name chip |
| `if:` | a lambda answering true or why not, or :map_free |  |  | asked every frame; anything but true closes it, the answer its reason |
| `motion_frames:` | a whole number of frames, or [in, out], nil in either for the look's |  |  | the frames its coming and its going take, one number for both or [in, out], such as [15, 30], or [nil, 1] to come in the look's frames and go at once; the look's fade frames by default, 12 in the built-in looks |
| `z:` | a whole number |  |  | which bubble lies above which among the parts that follow characters, 0 by default |

| Event | Tells |
|---|---|
| `on_open` | once it shows |
| `on_close` | why it closed: :cancel, :button, :hotkey, :script, :scene, :outside or the gate's answer |

**Keys:** none

**Mouse:** as mouse: says, none by default: the pointer passes through it
<!-- /generated -->

<!-- nav -->
---

← [Marker](marker.md) · [All components](README.md) · [Map characters](map_characters.md) →
<!-- /nav -->
