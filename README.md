# MGQ Paradox Mod Framework

*The mod other mods of Monster Girl Quest! Paradox RPG run on.*

[![Latest release](https://img.shields.io/github/v/release/Pauliinchen/MGQ-Mod-Framework?include_prereleases&label=download)](https://github.com/Pauliinchen/MGQ-Mod-Framework/releases/latest)

Install, update and turn your mods on and off from the title screen, set their options and
keybinds in one place, and play every mod built on the framework in the look you pick.

<p align="center">
  <img src="docs/ui/images/list-mod-cards.png" alt="The mod browser's cards: a screenshot, the name and version, the author, the upvotes and whether a mod is installed or has an update" width="48%">
  <img src="docs/ui/images/drawer-filter-list.png" alt="The mod browser with its filters open beside the cards" width="48%">
  <img src="docs/ui/images/options_list-beside-mods.png" alt="Settings → Mods: the mods on the left, the options of the framework on the right" width="48%">
  <img src="docs/ui/images/page_view-groups.png" alt="A window of a mod built on the framework: the bag's items in groups that fold, the one under the cursor described beside them" width="48%">
</p>

- **Mods from the title screen:** the Mods box left of the title's commands opens the *Browser*, which installs, updates and removes the mods of the [website](https://mgqonline.org/mods), and *Mods*, the Mod List, which turns your mods on and off and sets their order, before a game starts.
- **One loader for every mod:** each mod loads when the tag in its own code says, after the mods it needs and in the order you set, and only while it is on. A save remembers its mods and offers to turn on or install the ones missing.
- **Updates without trouble:** an update of the framework or of a mod that runs waits until the game starts again, and *Restart now* starts it for you. On JoiPlay the game closes and you start it again.
- **Settings:** the game's own Config remade as the place of every setting, at the title and in a game: the game's own rows, *Display*, the keybinds of the game and of the mods on *Keybinds*, and the options of every mod on *Mods*, in place of Mod Config Remake; mods made for the Remake keep working.
- **Your interface:** three looks for every mod built on the framework and for the game's own windows, Monarch, Legacy and the game's own window color. While you hold the left **Alt** you can move most boxes, the game's message on the map too, and resize many of them.
- **WASD:** *Layout* in *Settings → Keybinds* switches from the game's own keys, *Classic*, to WASD. Mouse, arrow keys and gamepad work in both.
- **The game's menus in your look:** *Game Screens* in *Settings → Display* shows them as windows over the map, on by default. The *Theme* window changes the colors of every part and saves your own themes.
- **Bigger and sharper:** *Settings → Display* has the resolution up to 1280x960, fullscreen, the size of the interface, and sharp text and icons at every size. The mouse wheel zooms the map.
- **Crash guard:** a script error takes you back to the map instead of closing the game, names the mod that likely caused it and offers to turn that mod off.
- **Safe saves:** when saving fails, such as on a full drive, the save from before stays as it was and the game tells you why.
- **Autosave:** *Autosave* in *Settings* picks how often opening the menu saves, every 5 minutes at most by default.
- **Speech bubbles:** *Speech Bubbles* under *UI Additions* in *Settings → Mods*, experimental and off by default, shows the story's lines in a bubble pointing at the speaker, signs and other objects you check beside the party leader, and items you get, full heals and locked chests as small notices that need no key. It needs *New Look* in *Game Screens*.
- **Message log:** its button on the Bar opens every line of the story so far at any time on the map, and **Up** while a story line waits for a key; **Left** and **Right** in it go to the place before and after.
- **UI Additions:** the Equipment Window in place of the game's equip screen, the Leader HUD with the party leader at the top left of the map, and the Bar along an edge of the map with ten quickslots on **1** to **0**, a button for the Message log, the Quests window and each window mods put on it, and the faces of up to three characters of your frontline; and the Quests window on **L** with the main quest, the side quests and what your companions ask for. Each has its row in *Settings → Mods*.
- **The mouse on the game's menus:** click a row to pick it, right-click to go back, and scroll with the wheel. The pointer never moves the cursor of the keys. *Mouse* and *Click walk* in *Settings → Keybinds* turn it off, in general or for walking.
- **Less lag in the game's menus:** quicker gear previews in the equip screen and the shop, a picture cache that no longer empties itself whole, long item lists that draw only the rows in view, and a party list in the menu that keeps its faces.
- **For modders:** windows, dialogs, HUD boxes, lists, forms, notices, menus and wheels in a few lines of Ruby, with the keys, the mouse and a gamepad working by themselves.

## Requirements

- **Monster Girl Quest! Paradox RPG 3.06**, untranslated or with the English or Russian translation.
- **The community's mod loader:** the `Patch.rb` from [*Patch.rb (enable Type 1 mods)*](https://mgq.miraheze.org/wiki/Paradox_mods#Patch.rb_(enable_Type_1_mods)) on the MGQ wiki, in your `Patch` folder. The Russian translation brings its own `Patch.rb`, which loads the framework too: keep it and skip the wiki one.
- **Windows**, **Linux** with Wine or Proton, or **JoiPlay** on Android with version 0.2.2, the last one with an Android package. WASD, HD Text, the screen sizes, fullscreen and the map zoom are not available on JoiPlay.

## Install

1. Download the Mod Framework from the [website](https://mgqonline.org/mods), or `MGQ-Mod-Framework-<version>.zip` from the [latest release](https://github.com/Pauliinchen/MGQ-Mod-Framework/releases/latest). On JoiPlay take the zip ending in `-android` from version [0.2.2](https://github.com/Pauliinchen/MGQ-Mod-Framework/releases/tag/v0.2.2).
2. Close the game and extract the zip into the folder that contains `Game.exe`.

You then have `!Mod_Framework.rb` and a `Mod_Framework` folder in your `Patch` folder. The `!` puts the framework first, so it loads before every mod and then loads your mods itself. Your mods stay in the `Patch` folder as before. Your settings go into `Patch\Mod_Framework`, the logs into the `Logs` folder of the game folder.

The Equipment Window, the Leader HUD, the Bar and the Quests window are part of the framework as its UI Additions and are on from the start: turn the Leader HUD, the Bar and the Quests window off under *UI Additions* in *Settings → Mods*, set *Equip Command* there to *Game's Screen* for the game's own equip screen, or turn all of them off with the first row. A released `Equipment_Window.rb` left in `Patch` from before is removed once as the game starts, and a notice says so; a copy you changed stays but no longer loads.

On Windows and Linux, the framework sets a mark in `Game.exe` that lets the game use up to 4 GB of memory from the next start, and asks at the title whether to start the game again now. The old program stays beside it as `Game.exe.before-4gb`. See [4 GB for the game](docs/GUIDE.md#4-gb-for-the-game).

**Update:** the framework looks for updates of itself and of your mods as the game starts and at the title, and *Browser* in the title's Mods box counts them. Its own update and that of a mod that runs download into `Patch\Mod_Framework\Waiting` and move into place as the game starts again, which the framework does for you. On JoiPlay the game closes and you start it again. This is checked on Windows and should work under Wine and Proton too, but is not checked there yet: if an update does not move into place there, extract the framework's zip into the game folder by hand. If the game cannot start, download the framework again from the [website](https://mgqonline.org/mods) and extract it into the game folder; the website keeps every version, so you can also take the one before. Your settings, the mods you turned on and their order are kept.

**Uninstall:** close the game and delete `!Mod_Framework.rb` and the `Mod_Framework` folder in `Patch`. To get everything back after a later install, keep `Mod_Framework.ini` (your settings), `Mods.ini` (which mods are on and their order) and the `Message_Log` folder (the story lines of your saves) from that folder. Mods built on the framework do not work without it: some show a message as the game starts, others only write it to their log. Mods you turned off load again, since only the framework keeps them off. `Game.exe` keeps its 4 GB mark: to put the old program back, delete `Game.exe` and rename `Game.exe.before-4gb` to `Game.exe`, see [4 GB for the game](docs/GUIDE.md#4-gb-for-the-game).

## Quick start

1. Start the game and press **Left** on the title's commands: the cursor moves into the Mods box.
2. Pick *Browser*, open a mod's page and pick *Install*. Cancel goes back a step at a time and then closes the browser.
3. Pick *Mods* to turn mods on and off and to move them with **I** and **K**. A change to a mod that runs already counts once the game starts again: the bar at the foot says so, and *Restart now* on it starts the game again.
4. Pick *Settings* among the title's commands, or in the game's menu: your mods' options are on its *Mods* tab, the keybinds on *Keybinds*.

## Keybinds

| Keybind | What it does |
|---|---|
| **Y** / **N** | Accept / decline the first offer of the notices, or answer a question box |
| **I** / **K** | Move the mod under the cursor up / down within its tag in the Mod List |
| **1** to **0** | Use the quickslot of the Bar with that number |
| **Up** (also **W** in the WASD layout) | Open the Message log while a story line waits for a key |
| **Ctrl** + arrow | Jump out of a list, or out of a window's area that the plain arrows stay in, to the part beside it; on a gamepad, hold A with the d-pad |

Rebind them in *Settings → Keybinds*, at the title or in a game. In Classic, confirm, cancel and the directions, **Up** among them, stay in the game's F1 window. In WASD they have rows there too. The cancel key closes every window of the framework and of the mods built on it: in Classic the one you set in F1, in WASD **Esc** or the key you picked. Numpad **0** always works too.

## For modders

A mod built on the framework describes its screens with components, as MudBlazor does on the web, and the framework lays them out, draws them in the player's look, moves the focus and renders again when the data changes. This is a whole mod, a Purse command in the game's menu that opens a window with the party's gold:

```ruby
module Purse_Check
  UI = Mod_Framework::UI

  # A window with the party's gold.
  class PurseWindow < UI::Component
    def render
      window "Purse", width: 200 do
        text "#{UI::Game.gold} G", align: :end
        button "OK", on_click: :close
      end
    end
  end

  UI.patch "Window_MenuCommand" do |menu|
    menu.after("#formation") { command "Purse", id: :purse_check, on_click: -> { UI.open(PurseWindow) } }
  end
end
```

Every part and call has a page with examples, pictures and every param; the [UI components](docs/ui/README.md) index tells what each is for. Start with [Component](docs/ui/component.md) (params, state and events) and [Mod](docs/ui/mod.md) (your files, tags, title mods, the restart, installs and updates). The [Equipment Window](GameScript/Mod_Framework/Additions/Equipment_Window.rbx) of UI Additions is a whole mod built on the public calls, and the [tutorial](docs/ui/tutorial.md) walks through it step by step. Your mod states its tag and the mods it needs in its own code (`MOD_TAG`, `MOD_REQUIRES`, see [Mod](docs/ui/mod.md#tags-when-your-mod-loads)); tell your players on its page of the website that it needs the Mod Framework.

### Components

<!-- components -->
- **Your mod:** [Component](docs/ui/component.md) · [Mod](docs/ui/mod.md) · [Options](docs/ui/options.md) · [Keybinds](docs/ui/hotkeys.md) · [Settings](docs/ui/settings.md) · [Hooks](docs/ui/hooks.md) · [Screen](docs/ui/screen.md) · [Pictures](docs/ui/pictures.md) · [Loading](docs/ui/loading.md) · [UI Additions](docs/ui/ui_additions.md)
- **Roots:** [Window](docs/ui/window.md) · [Dialog](docs/ui/dialog.md) · [HUD](docs/ui/hud.md) · [Popover](docs/ui/popover.md) · [Wheel](docs/ui/wheel.md)
- **Layout:** [Stack](docs/ui/stack.md) · [Container](docs/ui/container.md) · [Grid](docs/ui/grid.md) · [Paper](docs/ui/paper.md) · [Card](docs/ui/card.md) · [Drop zone](docs/ui/drop_zone.md) · [Aside](docs/ui/aside.md) · [Divider](docs/ui/divider.md) · [Slides](docs/ui/slides.md) · [Drawer](docs/ui/drawer.md) · [Group](docs/ui/group.md) · [Expansion panels](docs/ui/expansion_panels.md)
- **Navigation:** [Tabs](docs/ui/tabs.md) · [Menu](docs/ui/menu.md) · [Breadcrumbs](docs/ui/breadcrumbs.md)
- **Buttons and forms:** [Button](docs/ui/button.md) · [Text field](docs/ui/text_field.md) · [Autocomplete](docs/ui/autocomplete.md) · [Numeric field](docs/ui/numeric_field.md) · [Checkbox](docs/ui/checkbox.md) · [Switch](docs/ui/switch.md) · [Slider](docs/ui/slider.md) · [Dial](docs/ui/dial.md) · [Rating](docs/ui/rating.md) · [Color picker](docs/ui/color_picker.md) · [Radio group](docs/ui/radio_group.md) · [Toggle group](docs/ui/toggle_group.md) · [Form](docs/ui/form.md) · [Select](docs/ui/select.md) · [Hotkey field](docs/ui/hotkey_field.md) · [Options list](docs/ui/options_list.md)
- **Display:** [Text](docs/ui/text.md) · [Field](docs/ui/field.md) · [Image](docs/ui/image.md) · [Icon](docs/ui/icon.md) · [Avatar](docs/ui/avatar.md) · [Badge](docs/ui/badge.md) · [Chip set](docs/ui/chip_set.md) · [Timeline](docs/ui/timeline.md) · [Alert](docs/ui/alert.md) · [Progress](docs/ui/progress.md) · [Unit frame](docs/ui/unit_frame.md) · [Arrow](docs/ui/arrow.md) · [Tooltip](docs/ui/tooltip.md) · [Key help](docs/ui/key_help.md) · [Help line](docs/ui/help_line.md) · [Header](docs/ui/header.md) · [Slot row](docs/ui/slot_row.md) · [Stat grid](docs/ui/stat_grid.md) · [Lines](docs/ui/lines.md) · [Contents](docs/ui/contents.md)
- **On the map:** [Marker](docs/ui/marker.md) · [Bubble](docs/ui/bubble.md) · [HUD](docs/ui/hud.md#over-a-characters-head) · [Map characters](docs/ui/map_characters.md) · [Walk to](docs/ui/map_walk.md)
- **Services:** [Confirm](docs/ui/confirm.md) · [Message](docs/ui/message.md) · [Number](docs/ui/numeric_field.md#the-number-box-uinumber) · [Task](docs/ui/task.md) · [Menu](docs/ui/menu.md#a-menu-of-your-own-uimenu) · [Needed mods](docs/ui/needed_mods.md) · [Replace window](docs/ui/replace_window.md) · [Game windows](docs/ui/game_windows.md) · [Replace scene](docs/ui/replace_scene.md) · [Redraw scene](docs/ui/redraw_scene.md) · [Patch](docs/ui/patch.md) · [Speaker list](docs/ui/speaker_list.md)
- **Notices:** [Toast](docs/ui/toast.md)
- **Your own drawing:** [Drawn](docs/ui/drawn.md)
- **Lists:** [List](docs/ui/list.md) · [Log](docs/ui/log.md) · [Table](docs/ui/table.md) · [Pagination](docs/ui/pagination.md) · [Page view](docs/ui/page_view.md)
- **Game parts:** [Command](docs/ui/command.md) · [Game data](docs/ui/game_data.md)
- **Looks:** [Colors](docs/ui/colors.md) · [Themes](docs/ui/themes.md) · [Theme window](docs/ui/theme_window.md)
<!-- /components -->

## Documentation

- [Player guide](docs/GUIDE.md): the Mods box, the Mod List, Settings, the mod browser, updates, the looks and [troubleshooting](docs/GUIDE.md#troubleshooting).
- [UI components](docs/ui/README.md): for modders, every part and call of the framework.
- [Developer notes](docs/DEVELOPER.md): building, testing and how the framework works inside.

## Disclaimer

The MGQ Paradox Mod Framework is an unofficial fan project. It is not affiliated with or endorsed by Torotoro Resistance, the creators of Monster Girl Quest!, or the English translation team. It contains no game or translation files.
