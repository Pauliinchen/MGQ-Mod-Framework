#----------------------------------------------------------------
#  quickslots_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-21: Created
#
#----------------------------------------------------------------

# Covers the Bar's quickslots, additions_quickslots.rbx, in one player's way: an old save without
# slots, a potion placed through the slot list, used by its keybind on the character picked in the
# target list, a whole-party item without a list, the last potion that dims its slot and buzzes with
# its toast, the game's locked menu, and the slots kept in the save and read again. The DLL answers
# with the values each check sets (QuickslotTopics); what it decides is the C# tests' to cover, how
# the slots and the lists look the in-game suite's.

require_relative "bar_support"

# An effect of an item or skill: what it does and on which value.
Effect = Struct.new(:code, :data_id)
# The damage part of an item or skill, by its type.
Damage = Struct.new(:type)
# An item or skill of the game's data, as far as the menus read it.
Usable = Struct.new(:id, :name, :icon_index, :scope, :occasion, :effects, :damage, :repeats) do
  # Answers whether the menu may use it: always, or from the menu only.
  def menu_ok?; occasion == 0 || occasion == 2; end
  # Answers whether it acts on allies or the user.
  def for_friend?; scope.between?(7, 11); end
  # Answers whether it acts on the user alone.
  def for_user?; scope == 11; end
end

# A party character, as far as the menus and the Bar's frames use one: hurt while their HP is below the most.
class Hero
  attr_accessor :id, :name, :hp, :mhp, :mp, :mmp, :skills, :pha, :applied
  # Makes a character.
  def initialize(id, name, hp, mhp, skills = []); @id, @name, @hp, @mhp, @mp, @mmp, @skills, @pha, @applied = id, name, hp, mhp, 10, 10, skills, id, []; end
  # Answers whether the menu shows a skill usable: while they have its MP.
  def usable?(skill); skill_cost_payable?(skill); end
  # Answers whether they can pay a skill's MP.
  def skill_cost_payable?(skill); @mp >= skill_mp_cost(skill); end
  # Answers a skill's MP cost.
  def skill_mp_cost(_skill); 2; end
  # Answers whether an item would act on them: while they are hurt.
  def item_test(_user, _item); @hp < @mhp; end
  # Takes an item's effect: heals them whole.
  def item_apply(_user, item); @applied << item.name; @hp = @mhp; end
  # Pays for an item or skill: the party's count, or the MP.
  def use_item(item); item.scope && $data_items.include?(item) ? $game_party.counts[item.id] -= 1 : @mp -= skill_mp_cost(item); end
  # Answers the face sheet.
  def face_name; "face"; end
  # Answers the face's index on its sheet.
  def face_index; 0; end
  # Answers the base level.
  def base_level; 10; end
  # Answers the share of HP left.
  def hp_rate; @hp.to_f / @mhp; end
  # Answers the share of MP left.
  def mp_rate; @mp.to_f / @mmp; end
  # Answers whether they exist, as a hidden one does not.
  def exist?; true; end
end

# The game's party: its characters and the bag's counts.
class TestParty
  attr_accessor :members, :counts, :menu_actor
  # Answers the items the party holds, in the game's order.
  def items; $data_items.compact.select { |item| @counts[item.id].to_i > 0 }; end
  # Answers how many of an item the party holds.
  def item_number(item); @counts[item.id].to_i; end
  # Answers whether the menu shows an item usable: while the party holds it.
  def usable?(item); item_number(item) > 0; end
  # Answers the characters that can act.
  def movable_members; @members; end
  # Answers every character, as the Bar's frames read them.
  def all_members; @members; end
  # Answers the lead.
  def leader; @members.first; end
  # Answers whether everyone fell.
  def all_dead?; false; end
end

# The game's system data, which the save keeps, with its menu lock.
TestSystem = Struct.new(:menu_disabled)

herb = Usable.new(5, "Miracle Drug", 176, 7, 0, [Effect.new(11, 0)], Damage.new(0), 1)
elixir = Usable.new(8, "Last Elixir", 177, 8, 0, [], Damage.new(3), 1)
bomb = Usable.new(9, "Bomb", 178, 1, 1, [], Damage.new(1), 1)
heal = Usable.new(20, "Heal", 112, 7, 0, [], Damage.new(3), 1)
granberia = Hero.new(16, "Granberia", 950, 2950)
alice = Hero.new(6, "Alice", 400, 400, [heal])

