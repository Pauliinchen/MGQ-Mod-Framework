#----------------------------------------------------------------
#  equip_item_list_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-21: Loaded the framework's Equipment Window of UI Additions
#      Paulinchen  2026-12-02: Covered that the worn item is read once while the cursor walks past many items
#                            - Covered that a name measured again stays kept past the most widths kept
#                            - Covered that the arrow steps make as many objects in any bag and a keystroke measures only new rows
#                            - Covered that each item is filtered once per step
#                            - Created
#
#----------------------------------------------------------------

# Covers the Equipment Window's item list over a late-game bag of thousands of swords in a booted
# game against FakeTree, as a player walks it: the cursor steps through the list on the rows read
# once, and a new item in the bag, new gear and a new favorite read them anew.

require_relative "game_lists_support"
require_relative "layer_support"
require_relative "equip_support"

# How many swords the bag holds, as a late-game bag holds.
BAG_SIZE = 2000

# Makes the hero a character of the game, so the framework keeps what it reads of him, with a bag
# of BAG_SIZE swords of three types.
#
# @return [Array] The hero and the bag.
def big_bag_party
  sword = equip_party.equips[0]
  def $data_system.weapon_types; ["", "Sword", "Axe", "Spear"]; end
  hero = Game_Actor.new(1, "Luka", [sword, nil, nil])
  def hero.equippable?(_item); true; end
  bag = Array.new(BAG_SIZE) { |place| FakeWeapon.new("Blade #{place}", 1 + place % 3, :params => [0, 0, place % 50, 0, 0, 0, 0, 0]) }
  $game_party = FakeMenuParty.new([hero])
  $game_party.instance_variable_set(:@counts, Hash[bag.map { |item| [item, 1] }])
  $game_party.define_singleton_method(:equip_items) { bag }
  [hero, bag]
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => lambda { define_game_lists; Object.const_set(:Game_Actor, Class.new(FakeHero)) }) do
    ui = Mod_Framework::UI
    [:Scene_Map, :Scene_Equip].each { |name| Object.const_set(name, Class.new(Scene_Base)) unless Object.const_defined?(name) }
    hero, bag = big_bag_party
    favorites = []
    ui::Game.define_singleton_method(:favorite_icon) { ui::Game::FAVORITE_ICON }
    $game_party.define_singleton_method(:favorite_item?) { |item| favorites.include?(item) }
    load_mod(EQUIPMENT_WINDOW_FILE, equipment_window_source)
    frame
    ui.open(Equipment_Window::EquipWindow, actor: hero)
    frame
    top = lambda { ui::Engine::Layer.tops.last }
    tree.rects[top.call.root.engine.node] = [0, 0, 640, 480]
    frame
    tell(tree, [[top.call.root.engine.find(:ew_slots).node, "submit", 0]])
    list = lambda { ui::Engine::Placement.find("#ew_item_list") }
    items = lambda { ui::Engine::Layer.send(:find_part, top.call.mount, :ew_item_list).node.params[:items] }
    step = lambda { |place| tell(tree, [[list.call.node, "change", place]]) }

    # The cursor steps on the rows read once from the bag, and each step's render asks the list's
    # filter about each item once.
    read = items.call
    asked = 0
    hero.define_singleton_method(:equippable?) { |_item| asked += 1; true }
    dialog = top.call.mount.component
    searched = 0
    original = dialog.method(:searched?)
    dialog.define_singleton_method(:searched?) { |*args| searched += 1; original.call(*args) }
    3.times { |place| step.call(place + 2) }
    check("arrow steps through a big bag show the rows read once, each item filtered once per step [same rows, the game asked about an item, filtered, rows]",
          [items.call.equal?(read), asked, searched, list.call.rows.size], [true, 0, 3 * BAG_SIZE, BAG_SIZE + 1])
    dialog.singleton_class.send(:remove_method, :searched?)

    # The same steps in a bag twice as big make about as many objects: none per item. FakeTree
    # stands in for C#, so its own objects are left out.
    faked = 0
    [:apply, :report].each do |name|
      plain = tree.method(name)
      tree.define_singleton_method(name) do |*args|
        before = GC.stat(:total_allocated_objects)
        begin
          plain.call(*args)
        ensure
          faked += GC.stat(:total_allocated_objects) - before
        end
      end
    end
    made = lambda do
      faked = 0
      before = GC.stat(:total_allocated_objects)
      [3, 4, 2].each { |place| step.call(place) }
      GC.stat(:total_allocated_objects) - before - faked
    end
    small = made.call
    grown = Array.new(BAG_SIZE) { |place| FakeWeapon.new("Edge #{place}", 1) }
    bag.concat(grown)
    grown.each { |item| $game_party.instance_variable_get(:@counts)[item] = 1 }
    ui::Engine::Serials.bump(:items)
    step.call(5)
    gained = items.call
    big = made.call
    check("the same arrow steps in a bag twice as big make about as many objects [more objects with twice the bag, under 100]", big - small < 100, true)

    # A new item in the bag, a favorite and new gear each read the rows anew.
    favorites << bag[0]
    ui::Engine::Serials.bump(:favorites)
    step.call(6)
    starred = items.call.find { |row| row[:item].equal?(bag[0]) }
    hero.equips[0] = bag[1]
    ui::Engine::Serials.bump(:gear, hero)
    step.call(7)
    check("a new item in the bag, a new favorite and new gear each show at once [the new item, the star, the new gear asked about every item]",
          [gained.include?(gained.find { |row| row[:item].equal?(bag.last) }) && gained.size == 2 * BAG_SIZE + 1, starred[:icons], asked > BAG_SIZE], [true, [ui::Game.favorite_icon], true])

    # The comparison reads the worn sword once while the cursor walks past many other swords.
    worn_reads = 0
    reader = ui::Engine::EquipInfo
    plain_of = reader.method(:of)
    reader.define_singleton_method(:of) { |item, gems = nil| worn_reads += 1 if item.equal?(bag[1]); plain_of.call(item, gems) }
    (8..80).each { |place| step.call(place) }
    check("the worn sword is read once while the cursor walks past 70 other swords [readings again]", worn_reads, 0)

    # A keystroke in the search measures only the rows it did not show before.
    cache = ui::Engine::LabelCache
    lookups = 0
    plain_width = cache.method(:width)
    cache.define_singleton_method(:width) { |text, size| lookups += 1; plain_width.call(text, size) }
    typed = lambda do |words|
      lookups = 0
      dialog.search = words
      frame
      Graphics.update
      lookups
    end
    typed.call("blade 1")
    typed.call("blade 12")
    back = typed.call("blade 1")
    check("a keystroke back to rows shown before measures none of them again [few texts measured, rows]", [back < 50, list.call.rows.size], [true, 1112])

    # A name the screen keeps showing stays measured while thousands of other names pass through.
    measured = 0
    plain_measure = cache.method(:measured)
    cache.define_singleton_method(:measured) { |bitmap, text| measured += 1; plain_measure.call(bitmap, text) }
    px = ui.font_px(:normal)
    cache.clear
    cache.width("Zantetsuken", px)
    (cache::MOST_WIDTHS - 1).times { |place| cache.width("Blade #{place}", px) }
    cache.width("Zantetsuken", px)
    cache.width("Muramasa", px)
    measured = 0
    cache.width("Zantetsuken", px)
    check("a name measured again stays kept past the most widths kept [measured again]", measured, 0)
  end
end
