<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Display](README.md#display)
<!-- /nav -->

# Unit frame

`unit_frame` is a character in a frame, as the unit frames of other games show the party: their
picture in a square, their name and level over their HP and MP bars, and thin bars of their levels
across the bottom. It grows in six steps; narrow it shows the map sprite and the bars without text,
from 240 px the face and the numbers. The [Leader HUD](ui_additions.md) of UI Additions is one.

## Examples

### The party's leader in a box the player resizes

```ruby
class CampLeader < UI::Component
  def render
    size = own_size
    leader = UI::Game.leader
    hud anchor: :top_left, id: :camp_leader, width: UI.unit_frame_width, resizable: :width, sizes: UI.unit_frame_steps do
      unit_frame step_width: size && size[0], picture: :party_leader, name: leader.name,
                 level: -> { UI::Game.level(leader) },
                 hp: -> { [leader.hp, leader.mhp] }, mp: -> { [leader.mp, leader.mmp] }
    end
  end
end
```

`UI.unit_frame_steps` lists the six steps for the hud's `sizes:`, so the player's Alt drag jumps
between them, and `UI.unit_frame_width` the width it starts at, step 3 (240 px), or step 1 (170 px)
for `:small`. `step_width:` hands the frame the hud's width, so its look follows the step the
player picked. Without the DLL there are no steps and the width is 0.

### The bars of the levels

```ruby
leader = UI::Game.leader
unit_frame picture: :party_leader, name: leader.name, hp: [leader.hp, leader.mhp], mp: [leader.mp, leader.mmp],
           level_bars: [{ value: -> { UI::Game.level_progress(leader, :base) }, colors: [[200, 150, 40], [255, 220, 110]], border: [160, 120, 32] },
                        { value: -> { UI::Game.level_progress(leader, :class) }, colors: [[40, 150, 70], [110, 220, 120]], border: [32, 120, 56] }]
```

Each bar runs between its two colors from left to right inside its `border:`, such as a darker shade
of its left color, as the frame's own HP and MP bars have it, and the bars stand a small gap apart.

### One look at every step

```ruby
unit_frame look: :small, picture: { face: nil, sprite: ["Main01_cip", 0] }, name: "Luka", texts: :percent
```

`look: :small` keeps the map sprite and `:large` the face at every step. A picture of a hash shows a
character without an actor.

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: unit_frame -->
A character in a frame that grows in six steps, such as a hud of the party's leader: their picture in a square, their name and level over their HP and MP bars, and the bars of their levels across the bottom. Narrow it shows the map sprite and the bars without text, from 240 px the face and the numbers; UI.unit_frame_steps lists the steps for the sizes: of the hud it fills.

Written `unit_frame ...`.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `step_width:` | a whole number |  |  | the width whose step it draws, such as the own_size width of the hud it fills; the default width of its look by default, 240 px, or 170 px for look: :small |
| `look:` | `:auto`, `:small`, `:large` | `:auto` |  | :auto shows the Small look below 240 px and the Large look from it; :small and :large keep one look at every step |
| `picture:` | any value |  |  | who it shows: a character as avatar's character: takes, such as :party_leader, its face in the Large look and its map sprite in the Small look; or { face: [file, index], sprite: [file, index] } for one without an actor, either nil for an empty plate; nil an empty plate |
| `name:` | a text |  | yes | the name beside the picture |
| `name_color:` | a color name such as :primary or :rainbow, "#RRGGBB", [r, g, b] or a game text color such as 2 |  |  | the name's color; the text color by default |
| `level:` | any value |  | yes | the level as a number, which it writes after the name as "Lv 42"; nil writes none |
| `hp:` | any value |  | yes | the HP as [value, max], such as [189, 252]; nil leaves the bar empty |
| `mp:` | any value |  | yes | the MP as [value, max]; nil leaves the bar empty |
| `texts:` | `:numbers`, `:percent` | `:numbers` |  | what the Large look writes in the HP and MP bars: :numbers "189 / 252", :percent "75%" |
| `level_bars:` | an Array |  |  | thin bars across the bottom, each { value:, colors:, border: }: its share from 0.0 to 1.0 (a lambda is read every frame), its two colors and its border, such as UI::Game.level_progress of a level; none by default |

**Keys:** none

**Mouse:** none; its tooltip: shows on hover
<!-- /generated -->

<!-- nav -->
---

← [Progress](progress.md) · [All components](README.md) · [Arrow](arrow.md) →
<!-- /nav -->
