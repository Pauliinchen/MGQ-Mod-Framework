# Player guide

Everything the MGQ Paradox Mod Framework does, for players. To install it, see the [README](../README.md).

- [Keybinds](#keybinds)
- [Layout](#layout)
- [The title's Mods box](#the-titles-mods-box)
- [The Mod List](#the-mod-list)
- [Settings](#settings)
- [The mod browser](#the-mod-browser)
- [Updates](#updates)
- [A save's mods](#a-saves-mods)
- [UI Additions](#ui-additions)
- [Interface](#interface)
- [Screen size](#screen-size)
- [Notices](#notices)
- [Platforms](#platforms)
- [4 GB for the game](#4-gb-for-the-game)
- [Script errors](#script-errors)
- [Logs](#logs)
- [Troubleshooting](#troubleshooting)

## Keybinds

| Keybind | What it does |
|---|---|
| **Y** / **N** | Accepts / declines the first offer of the notices, and answers a question box (see [Notices](#notices)). |
| **I** / **K** | Moves the mod under the cursor in the Mod List one place up / down within its tag, so it loads earlier / later. |
| **1** to **0** | Uses the quickslot of the Bar with that number (see [UI Additions](#ui-additions)). |
| **L** | Opens and closes the Quests window (see [UI Additions](#ui-additions)). |
| **Up** | Opens the [Message log](#interface) while a story line waits for a key; in the WASD [layout](#layout) **W** does too. |
| **Ctrl** | Held with an arrow, moves from a list to the part beside it that way, such as from the Mod List to the bar at its foot. On a gamepad, hold A with the d-pad. |

This guide names the default keybinds. To bind others, open the *Keybinds* tab of [Settings](#settings), at the title or in a game, confirm the keybind's row (*Accept Notification*, *Decline Notification*, *Move Up*, *Move Down* or *Jump Out of a List* under *Mod Framework*, or *Quickslot 1* to *Quickslot 10* under *UI Additions*) and press the new key; **Esc** keeps the old one. The new key shows yellow and counts nowhere yet: as you leave the page, the question *Save the keybinds you changed?* saves every change with *Save* or drops them all with *Cancel*. Pressing a row's old key again before that undoes its change.

The Keybinds page lists every keybind on one page: *Layout*, *Mouse*, *Click walk* and *Reset Keybinds* first, then the game's own, then the framework's under *Mod Framework*, then each mod's under the mod's name, then the quickslots, the Message log and the Quests window under *UI Additions*.

The game's own keybinds are rows by kind of job: one row does its job in every screen that has it, so one key moves it everywhere. Under *Menu*, *Previous* and *Next* (**S** and **D**) sort in Job Change and scroll the Library's text, *Use* (**Shift**) heals the party in the main menu and uses EXP items in Job Change, *Open* (**S**) opens the gems of an equipment slot, the ability sets in Abilities and the poker rules, and *Remove* (**Shift**) takes things off and hides a skill type.

- Keys the framework's windows use themselves can't be bound: the arrows, Enter, Space, Esc, Tab, Page Up, Page Down, Home, End, the Menu key, the left Alt, numpad 0, and the keys of confirm, cancel, L and R in your [layout](#layout) (in Classic the keys F1 binds, Z, X, Q and W unless you changed them; in WASD also the keys of Up, Down, Left, Right, Confirm and Cancel, W, S, A, D, E and Esc unless you moved them, and R). A key another keybind already uses can be taken: a warning names that keybind and where it is ("7 is already the key of Movement: World Map in Base Game. Confirm takes it from Movement: World Map."). *Confirm* takes the key from it, and both rows show yellow until you save: a mod's keybind then shows None until you bind one, and a game keybind follows its buttons again. *Cancel* leaves the row as it was.
- The keybinds of your mods are bound the same way, under each mod's name.
- Your keybinds are kept in the framework's settings, so they hold in every save.
- The game's own jobs for its extra buttons, Ctrl and F5, F6 and F8 come first on the page, one row per job: under *Game Window*, *Movement* and *Menu*, then under the screens that have jobs of their own, such as *Skills*, then under *Dialogue*. A job the game does in several screens is one row, such as *Remove*, which takes off equipment, gems, abilities and party members. A row shows the keys it follows dim until you bind it one of your own, so several rows may show the same key. Moved, the job answers its new key where it acts alone, the game's help there names the key, and a gamepad still works; the old key goes on doing everything else. Rows of two different screens may share a key. On a row, pressing one of the keys it follows puts it back. Where a row names two keys, such as *S or D*, either key works. *Game Window* also moves the engine's own F1 (key settings), F2 (frame rate), F12 (back to the title) and Alt+Enter (*Engine Display Mode*): moved, the old key does nothing and the new one does its work; Alt+Enter on its row puts it back.
- *Reset Keybinds*, the row under *Click walk*, forgets every key you bound in the layout in use, after a question, and drops the changes not saved yet; your keys of the other layout stay.
- Each keybind has a key in Classic and a key in WASD, and binding one changes only the [layout](#layout) in use: a keybind you moved in Classic is back on its own WASD key in WASD. A keybind whose key WASD uses itself, such as one on **E**, shows *None* in WASD until you bind it there. On a row, pressing the keybind's own default key puts it back on that key.

**Closing.** Every window of the framework and of the mods built on it closes with the game's cancel key of your [layout](#layout) (in Classic as you bound it in *F1*, **X** and **Esc** unless you changed them; in WASD **Esc**), with numpad **0** and with a gamepad's cancel. A question that has no cancel in the game closes too, and the mod asks again later. While you type into a text field, **Esc** and numpad **0** leave the field.

**The keys in a window.** The arrows move between the parts, confirm presses or goes into a box, and cancel steps back the way you came; on the part a window opened on, cancel closes it. **Tab** steps the tabs, **Q** and **W** (**Q** and **R** in WASD) turn a window's pages, such as the characters of an equipment window, and **Page Up** and **Page Down** page a list. A list wraps from its last row to its first like the game's own.

## Layout

*Layout*, the first row of the *Keybinds* tab of [Settings](#settings), picks which keys play the game; **Left**, **Right** or confirm switch it:

- **Classic** (the default): the game's own keys, as you bound them in **F1**.
- **WASD**: the keys of an online game, the same in the game, its menus, battles and every mod's windows.

| What | Classic (F1's defaults) | WASD |
|---|---|---|
| Move | the arrows | **W A S D**, and the arrows |
| Confirm, talk | **Z**, Space, Enter | **E**, Space, Enter |
| Cancel, the game's menu | **X**, Esc, numpad 0 | **Esc**, numpad 0 |
| Dash, fast text | **Shift** | **Shift** |
| Page left / right | **Q** / **W** | **Q** / **R** |
| The game's extra buttons in the menus and battles (details, favorites, filters) | **A**, **S**, **D** | **1**, **2**, **3** |
| Skip messages, held | **A** | **Ctrl** |
| Pocket Castle, the other party | **S** or **D** | **F** |
| Hide the novel window | **S** or **D** | **H** |

- The change counts at once, in every screen; a key you hold while you switch counts once you let it go. With changes on the page not saved yet, the question *Save the keybinds you changed?* comes first, and either answer switches.
- In WASD, F1's keyboard keys count for nothing; a gamepad works as before in both.
- In WASD the Keybinds page shows *Up*, *Down*, *Left* and *Right* under *Movement* and *Confirm* and *Cancel* under *Menu*: bind them to walk and pick with other keys, such as **I J K L**. They never lose their key, no other keybind may take it, and the arrows, Enter, Space, numpad **0**, the mouse and a gamepad always work. A key given up, such as **W** once *Up* sits on **I**, is free for any keybind. On *Cancel*, **Esc** puts it back on **Esc** and numpad **0** keeps its key. *Reset Keybinds* in WASD puts them back on W, S, A, D, E and Esc.
- In WASD, hold **Ctrl** to skip messages; walking left with **A** never skips one.
- The game's help texts and the framework's hints name the keys of your layout, such as "Esc or Numpad 0: Close" in WASD, whatever the game's *Button Explanation* says.
- Typing into a text field, W, A, S, D, E, R, Q, 1, 2 and 3 type their letters and digits. A field you walk onto with **W**, **A**, **S** or **D**, the arrows or Tab waits: **E**, Enter, Space or a click starts typing, and so does a key it types, such as **H**; **W A S D** and the arrows walk on past it, and Enter keeps the text and stops typing. A field you click, or one a screen opens ready to type, such as the chat by its keybind, types at once.
- Where a part reads digits itself, such as the gem colors of the Equipment Window, **1**, **2** and **3** pick there.
- Without the framework's DLL, and on JoiPlay, the game keeps Classic and the rows *Layout*, *Mouse* and *Click walk* do not show.

## The title's Mods box

The Mods box stands left of the title's commands with *Browser* and *Mods*. **Left** on the title's commands moves the cursor into it, on the command you used last, and **Right** goes back; the two share one cursor. Cancel does nothing there, as on the title's commands. Mods may add rows of their own below the two. The game's settings and your mods' options are in [Settings](#settings), a command among the title's own.

- The number on *Browser* counts the updates waiting.
- A dot on *Mods* tells that a mod failed to load, misses a mod it needs, or does not work with another mod that is on.

## The Mod List

*Mods* opens the Mod List: your mods under the tags their authors gave them in their code, each tag in the order its mods load.

![The Mod List: the framework always on, a box at the start of each mod's row](ui/images/list-boxes.png)

- **On and off:** confirm on a mod, or a click on the box at the start of its row, turns it on or off. The framework's own row is always on. Turning off a mod that others need, or turning on one that does not work with a mod that is on, asks first; turning on a mod whose requirement is off offers to turn that on too.
- **Order:** **I** and **K** move the mod under the cursor up and down within its tag, as dragging its row with the mouse does. Within a tag mods load after the mods they need, then as their authors advise, then by name, unless you move them; a mod moved against its author's advice says so on its row.
- **Details:** **Right** shows the mod's description and what it needs; **Left** or cancel goes back to the list.
- **The restart bar:** a change to a mod that already runs counts once the game starts again. A bar at the foot says so, and *Restart now* on it starts the game again. **Ctrl** with **Down** reaches it from the list. Closing the Mod List after such a change asks *Restart now* or *Later*.
- Cancel on the list closes the Mod List.

A mod's tag says when it loads, and only its author sets it, in the mod itself: *Framework* mods load as the game starts, *Title* mods add to the title screen, *Default* mods load as you start a new game or load a save, and *Data* mods, which change the game's data, load right after them. A mod that names no tag is Default.

The Equipment Window is part of the framework, so it has no row here: see [UI Additions](#ui-additions).

## The mod browser

*Browser* lists the mods of [mgqonline.org](https://mgqonline.org/mods) as cards with their screenshots, three across and two down, or as rows; *List view* and *Card view* switch them, and the browser opens the next time as you left it.

![The mod browser's cards, each with its screenshot, version, author, upvotes and badge](ui/images/list-mod-cards.png)

- **Moving around:** **Up** and **Down** pick the bar at the top or the mods, confirm moves inside, and cancel goes back out and, from there, closes the browser. In the bar, **Left** and **Right** reach *Mods*, *Collections*, the view, *Update all* and *Refresh*; **Tab**, or a gamepad's **L** and **R**, switch *Mods* and *Collections* from anywhere.
- **Search:** **Down** from the bar's buttons types into *Search*, which looks through the names, summaries, authors and keywords; **Enter** keeps it and cancel clears it.
- **Filters:** **Right** from the search reaches *Filters*, which opens the filters at the left of the mods, the cards two across beside them, and shuts them again. *Clear filters* clears every pick, **Left** and **Right** step the order (recently updated, newest, most downloaded, most upvoted or by name) and the platform, and confirm ticks a category, a game a mod works with, a language or a keyword, each with how many mods have it. The mods narrow at once, the bar says how many show of all, and *Filters* counts your picks.
- **A mod's page:** confirm or a click on a mod opens its page: a big screenshot, its description, or the changes of the version you have, and what to check before installing it: whether it is safe to add to or remove from a running save, the mods it does not work with, its known issues, options, keybinds, the games and languages it is made for, its credits, license and links. Cancel or *Back* goes back to the mods.
- **Install, update, remove:** the page's buttons install, update or remove the mod and open its pages in your web browser. A mod that needs another not installed asks to install both. Installing a mod that does not work with one that is on asks first and installs it turned off. A box in the middle shows the install with a bar of how far it came and closes by itself, or stays with why nothing changed. A mod tagged Data has no *Install* or *Update*: you install it and its updates by hand from its page on the website, and *Update all*, the number on *Browser*, a collection's install and a save's install leave it out. A mod that is not running installs and updates at once; one that runs asks whether to start the game again, and *Later* leaves it for the next start.
- **Collections:** a collection's *Install* installs and turns on every mod of it in its order, then asks whether to turn your other mods off.
- **Upvotes:** cards and pages show each mod's upvotes. *Upvote* on a mod's page upvotes a mod this game installed or updated with the browser, and pressing it again takes the upvote back; upvote a mod you put into the `Patch` folder yourself on its page of the website. Mods are only upvoted, never voted down.

The game upvotes without an account, with an install key: a random number it makes once and keeps in `Patch\Mod_Framework\Install.ini`. It sends the key only to mgqonline.org with its downloads and upvotes, and never shows or logs it. Turn *Upvotes* off under *Mod Framework* in the options, and the website forgets the key with its upvotes.

The browser never removes the framework itself; see [Uninstall](../README.md#install) in the README.

## Updates

The framework looks for updates of itself and of your mods as the game starts and at the title; the number on *Browser* counts them, and *Update all* installs them.

- A mod that is not running updates at once.
- The framework's update brings the framework's own files, the [UI Additions](#ui-additions) with them. A released `Equipment_Window.rb` from the time the Equipment Window was a mod of its own is removed once, and a notice says so; a copy you changed stays but no longer loads.
- An update of the framework, or of a mod that runs already, downloads into `Patch\Mod_Framework\Waiting` and takes its place as the game starts again. The framework's own update asks first, then starts the game again for you; for a mod, *Restart now* does, or the next start.
- A mod may need another mod at a newer version, such as an online mod whose server asks for its latest release. The game then names the update, and *Update and restart* installs it and starts the game again.
- Going back to the title (*To Title*, a game over, F12) keeps the game and its mods running; a mod you turn on there loads as you start or load the next game. A mod you turn off or update while it runs counts once the game starts again: as the Mod List or the browser closes with such a change, it asks *Restart now* or *Later*, with *Later* lit.
- The game starts again by starting its own `Game.exe` once more, with the options it was started with, such as `console` or `test`. This is checked on Windows; on Linux with Wine or Proton it should work too but is not checked yet, see [Platforms](#platforms). On JoiPlay it closes instead: start it again yourself.

**If the game cannot start** after an update, download the framework again from [mgqonline.org/mods](https://mgqonline.org/mods) and extract it into the game folder. The website keeps every version, so you can also take the version before the one that does not start.

## A save's mods

A save remembers the mods it was made with. When you load a save whose mods are turned off or missing now, a window over the save list names each of them and what happens to it ("turns on", "installs", "not on the site"), and the mods you have in another version after them.

- Its first button does all it can: *Turn on and load*, *Install and load* or *Install, turn on and load*. In a game it reads *Restart and load*: the game starts again and loads the save.
- A mod the website does not have you get from its author and put into the `Patch` folder; the window says so.
- *Load anyway* loads the save with the mods you have on, and *Back* or cancel goes back to the save list.

A mod may also ask for the mods a place of its own needs, such as an online world, in a window of the same kind.

## Settings

*Settings* is the game's own Config remade as the place of every setting: the game's, the framework's and your mods'. It opens from *Settings* among the title's commands, before any save is loaded, and from *Settings* in the game's menu. The game and its translation still build their own rows, so every row the installed game and translation have shows, in their order.

A tab row runs over the rows: the game's rows first (*General*; the newest English translation shows its own *General* and *Extra*), then *Display*, *Keybinds* and *Mods*. **Left** and **Right** pick a tab, which shows a short help and its rows under it at once; confirm or **Down** goes into them, and cancel or **Numpad 0** goes back to the tab row; cancel there closes Settings. In the rows, **Up** and **Down** pick a row, **Left** and **Right** or a click on a value's arrows change it, and confirm moves it on, opens its box or list, or presses a button.

- **One for all saves:** a game setting you change, such as a volume or *Auto Dash*, counts in every save and at the title, and a setting you never changed stays as each save has it. They are kept in `Patch\Mod_Framework\Mod_Framework.ini`, which updates keep.
- **Autosave** (on *General*): the game autosaves whenever you open the menu from the map. *5 Minutes* (the default) and *10 Minutes* autosave on opening the menu only once that much time passed since the last autosave or since the game started or loaded; *Every Menu* does as the game does, and *Off* never autosaves on opening the menu. Winning a battle still autosaves and counts.

### Display

- **Display Mode:** *Window* shows the game in a window of the *Resolution*'s size; *Borderless* covers the whole monitor, see [Screen size](#screen-size). The keybinds *Display Mode* (**F5**) and *Engine Display Mode* (**Alt+Enter**) switch between the two too.
- **Resolution** and **UI Size:** see [Screen size](#screen-size).
- **Theme:** opens the Theme window in place of Settings, where you pick the look, Monarch, Legacy or Game's Default (see [Interface](#interface)), and the colors of every part of it; Settings comes back as it closes. It takes the place of the game's *Window Color*.
- **Game Screens:** *New Look* (the default) shows the game's menus as windows over the map in your theme, the title's commands in the same look as its Mods box, and lets you type a name the game asks for into a field beside the character's face; *Old Look* keeps the game's own full-screen menus, windows, title and letter grid. A change counts from the next menu opened.
- **Interface Positions:** *Default* puts every window and box you moved back where it starts.
- **Notice Corner:** the corner the notices of every mod show in.
- **Animations:** whether the windows and pages slide and fade, or land where they go at once.
- **Button Explanation:** the game's own row.

### Keybinds

Every keybind of the game, the framework and your mods, see [Keybinds](#keybinds) and [Layout](#layout), with the rows *Mouse* and *Click walk* (see [the mouse](#interface)). At the title, a mod that loads only in a game shows its keybinds once it has run once, so you can bind them before a game starts; the page's last line says so. Leaving the tab with a changed keybind asks to save it first.

### Mods

Your mods with options on the left, the options of the mod under the cursor on the right. Confirm or **Right** goes into the rows, cancel comes back to the mods, and cancel there goes back to the tab row.

![The Mods tab: the mods on the left, the framework's options on the right](ui/images/options_list-beside-mods.png)

- **At the title** a mod that loads only in a game shows the options it had when it last ran, while it is on in the Mod List; the list's last line says so. What you pick there counts once a game starts or loads. A mod's rule of one playthrough, such as a level cap, is greyed out at the title and says it can be changed only in a game; it stays as each save has it.
- **Mod Framework:** **Quick Gear Previews**, **Picture Cache**, **Long Item Lists** and **Quick Party List**, the fixes of the lag in the game's own menus, each On until you turn it off; **Show UI Errors**, Off unless you turn it on, while On a mistake in a mod's windows also shows "UI error in <mod>. See the log."; **Upvotes**, whether the mod browser can upvote mods.
- **UI Additions:** the rows of the [UI Additions](#ui-additions).
- Mods made for Mod Config Remake show their rows here too; the Remake is no longer needed.

The framework's settings are kept in the same file, the same in every save.

## UI Additions

The framework adds to the game's own screens. Each addition has a row under *UI Additions* on the *Mods* tab of [Settings](#settings) and is on from the start, all but *Speech Bubbles*; a change counts at once and is the same in every save.

- **UI Additions:** *Off* hides every addition below, whatever its row says, and the game keeps its own screens.
- **Equip Command:** *Equipment Window* makes the menu's *Equip* open one window with the equipment slots, the items for each and how they would change the stats; *Game's Screen* keeps the game's.
- **Leader HUD:** a frame at the top left of the map with the party leader's picture, name, level, HP, MP and how far they are to their next base, job and race level. Hold **Alt** and drag it to move it, or its side to make it wider or narrower in six steps.
- **Leader HUD Look:** *Auto* shows the leader's map sprite while the frame is narrow and their face once it is wide; *Small* and *Large* keep one of them at every width.
- **Bar:** a bar along an edge of the map, at first in the middle of the bottom, with ten quickslots, a button for the [Message log](#interface), the Quests window and each window your mods put on it, and the faces of the party's frontline, each with HP and MP: the second to fourth character while the Leader HUD shows the leader, the first to third while it is off. A click on a quickslot, or its keybind **1** to **0**, uses the item or skill it holds, as the game's menus would; a right click on a slot, or a click on an empty one, lists what it can hold. A button, or its keybind shown at its corner, opens its window and closes it again; one window of the Bar is open at a time. Hold **Alt** and drag the Bar to another edge, or drag its edge or corner to reshape it into one row, two rows or a column. The game's message keeps out of the band the Bar takes. While the Bar is off, the windows' keybinds still open them.
- **Quests:** a window with the main quest as Amira tells it, her side quests, and what your companions ask for on the board of the Pocket Castle, in the words of the game. Its button on the Bar or **L** opens it. **Up** and **Down** pick a quest, whose whole text shows beside the list; **Page Up** and **Page Down** read on, and a click or confirm on *Side quests* or *Companion quests* folds the group. Hold **Alt** and drag the window to move or resize it. While a mod shows a Quests window of its own, this one's button and keybind rest, and neither this row nor *Quest Portraits* changes the mod's window.
- **Quest Portraits:** *Sprites* shows Amira and the companions in the Quests window by their map sprite, *Faces* by their face.
- **Speech Bubbles:** experimental, *Off* by default. *On* shows the story's lines in a bubble beside the character who speaks; it needs *Game Screens* on *New Look*. *Off* keeps the game's message box. Older versions of the game, such as 2.41, have no such row.
  - The speaker's face, or their map sprite, sits in a round pin on the bubble's corner that points at them, and the bubble follows them.
  - A speaker who is not on the screen, such as a companion not on the map, or whom the framework cannot tell for sure gets the same bubble without the point, in the middle of the left or right half of the screen. Hold **Alt** and drag to move it until the next line.
  - Items you get, and gold, new skills, full heals and locked chests where no more talk follows, show as small notices in the *Notice Corner* that need no key.
  - Signs, books and other objects you check show beside your party leader, without a name or a face, until someone speaks or the map changes.
  - Other lines without a speaker's name, such as narration, keep the message box and wait for a key.
  - In a scene with a full-body picture the line shows in a box over the Bar, the two lines before it above it.
  - The letters appear one after another. Confirm shows the rest of the page at once, and the message skip works as before.

  ![Luka's line in a bubble beside him, his face in the pin that points at him](ui/images/speech-beside.png)

The quickslots are kept in each save.

## Interface

**Look.** The look you pick in the Theme window sets the colors of every window, box and frame of the mods built on the framework, and of the game's own windows:

- **Monarch** (the default): dark maroon with a gold edge in a black rim, and gold titles.
- **Legacy**: black glass with a thin grey edge.
- **Game's Default**: the game's own windows in the game's *Window Color* (*Settings → Display → Theme*), and the mods' boxes in the same colors.
- Mods may add looks of their own.

With Monarch or Legacy the game's Window Color has no effect. *Game Screens* *Old Look* keeps the game's own window skin, in the look's window back, and only the mods' windows and boxes wear the whole look. Texts are outlined in black in every look.

**The mouse.** The mouse works every window of the framework: hover, click, double click, drag and the wheel, which scrolls the list or text it points at. The pointer and the cursor of the keys are apart: the row under the pointer gets a frame and a click picks it, while confirm always picks the row of the cursor, wherever the pointer is. The wheel scrolls a list and leaves the cursor on its row; **Up** or **Down** goes on from there, and **Left**, **Right** or confirm first brings it back into sight. The game's own lists and menus work the same way, and a right click there goes back. In a round menu around the hero the pointer picks as the arrows do, and whichever you moved last counts. A right click on some parts opens a menu of what you can do with them.

**Message log.** Its button on the Bar opens the *Message log* on the map at any time, and **Up** opens it while a story line waits for a key: every line of the story, newest at the bottom, each with the speaker's face, or their map sprite, and name, and a faint marker with the place's name where the place changed: its title, or the map's own name where the game gives it none. The marker of the lines in view stays at the top as you scroll. Up and Down scroll a line, Page Up and Page Down a page, the mouse wheel and the scrollbar work too, and **Left** and **Right** go to the place before and after. Cancel, **Numpad 0** or a click outside closes it. Bind a key of your own to it in the *Message log* row of *Settings → Keybinds*. In a scene with a full-body picture, the *Log* button opens it too. The novel scenes keep the game's own backlog.

The log has no limit. Each save remembers how far its story had got, so after you load it the log shows what was said up to that save. The lines lie in `Patch\Mod_Framework\Message_Log`, a file for each playthrough, about 7 MB for 50,000 lines; nothing deletes them. A save also keeps its last 300 lines itself, so a save you take to another computer without that folder still shows those.

Two rows of the *Keybinds* tab of [Settings](#settings), under *Layout*, turn the mouse off; both are on at first and act at once:

- *Mouse* off: no clicks, no pointing, no wheel and no moving of boxes with **Alt**. The keys turn it back on. The Bar's buttons need the mouse.
- *Click walk* off: a click on the map walks nowhere. Clicks in windows and on messages still work, and so does the right click.

On the map and on the game's messages the mouse plays too, in both layouts:

- A click on a message, anywhere on the screen, moves it on as confirm does; a right click as cancel does. While the game asks you to pick, only its own choices take a click.
- A click on the map walks there. A click on a person walks up and talks, on a chest opens it, on a door or an entrance goes through it, on a sign reads it. A direction, confirm, cancel or another click stops the walk. A right click opens the game's menu.
- A mod may take clicks on characters of the map, such as other players; a click on such a character goes to that mod instead.

**Moving and resizing.** Hold the left **Alt** and every box you can move gets an outline with its name:

- Drag inside a box to move it. The game's message box on the map moves too, and its name box and choices follow it.
- Drag its edge or corner to resize it, where it lets you.
- Double-click a box to put it back where it starts.
- While **Alt** is held, the mouse only moves and resizes; clicks don't reach the boxes.
- A box keeps its place in every save; *Interface Positions → Default* puts every box back, those of every mod.

## Screen size

The game can draw at a bigger size than its 640x480, with the same view and layout: everything is bigger, and text and window frames are drawn at the bigger size, so they stay sharp. Pictures and faces have no more detail than before; they are scaled up smoothly. *Display Mode*, *Resolution*, *HD Text*, *HD Text Limit* and *UI Size* are rows on the *Display* tab of [Settings](#settings). Experimental.

- **Resolution:** the size of the game's window, 4:3 like the game: 640x480 (the default), 800x600, 960x720, 1024x768 and 1280x960. Confirm opens the list of the sizes whose window fits the monitor the game is on, under the size shown; the size in use is greyed out. The list is the only way to change it: **Left** and **Right** leave the row as it is. The size changes at once and is the same in every save; a screen open at the time looks sharp once it is opened again. Larger sizes are not offered, since they draw too slowly for 60 frames a second.
- **HD Text:** *On* (the default) draws text, icons and window frames sharp at the window's real pixels at every size, and enlarges faces, CGs, battlers and title pictures smoothly. At *Resolution* 640x480 in a window that **F6** made bigger, or on a monitor with scaling such as 125%, the game then draws at the window's real size, as a bigger *Resolution* would, with the same view, up to 1280x960 (see *HD Text Limit*); a bigger window shows that picture enlarged, since larger pictures draw too slowly. **F6** keeps sizing the window. Icons are enlarged by whole pixels at every size, so they stay crisp. *Off* draws text, icons and the windows' insides at 640x480 and enlarges them with the rest of the game, as before.
- **HD Text Limit:** how large that window picture of *HD Text* gets. *1280x960* (the default) stops at 1280x960, which runs at 60 frames a second. *Window* draws it at the window's full real size, such as 1600x1200 for a doubled window at 125% scaling, so text and icons stay sharp there too; the game can then slow down, to about 50 frames a second at 1440x1080 and 37 to 46 at 1920x1440. It is greyed out while *HD Text* is off.
- **UI Size:** how big every window and text is, the game's own and those of the framework and every mod built on it: *Small* at half and *Medium* at three quarters of the resolution's size, *Large* as big as everything else. The map, pictures, battlers, battle backgrounds and CGs keep the resolution's size. Smaller windows get more room: those at an edge stay at the edge, help windows span the width, and lists show more rows and, where they fit, more columns. The message box and the battle log keep their width in the middle at the bottom. A menu open while you change it keeps its size until it closes; the title and the map take it at once. At 640x480 only *Large* is offered.
- **Map zoom:** the mouse wheel zooms the map from 50% to 200% while the pointer is on the map, on no window, and no event runs; a list under the pointer keeps the wheel for itself. It works on every map but those a mod turns it off for, and has no row in the options; like the bigger sizes, it needs the framework's DLL and the engine file below, and never works on JoiPlay. Each map and each loaded save starts at 100%, and a save keeps the view of 100%. Clicks on the map reach the tile under the pointer at every zoom.
- **Fullscreen:** at every *Resolution*, 640x480 included, *Display Mode* *Borderless*, the keybind *Display Mode* (**F5**) or *Engine Display Mode* (**Alt+Enter**) fills the whole monitor the game is on, the taskbar too, and *Window* gives it back: the picture is the largest 4:3 size of the monitor, such as 1920x1440 on a 2560x1440 monitor, past the largest *Resolution*, drawn sharp at that size, in the middle with black around it; leaving it gives back the window at the size picked. **Alt+Enter**, the engine's own fullscreen, does the same as **F5**; only where the engine's own fullscreen is already on does it leave it. **F6** (window size) works as always in the 640x480 window and does nothing in fullscreen and above 640x480, since the size comes from *Resolution*. Whether the game shows fullscreen is kept in `Game.ini` as the game keeps it, so the next start shows the same.
- **Display scaling:** on a monitor with scaling, such as 125%, the game takes the monitor's real pixels once it shows above 640x480, in fullscreen or with *HD Text* on, so Windows no longer stretches it. The 640x480 window keeps the size the scaling gives it, with *HD Text* off too, and moved onto a monitor with other scaling it takes that monitor's.
- **A start that fails:** a start at a bigger size or in fullscreen that does not get far, such as after a crash, makes the next start use the 640x480 window and says so.
- The bigger sizes need the framework's DLL and the game's engine file `RGSS301.dll` 3.0.1.1, which the framework changes in memory only, after checking every byte it changes. With another engine file *Resolution* offers 640x480 alone, **F5** and **Alt+Enter** keep the game's and the engine's own fullscreen and the wheel does not zoom the map; without the DLL and on JoiPlay the rows do not show.

## Notices

The notices of every mod share one corner, the *Notice Corner* on the *Display* tab of [Settings](#settings): toasts, which slide in and fade out by themselves, and offers, such as an invite, with *Accept* and *Decline*. **Y** and **N** answer the first offer, or click its buttons. Notices show above every window, and while a corner runs out of room they get smaller first.

## Platforms

- **Windows:** everything works.
- **Linux** with Wine or Proton, on the Steam Deck too: the same download. Starting the game again after an update and the [4 GB change](#4-gb-for-the-game) are checked on Windows and should work here too, but are not checked yet. If an update does not take its place, close the game, download the framework from [mgqonline.org/mods](https://mgqonline.org/mods) and extract its zip into the game folder by hand.
- **JoiPlay** on Android: version [0.2.2](https://github.com/Pauliinchen/MGQ-Mod-Framework/releases/tag/v0.2.2) is the last one with an Android package. Install its zip ending in `-android` the same way. A tap is a left click and Back a right click, and a text field opens the phone's keyboard while you type. Keybinds and **Alt** need a keyboard plugged into the phone. The game cannot start itself again there: where it would, it tells you so and closes, and you start it again.

The framework's windows need its `ModFramework.dll`. Where the DLL cannot run, such as the PC download on JoiPlay, the game's own windows still wear the Monarch look, but nothing can be changed: no settings are kept, the mouse does not work the game's windows, the Mods box does not show, and the windows of mods built on the framework do not open. *Settings* is the game's own Config then, with its settings kept in each save, and opens only from the game's menu; the options of your mods that the game's own Config can show go there instead.

## 4 GB for the game

The game is a 32-bit program, which Windows gives 2 GB of memory unless its program says it can
use 4 GB. A long session with many mods can need more than 2 GB, and then the game closes without a
message. So each time the game starts on Windows or Linux, the framework checks your `Game.exe` and
sets that mark where it is missing. It counts from the next start on, so the title asks whether to
start the game again now or later. Your old program stays beside it as `Game.exe.before-4gb`. Where
`Game.exe` cannot be changed, such as in a game folder that cannot be written to, a message at the
title tells why, once for each reason. This is checked on Windows; under Wine and Proton it should
work too but is not checked yet.

While Windows 11's Smart App Control is on, or still in its evaluation mode, the framework leaves
`Game.exe` as it is: Smart App Control blocks a changed program, and in its evaluation mode it may turn
itself on later. The game then keeps using up to
2 GB, and the title tells so once. Once Smart App Control is off, the framework sets the mark at the
next start.

If an antivirus blocks or removes the changed `Game.exe`, allow it there. To put the old program
back, close the game, delete `Game.exe` and rename `Game.exe.before-4gb` to `Game.exe`. The framework
sets the mark again at the next start.

## Script errors

A script error that would close the game takes it back to the map instead:

- **In a menu or another screen**, the screen closes and the map comes back.
- **On the map**, the event whose script failed ends, and the dialog offers *End event* to stay as
  you are or *Reload map* to set the map up anew where you stand.
- **In a battle**, the battle ends as fleeing it would: as an escape, without a reward or a
  defeat, and the event that started it goes on as after an escape. A battle that cannot be fled,
  or whose party has fallen, counts as lost, as the game's own defeat has it: the event goes on as
  after a defeat, or the defeat scene plays. An error while the battle is already being won counts
  as won, and what was handed out stays; one while it is being lost counts as lost, and the game
  goes on as after a defeat scene.
- **In a defeat scene**, the rest of the scene is skipped, and the game goes on as after every
  defeat, usually to Hades. Whatever the scene sets back for another try at the fight is set back;
  Ilias' evaluation and the choice of another difficulty are skipped.
- **In a scene the Library replays**, the replay ends and the Library comes back, with your game as
  you left it.

When the game runs out of memory, it goes back to the map the same way, after letting go of the
pictures it keeps for later. The dialog then says so, names no mod and asks you to start the game
again soon, since only a new start frees all of the memory.

A dialog then tells what stopped and where the crash report is. When the error came from a mod, it
names the mod and offers *Turn off \<mod>* for the next start, beside *Keep it*. It says "likely" when
the mod did not raise the error itself, such as when its code called the code that failed. When the
error came in the game's own code that mods change, it says which mods "may be involved"; it offers
to turn one off only when it names a single mod, else *OK*, and leaves the rest to the Mod List.
When no mod could be named, it says so and offers *OK*. Cancel takes the choice that changes
nothing: *End event*, *Keep it* or *OK*. An error while a message or a choice is drawn on the map
ends the event that shows it, as for an error of the event itself, and drops the message.
The dialog waits while the title, game over or a scene of the story shows. Nothing is saved for
you, so save soon after.

A second error within 10 seconds of the way back, or an error on the title, the save screen, the
game over screen or a screen opened from the title, still closes the game. Its error window then
tells in plain words what happened, which mod it came from and where the report is; after running
out of memory it says that instead of naming a mod.

### An error outside the scripts

An error in the game's own program, such as in the engine or a graphics driver, cannot be rescued:
the game has to close. The framework then writes a crash report, its name ending in `program.txt`,
and a window says in which file the error came, whether almost no memory was left, and where the
report is. This works on Windows and under Wine and Proton, where it is not checked yet. An error
that Windows ends the game for at once, such as damaged memory, still closes it without a window.

### The crash report

Every script error gets a report of its own in the `Logs\Crashes` folder of the game folder, named
after the time it came, such as `Logs\Crashes\2026-12-20 18-30-12.txt`; the dialog or the error
window names it. Send it to the mod's author. Its top sums the error up:

- what failed, and the line of the mod's code and of the game's code it came through;
- which mod it is put down to, in the dialog's words, and what the game did about it.

Below follow the screens that were open, the map, the event (the map event and its page, or the
common event with its name), the battle, the versions of the game, the framework and every mod as
the Mod List shows them ("no version" for a mod no source knows) with whether it is on, the whole
trace, and the last 30 lines of the log of the day before the error. `errors.txt` in the game folder still holds the game's own report.

## Logs

The framework writes what it does into the `Logs` folder of the game folder, one log per day you played, named after the day, such as `Mod Framework 2026-11-07.log`, and `Mod Framework boot.log` when it could not start at all. Starting the game deletes the framework's logs of earlier days, so attach the log of the day something went wrong when you report a problem.

## Troubleshooting

| Message or problem | What to do |
|---|---|
| The game does not start after an update | Download the framework again from [mgqonline.org/mods](https://mgqonline.org/mods) and extract it into the game folder; you can also take the version before. Your settings stay. |
| "\<mods> did not load." | The mods named failed as the game started; the others loaded all the same. The Mod List tells why on each mod's row, and the log has the details. Update the mod, or turn it off. |
| "Some files are in Patch\Patch and do not load." | A zip was extracted into the `Patch` folder instead of the game folder, so its files sit in a second `Patch` folder inside it, where they do not load. Delete the folder the message names (for `Patch\<folder>\Patch` the whole `Patch\<folder>`), then extract the zip again into the game folder, the one with `Game.exe`. |
| A dot on *Mods* in the title's Mods box | A mod failed to load, misses a mod it needs, or does not work with another mod that is on. The Mod List names it on its row. |
| "Mods cannot be installed from the game here." | The framework's DLL cannot run on this system. Install mods by hand: extract them into the game folder. |
| "Nothing changed: \<why>" | An install, an upvote or a change in the Mod List did not go through, and the line says why. When the site could not be reached, your internet connection is down, or something such as a firewall keeps the game from reaching mgqonline.org. When your changes could not be saved, close programs that may hold files in `Patch\Mod_Framework` and try again. |
| "Mod Framework: your settings cannot be saved. Restart the game." | The settings file could not be read, such as while another program held it. Start the game again. |
| "The game closes now. Start it again to use your changed mods." | The game cannot start itself again here, such as on JoiPlay. Start it again yourself. |
| "A script error in \<mod> stopped …" | A mod's script failed and the game went back to the map, see [Script errors](#script-errors). Turn the mod off if it happens again, and send its author the crash report the dialog names. |
| "The game ran out of memory, which stopped …" | The game went back to the map, but little memory is left. Save and start the game again. See [4 GB for the game](#4-gb-for-the-game). |
| "The game has to close because it ran out of memory." | Start the game again. If it happens often, see [4 GB for the game](#4-gb-for-the-game), and turn off mods that add many pictures. |
| "The game has to close because of an error outside its scripts." | The engine, a driver or another program inside the game failed, see [An error outside the scripts](#an-error-outside-the-scripts). Start the game again. If it happens often, update your graphics driver and send the report the window names. |
| "The game has to close because of a script error." | A second error came right after the way back to the map, or the error came where there is no way back. Start the game again; the window names the mod it came from, if any. |
| "UI error in \<mod>. See the log." | A mod's window went wrong. Send that mod's author the log of the day. Turn the message off with *Show UI Errors*. |
| Windows blocks `Game.exe`, or an antivirus removes it | Allow it in the antivirus, or put back the program from before, as [4 GB for the game](#4-gb-for-the-game) tells. |
| A save asks to turn on or install mods | It was made with mods that are off or missing now, see [A save's mods](#a-saves-mods). |
