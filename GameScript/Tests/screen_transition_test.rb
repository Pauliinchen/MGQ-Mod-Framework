#----------------------------------------------------------------
#  screen_transition_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Checked that a mod's hooks of the methods that show the screen run above 640x480
#      Paulinchen  2026-12-26: Checked the work a wipe does ahead
#      Paulinchen  2026-12-24: Loaded the pictures' script, which the wipe asks for addresses
#      Paulinchen  2026-12-21: Created
#
#----------------------------------------------------------------

# Covers the screen's transitions above 640x480 against the engine's Graphics and FakeBridge: a
# battle start at 1280x960, as the game's map runs it, keeps the frozen map in the framework's
# sprite over the whole canvas through both freezes, wipes it away through BattleStart in C# frame by
# frame and fades the black screen after it out into the battle, the engine's own freeze and
# transition never called, the pictures freed, a collection only when due, the work given to it done a piece a frame; a picture of the screen
# taken meanwhile leaves the frozen picture out, as the engine's does; the collections held in every
# frame of it; a transition without a freeze, as the title's at the game's start, fades in from black
# over the whole canvas; F5 and F6 held through a transition change nothing and a size asked for
# meanwhile shows once it ended; a freeze where no picture of the screen can be taken keeps a black
# screen; and at 640x480 the engine keeps its own freeze and transition.

require_relative "screen_support"

# The frames of the game's battle start and of the battle's fade in.
BATTLE_START = [60, "Graphics/System/BattleStart", 100]
BATTLE_FADE = 10

wiped = []
screen, _dll, _bridge = boot_screen("Fullscreen" => "0", "FullscreenRatio" => "0", "WindowedRatio" => "1") do |dll|
  dll.answer("screen.wipe_start") { |request| wiped << [:start, request]; request ? true : nil }
  dll.answer("screen.wipe") { |(_frozen, done, frames, vague)| wiped << [done, frames, vague]; true }
end
load_scripts "collector", "pictures"
Mod_Framework::UI.define_singleton_method(:living) { |id, _kind = nil| ObjectSpace._id2ref(id) }
screen.install_classes
transition = Mod_Framework::Screen::Transition
screen.start
screen.apply("1280x960")

frames = []
held = []
$frame_watch = lambda do
  sprite = transition.instance_variable_get(:@sprite)
  frames << (sprite ? sprite.opacity : :none)
  was = GC.disable
  GC.enable unless was
  held << was
end
ahead = []
transition.ahead { ahead << frames.size }
transition.ahead { raise "no such picture" }
transition.ahead { ahead << frames.size }
$engine = []
$logged = []
Graphics.freeze
picture = transition.picture
sprite = transition.instance_variable_get(:@sprite)
Graphics.freeze
kept = transition.picture.equal?(picture)
Graphics.snap_to_bitmap
snapped = $snapped
Graphics.transition(*BATTLE_START)
wipe_frames = frames.size
gone = [transition.frozen?, picture.disposed?, sprite.disposed?]
Graphics.freeze
black = transition.picture
Graphics.transition(BATTLE_FADE)
check("a battle start at 1280x960 keeps the frozen map over the whole canvas through both freezes [the picture's size, its z, the " \
      "second freeze kept it, framework sprites a picture of the screen took meanwhile]",
      [[picture.width, picture.height], sprite.z, kept, snapped], [[1280, 960], Mod_Framework::Screen::Brightness::TOP - 1, true, 0])
check("BattleStart wipes the frozen map away in C# over its 60 frames, the picture stretched over the canvas [the start, the frames done, " \
      "the frames drawn]",
      [wiped.first[1][1, 4], wiped[1..-1].map(&:first), wipe_frames],
      [[640, 480, 1280, 960], (1..60).to_a, 60])
check("the wipe does what it was given ahead, a piece after each of its first frames, a failing one logged",
      [ahead, $logged.grep(/work ahead of the next scene FAILED/).size], [[1, 3], 1])
check("the black screen after it fades out into the battle over 10 frames, every picture freed, the engine's freeze and transition " \
      "never called [the frozen map gone, its picture and sprite freed, the opacities, the black picture freed, the engine's calls]",
      [gone, frames[60..-1], black.disposed?, $engine],
      [[false, true, true], [229, 204, 178, 153, 127, 102, 76, 51, 25, 0], true, []])
check("the first transition collects, none having been seen, and the next, right after it, does not; the collections are held " \
      "in every frame of both [collections, frames held, frames]",
      [$logged.grep(/collected at a screen transition the framework draws/).size, held.count(true), held.size], [1, 70, 70])

frames.clear
$engine = []
Graphics.transition(20)
check("a transition at 1280x960 without a freeze, as the title's at the game's start, ends the engine's freeze at once and fades " \
      "in from black over the whole canvas [the engine's calls, the frames drawn, the last opacity, frozen after it]",
      [$engine, frames.size, frames.last, transition.frozen?], [[[:transition, 0]], 20, 0, false])

canvases = []
$logged = []
$frame_watch = lambda do
  canvases << Mod_Framework::Screen::Layer.canvas.dup
  screen.apply("960x720") if canvases.size == 1
  Graphics.toggle_ratio
  Graphics.toggle_fullscreen
end
Graphics.freeze
Graphics.transition(BATTLE_FADE)
$frame_watch = nil
check("F6 and F5 held through a transition the framework draws change nothing, and a size asked for meanwhile shows once it " \
      "ended [the canvases its frames drew at, the keys refused, the window ratio, fullscreen, the canvas after]",
      [canvases.uniq, $logged.grep(/refused the (ratio|fullscreen) key: the framework draws a screen transition/).size,
       $game_ini["WindowedRatio"], screen.full?, Mod_Framework::Screen::Layer.canvas],
      [[[1280, 960]], 2 * BATTLE_FADE, "1", false, [960, 720]])

shown = []
showing = Mod_Framework::Screen::DrawnWindow::SHOWING.select { |name| Graphics.respond_to?(name) }
showing.each { |name| Mod_Framework::Hooks.before(Graphics.singleton_class, name, "A mod") { shown << name } }
Graphics.freeze
Graphics.transition(1)
Graphics.fadeout(1)
Graphics.fadein(1)
Graphics.snap_to_bitmap
Graphics.wait(1) if showing.include?(:wait)
check("a mod's hooks run on each method that shows the screen", shown.uniq.sort, showing.sort)

snap = Graphics.singleton_class.instance_method(:mf_native_snap_to_bitmap)
Graphics.define_singleton_method(:mf_native_snap_to_bitmap) { raise NoMemoryError, "failed to allocate memory" }
Graphics.freeze
Graphics.singleton_class.send(:define_method, :mf_native_snap_to_bitmap, snap)
black = transition.picture
check("a freeze where no picture of the screen can be taken, as inside the game's error box, keeps a black screen, one black " \
      "pixel [frozen, the picture's own pixels, logged]",
      [transition.frozen?, [black.mf_native_width, black.mf_native_height],
       $logged.grep(/froze a black screen: no picture of the screen could be taken/).size],
      [true, [1, 1], 1])
Graphics.transition(BATTLE_FADE)

screen.apply("640x480")
$engine = []
Graphics.freeze
Graphics.transition(*BATTLE_START)
check("at 640x480 the engine keeps its own freeze and transition", [$engine, transition.frozen?],
      [[[:freeze], [:transition] + BATTLE_START], false])