in_game_folder do
  tree = FakeTree.new
  fake = bar_dll(tree)
  # Stands in for the DLL: each topic's requests in asked, its answer what a check set in answers.
  asked = Hash.new { |hash, topic| hash[topic] = [] }
  answers = {}
  %w(read place clear plan look greyed).each do |name|
    topic = "quickslots.#{name}"
    fake.answer(topic) { |request| asked[topic] << request; answers[topic] }
  end
  boot_tree(fake, :game => BAR_GAME) do
    $data_items = [nil, nil, nil, nil, nil, herb, nil, nil, elixir, bomb]
    $data_skills = Array.new(20) + [heal]
    $game_actors = { 16 => granberia, 6 => alice }
    $game_party = TestParty.new
    $game_party.members = [granberia, alice]
    $game_party.counts = { 5 => 5, 8 => 2, 9 => 1 }
    $game_system = TestSystem.new(false)

    # The toasts shown, each [text, key].
    toasts = []
    Mod_Framework.define_singleton_method(:toast) { |text, options = {}| toasts << [text, options[:key]]; nil }
    # The lists opened through the UI layer, each [component, params, the block its close calls], as
    # a stand-in that tells its close as the framework does.
    opened = []
    list = Struct.new(:block) { def close(why = :script); block.call(nil, why); end }
    Mod_Framework::UI.define_singleton_method(:open) { |klass, params = {}, &block| opened << [klass, params, block]; list.new(block) }

    quickslots = Mod_Framework::Additions::Quickslots
    bar = Mod_Framework::Additions::Bar
    # Ten empty slots, as the DLL keeps them.
    none = Array.new(10)
    answers["quickslots.read"] = none
    answers["quickslots.look"] = Array.new(10) { [nil, nil, []] }
    step = open_bar_map
    # Presses a quickslot's keybind for a frame, as the player does on the map.
    press_key = lambda do |slot|
      $keys = { 0x30 + slot % 10 => 3 }
      step.call
      $keys = nil
      step.call
    end
    # Runs a block and tells the log lines it wrote.
    logged_lines = lambda do |&block|
      $logged = []
      block.call
      frame
      $logged
    end

    # An old save: no slots in it.
    step.call
    check("a save without slots hands the DLL no field, and the slots start empty", [asked["quickslots.read"].last, quickslots.filled?(2)],
          [{ "field" => nil, "known" => [] }, false])
    check("the slots' looks are asked with every slot's key and the free map", [asked["quickslots.look"].last["keys"], asked["quickslots.look"].last["gates"]],
          [%w(1 2 3 4 5 6 7 8 9 0), { "map_free" => true, "typing" => false, "busy" => false, "menu_locked" => false }])

    # A right click on slot 2 opens its slot list: the items the menu may use on allies, then Alice's heal.
    answers["quickslots.greyed"] = [nil, nil, "Alice lacks the MP."]
    quickslots.right_click(2)
    rows = quickslots.slot_rows(2)
    check("the slot list opens at the slot, listing the offered items with their counts, then each character's skills with the MP cost",
          [opened.last[0], opened.last[1][:slot], rows.map { |row| row[:heading] || [row[:text], row[:right]] }],
          [quickslots::SlotList, 2, ["Items", ["Miracle Drug", "5"], ["Last Elixir", "2"], "Alice", ["Heal", "2 MP"]]])
    _x, top, _width, height, edge = bar.place
    cell = Mod_Framework::UI::Engine::Layer.engine_of(quickslots.instance_variable_get(:@views)[2].__send__(:__mount)).rect
    check("it opens 2 px above the Bar at the bottom, as wide as the slot and its left at the slot's",
          [edge.to_s, opened.last[1].values_at(:next_to, :toward)], ["bottom", [[cell.x, top - 2, cell.width, height + 2], :top]])
    check("a skill the menu greys stays, faint with why", rows.last.values_at(:faint, :tooltip), [true, "Alice lacks the MP."])
    filled = none.dup
    filled[1] = ["item", 5, 0]
    answers["quickslots.place"] = filled
    placing = logged_lines.call { quickslots.place(2, rows[1]) }
    check("a pick places it, writes the slots into the save, pulses the slot and closes the list",
          [asked["quickslots.place"].last, $game_system.instance_variable_get(quickslots::FIELD), quickslots.pulse(2), quickslots.list_open?, placing.grep(/closed/)],
          [{ "slot" => 2, "entry" => ["item", 5, 0], "name" => "Miracle Drug", "caster" => nil }, filled, 1, false,
           ["quickslots: the slot list of quickslot 2 closed: Miracle Drug picked"]])

    # With the Bar as a column on the left edge, the slot list opens right of it, 2 px from it.
    kept_place = bar.method(:place)
    bar.define_singleton_method(:place) { [0, 90, 66, 300, :left, true] }
    opening = logged_lines.call { quickslots.right_click(3) }
    check("with the Bar on the left edge the slot list opens right of it, which the log says",
          [opened.last[1][:toward], opened.last[1][:next_to].values_at(0, 2), opening.grep(/opened/)], [:right, [0, 68], ["quickslots: quickslot 3: slot list opened right of the Bar"]])
    quickslots.close_list("the test")
    bar.define_singleton_method(:place, kept_place)

    # Key 2 opens the target list; picking the hurt Granberia uses the potion on her.
    answers["quickslots.plan"] = { "act" => "target_list", "reason" => nil, "toast" => false }
    press_key.call(2)
    facts = asked["quickslots.plan"].last["facts"]
    check("its keybind asks the DLL with the potion's facts, and the target list opens",
          [asked["quickslots.plan"].last.values_at("slot", "key"), facts.values_at("name", "count", "scope", "effective", "user"), opened.last[0]],
          [[2, true], ["Miracle Drug", 5, 7, 1, "Granberia"], quickslots::TargetList])
    targets = quickslots.target_rows(2)
    check("the target list shows each character's HP, greying the one it would not help",
          targets.map { |row| [row[:cells][0][:text], row[:cells][1][:text], row[:disabled], row[:tooltip]] },
          [["Granberia", "HP 950 / 2950", nil, nil], ["Alice", "HP 400 / 400", true, "No effect on Alice."]])
    answers["quickslots.plan"] = { "act" => "target", "reason" => nil, "toast" => false }
    $sounds = []
    quickslots.aim(2, granberia, true)
    check("the pick asks again with the character, and the potion acts on her with the game's sound, one fewer in the bag",
          [asked["quickslots.plan"].last["target"], granberia.applied, alice.applied, $game_party.counts[5], $sounds, quickslots.list_open?],
          [[16, "Granberia", true], ["Miracle Drug"], [], 4, [:use_item], false])

    # A whole-party item acts on everyone without a list.
    filled[5] = ["item", 8, 0]
    answers["quickslots.place"] = filled
    quickslots.place(6, { :data => ["item", 8, 0] })
    answers["quickslots.plan"] = { "act" => "all", "reason" => nil, "toast" => false }
    lists = opened.size
    granberia.applied = []
    quickslots.press(6, false)
    check("Last Elixir acts on every character at once, no list opened", [granberia.applied, alice.applied, opened.size, $game_party.counts[8]],
          [["Last Elixir"], ["Last Elixir"], lists, 1])

    # The last potion: the slot dims, and a press buzzes with the toast.
    $game_party.counts[5] = 0
    answers["quickslots.look"] = Array.new(10) { [nil, nil, []] }.tap { |looks| looks[1] = ["No Miracle Drug left.", "0", [["Miracle Drug (2)", false]]] }
    serial = quickslots.serial
    quickslots.refresh
    check("the slot reads the empty bag and dims by the DLL's look", [asked["quickslots.look"].last["facts"][1]["count"], quickslots.look(2)[0], quickslots.serial > serial],
          [0, "No Miracle Drug left.", true])
    answers["quickslots.plan"] = { "act" => "refuse", "reason" => "No Miracle Drug left.", "toast" => true }
    $sounds = []
    toasts.clear
    press_key.call(2)
    check("a press buzzes and the reason shows as a toast that a newer one replaces", [$sounds, toasts], [[:buzzer], [["No Miracle Drug left.", quickslots::TOAST_KEY]]])

    # The game locked its menu: the DLL hears it and refuses without a toast.
    $game_system.menu_disabled = true
    answers["quickslots.plan"] = { "act" => "refuse", "reason" => "The game's menu is locked here.", "toast" => false }
    $sounds = []
    toasts.clear
    quickslots.press(6, false)
    check("the locked menu goes to the DLL, and its refusal only buzzes", [asked["quickslots.plan"].last["gates"]["menu_locked"], $sounds, toasts], [true, [:buzzer], []])
    $game_system.menu_disabled = false

    # The save keeps the slots: a load reads them again from the save it brings.
    saved = TestSystem.new(false)
    saved.instance_variable_set(quickslots::FIELD, Marshal.load(Marshal.dump($game_system.instance_variable_get(quickslots::FIELD))))
    $game_system = saved
    step.call
    check("a load hands the DLL the save's slots, each known to the game's data", asked["quickslots.read"].last,
          { "field" => filled, "known" => [false, true, false, false, false, true, false, false, false, false] })
  end
end
