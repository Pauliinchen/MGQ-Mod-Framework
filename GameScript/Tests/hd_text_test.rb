#----------------------------------------------------------------
#  hd_text_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Loaded the pictures' script, which the scaled copies ask for addresses
#                            - Checked that a plain start at 640x480 sets the engine's canvas and a start after a failed one does not
#                            - Checked that a script's resize while the canvas follows the window keeps the window's size and its ratio
#      Paulinchen  2026-12-22: Checked that a face the game draws is enlarged smoothly while HD Text is on, and not while it is off
#      Paulinchen  2026-12-21: Checked that the window keeps its place through the engine's resize on a move onto another monitor
#                            - Checked that a script's resize at the plain 640x480 keeps the window's place too
#                            - Checked that HD Text Limit Window has the canvas take the window's real pixels
#                            - Created
#
#----------------------------------------------------------------

# Covers HD Text against the game's Fullscreen++ and FakeBridge on a monitor at 125%: a start at
# Resolution 640x480 in Fullscreen++'s window of ratio 2 draws at 1280x960, the largest size offered,
# in the window's real 1600x1200, the window's contents at scale 2 with icons enlarged by whole
# pixels, each copy made once per icon and size, and a face smoothly; F6 steps the ratio, the canvas stays at 1280x960 in
# the bigger window, Game.ini keeping the ratio, which a script's resize leaves as they are, and HD Text Limit Window has it take the window's
# real pixels; turning HD Text off on the Display tab gives back
# the plain 640x480 canvas Fullscreen++ stretches, and above 640x480 draws the windows' contents and
# icons at the game's pixels; a move onto a monitor without scaling has the canvas follow the window
# anew, the window kept where it is through the engine's resize; a 1:1 window there stays at 640x480,
# where a script's resize keeps the window's place too.

require_relative "screen_support"

# The monitor's scaling the DLL reads, in DPI.
$dpi = 120

# What the DLL planned to enlarge, each [width, height, room width, room height, sampling].
plans = []

# The copies the DLL scaled in one pass, each [the part's x, y, width and height, the copy's width and height].
copied = []

screen, dll, _bridge = boot_screen("Fullscreen" => "0", "FullscreenRatio" => "0", "WindowedRatio" => "2") do |fake|
  fake.answer("screen.follow_canvas") do |(width, height, most_width, most_height)|
    real = [width * $dpi / 96, height * $dpi / 96]
    real[1] > 480 ? (most_height && real[1] > most_height ? [most_width, most_height] : real) + real : nil
  end
  fake.answer("screen.hold") { |before| $window << [:hold, before] if $holds_seen; nil }
  fake.answer("ui.picture.scale") do |(width, height, room_width, room_height, _fit, sampling)|
    plans << [width, height, room_width, room_height, sampling]
    [room_width, room_height, ["copy", []], ["copy", []]]
  end
  fake.answer("ui.picture.scaled_copy") do |(_sheet, _sheet_width, _sheet_height, x, y, width, height, _copy, copy_width, copy_height, _sampling)|
    copied << [x, y, width, height, copy_width, copy_height]
    true
  end
end
back = Graphics.singleton_class::BackHWND

# The framework's sharp picture scaling, Scaled, taken alone from its script, whose plan the DLL
# makes (PictureScale).
scaled = File.read(File.join(SCRIPTS_DIR, "components_pictures.rbx"))[/^      module Scaled\n.*?^      end\n/m]
load_scripts "pictures"
eval("module Mod_Framework; module UI; module Engine; #{scaled}; end; end; end")

Window_Base.send(:define_method, :create_contents) { self.contents = Bitmap.new(width - 24, height - 24) }
screen.install_classes
iconset = Bitmap.new("Graphics/System/Iconset")
message = nil

