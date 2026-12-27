#----------------------------------------------------------------
#  root_parts_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-27: Checked that a HUD hidden as its scene ends leaves no shadow of a box no longer drawn
#      Paulinchen  2026-12-26: Checked that a viewport is held as long as something lies on it, and that a picture set for a freed
#                              tilemap is skipped, logged once a place
#      Paulinchen  2026-12-25: Checked that a root on a viewport is placed anew only once it or the viewport moves
#      Paulinchen  2026-12-24: Checked that what a script makes or puts on a viewport freed before goes onto the hidden one, logged once a place
#      Paulinchen  2026-12-23: Checked that a bubble moved off a HUD keeps a gap to it, less where only less fits
#                            - Checked that a bubble takes its preferred side while it lies clear
#                            - Took the map characters from character_support.rb, which the speech tests share
#      Paulinchen  2026-12-22: Checked that a bubble pushed past the grace turns to the other side of its character
#                            - Checked that a bubble moves off a HUD within the grace on the side it takes
#      Paulinchen  2026-12-21: Checked that a stacking hud over the same character near the screen's top goes down under the first
#      Paulinchen  2026-12-12: Checked that a root that follows at UI Size Small shows at its place over a viewport the map scrolls
#      Paulinchen  2026-12-03: Checked that huds stacking off each other and kept on the screen overlap none at its top
#                            - Checked that a root with :lift lies its lift above the character's feet, also at the map's zoom
#      Paulinchen  2026-11-09: Checked that a tilemap left on a viewport the game frees is freed with it, as RGSS3 cannot move it
#                            - Checked that a plane left on a viewport the game frees moves onto a hidden one
#      Paulinchen  2026-11-08: Checked that a root that follows lies on the scene's top viewport, above the map's screen tone
#                            - Checked that a root that follows and opened hidden shows once it may
#      Paulinchen  2026-11-06: Checked that a root under the game's windows lies on the scene's top viewport, untouched by the screen's tone
#                            - Checked that a bubble draws its body see-through and what it holds whole
#                            - Kept only the viewports a scene freed, the menu scene and the roots that follow a character, which no layer test walks
#                            - Called the engine's classes by their names under UI::Engine
#                            - Dropped the bubbles given frames or a text, which a bubble no longer takes
#      Paulinchen  2026-11-05: Opened the speech bubbles without a text, which a bubble root holds as a part
#                            - Checked that a bubble draws on its picture, above the map's pictures, and stays over a CG
#                            - Checked that a bubble given a text shows it wrapped and follows a new one
#                            - Checked that the framework's pictures leave a viewport before the game frees it
#      Paulinchen  2026-11-04: Kept a few flows of the roots a mod opens and checked each outcome on its own
#                            - Rewrote the checks as flow tests of the roots a mod opens, with the checks of
#                              marker_parts_test.rb
#                            - Checked a viewport counted as freed once RGSS refuses it
#                            - Checked a root under the game's windows tinted with the map's and the battle's screen tone, and
#                              one that keeps bright
#      Paulinchen  2026-11-01: Checked a picture whose viewport was freed, and a root fading out on or following a sprite on a
#                              viewport its scene freed
#                            - Checked a root that follows a character's sprite stacked with those on its tile, and on the
#                              character once the map rebuilds its sprites
#                            - Checked that a hidden root that follows a character leaves no room on its tile
#                            - Checked that a screen held by a name quiets the buttons under it
#                            - Checked a window that hosts its scene and a tree that takes no keys while a box outside it types
#                            - Covered a root whose menu scene another scene replaced, and an open refused telling close
#                            - Covered two roots with :menu opened in one frame
#                            - Checked a root that follows a character shown outside the scene's own map
#                            - Checked a root that follows a character at a height above its feet
#                            - Checked a root that follows hidden while it has no character to follow
#      Paulinchen  2026-10-31: Created
#
#----------------------------------------------------------------

# Covers what the roots under every window of the UI layer do that no layer test walks, in a
# booted game against FakeTree: viewports a scene freed, a menu scene of its own, and roots that
# follow a map character.

require_relative "character_support"

