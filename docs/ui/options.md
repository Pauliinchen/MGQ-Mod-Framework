<!-- nav -->
[Mod Framework](../../README.md) › [UI components](README.md) › [Your mod](README.md#your-mod)
<!-- /nav -->

# Options

`Mod_Framework::Options` adds the rows of your mod to the Mods tab of Settings, the game's Config
remade, at the title and in a game. The player picks a mod on the left, and its rows show on the
right; its keybinds are on the Keybinds tab. A row joins its mod by the name in brackets its name
starts with, "[Camp Notes] ...".

## Examples

### Rows of your own

```ruby
module Camp_Notes_Options
  Mod_Framework::Options.add(:camp_notes_count, "[Camp Notes] Show Count",
                             "Whether the menu's Notes command shows how many notes there are.",
                             { 1 => "On", 0 => "Off" }, 1) { |value| Mod_Framework.log("Show Count: #{value}") }

  Mod_Framework::Options.keep(:camp_notes_corner, "[Camp Notes] Corner", "Where the notes window opens.", ["Left", "Right"],
                              -> { Mod_Framework::Settings.setting("camp_notes_corner") || "Left" },
                              ->(value) { Mod_Framework::Settings.store("camp_notes_corner", value) })
end
```

- `Options.add(key, name, help, values, default) { |value| }` keeps a value in the save, as the game
  keeps its own options. `values` gives each value its name, or `[name, help]`. The block runs with
  the new value. Settings keeps the player's pick once for every save, as it keeps the game's own
  settings: a save loaded later takes it, and a value the player never changed stays each save's own.
- `rule: true` on `Options.add` marks a rule of one playthrough, such as a level cap: it stays in
  each save alone, and at the title the row is greyed out with "You can change this only in a game."
- `Options.value(key)` reads the player's pick, else the default, such as while no game is loaded.
- `Options.keep(key, name, help, values, read, write)` keeps a value your mod keeps itself, the same
  in every save, such as in [Settings](settings.md): `values` lists the texts the row shows (or a
  lambda answers them), `read` answers the current one, and `write` takes the one picked. The rows
  ask `read` again every few frames while they show, so a value your mod changes elsewhere shows.
- Both take `disabled: -> { ... }` (greyed out while true), `if: -> { ... }` (shown only while
  true) and `list: true` (the row changes only through the list of its values that confirm opens
  under its value, the one in use greyed out; Left and Right leave it, and its value shows with a
  small down arrow in place of the arrows, as on the framework's *Resolution*).
- `tab: Mod_Framework::Options::DISPLAY_TAB` shows the row on the Display tab of Settings instead of
  under your mod, for a setting of the screen or the look; `tab: Mod_Framework::Options::GENERAL_TAB`
  on `Options.add` puts it among the game's own rows, before Defaults and Return.
- `Options.mods` lists the mods that have rows that show now, and `Options.rows_of("Camp Notes")`
  the rows of one.
- An [options list](options_list.md) shows the rows in a window of your own.

### At the title

The title's command Settings opens the same screen before any save is loaded. The framework and
the Framework and Title mods run there, so their rows show as in a game. A mod that loads only
on entering a game shows the rows it had when it last ran, while it is on in the Mod List: a pick
for a row of `Options.add` counts in the next save loaded or game started, and a pick for a row of
`Options.keep` waits and goes to your `write` once your mod adds the row again. A row with `if:`
or `disabled:` shows only in the game, since only the running game can answer it. Under the list of
the mods a dim line says "A mod's options show here once it has run once." Every keybind is on the Keybinds
tab, those of the mods that are on but do not run there among them.

### A row greyed out

A mod greys out a row of *Settings → Mods*, such as one it sets for the player, through the rows of
`#mf_mod_options_list`; the row keeps its help and takes no change:

```ruby
Mod_Framework::UI.patch "#mf_mod_options" do |t|
  t.rows "#mf_mod_options_list" do |rows|
    rows.map { |row| row[:key] == :camp_notes_count ? row.merge(disabled: true) : row }
  end
end
```

## Mods made for Mod Config Remake

The framework keeps the interface of Mod Config Remake and the Mod Config Menu, so a mod made for
them works unchanged: its rows inserted into `NWConst::Config::MOD_CONTENTS` show in *Settings → Mods*.
`ModConfigRemake::Keys` is there only while the DLL works, so check `defined?(ModConfigRemake::Keys)`
before a keybind row.

<!-- nav -->
---

← [Mod](mod.md) · [All components](README.md) · [Keybinds](hotkeys.md) →
<!-- /nav -->