widths = []
screen.on_change("HD Text test") { widths << Graphics.width }
screen.start
message = Window_Base.new(0, 360, 640, 120)
message.create_contents
check("a start at 640x480 in Fullscreen++'s window of ratio 2 at 125% draws at 1280x960 in its real 1600x1200 with HD Text on by " \
      "default, a mod's block after the change told the game's width [the window, the factor, the size, the message window's " \
      "contents' scale, Game.ini, the widths the block read]",
      [$window, screen.factor, screen.size, message.contents.mf_scale_value, $game_ini["WindowedRatio"], widths.uniq],
      [[[:take], [:canvas, [1280, 960]], [:show, 1280, 960, false, back, 1600, 1200]], 2, "640x480", 2, "2", [640]])

message.contents.blt(4, 4, iconset, Rect.new(24, 0, 24, 24))
message.contents.blt(40, 4, iconset, Rect.new(24, 0, 24, 24))
message.contents.blt(76, 4, iconset, Rect.new(48, 0, 24, 24))
message.contents.stretch_blt(Rect.new(4, 40, 36, 36), iconset, Rect.new(24, 0, 24, 24))
message.contents.blt(4, 4, iconset, Rect.new(24, 0, 24, 24))
check("icons drawn into the contents are enlarged by whole pixels to 48x48 and one to 72x72, each copy made once per icon and size " \
      "in one pass in the DLL and kept beside the copies of its other sizes [the plans, the copies]",
      [plans, copied], [[[24, 24, 48, 48, "sharp"], [24, 24, 48, 48, "sharp"], [24, 24, 72, 72, "sharp"]],
                        [[24, 0, 24, 24, 48, 48], [48, 0, 24, 24, 48, 48], [24, 0, 24, 24, 72, 72]]])

plans.clear
face = Bitmap.new("Graphics/Faces/Actor1")
message.contents.blt(4, 4, face, Rect.new(96, 0, 96, 96))
check("a face the game draws into the contents is enlarged smoothly to 192x192 [the plans]", plans, [[96, 96, 192, 192, "smooth"]])

copies = Mod_Framework::UI::Engine::Scaled::Copies.new(false, 2 * 48 * 48 * 4)
kept = Mod_Framework::Screen::Layer.plain do
  [:a, :b, :a, :c].map { |name| copies.picture([name], [iconset, Rect.new(0, 0, 24, 24)], [48, 48], :fill, :sharp) }
end
check("a keeper of copies past its bytes lets the least recently drawn go [the copies freed: a, b, a again, c]",
      kept.map(&:disposed?), [false, true, false, false])

$window = []
Graphics.toggle_ratio
check("F6 steps Fullscreen++'s ratio to 3, its window follows at its real pixels and the canvas stays at the largest size offered, " \
      "Game.ini keeping the ratio [the window, the factor, Game.ini]",
      [$window, screen.factor, $game_ini["WindowedRatio"]], [[[:canvas, [1280, 960]], [:show, 1280, 960, false, back, 2400, 1800]], 2, "3"])

$window = []
kept_ini = $game_ini.dup
Graphics.resize_screen(640, 480)
check("a script's resize_screen(640, 480), as a mod may call it, while the canvas follows the window of ratio 3 has the window keep " \
      "that ratio's size and Game.ini its ratio [the window's last size, the canvas, Game.ini]",
      [$window.last, [Graphics.mf_native_width, Graphics.mf_native_height], $game_ini], [[:show, 1280, 960, false, back, 2400, 1800], [1280, 960], kept_ini])

_name, _help, limits, limit, limit_write, limit_options = $rows[:mf_hd_text_limit]
$window = []
limit_write.call("Window")
unlimited = [limit.call, $window, screen.factor, Mod_Framework::Settings.setting("screen_hd_text_limit")]
$window = []
limit_write.call("1280x960")
check("HD Text Limit, on the Display tab after HD Text, set to Window has the canvas follow the window of ratio 3 at its real " \
      "2400x1800, kept in the settings, and 1280x960 gives the limit back [values, the rows' order, with Window: read, the " \
      "window, the factor, the setting; the window after 1280x960]",
      [limits.call, $rows.keys.index(:mf_hd_text_limit) - $rows.keys.index(:mf_hd_text), unlimited, $window],
      [["1280x960", "Window"], 1, ["Window", [[:canvas, [2400, 1800]], [:show, 2400, 1800, false, back]], 3.75, "Window"],
       [[:canvas, [1280, 960]], [:show, 1280, 960, false, back, 2400, 1800]]])

