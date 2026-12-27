MGQ Paradox Mod Framework
=========================
The mod other mods of Monster Girl Quest! Paradox RPG run on.

Install, update and turn your mods on and off from the title screen,
set their options and keybinds in one place, and play every mod built on
the framework in the look you pick. It also lets the mouse work the
game's own menus, takes lag out of them, and adds the Equipment
Window, the Leader HUD, the Bar with its quickslots and the Quests
window to the game's screens.

"Speech Bubbles" under "UI Additions" on the "Mods" tab of "Settings",
experimental and off by default, shows the story's lines in a bubble
pointing at the speaker, and items you get, full heals and locked
chests as small notices that need no key. It needs "New Look"
in "Game Screens".

The player guide explains everything the framework does:

   https://github.com/Pauliinchen/MGQ-Mod-Framework/blob/main/docs/GUIDE.md


REQUIREMENTS
------------
Monster Girl Quest! Paradox RPG 3.06, untranslated or with the English
or Russian translation.

The community's mod loader must be installed: download "Patch.rb
(enable Type 1 mods)" from the MGQ wiki and put it into your Patch
folder. If you already use other Patch folder mods, you have it. The
Russian translation brings its own Patch.rb, which loads the framework
too: keep it and skip the wiki one.

   https://mgq.miraheze.org/wiki/Paradox_mods#Patch.rb_(enable_Type_1_mods)

It runs on Windows, on Linux with Wine or Proton, and on JoiPlay on
Android with the Android package. WASD, HD Text, the screen sizes,
fullscreen and the map zoom are not available on JoiPlay.


INSTALL
-------
Download the Mod Framework from the website, close the game and extract
it into your Monster Girl Quest! Paradox RPG folder (the one that
contains Game.exe). On JoiPlay take the Android package, the zip ending
in -android.

   https://mgqonline.org/mods

It should then look like this:

   Game.exe
   Patch\!Mod_Framework.rb       (sorts first, so it loads before every mod)
   Patch\Mod_Framework\          (the framework's files and ModFramework.dll)

Your mods stay in the Patch folder as before, and the framework loads
them itself. Your settings go into Patch\Mod_Framework, the logs into
the Logs folder of the game folder.

The Equipment Window, the Leader HUD, the Bar and the Quests window are
part of the framework as its UI Additions and are on from the start.
Under "UI Additions" on the "Mods" tab of "Settings" you turn the Leader
HUD, the Bar and the Quests window off, set "Equip Command" to "Game's
Screen" for the game's own equip screen, or turn all of them off with
the first row. A released Equipment_Window.rb left in Patch from before
is removed once as the game starts, and a notice says so; a copy you
changed stays but no longer loads.

On Windows and Linux, the framework sets a mark in Game.exe that lets
the game use up to 4 GB of memory from the next start, and asks at the
title whether to start the game again now. The old program stays beside
it as Game.exe.before-4gb. See "4 GB for the game" in the guide.


UPDATE
------
The framework looks for updates of itself and of your mods as the game
starts and at the title, and "Browser" in the title's Mods box counts
them. Its own update and that of a mod that runs download into
Patch\Mod_Framework\Waiting and move into place as the game starts
again, which the framework does for you; on JoiPlay the game closes
and you start it again. This is checked on Windows and should work
under Wine and Proton too, but is not checked there yet: if an update
does not move into place there, extract the framework's zip into the
game folder by hand.

If the game cannot start, download the framework again from the website
and extract it into the game folder. The website keeps every version,
so you can also take the one before. Your settings, the mods you turned
on and their order are kept.


UNINSTALL
---------
Close the game and delete !Mod_Framework.rb and the Mod_Framework folder
in Patch. To get everything back after a later install, keep
Mod_Framework.ini (your settings), Mods.ini (which mods are on and
their order) and the Message_Log folder (the story lines of your saves)
from that folder. Mods built on the framework do not work without it:
some show a message as the game starts, others only write it to their
log. Mods you turned off load again, since only the framework keeps
them off.

Game.exe keeps its 4 GB mark. To put the old program back, delete
Game.exe and rename Game.exe.before-4gb to Game.exe, as "4 GB for the
game" in the guide tells.


QUICK START
-----------
1. Start the game and press Left on the title's commands: the cursor
   moves into the Mods box.
2. Pick "Browser", open a mod's page and pick "Install".
3. Pick "Mods" to turn mods on and off and to move them with I and K.
   A change to a mod that runs already counts once the game starts
   again; "Restart now" on the bar at the foot starts it again.
4. Pick "Settings" among the title's commands, or in the game's menu:
   the game's settings, "Display", "Keybinds" and your mods' options
   under "Mods". A game setting you change counts in every save.


KEYBINDS
--------
   Y / N          accept / decline the first offer of the notices,
                  or answer a question box
   I / K          move the mod under the cursor up / down within its
                  tag in the Mod List
   1 to 0         use the quickslot of the Bar with that number
   Up             open the Message log, the story lines before this
                  one, while a story line waits for a key (also W in
                  the WASD layout); its button on the Bar opens it at
                  any time on the map
   Ctrl + arrow   jump out of a list to the part beside it
                  (on a gamepad, hold A with the d-pad)

Rebind them on the "Keybinds" tab of "Settings" and save as you leave.
"Layout" there switches between Classic and WASD. In Classic, confirm,
cancel and the directions, Up among them, stay in the game's F1 window.
In WASD they have rows there too.

The cancel key closes every window of the framework and of the mods
built on it: in Classic the one you set in F1, in WASD Esc or the key
you picked. Numpad 0 always works too. Hold the left Alt to move most
boxes with the mouse, the game's message on the map too, and to resize
many of them.


TROUBLE?
--------
The guide's troubleshooting section explains the game's messages:

   https://github.com/Pauliinchen/MGQ-Mod-Framework/blob/main/docs/GUIDE.md#troubleshooting

The log is in the Logs folder of your game folder, one per day you
played, named after the day, such as "Mod Framework 2026-11-07.log",
and "Mod Framework boot.log" tells of updates put in place and of a
framework that could not start. Crash reports are in Logs\Crashes.
Starting the game deletes the logs of earlier days, so attach the log
of the day something went wrong when you report a problem.


CREDITS
-------
The mod loader is the community's Patch.rb from the MGQ wiki (link
above). It is not included in this download.

The MGQ Paradox Mod Framework is an unofficial fan project. It is not
affiliated with or endorsed by Torotoro Resistance, the creators of
Monster Girl Quest!, or the English translation team. It contains no
game or translation files.

   https://github.com/Pauliinchen/MGQ-Mod-Framework