# The engine's sprite noting the space it is made in, as the scale layer's drawing classes do.
class Sprite
  alias_method :plain_initialize, :initialize

  # Makes a sprite in the space the code runs in now.
  #
  # @param viewport [Viewport, nil] Its viewport, nil for the screen.
  def initialize(viewport = nil)
    layer = Mod_Framework::Screen::Layer
    @mf_ui = layer.ui?
    @mf_share = layer.scene_share
    plain_initialize(viewport)
  end

  # Tells whether it is the UI's.
  #
  # @return [Boolean] Whether it is.
  def mf_ui?
    @mf_ui ? true : false
  end

  # Tells the share a game screen's sprite keeps.
  #
  # @return [Numeric, nil] The share, nil for a sprite of the game's or the framework's.
  def mf_share
    @mf_share
  end

  # Tells whether it is the world's.
  #
  # @return [Boolean] Never, here.
  def mf_world?
    false
  end
end

# A scene of the map, which the free map asks for.
MAP_SCENE = lambda do
  Object.class_eval <<-RUBY
    class Scene_Base; def terminate; end; end
    class Scene_Map < Scene_Base; end
    class Scene_Battle < Scene_Base; end
    class Scene_MenuBase < Scene_Base; def start; end; def return_scene; $returned << self; end; end
    module SceneManager; def self.call(scene_class); $called << scene_class; end; end
    class Sprite_Character < Sprite
      attr_reader :character
      def initialize(viewport, character); super(viewport); @character = character; @src_rect = Rect.new(0, 0, 32, 32); end
    end
  RUBY
end

# The game's tilemap, which lies on a viewport and, as in RGSS3, cannot be moved onto another.
class Tilemap
  # Its tileset pictures by place, as RGSS3 lists them.
  class BitmapArray
    # Makes an empty list.
    def initialize
      @pictures = {}
    end

    # Tells a picture.
    #
    # @param index [Integer] Its place.
    # @return [Bitmap, nil] The picture.
    def [](index)
      @pictures[index]
    end

    # Sets a picture.
    #
    # @param index [Integer] Its place.
    # @param bitmap [Bitmap, nil] The picture.
    def []=(index, bitmap)
      @pictures[index] = bitmap
    end
  end

  attr_reader :viewport, :bitmaps

  # Makes a tilemap on a viewport.
  #
  # @param viewport [Viewport, nil] Its viewport, nil for the screen.
  def initialize(viewport = nil)
    @viewport = viewport
    @bitmaps = BitmapArray.new
  end

  # Frees the tilemap.
  def dispose
    @disposed = true
  end

  # Tells whether the tilemap was freed.
  #
  # @return [Boolean] Whether it was.
  def disposed?
    @disposed ? true : false
  end
end

# The game's plane, which lies on a viewport and can be moved onto another.
class Plane
  attr_accessor :viewport

  # Makes a plane on a viewport.
  #
  # @param viewport [Viewport, nil] Its viewport, nil for the screen.
  def initialize(viewport = nil)
    @viewport = viewport
  end

  # Tells whether the plane was freed.
  #
  # @return [Boolean] Never, here.
  def disposed?
    false
  end
end

# A script of the game that makes a sprite on a viewport it is given, and how the game names its
# scripts in a trace.
GAME_BAR = <<-RUBY
module GameBar
  def self.make(viewport)
    Sprite.new(viewport)
  end
end
module ErrorLogWriter
  ERROR_SECTION_NUM = /^(?:Section)?{?(\\d+)}?:/
  ERROR_SECTION = /^(?:Section)?{?\\d+}?:/
end
RUBY

# A mod that makes a bar on a viewport it is given, itself or by the game's script, or puts a plane
# there.
OLD_BAR = <<-RUBY
module OldBar
  def self.make(viewport)
    Sprite.new(viewport)
  end

  def self.move(plane, viewport)
    plane.viewport = viewport
  end

  def self.borrow(viewport)
    GameBar.make(viewport)
  end

  def self.dress(pictures)
    pictures[0] = :sheet
  end
end
RUBY

# A menu scene whose spriteset shows no map character; the live map behind it lies elsewhere.
class MenuScene
end

# A scene with a spriteset whose top viewport lies over its pictures, under the game's windows.
class PictureScene
  # @return [Viewport] Its top viewport.
  attr_reader :top

  # Makes the scene and its spriteset.
  def initialize
    @top = Viewport.new
    @spriteset = Object.new
    @spriteset.instance_variable_set(:@viewport3, @top)
  end
end

