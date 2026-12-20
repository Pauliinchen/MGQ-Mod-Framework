<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Services](README.md#services)
<!-- /nav -->

# Confirm

`UI.confirm` asks the player a yes or no question in the question box, a small dialog above every
other screen. "No" is lit first, so a press of confirm out of habit never says yes. Left and Right
move the focus between the choices, confirm answers the lit choice, the Accept keybind (Y) answers yes, and the Decline
keybind (N) and cancel answer no. The box names those keys as the player bound them. One question
shows at a time: while one is open, `UI.confirm` answers false and asks nothing. A change of the
scene answers no.

The block runs once, in the frame after the answer, with true for yes and false for no, so the
press that answered never reaches the screen under the box.

## Examples

### A question

<!-- example: confirm-ask -->
```ruby
button "Sell", on_click: -> { UI.confirm("Sell 5 Herbs for 25 G?", yes: "Sell", no: "Keep") { |yes| sell_herbs(5) if yes } }
```
![A question with Keep lit](images/confirm-ask.png)

### Yes lit first

<!-- example: confirm-lit -->
```ruby
button "Restart", on_click: -> { UI.confirm("Restart the game for the new settings?", yes: "Restart", no: "Later", lit: :yes) { |yes| restart if yes } }
```
![A question with Restart lit](images/confirm-lit.png)

Light yes first only where saying yes is what the player came for, such as a restart they asked
for.

### Taking a question back

```ruby
@question = UI.confirm("Make Alice the leader?", yes: "Lead", no: "Not now") { |yes| lead(alice) if yes }
# Alice left the party:
@question.close("Alice left the party") if @question && @question.open?
```

`UI.confirm` answers a handle: `open?` tells whether the question still waits, `close(reason)`
answers it no from outside and logs the reason, and `id` tells the box's place id.

### Several choices: UI.choose

```ruby
UI.choose("The camp's fire went out.", ["Light it", "Move on", "Wait"], cancel: 2) do |index|
  light_fire if index == 0
  break_camp if index == 1
end
```

`UI.choose` asks in the same box, one question at a time with `UI.confirm`: up to two choices side
by side, more one under another. No keybind takes a choice, so only a choice the player lights and
confirms counts. Cancel takes the `cancel:` choice, which is lit first, so give it the choice that
changes nothing; so does a change of the scene and `close(reason)` on the handle it answers. The
block runs once, in the frame after the answer, with the place of the choice taken and why the box
closed: `:scene` for a change of the scene, the reason given to `close(reason)`, else `:script`, so
a question the player must see can be asked again on the next scene. The box's parts
are `#choose_box_question`, `#choose_box_0`, `#choose_box_1` and on, and `#choose_box_keys`.

### Changing the box: UI.patch

The question box is a dialog of the UI layer, so [UI.patch](patch.md)
reaches it by its id and the ids of its parts: `#confirm_box` (or the `id:` the question gives),
`#confirm_box_question`, `#confirm_box_yes`, `#confirm_box_no` and `#confirm_box_keys`, the key
line. A mod that asks with its own `id:` gives every other mod one box to change without touching
the questions of the rest:

```ruby
UI.confirm("Burn the old notes?", yes: "Burn", no: "Keep", id: :camp_burn) { |yes| burn_notes if yes }

# Another mod adds a line under that question:
UI.patch "#camp_burn" do |box|
  box.after "#camp_burn_question" do
    text "The notes of the last three nights are gone for good.", typo: :caption, color: :warning
  end
end
```

## Params

| Param | Takes | Default | About |
|---|---|---|---|
| `yes:` | a text | `"Yes"` | the yes choice's text |
| `no:` | a text | `"No"` | the no choice's text |
| `lit:` | `:no`, `:yes` | `:no` | the choice lit as the box opens |
| `id:` | a Symbol | `:confirm_box` | the box's place id, under which the player's Alt-moved place is kept |

### UI.choose

| Param | Takes | Default | About |
|---|---|---|---|
| `cancel:` | a choice's place | the last | the choice cancel takes, lit as the box opens |
| `id:` | a Symbol | `:choose_box` | the box's place id, under which the player's Alt-moved place is kept |

**Keys:** Left and Right (Up and Down for choices one under another) move the light; confirm
answers the lit choice; in `UI.confirm` the Accept keybind answers yes and the Decline keybind,
cancel and Numpad 0 answer no; in `UI.choose` cancel and Numpad 0 take the `cancel:` choice; every
other keybind is quiet while it is open

**Pad:** the d-pad moves the light; A answers it; B answers no, or takes the `cancel:` choice

**Mouse:** the pointer lights a choice and a click answers it; Alt-drag moves the box and changes
its width

<!-- nav -->
---

← [Walk to](map_walk.md) · [All components](README.md) · [Message](message.md) →
<!-- /nav -->
