<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Display](README.md#display)
<!-- /nav -->

# Badge

`badge` puts a count, a short text or a dot over the top right corner of the parts it holds, as
MudBlazor's badge. The badge is a pill in the color of what it means, its text in the plain text
color with the black outline, or with `contrast: true` in the dark or the light text color,
whichever reads better on it. A count shows "9+" above 9 and nothing at
0; `nil` shows nothing too. The badge keeps the room of its upper half above and right of what it
holds, so it never covers a neighbour, and the pointer and the keys pass through it to what it
holds. A badge that holds nothing stands alone in the room of its whole badge, such as one beside a
tab.

Buttons, tabs, commands and list rows also take `badge:` and `badge_color:` themselves, which draw
the same pill at their end, as the mod browser's Filters button does; see [Button](button.md).

Give a badge the color of what it means, as MudBlazor's badges take a `Color`; a badge is never a
grey of its own:

| Meaning | `color:` |
|---|---|
| A plain count of what is there | `:primary`, the default |
| A count of the player's own picks, such as the filters on | `:secondary` |
| Something new since the player last looked: an update, "New", new medals, unread lines | `:info` |
| Done or in order, such as installed | `:success` |
| Something to look at before it causes trouble, such as a changed mod | `:warning` |
| Broken or blocked | `:error` |

## Examples

### A count

<!-- example: badge-count -->
```ruby
badge content: $game_party.items.size do
  button "Items", on_click: -> { SceneManager.call(Scene_Item) }
end
```
![An Items button with the number of items the party carries over its corner](images/badge-count.png)

`content:` takes a lambda too, `content: -> { $game_party.items.size }`, read while the badge shows.

### A dot

<!-- example: badge-dot -->
```ruby
badge dot: true, color: :error do
  button "Skills", on_click: -> { SceneManager.call(Scene_Skill) }
end
```
![A Skills button with a red dot over its corner](images/badge-dot.png)

### A short text

<!-- example: badge-text -->
```ruby
badge content: "New", color: :info do
  button "Library", on_click: -> { open_library }
end
```
![A Library button with New over its corner](images/badge-text.png)

## Params, events and keys

Every part also takes [the params every part takes](README.md#params-every-part-takes).

<!-- generated: badge -->
A count, a short text or a dot over the top right corner of the parts it holds, as MudBlazor's badge, such as the count of unread letters on a button.

Written `badge ...` with a `do ... end` block of markup.

| Param | Takes | Default | Live | About |
|---|---|---|---|---|
| `content:` | any value |  | yes | a count, "9+" above 9 and nothing at 0, or a short text such as "New"; nil shows nothing |
| `dot:` | true, false | `false` |  | a dot instead of the content, such as for something new without a count |
| `color:` | a color name such as :primary or :rainbow, "#RRGGBB", [r, g, b] or a game text color such as 2 |  |  | the color of what it means, the primary color by default: :primary a plain count, :secondary a count of the player's own picks, :info something new, :success done, :warning something to look at, :error broken |

**Keys:** none: the keys reach the parts it holds

**Mouse:** the pointer passes through the badge to the parts it holds
<!-- /generated -->

<!-- nav -->
---

← [Avatar](avatar.md) · [All components](README.md) · [Chip set](chip_set.md) →
<!-- /nav -->