_name, _help, values, read, write, options = $rows[:mf_hd_text]
$window = []
write.call("Off")
check("HD Text, on the Display tab after Resolution, turned off gives back the plain 640x480 canvas in Fullscreen++'s window " \
      "and greys HD Text Limit out [values, read, the tab, the rows' order, the window, the factor, HD Text Limit greyed out]",
      [values.call, read.call, options[:tab], $rows.keys.index(:mf_hd_text) - $rows.keys.index(:mf_screen_size), $window, screen.factor,
       limit_options[:disabled].call],
      [["On", "Off"], "Off", :display, 1, [[:release], [:canvas, [640, 480]], [:plus_place, 1920, 1440]], 1, true])

screen.apply("1280x960")
plans.clear
message.create_contents
message.contents.blt(4, 4, iconset, Rect.new(72, 0, 24, 24))
message.contents.blt(4, 4, face, Rect.new(0, 0, 96, 96))
check("with HD Text off, 1280x960 draws a window's contents, its icons and its face at the game's pixels, enlarged with the rest " \
      "[the contents' scale, the pictures enlarged]", [message.contents.mf_scale_value, plans], [1, []])

classes = Window.new(0, 0, 224, 124)
classes.singleton_class.send(:attr_accessor, :mf_native_contents)
made = Bitmap.new(200, 100)
classes.contents = made
check("with HD Text off, contents a script makes with Bitmap.new outside create_contents, as a translation's class change window " \
      "does, take the game's pixels too, the bitmap made freed [the scale it was made at, the contents' scale, their size, freed]",
      [made.mf_scale_value, classes.contents.mf_scale_value, [classes.contents.width, classes.contents.height], made.disposed?],
      [2, 1, [200, 100], true])
classes.dispose

screen.apply("640x480")
write.call("On")
limit_write.call("Window")
$window = []
$dpi = 96
$borders = true
$holds_seen = true
Mod_Framework::Screen.tick
$holds_seen = nil
$borders = nil
check("moved onto a monitor without scaling with HD Text Limit Window, the canvas follows the window of ratio 3 anew at its real " \
      "1920x1440, the window held where it is through the engine's resize before the DLL sizes it [the window]",
      $window, [[:canvas, [1920, 1440]], [:hold, true], [:hold, false], [:show, 1920, 1440, false, back]])
limit_write.call("1280x960")

$window = []
Graphics.ratio = 1
check("F6 back to a 1:1 window on a monitor without scaling gives back the plain 640x480 canvas with HD Text on",
      [$window, screen.factor], [[[:release], [:canvas, [640, 480]], [:plus_place, 640, 480]], 1])

$window = []
$holds_seen = true
layer_on = Mod_Framework::Screen::Layer.on?
Graphics.resize_screen(640, 480)
$holds_seen = nil
check("a script's resize_screen at the plain 640x480 holds the window where it is through the engine's resize, Fullscreen++ " \
      "placing it inside the hold [the layer on, the window]",
      [layer_on, $window], [false, [[:hold, true], [:plus_place, 640, 480], [:hold, false]]])

Mod_Framework.define_singleton_method(:toast) { |*_args| nil }
canvases = lambda do
  $window = []
  screen.start
  $window.select { |what, _size| what == :canvas }
end
Mod_Framework::Settings.store(screen::STARTING, "1280x960")
starts = [canvases.call, canvases.call]
Mod_Framework::Settings.store(screen::SETTING, "1280x960")
dll.answer("screen.fitting") { |sizes| sizes }
dll.answer("screen.engine_full") { |_request| true }
starts << canvases.call
check("a start after one that did not get far leaves the engine as it is; the plain start at 640x480 after it, and one at " \
      "1280x960 the engine's own fullscreen refuses, tell the DLL the canvas of 640x480 once",
      starts, [[], [[:canvas, [640, 480]]], [[:canvas, [640, 480]]]])
