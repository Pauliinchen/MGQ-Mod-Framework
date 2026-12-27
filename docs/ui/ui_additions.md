<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Your mod](README.md#your-mod)
<!-- /nav -->

# UI Additions

UI Additions is the part of the framework that adds to the game's own screens: the Equipment
Window in place of the game's equip screen, the Leader HUD at the top left of the map, and the Bar
along an edge of the map with ten quickslots, a button for the Message log and each window
mods put on it, and the party's faces; and the Speech Bubbles, off until the player turns them on. The player sets each on
the Mods tab of Settings:

| Row | Values | What it does |
|---|---|---|
| UI Additions | On, Off | Off hides every addition below, whatever its row says, and the game keeps its own screens |
| Equip Command | Equipment Window, Game's Screen | which screen the menu's Equip opens |
| Leader HUD | On, Off | the frame with the party leader's picture, name, level, HP, MP and level bars |
| Leader HUD Look | Auto, Small, Large | the map sprite while the frame is narrow and the face once it is wide, or one of them at every size |
| Bar | On, Off | the Bar; its windows' keybinds open them also while it is off |
| Speech Bubbles | On, Off | the story's lines in a [bubble](bubble.md) beside the character who speaks, and those of a sign or another object the player checks beside the party leader |

A save or a world that lists the Equipment Window as a mod counts it as installed, since it is
part of the framework now.

## Examples

### Asking what shows

```ruby
additions = Mod_Framework::Additions
additions.on?                # the UI Additions row
additions.equipment_window?  # Equip opens the Equipment Window
additions.leader_hud?        # the Leader HUD shows
additions.leader_hud_look    # :auto, :small or :large
additions.bar?               # the Bar shows
```

Each answers the row as the player set it now, and `false` for every addition while the UI
Additions row is Off.

### A box beside the Leader HUD

```ruby
leader_hud = Mod_Framework::Additions::LeaderHud
hud anchor: :top_left, id: :camp_quest, order: leader_hud::ORDER + 1 do
  progress value: 40, colors: [:lh_hp_left, :lh_hp_right]
end
```

The Leader HUD is a [hud](hud.md) at the top left with the id `LeaderHud::ID`, `:lh_leader_hud`
(`UI.patch "#lh_leader_hud"` names it), and `ORDER` 10 among the parts there, so a box with a
higher `order:` stands after it, further from the edge. Its width steps are those of a
[unit frame](unit_frame.md), `UI.unit_frame_steps`, starting at
`UI.unit_frame_width(Additions.leader_hud_look)`; it leaves out a step that would come nearer than
`NEIGHBOR_GAP`, 8 px, to a box of another zone in its row.

It names the colors of its bars, so a box of yours can match them: `:lh_hp_left`, `:lh_hp_right`,
`:lh_mp_left` and `:lh_mp_right` for HP and MP, which every unit frame takes, and `:lh_base_left`,
`:lh_base_right`, `:lh_job_left`, `:lh_job_right`, `:lh_race_left` and `:lh_race_right` for its
level bars. The names are the Leader HUD's: a mod that names one of them again is refused.

### A window on the Bar

```ruby
module Camp_Journal
  UI = Mod_Framework::UI

  Mod_Framework::Hotkeys.define(:camp_journal_open, key: "J", name: "[Camp Journal] Open",
                                help: "Opens the journal of the camp.", scenes: [Scene_Map])

  # The journal, which its button on the Bar and J open and close.
  class JournalWindow < UI::Component
    hotkey :camp_journal_open

    # Shows its button only on maps with a camp.
    def self.on_bar?
      $game_map.map_id == 52
    end

    # Puts the gold dot on its button while a new entry waits.
    def self.badge?
      Camp_Journal.unread?
    end

    def render
      window "Camp journal", width: 320 do
        text "The party rests by the fire."
      end
    end
  end

  Mod_Framework::Additions::Bar.button(:camp_journal, "Journal", 230, JournalWindow, :camp_journal_open)
end
```

`Bar.button(id, name, icon_index, window_class, keybind = nil)` puts a button after those there, the
framework's own for the Message log first;
a second call for the same window takes the first one's place. The button shows the icon of the
IconSet in a small box with the keybind's key at its bottom right, and its tooltip reads
"Journal (J)". A click opens the window with `UI.open`, a click on its button again closes it, and
a click on another button switches in one click. One window of the Bar is open at a time.

While the Bar shows, it claims the keybind (see
[Keybinds](hotkeys.md#a-keybind-another-part-reads)), so a press works like a click on the button.
While the Bar is off, it gives the keybind back, and the window's own `hotkey` opens it at the
framework's default place.

The window class may answer:

| Method | Answers | Without it |
|---|---|---|
| `self.on_bar?` | whether its button shows now; while it does not, the Bar leaves out its cell and narrows, and a press is refused with "not on the Bar now" | the button always shows |
| `self.badge?` | whether its button carries the gold dot, which never shows while the window is open | the button has no dot and no room for one |

The buttons dim with why while an event or a message runs, while anything types, and while a
wheel or a dialog is open; a press then buzzes. An open window of the Bar holds back no button, since
a press switches from it, but during an event or a message the buttons stay dimmed, also while the
player reads the Message log over it. The Bar is mouse only: no key steps between its
buttons.

### Your own window in place of an addition's

A mod that brings its own version of an addition's window, such as a message log of its own, gives its
button the id of the addition's button, alone or after its own prefix and an underscore:

```ruby
bar = Mod_Framework::Additions::Bar
bar.button(:camp_log_mf_message_log_button, "Camp log", 4, CampLogWindow, :camp_log_open)
```

| Button of the framework | Its id |
|---|---|
| Message log | `:mf_message_log_button` |

While your button is on the Bar, the framework's is off it and its keybind rests, also while the Bar's row
is off, so the player sees one button and one window. It does not matter which of the two joined first,
and only the id counts, never the name. Once your button leaves the Bar, as its window's `on_bar?` says,
the framework's comes back with its keybind. So end a button's id like one of these only for such a
window.

### A mod that also runs without the Bar

A mod that must run without the Bar checks it first:

```ruby
Mod_Framework::Additions::Bar.button(:camp_journal, "Journal", 230, JournalWindow, :camp_journal_open) if defined?(Mod_Framework::Additions::Bar)
```

### The window of a Bar button from your code

```ruby
bar = Mod_Framework::Additions::Bar
bar.press(Camp_Journal::JournalWindow, "the action wheel")  # as a click, refused and logged as one
bar.open_window                                              # the class of the window open, or nil
bar.open_id                                                  # its id, such as for a box that hides under it
bar.close("the journal's entry was read")                    # closes it, the reason in the log
```

These tell and close a Bar window however it opened: by the Bar, or by its own keybind while the
Bar was off.

### The party frames

The party frames show the frontline of the player's own party: the second to fourth character
while the Leader HUD shows the leader, the first to third while it is off. A mod that knows another
frontline, such as a party of several players, hands it as the party source:

```ruby
Mod_Framework::Additions::Bar.party_source do
  next nil unless Camp_Party.joined?

  frames = Mod_Framework::Additions::PartyFrames
  Camp_Party.members.map do |member|
    actor = member.actor
    { key: member.seat, player: member.player_name, color: :text, name: actor.name, face: [actor.face_name, actor.face_index],
      level: actor.level, hp: frames.percent(actor.hp_rate), mp: frames.percent(actor.mp_rate), away: member.away?,
      own_lead: member.own? && member.lead? }
  end
end
```

The block runs every 15 frames and answers the places in battle order, or `nil` for the player's
own party. A later call takes an earlier one's place.

| Key | What it holds |
|---|---|
| `key` | which place it is, so a frame keeps its look while the places change |
| `player` | the player's name for the tooltip's first line, `nil` for none |
| `color` | that name's color in the tooltip |
| `name` | the character's name, `nil` for a place without a character |
| `face` | `[face file, index]`, drawn whole |
| `level` | the level the tooltip names |
| `hp`, `mp` | the share in percent, see `PartyFrames.percent(rate)` |
| `away` | whether the player is away: the frame greys and the tooltip says so |
| `own_lead` | whether it is the player's own lead character, which the frames leave out while the Leader HUD shows it and put first while it is off |

A failing block logs once and the player's own party shows.

## The room the game's message takes

The Bar claims the band along its whole edge, and the game's message keeps out of it, see
[The room of the game's message](game_windows.md#the-room-of-the-games-message).

## Logs

The Bar logs under `bar:` in the framework's log: each button a mod adds with its keybind, each
window it opens, switches and closes with its id and why, each refused press with why, each
button of the framework that rests, with why, and comes back, the row turned on or off, and each shape the player leaves it in with the room it leaves.

<!-- nav -->
---

← [Loading](loading.md) · [All components](README.md) · [Window](window.md) →
<!-- /nav -->
