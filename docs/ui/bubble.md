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

### A map pin with the speaker's face

<!-- example: bubble-pin -->
```ruby
bubble follow: :player, color: :theme, sides: [:left, :right], pin: { character: :party_leader, width: 29, height: 29, scale: :auto } do
  text "Let's rest at the inn.", typo: :body2
end
```
![A bubble in the theme's look beside the player, the leader's face in a round pin on its corner, the pin's point toward the player](images/bubble-pin.png)

`pin:` takes an avatar's params and shows that picture in a map pin in place of the tail, as
Speech Bubbles shows the speaker's face. The pin's head lies at the character: beside it level with
its head, or over or under its middle, its point aimed at the figure. The bubble hangs from the pin
by a corner of its body, cut round the head with a little of the map showing between them, and a
`straddle:` label lies at the other end of the top edge. Besides `:left` and `:right`, `sides:` then
takes `:top_right`, `:top_left`, `:bottom_right` and `:bottom_left`, the bubble above or below the
character stretching right or left of its pin. With `stay: true` a bubble whose character stops
showing, off the screen, hidden or erased, stays where it is and keeps the pin's head alone instead
of hiding.

`at:` in place of `follow:` stands a bubble at a spot on the screen, without a tail, the pin's head
alone on its top corner toward the screen's middle by `side:`; the player moves it with Alt, as
Speech Bubbles shows a speaker who is not on the screen.

The game's own lines with Speech Bubbles on, the first beside Luka, the second from Alice, who is
not on the map:

![Luka's line in a bubble at his left, his name on its top edge and his face in the pin that points at him](images/speech-beside.png)

![Alice's line in a bubble without a point, her face in the round head on its corner](images/speech-half.png)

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
A speech bubble that follows a map character, or stands at a spot, and holds any parts, such as a line, a face or a bar. UI.show shows a component whose top part is one.

Written `bubble ...` with a `do ... end` block of markup.
Opened by `UI.show`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `follow:` | :player, a map character such as an event, a sprite, or an event's id on this map |  |  | the map character it lies beside, above the map's pictures; it hides while the character is gone, see-through or on another map, and shows over a CG; bubbles over one tile stack upward in the order they opened; it or at: is needed |
| `at:` | [x, y] |  | yes | a spot [x, y] on the screen it stands at in place of following a character, without a tail, a pin showing its head alone on the top corner toward the screen's middle by side:, such as the top right corner for side: :left; a lambda is read every frame and answers a spot each time; the player moves it with Alt |
| `movable:` | true, false | `true` |  | false keeps the player from moving it with Alt |
| `save_place:` | true, false | `true` |  | false keeps the place the player moved it to only until it opens again, never in the settings, such as a box that finds its own place for each line |
| `place_name:` | a text |  |  | the name the player sees for its stored place |
| `stay:` | true, false | `false` |  | once its character's figure no longer shows, off the screen, hidden, see-through or erased, it stays where it was instead of hiding, its pin's head without the point and no tail |
| `side:` | `:top`, `:bottom`, `:middle`, `:left`, `:right` | `:top` |  | with follow:, over the character's head, under its feet, on it, or beside it at its left or right, its middle about the height of the character's head |
| `sides:` | an Array |  |  | with follow:, the sides of the character it may take, such as [:left, :right, :top, :bottom], in place of side: and flip:: it takes the one that covers the fewest other characters among those on the screen, clear of the HUDs that stay put and moved no more than 40 pixels of a 1280x960 screen, each judged where it would lie moved off the HUDs and the figures drawn there, the earlier on a tie, and keeps it while it stays so; a bubble with pin: also takes :top_right, :top_left, :bottom_right and :bottom_left, above or below the character with its body stretching right or left of its pin |
| `preferred_side:` | `:top`, `:bottom`, `:left`, `:right`, `:top_right`, `:top_left`, `:bottom_right`, `:bottom_left` |  |  | with sides:, the side among them it takes where that side lies clear as sides: judges it, or where no side does, such as the side the one before it took; else it picks among the clear sides as without it |
| `flip:` | true, false | `false` |  | with follow:, it takes the other side where its own leaves the screen or a HUD that stays put covers it even moved along that side by up to 40 pixels of a 1280x960 screen, or where the screen's edge and the boxes before it would push it more than 40 pixels of a 1280x960 screen from its character and the other side pushes it less: the bottom for the top, the right for the left, and back |
| `on_screen:` | true, false | `false` |  | with follow:, it slides back onto the screen whole at the screen's edges |
| `lift:` | a whole number |  |  | with follow:, the pixels of the character above its feet its side lies at, in place of the top of the character's frame, such as just above the head of a figure shorter than its frame; they grow with the map's zoom |
| `stacking:` | true, false | `false` |  | with follow:, it moves off the huds with stacking: placed before it that it would overlap, up over them on the top side, or down under them where up would leave the screen, and down under them on the bottom, as the nameplates of games stack, so each stays readable |
| `color:` | `:theme`, a color name such as :primary or :rainbow, "#RRGGBB", [r, g, b] or a game text color such as 2 |  |  | its fill; white by default; :theme draws it as the theme's box with rounded corners, its tail of a piece with it |
| `mouse:` | `:parts`, `:all`, `:none` | `:none` |  | :parts takes the pointer on its parts that take clicks, such as a list of choices inside it, and lets it through elsewhere; :none nowhere |
| `seconds:` | any value |  |  | the seconds of real time it shows, counted while the game is in front; then it closes with :script; without it, it shows until hidden |
| `hide_while:` | a lambda answering true while it hides, true, false, or :top_message |  |  | asked every frame: while it answers true it fades out without closing; :top_message hides it while the game's message shows at the top of the screen |
| `straddle:` | true, false | `false` |  | with color: :theme, its frame starts at the middle of its first part, which so straddles its top edge, such as a name chip; with pin:, that part lies at the end of the top edge away from the pin |
| `pin:` | any value |  |  | an avatar's params, such as { face: [file, index], width: 29, height: 29, scale: :auto }: a map pin holding that picture in place of the tail, as the avatar's shape: :pin draws it; its head lies at the character, beside it level with its head or over or under its middle, its point aimed at its figure, and the bubble hangs from it by a corner of its body cut round the head, its text 12 pixels of a 1280x960 screen in from its sides and clear of the cut |
| `line_room:` | an Array |  |  | with pin:, the pixels the first and the last line of its text leave above and below their letters, [top, bottom], which the cut round the pin's head may reach into; none by default |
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