in_game_folder do
  tree = FakeTree.new
  fake = tree_dll(tree)
  fake.answer("ui.edit.open") { |_request| 1 }
  fake.answer("ui.edit.close") { |_id| nil }
  fake.answer("ui.edit.view") { |_request| nil }
  boot_tree(fake, :game => MAP_SCENE) do
    ui = Mod_Framework::UI
    frame

    # Viewports a scene freed: the framework's pictures leave a viewport before the game frees it,
    # since RGSS ends the game without a word on a sprite freed after its viewport, and the frame
    # draws on (223ac085, bfe38aa9).
    after_free = []
    Sprite.class_eval do
      alias_method :test_dispose, :dispose
      define_method(:dispose) do
        after_free << self if viewport && viewport.instance_variable_get(:@disposed)
        test_dispose
      end
    end
    view = Viewport.new(0, 40)
    view.dispose
    check("a viewport counts as freed once RGSS refuses it", ui.freed?(view), true)
    view = Viewport.new(0, 40)
    picture = ui::Engine::SpriteSurface.new(nil, view)
    picture.place(0, 0, 10, 10, 0, nil)
    view.dispose
    picture.place(5, 6, 10, 10, 0, nil)
    sprite = picture.instance_variable_get(:@sprite)
    check("a picture whose viewport was freed moves onto the screen at its place", [sprite.viewport, sprite.x, sprite.y], [nil, 5, 6])
    picture.dispose
    ending = PictureScene.new
    $scene_now = ending
    fading = ui::Engine::Box.new(:at => [0, 0], :size => [100, 40], :under_windows => true, :frame => false, :fade => true, :keep => true).open
    map = $game_map
    $game_map = Struct.new(:screen).new(Struct.new(:tone).new(Tone.new(-255, -255, -255, 0)))
    frame
    10.times { Graphics.update }
    sprite = fading.base_surface.instance_variable_get(:@sprite)
    check("a root under the game's windows lies on the scene's top viewport, untouched by a dark screen tone [on it, its tone]",
          [sprite.viewport.equal?(ending.top), [sprite.tone.red, sprite.tone.green, sprite.tone.blue]], [true, [0, 0, 0]])
    $game_map = map
    30.times { frame }
    placed = 0
    sprite.define_singleton_method(:x=) { |value| placed += 1; super(value) }
    3.times { frame }
    still = [placed, sprite.x]
    ending.top.ox = 3
    frame
    scrolled = sprite.x
    fading.at = [7, 0]
    2.times { frame }
    check("a root on a viewport stays put while nothing moves, scrolls against the viewport and moves with its place [times placed, its left, its left scrolled, its left moved]",
          [still, scrolled, sprite.x], [[0, 0], 3, 10])
    fading.close
    ending.top.dispose
    Graphics.update
    check("a root fading out on the viewport its scene freed ends its fade", fading.base_surface, nil)
    check("the frame draws on", $logged.grep(/drawing the components FAILED/), [])
    $scene_now = :map

    # A battle that opens over the map takes the map's HUDs off its viewport, whose pictures come anew.
    walked = PictureScene.new
    $scene_now = walked
    hud = ui::Engine::Box.new(:at => [8, 8], :size => [100, 40], :under_windows => true, :frame => true, :elevation => 1, :fade => true, :keep => true,
                              :hide_while => lambda { !$scene_now.equal?(walked) }).open
    15.times { frame }
    drawn = lambda do
      strips = hud.instance_variable_get(:@shadow)
      pictures = [hud.base_surface] + (strips ? strips.instance_variable_get(:@surfaces) : [])
      pictures.compact.map { |surface| surface.instance_variable_get(:@sprite) }.count { |shown| shown && shown.visible }
    end
    whole = drawn.call
    $scene_now = :map
    frame
    check("a HUD hidden as its scene ends leaves no shadow of a box no longer drawn [its box and two strips before, pictures after]", [whole, drawn.call], [3, 0])
    hud.close

    # What the game left on a viewport it frees moves onto a hidden one, or is freed with it where it
    # cannot move, since RGSS ends the game when the collector frees it later (RGSS301.dll at
    # 0x111a1c).
    map_view = Viewport.new
    tilemap = Tilemap.new(map_view)
    parallax = Plane.new(map_view)
    map_view.dispose
    frame
    check("a plane left on a viewport the game frees moves onto a hidden viewport [moved, hidden, logged]",
          [!parallax.viewport.equal?(map_view), parallax.viewport.visible, $logged.grep(/moved 1 picture.*: Plane$/).size], [true, false, 1])
    check("a tilemap left on a viewport the game frees is freed with it [freed, logged]",
          [tilemap.disposed?, $logged.grep(/freed 1 picture.*: Tilemap$/).size], [true, 1])

    # A mod's bar draws on the map's viewport, which the game freed as a battle opened, as after an
    # escape (MGQ Online issue #109, RGSS301.dll at 0x110f86): made there three times, or put there.
    $RGSS_SCRIPTS = [nil, [1, "Base/Sprite", "", GAME_BAR]]
    eval(GAME_BAR, TOPLEVEL_BINDING, "{0001}", 1)
    eval(OLD_BAR, TOPLEVEL_BINDING, "Patch/Old_Bar.rb", 1)
    old_plane = Plane.new
    bars = Array.new(3) { OldBar.make(map_view) }
    OldBar.move(old_plane, map_view)
    OldBar.borrow(map_view)
    frame
    check("a sprite made and a plane put on a viewport freed before lie on the hidden viewport [the sprites, the plane]",
          [bars.map { |bar| bar.viewport.equal?(parallax.viewport) }, old_plane.viewport.equal?(parallax.viewport)], [[true] * 3, true])
    check("the log names each place once with its class, line and mod, a script of the game by its whole name",
          $logged.grep(/put a \w+ onto a hidden viewport/).map { |line| [line[/put a (\w+)/, 1], line[/close the game: (.*)/, 1]] },
          [["Sprite", "Old_Bar.rb:3 (the mod Old_Bar)"], ["Plane", "Old_Bar.rb:7 (the mod Old_Bar)"],
           ["Sprite", "(Base/Sprite):3:in `new' (called by Old_Bar.rb:11 of the mod Old_Bar)"]])
    live = Viewport.new
    check("a sprite on a live viewport stays there", OldBar.make(live).viewport.equal?(live), true)
    live.dispose

    # RGSS ends the game when the collector takes a viewport together with what lies on it (RGSS301.dll
    # at 0x10ac8e), so the viewport a script lets go of is held until nothing lies on it.
    sprites = Array.new(20) { Sprite.new(Viewport.new) }
    views = sprites.map { |each| each.viewport }
    held = Mod_Framework::UI::Engine::ViewportSprites.instance_variable_get(:@in_use)
    check("the viewport each sprite lies on is held", views.all? { |view| held[view] }, true)
    sprites.first(19).each { |each| each.dispose }
    Sprite.new(Viewport.new)
    check("a viewport is let go of once its sprite was freed, as the next viewport is put to use", views.map { |view| held[view] }, [nil] * 19 + [true])
    views.last.dispose
    check("a viewport the game frees is let go of", held[views.last], nil)

    # A picture set in the list of a tilemap that was freed ends the game too (at 0x20e93).
    town = Tilemap.new
    pictures = town.bitmaps
    OldBar.dress(pictures)
    town.dispose
    pictures[0] = nil
    2.times { OldBar.dress(pictures) }
    frame
    check("a picture set for a freed tilemap is skipped, the script named once [the picture before, log]",
          [pictures[0], $logged.grep(/skipped a picture/).map { |line| line[/close the game: (.*)/, 1] }.last], [:sheet, "Old_Bar.rb:15 (the mod Old_Bar)"])

    # A root with :menu opens in a menu scene of its own and goes back as it closes.
    $called = []
    $returned = []
    camp = ui::Engine::Window.new(:title => "Camp", :menu => true, :center => true, :width => 320)
    camp.open
    $scene_now = $called.last.new
    $scene_now.start
    camp.close
    check("it goes back from its scene as it closes", $returned, [$scene_now])
    $scene_now = :map
    lost = ui::Engine::Window.new(:title => "Camp", :menu => true, :width => 320)
    lost_whys = []
    lost.on(:close) { |why| lost_whys << why }
    lost.open
    $scene_now = Scene_Battle.new
    Scene_Base.new.terminate
    late = $called.last.new
    $scene_now = late
    late.start
    check("one whose menu scene another scene replaced closes with :scene", [lost_whys, lost.open?], [[:scene], false])
    refused_whys = []
    refused = ui::Engine::Window.new(:title => "Camp", :menu => true, :if => lambda { "A quest runs." })
    refused.on(:close) { |why| refused_whys << why }
    refused.open
    check("an open refused tells close with why", refused_whys, ["A quest runs."])
    $scene_now = :map

    # Roots that follow a map character stack above its head and hide while it does not show.
    baker = FakeCharacter.new(300, 200)
    $scene_now = CharacterScene.new([baker])
    $scene_now.map.ox = 2
    tag = ui::Engine::Box.new(:at => [0, 0], :size => [60, 20], :frame => false, :follow => baker)
    below = ui::Engine::Box.new(:at => [0, 0], :size => [40, 10], :frame => false, :follow => baker, :side => :below, :follow_gap => 2)
    second = ui::Engine::Box.new(:at => [0, 0], :size => [60, 20], :frame => false, :follow => baker)
    [tag, below, second].each { |root| root.keep = true; root.open }
    frame
    Graphics.update
    place = lambda { |root| sprite = root.base_surface.instance_variable_get(:@sprite); [sprite.x, sprite.y, sprite.viewport.equal?($scene_now.top)] }
    check("a root that follows lies above the character's head with the map's shake, on the top viewport above the map's screen tone",
          place.call(tag), [268, 144, true])

    # At UI Size Small on a 1280x960 screen the root's picture is in the UI's pixels, two to a pixel
    # of the game's, and the engine moves it by twice the scroll of the viewport it lies on.
    layer = Mod_Framework::Screen::Layer
    layer.instance_variable_set(:@factor, 2)
    layer.pick_share(0.5)
    frame
    Graphics.update
    unscrolled = place.call(tag)
    $scene_now.top.ox = 238
    $scene_now.top.oy = -48
    frame
    Graphics.update
    tag_sprite = tag.base_surface.instance_variable_get(:@sprite)
    check("at UI Size Small a root that follows shows where it lies unscrolled over a top viewport the map scrolls in the game's pixels",
          [tag_sprite.x - 2 * 238, tag_sprite.y + 2 * 48], unscrolled[0, 2])
    $scene_now.top.ox = $scene_now.top.oy = 0
    layer.instance_variable_set(:@factor, 1)
    layer.pick_share(1)
    frame
    Graphics.update
    bubble = ui::Engine::Bubble.new(:follow => baker, :keep => true).open
    frame
    Graphics.update
    bubble_sprite = bubble.base_surface.instance_variable_get(:@sprite)
    check("a bubble that follows draws its fill from its picture's corner", bubble.base_surface.bitmap.fills.first[0, 2], [0, 0])
    check("a bubble draws its body a little see-through and what it holds whole [its picture's opacity, its fill's alpha]",
          [bubble_sprite.opacity, bubble.base_surface.bitmap.fills.first[4][3].to_i], [255, ui::Engine::Bubble::OPACITY])
    $game_party = Struct.new(:in_novel).new(true)
    frame
    check("a bubble stays over its character while the game shows a CG", bubble.visible?, true)
    $game_party = nil
    bubble.close
    baker.transparent = true
    Graphics.update
    frame
    check("a root hides while its character does not show, here and in C#", [tag.visible?, tree.nodes[tag.node][:props]["visible"]], [false, false])
    baker.transparent = false
    Graphics.update
    [tag, below, second].each { |root| root.close }
    sprite = $scene_now.instance_variable_get(:@spriteset).instance_variable_get(:@character_sprites).first
    sprite.x = 284
    sprite.y = 168
    sprite_tag = ui::Engine::Box.new(:at => [0, 0], :size => [60, 20], :frame => false, :follow => sprite, :keep => true).open
    frame
    Graphics.update
    spriteset = $scene_now.instance_variable_get(:@spriteset)
    spriteset.instance_variable_get(:@character_sprites).each { |old| old.dispose }
    spriteset.instance_variable_set(:@character_sprites, [FakeCharacterSprite.new(baker, $scene_now.map)])
    frame
    Graphics.update
    check("a root that follows a sprite stays on the character once the map rebuilds its sprites", [sprite_tag.visible?, place.call(sprite_tag)], [true, [268, 144, true]])
    sprite_tag.close

    # A nameplate with :lift lies that many of the character's pixels above its feet, which grow
    # with the map's zoom.
    plate = ui::Engine::Box.new(:at => [0, 0], :size => [60, 20], :frame => false, :follow => baker, :lift => 40, :keep => true).open
    frame
    Graphics.update
    at_full = place.call(plate)
    Mod_Framework::Screen::Layer.instance_variable_set(:@zoom, 2)
    frame
    Graphics.update
    zoomed = place.call(plate)
    Mod_Framework::Screen::Layer.instance_variable_set(:@zoom, 1)
    check("a root with :lift lies its lift above the character's feet, doubled at a zoom of 200% [100%, 200%]",
          [at_full, zoomed], [[268, 140, true], [566, 300, true]])
    plate.close

    # Nameplates of three characters in a column at the screen's top, each kept on the screen and
    # stacking off the others: the topmost, whose place lies above the screen, never covers the
    # one below it once the screen's edge brings it down.
    column = [40, 72, 104].each_with_index.map do |feet, row|
      character = FakeCharacter.new(300, feet)
      character.y = row
      character
    end
    baker_scene = $scene_now
    $scene_now = CharacterScene.new(column)
    $scene_now.map.ox = 0
    plates = column.map do |character|
      ui::Engine::Box.new(:at => [0, 0], :size => [60, 20], :frame => false, :follow => character, :stacking => true, :on_screen => true, :keep => true).open
    end
    frame
    Graphics.update
    boxes = plates.map { |plate| top = place.call(plate)[1]; [top, top + 20] }
    overlapping = boxes.combination(2).count { |first, second| first[0] < second[1] && second[0] < first[1] }
    check("stacked plates kept on the screen overlap none [plates overlapping, the highest top]", [overlapping, boxes.map(&:first).min], [0, 0])
    plates.each(&:close)

    # Two nameplates over one character near the screen's top: going up would leave the screen, so
    # the second goes down under the first.
    speaker = FakeCharacter.new(300, 60)
    $scene_now = CharacterScene.new([speaker])
    $scene_now.map.ox = 0
    plates = 2.times.map { ui::Engine::Box.new(:at => [0, 0], :size => [60, 20], :frame => false, :follow => speaker, :stacking => true, :keep => true).open }
    frame
    Graphics.update
    check("a second stacking plate over one character near the screen's top goes down under the first [tops]", plates.map { |plate| place.call(plate)[1] }, [4, 28])
    plates.each(&:close)

    # Two bubbles at the left of one character: the second would have to move more than GRACE up off
    # the first, so it turns to the character's right side and stays at its spot there.
    speaker = FakeCharacter.new(300, 200)
    $scene_now = CharacterScene.new([speaker])
    $scene_now.map.ox = 0
    bubbles = 2.times.map { ui::Engine::Box.new(:at => [0, 0], :size => [60, 40], :frame => false, :follow => speaker, :side => :left, :flip => true, :stacking => true, :keep => true).open }
    frame
    Graphics.update
    frame
    Graphics.update
    check("a second bubble pushed past the grace turns to the other side and stays there [sides, second beside the character]",
          [bubbles.map { |bubble| bubble.send(:followed_side) }, place.call(bubbles[1])[0] > place.call(bubbles[0])[0] + 60], [[:left, :right], true])
    bubbles.each(&:close)

    # A bubble whose spot below its character lies under a HUD and above it only partly under
    # another, near enough to move clear within GRACE: it takes the side above, moved off that HUD.
    hud = ui::Engine::Box.new(:at => [200, 100], :size => [80, 40], :frame => false, :keep => true)
    bar = ui::Engine::Box.new(:at => [200, 195], :size => [200, 60], :frame => false, :keep => true)
    [hud, bar].each { |fixed| fixed.add(TestPart.new); fixed.open }
    bubble = ui::Engine::Box.new(:at => [0, 0], :size => [60, 40], :frame => false, :follow => speaker, :sides => [:below, :above], :keep => true).open
    frame
    Graphics.update
    check("a bubble takes the side it lies clear of the HUDs on within the grace, moved off the HUD there [side, place]",
          [bubble.send(:followed_side), place.call(bubble)[0, 2]], [:above, [282, 124]])
    [hud, bar, bubble].each(&:close)

    # The next page of a message prefers the side its first page took: below while that side lies
    # clear, though a tie takes above first; with a HUD over it there, it takes above after all.
    preferring = lambda do |fixed|
      fixed.each { |box| box.add(TestPart.new); box.open }
      next_page = ui::Engine::Box.new(:at => [0, 0], :size => [60, 40], :frame => false, :follow => speaker, :sides => [:above, :below], :preferred_side => :below, :keep => true).open
      frame
      Graphics.update
      side = next_page.send(:followed_side)
      (fixed + [next_page]).each(&:close)
      side
    end
    covering = ui::Engine::Box.new(:at => [260, 230], :size => [80, 60], :frame => false, :keep => true)
    check("a bubble takes its preferred side where it lies clear, else the side sides: picks [clear, under a HUD]", [preferring.call([]), preferring.call([covering])], [:below, :above])

    # Slime Girl A's bubble at 1280x960, beside a Leader HUD that ends at 248: far off it stays at
    # its spot, and where the HUD covers 6 pixels of it, as in the bunny scene, it moves off with
    # the gap. It keeps its side with a pixel of gap and with none as she nears the HUD, until
    # clearing it takes more than the grace of 22.
    layer.instance_variable_set(:@factor, 2)
    layer.pick_share(0.90226)
    ui::Engine::Root.forget_grace
    slime = FakeCharacter.new(300, 124)
    $scene_now = CharacterScene.new([slime])
    $scene_now.map.ox = 0
    beside_hud = lambda do |hud_width, spots|
      leader_hud = ui::Engine::Box.new(:at => [8, 8], :size => [hud_width, 96], :frame => false, :keep => true)
      leader_hud.add(TestPart.new)
      leader_hud.open
      yay = ui::Engine::Box.new(:at => [0, 0], :size => [156, 88], :frame => false, :follow => slime, :follow_gap => 8, :sides => [:above, :below], :keep => true).open
      places = spots.map do |spot|
        slime.screen_x = spot
        frame
        Graphics.update
        [yay.send(:followed_side), place.call(yay)[0]]
      end
      [leader_hud, yay].each(&:close)
      places
    end
    check("a bubble moved off a HUD keeps 2 pixels to it, or as many as the grace leaves, and its side [side, left: far off, in the bunny scene, 21 and 22 pixels to clear, too near]",
          beside_hud.call(240, [300, 289, 275, 274, 273]), [[:above, 254], [:above, 250], [:above, 249], [:above, 248], [:below, 225]])
    check("a bubble that just fits between a HUD and the screen's edge takes no gap that would push it off the screen [side, left]",
          beside_hud.call(545, [565]), [[:above, 553]])
    layer.instance_variable_set(:@factor, 1)
    layer.pick_share(1)
    ui::Engine::Root.forget_grace
    $scene_now = baker_scene

    # A prompt that follows a character and opens while its :hide_while hides it, which C# places
    # nowhere, shows over the character once it may.
    battle_near = false
    prompt = ui::Engine::Box.new(:at => [0, 0], :size => [60, 20], :frame => false, :follow => baker, :hide_while => lambda { !battle_near }, :keep => true).open
    frame
    Graphics.update
    battle_near = true
    frame
    Graphics.update
    check("a root that follows and opened hidden by its :hide_while shows over its character once it may",
          [prompt.visible?, prompt.base_surface && place.call(prompt)], [true, [268, 144, true]])
    prompt.close

    # Following a character whose sprite lies outside the scene's map, until a scene frees it (223ac085).
    $scene_now = MenuScene.new
    live_map = Viewport.new
    stranger = FakeCharacter.new(100, 120)
    Sprite_Character.new(live_map, stranger).dispose
    Sprite_Character.new(live_map, stranger)
    behind = ui::Engine::Box.new(:at => [0, 0], :size => [60, 20], :frame => false, :follow => stranger, :keep => true).open
    frame
    Graphics.update
    sprite = behind.base_surface.instance_variable_get(:@sprite)
    check("a root follows a character shown outside the scene's map on that sprite's viewport",
          [behind.visible?, sprite.x, sprite.y, sprite.viewport.equal?(live_map)], [true, 70, 64, true])
    live_map.dispose
    frame
    Graphics.update
    check("it hides once a scene freed that viewport", behind.visible?, false)
    check("the frame draws on after the viewport was freed", $logged.grep(/drawing the components FAILED/), [])
    check("no picture of the framework is freed after its viewport, and none is left noted on a freed one",
          [after_free.size, ui::Engine::ViewportSprites.viewports], [0, 0])
    behind.close
    $scene_now = :map
  end
  check("the log counts the later cases of a place as the game closes",
        $logged.grep(/put 2 more onto the hidden viewport: Old_Bar.rb:3 |skipped 1 more pictures of freed tilemaps: Old_Bar.rb:15 /).size, 2)
end
