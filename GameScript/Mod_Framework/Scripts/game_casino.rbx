#----------------------------------------------------------------
#  game_casino.rbx
#
#  Changelog:
#      Paulinchen  2026-11-19: Drew the casino's windows through the framework's view of the game's windows, placed by patch rows
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Poker, Slot and the boxes of the battle's poker and slot skills, drawn by the framework while
  # Game Screens says New Look. Poker and Slot run as on the game's 640x480 screen, as the battle
  # does, so the cards and the slot machine keep the resolution's size and every window its place
  # by the game's numbers; each window's view lies where the game places it on the art, the help
  # and the coins joined in one band at the screen's foot, by the rows below. The pointer picks,
  # turns and draws the cards and stops the reels. The game's windows run on and keep every rule,
  # key, sound, text and timing. Old Look gives every window back to the game.
  module GameCasino
    UI = Mod_Framework::UI

    # The rows of the casino's windows, each [the game's window class, what the patch sets]: on the
    # art the hands, the bet, the result, the rules and the prizes, the bet taking the wheel as an
    # amount and the result and the rules a click; the help lines and the coins joined in one band
    # the game's screen wide at the bottom middle, the wheel over the slot's coins stepping the
    # wager; the battle's gambling boxes on the art.
    ROWS = [["Window_PokerHands", { :id => :mf_poker_hands }],
            ["Window_PokerBet", { :id => :mf_poker_bet, :z => 1, :press => { :click => :C, :right_click => :B, :wheel => [:UP, :DOWN] } }],
            ["Window_PokerMessage", { :id => :mf_poker_result, :z => 1, :press => { :click => :C, :right_click => :B } }],
            ["Window_PokerManual", { :id => :mf_poker_rules, :z => 2, :press => { :right_click => :B, :active => true } }],
            ["Window_SlotBonus", { :id => :mf_slot_prizes }],
            ["Window_PokerHelp", { :id => :mf_poker_help, :box => :bottom }],
            ["Window_PokerCoin", { :id => :mf_poker_balance, :box => :bottom }],
            ["Window_CasinoDesc", { :id => :mf_slot_help, :box => :bottom }],
            ["Window_Coin", { :id => :mf_slot_coins, :box => :bottom, :press => { :wheel => [:RIGHT, :LEFT] } }],
            ["Window_BattlePokerHelp", { :id => :mf_battle_poker_help, :box => :art, :z => 1 }],
            ["Window_BattlePokerHands", { :id => :mf_battle_poker_hands, :box => :art, :z => 1 }],
            ["Window_BattleSlotBonus", { :id => :mf_battle_slot_prizes, :box => :art, :z => 1 }]]

    # The size of the slot machine's picture, which a click on stops a reel in battle.
    MACHINE_SIZE = [320, 480]

    # Lays Poker and Slot out as on the game's 640x480 screen while Game Screens says New Look, with
    # the views of their windows on the art, gives those views their ids and places, and has the
    # pointer work the cards and the slot machine.
    def self.install
      [::Scene_Poker, ::Scene_Slot].each { |scene| Screen::Layer.game_layout(scene, lambda { UI.new_look? }, :art) }
      UI::Engine::WindowView.rows(ROWS)
      UI::Game.click_scene(::Scene_Slot)
      UI::Game.art_cells(:poker_cards, :cells => lambda { Mod_Framework::GameCasino.card_cells }, :index => lambda { Mod_Framework::GameCasino.card_index },
                                       :reader => [::Spriteset_PokerTrump, :update])
      UI::Game.art_cells(:battle_slot, :cells => lambda { Mod_Framework::GameCasino.machine_cell }, :reader => [::Game_Slot, :update])
    end

    # Tells the cards of the poker that take the pointer now: the casino's while its rules are
    # closed, or the battle's poker skill's, while the player picks among them.
    #
    # @return [Spriteset_PokerTrump, nil] The cards, nil for none.
    def self.cards
      scene = ::SceneManager.scene
      if scene.is_a?(::Scene_Poker)
        rules = scene.instance_variable_get(:@manual_window)
        return nil if rules && !rules.disposed? && !rules.close?

        found = scene.instance_variable_get(:@spriteset)
      elsif scene.is_a?(::Scene_Battle)
        found = scene.instance_variable_get(:@battlepoker_spriteset)
      end
      found.is_a?(::Spriteset_PokerTrump) && found.active ? found : nil
    end

    # Tells the cells of the cards that take the pointer now, each card's place on the screen of the
    # scene, the picked one raised.
    #
    # @return [Array<Array<Integer>>, nil] Each [x, y, width, height], nil while the cards take none.
    def self.card_cells
      found = cards
      viewport = found && found.instance_variable_get(:@viewport)
      return nil unless viewport && !UI.freed?(viewport)

      box = viewport.rect
      found.instance_variable_get(:@card_sprites).map do |card|
        [box.x - viewport.ox + card.x - card.ox, box.y - viewport.oy + card.y - card.oy, ::Sprite_PokerTrump::CARD_WIDTH, ::Sprite_PokerTrump::CARD_HEIGHT]
      end
    end

    # Tells the card the poker's cursor is on.
    #
    # @return [Integer, nil] Its place from the left, nil for none.
    def self.card_index
      found = cards
      found && found.index >= 0 ? found.index : nil
    end

    # Tells the cell of the battle's slot machine while its reels spin, which a click stops.
    #
    # @return [Array<Array<Integer>>, nil] The machine's place, nil while no battle's slot spins.
    def self.machine_cell
      scene = ::SceneManager.scene
      return nil unless scene.is_a?(::Scene_Battle) && scene.instance_variable_get(:@battleslot_bonus_window) && $game_slot && $game_slot.rolling?

      [[$game_slot.x, $game_slot.y] + MACHINE_SIZE]
    end

    # Registered as the framework loads, before the mods, so a mod's patch of these windows loads
    # later and wins.
    install if defined?(::Scene_Poker) && defined?(::Scene_Slot) && defined?(::Spriteset_PokerTrump) && defined?(::Game_Slot)
  end
end
