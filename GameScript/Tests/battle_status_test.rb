#----------------------------------------------------------------
#  battle_status_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-26: Checked that the battle log's list reads the codes of an item's name
#      Paulinchen  2026-12-25: Checked that the refresh of a status window or log out of sight runs once, as it comes in sight or is read
#                            - Checked it for a window in a hidden viewport, a closed and a faded one
#      Paulinchen  2026-12-24: Created
#
#----------------------------------------------------------------

# Covers the status windows of a battle (game_battle.rbx) and the kept max values they compare
# (game_serials.rbx) in a booted game whose characters work their max HP out as Paradox does: from
# a level, gear, states, buffs and, in a battle, what the other members add, the gear and the
# states through the game's own cache. In a battle that goes on a window draws anew in the step in
# which one of them changes and works out no max value in between, with every hook on its update
# still running. The refresh of the battle's status and log runs once however often the game calls it
# while they are out of sight: as they come in sight, also through a part that draws them, or as
# someone reads or draws on their picture; one a mod changes runs at each call.
# The list of the battle's log draws a line with an item's name in its color as the game reads its
# codes, a line too wide for its row in a smaller font, and a plain line as it was.

require_relative "game_lists_support"
require_relative "layer_support"

# Defines the game's battlers, their cache, its party and its status window as far as a max value
# and the window's update reach, each change as the game makes it: hp=, a state and a buff refresh
# the character, a fallen character's buffs go without a refresh, the members' list refreshes itself;
# and the translation's list of the battle's log, which draws each line as plain text, with the game's
# reading of codes as far as a color and a font size: $drawn notes each text with both.
DEFINE_BATTLE = lambda do
  define_game_lists
  Object.class_eval <<-RUBY
    module CacheActorFeatures
      def self.init; @cache = {}; end
      def self.init_actor(actor); @cache[actor] = {}; end
      def self.of(actor, name); (@cache[actor] ||= {})[name] ||= yield; end
      init
    end
    class Game_BattlerBase
      attr_reader :hp, :mp, :tp
      def initialize; @hp = 100; @mp = 30; @tp = 0; @states = []; clear_buffs; end
      def clear_buffs; @buffs = [0] * 8; end
      def param(id)
        $max_reads += 1
        value = (level * 10 + CacheActorFeatures.of(self, :gear) { @gear }) * (1.0 + @buffs[id] * 0.25)
        value *= 1.0 - CacheActorFeatures.of(self, :states) { @states.size } * 0.1
        value *= $game_party.all_members.reject { |each| each.equal?(self) }.inject(1.0) { |sum, each| sum + each.boost } if $game_party.in_battle
        value.to_i
      end
      def mhp; param(0); end
      def mmp; param(1); end
      def hp=(hp); @hp = hp; refresh; end
      def mp=(mp); @mp = mp; refresh; end
      def tp=(tp); @tp = tp; end
      def refresh; end
    end
    class Game_Battler < Game_BattlerBase
      def add_state(id); @states << id; refresh; end
      def remove_state(id); @states.delete(id); refresh; end
      def clear_states; @states = []; end
      def add_buff(id); @buffs[id] += 1; refresh; end
      def remove_all_buffs; clear_buffs; end
    end
    class Game_Actor < Game_Battler
      attr_reader :id, :name, :level
      def initialize(id, name); @id = id; @name = name; @level = 10; @gear = 0; super(); end
      def boost; CacheActorFeatures.of(self, :boost) { @gear == 50 ? 0.5 : 0.0 }; end
      def change_equip(_slot, gear); @gear = gear; refresh; end
      def refresh; CacheActorFeatures.init_actor(self); super; end
    end
    class Game_Actors
      def initialize(*actors); @data = {}; actors.each { |actor| @data[actor.id] = actor }; end
      def [](id); @data[id]; end
    end
    class Game_Unit
      attr_reader :in_battle
      def on_battle_start; @in_battle = true; end
      def on_battle_end; @in_battle = false; end
    end
    class Game_Party < Game_Unit
      class BattleMember
        def initialize; @data = []; end
        def set(ids); @data = ids; refresh; end
        def refresh; end
        def map(&block); @data.map(&block); end
      end
      attr_reader :actors
      def initialize; @actors = BattleMember.new; end
      def all_members; @actors.map { |id| $game_actors[id] }; end
    end
    class Scene_Battle; end
    class Window_BattleActorStatus < Window_Base
      attr_reader :shown, :ticks
      def initialize(x, y); super(x, y, 160, 96); create_contents; refresh; end
      def actor=(actor)
        return if @actor == actor
        @actor = actor
        refresh
      end
      def update
        super
        return unless @actor

        refresh if @hp != @actor.hp || @mp != @actor.mp || @mhp != @actor.mhp || @mmp != @actor.mmp
        @hp = @actor.hp
        @mp = @actor.mp
        @mhp = @actor.mhp
        @mmp = @actor.mmp
      end
      def refresh
        contents.clear
        @shown = @actor && [@actor.hp, @actor.mhp, @actor.mp]
      end
    end
    def Font.default_size; 24; end
    class Window_ModLog < Window_Base
      attr_accessor :lines
      def initialize; super(0, 0, 640, 360); create_contents; reset_font_settings; end
      def reset_font_settings; @color = 0; contents.font.size = Font.default_size; end
      def text_size_ex(text); Rect.new(0, 0, text.gsub(/\\eCC|\\e[A-Z]+\\[\\d+\\]/, "").size * 12, 24); end
      def draw_text(*args); $drawn << [args.find { |each| each.is_a?(String) }, @color, contents.font.size]; end
      def draw_text_ex(_x, _y, text)
        reset_font_settings
        text.gsub("\\eCC", "\\eC[0]").scan(/\\e([A-Z]+)\\[(\\d+)\\]|([^\\e])/) do |code, value, letter|
          @color = value.to_i if code == "C"
          contents.font.size = value.to_i if code == "FZ"
          draw_text(0, 0, 24, 24, letter) if letter
        end
      end
      def refresh; lines.each_with_index { |line, row| draw_text(Rect.new(4, row * 24, 608, 24), line) }; end
    end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => DEFINE_BATTLE) do
    $max_reads = 0
    ana = Game_Actor.new(1, "Ana")
    bea = Game_Actor.new(2, "Bea")
    $game_actors = Game_Actors.new(ana, bea)
    $game_party = Game_Party.new
    $game_party.actors.set([1])
    $game_party.on_battle_start
    updates = 0
    Mod_Framework::Hooks.after(Window_BattleActorStatus, :update, "a mod") { updates += 1 }
    window = Window_BattleActorStatus.new(0, 0)
    window.actor = ana
    # Runs a step of the battle and tells what the window shows after it.
    step = lambda do
      window.update
      window.shown
    end
    2.times { step.call }

    reads = $max_reads
    updates = 0
    10.times { step.call }
    check("while nothing changes the window works out no max value, and the hooks on its update run on [max values worked out, updates followed]",
          [$max_reads - reads, updates], [0, 10])

    # Each change shows in the very next step, as the game draws it.
    changes = {}
    changes[:hp] = (ana.hp = 80; step.call)
    changes[:mp] = (ana.mp = 12; step.call)
    changes[:buff] = (ana.add_buff(0); step.call)
    changes[:state] = (ana.add_state(4); step.call)
    changes[:state_gone] = (ana.remove_state(4); step.call)
    changes[:gear] = (ana.change_equip(0, 20); step.call)
    changes[:buffs_cleared] = (ana.remove_all_buffs; step.call)
    check("HP, MP, a buff, a state and its end, gear and buffs cleared without a refresh each show in the same step [HP, max HP, MP]", changes,
          { :hp => [80, 100, 30], :mp => [80, 100, 12], :buff => [80, 125, 12], :state => [80, 112, 12], :state_gone => [80, 125, 12], :gear => [80, 150, 12],
            :buffs_cleared => [80, 120, 12] })

    # What the others of the party add to Ana's max HP, in a battle only.
    joined = {}
    bea.change_equip(0, 50)
    joined[:out] = step.call
    $game_party.actors.set([1, 2])
    joined[:joins] = step.call
    bea.change_equip(0, 0)
    joined[:takes_it_off] = step.call
    bea.change_equip(0, 50)
    joined[:puts_it_on] = step.call
    $game_party.on_battle_end
    joined[:battle_over] = step.call
    $game_party.on_battle_start
    joined[:next_battle] = step.call
    check("a member who joins and the gear that member changes move the others' max HP in the same step, and so do the battle's end and the next one's start [HP, max HP, MP]", joined,
          { :out => [80, 120, 12], :joins => [80, 180, 12], :takes_it_off => [80, 120, 12], :puts_it_on => [80, 180, 12], :battle_over => [80, 120, 12],
            :next_battle => [80, 180, 12] })

    $drawn = []
    list = Window_ModLog.new
    list.lines = ["Ana attacks!", "Stole \eC[3]Herb\eCC from Bea.", "\eC[3]#{'H' * 60}\eCC", "Bea falls."]
    list.refresh
    runs = $drawn.slice_when { |before, after| before[1, 2] != after[1, 2] || before[0].size > 1 || after[0].size > 1 }
    check("the log's list draws an item's name in its color, a line too wide for its row in a smaller font, and plain lines whole " \
          "[each run of letters, its color, its font size]",
          runs.map { |run| [run.map(&:first).join] + run[0][1, 2] },
          [["Ana attacks!", 0, 24], ["Stole ", 0, 24], ["Herb", 3, 24], [" from Bea.", 0, 24], ["H" * 60, 3, 20], ["Bea falls.", 0, 24]])
  end
end

# Defines the battle's status and its log as they refresh: a clear, then their lines; the bench's
# window inherits the refresh, and a mod's has one of its own.
DEFINE_REFRESHED = lambda do
  define_game_lists
  Object.class_eval <<-RUBY
    class Window_BattleStatus < Window_Base
      attr_reader :runs
      def initialize; super(0, 0, 160, 96); create_contents; refresh; end
      def refresh
        @runs = @runs.to_i + 1
        contents.clear
        draw_text(0, 0, 100, 24, $hp.to_s)
      end
    end
    class Window_BenchStatus < Window_BattleStatus; end
    class Window_OwnStatus < Window_BattleStatus
      def refresh; super; end
    end
    class Window_BattleLog < Window_BattleStatus
      def refresh
        @runs = @runs.to_i + 1
        contents.clear
        draw_text(0, 0, 100, 24, $hp.to_s)
      end
    end
  RUBY
end

in_game_folder do
  tree = FakeTree.new
  boot_tree(tree_dll(tree), :game => DEFINE_REFRESHED) do
    frame
    hidden = Mod_Framework::UI::Engine::GameWindows::Hidden
    drawing = Mod_Framework::UI::Engine::GameDrawing
    # Calls the refresh three times, the HP other at each, and tells how often it ran.
    thrice = lambda do |window|
      before = window.runs
      3.times { |turn| $hp = 90 - turn; window.refresh }
      window.runs - before
    end
    # Makes a window whose drawing a part reads, out of sight, on which a refresh waits.
    waiting = lambda do |klass|
      window = klass.new
      drawing.followed(window)
      hidden.install(klass)
      hidden.follow(window, :map, true)
      thrice.call(window)
      window
    end
    texts = lambda { |picture| picture.texts.map { |text| text[2] } }

    # Each way out of sight, with the refreshes that ran there, those that ran as it ended and what the window then shows.
    ways = [Window_BattleStatus, Window_BenchStatus, Window_BattleLog].map do |klass|
      window = klass.new
      in_sight = thrice.call(window)
      window.visible = false
      by_game = thrice.call(window)
      window.visible = true
      shown = [window.runs - in_sight - by_game - 1, texts.call(window.contents)]
      hidden.install(klass)
      hidden.follow(window, :map, true)
      under_map = thrice.call(window)
      before = window.runs
      hidden.follow(window, :map, false)
      [in_sight, by_game, shown, under_map, window.runs - before]
    end
    check("the status, a window that inherits its refresh and the log refresh at each call in sight, and once as they show for all calls while hidden " \
          "[in sight, hidden by the game, shown again and its text, under the map, as the map leaves]", ways, [[3, 0, [1, ["88"]], 0, 1]] * 3)

    # A window a part draws in its place is in sight, also one a patch hides; under the map it is not, until the map leaves.
    window = Window_BattleStatus.new
    drawing.followed(window)
    hidden.follow(window, :followed, true)
    drawn = thrice.call(window)
    hidden.follow(window, :hide, true)
    patched = thrice.call(window)
    hidden.follow(window, :hide, false)
    hidden.follow(window, :map, true)
    covered = thrice.call(window)
    before = [window.runs, drawing.drawn_count(window)]
    hidden.follow(window, :map, false)
    check("a window a part draws refreshes at each call, and once as the map over that part leaves, which the part sees by its count of drawings [drawn, hidden by a patch too, under the map, as it leaves, the count moved]",
          [drawn, patched, covered, window.runs - before[0], drawing.drawn_count(window) != before[1]], [3, 3, 0, 1, true])

    # Out of sight with nobody told, as the battle's turn hides only the viewport: with a part that draws the window and without.
    aways = {
      :viewport => [lambda { |window| window.viewport.visible = false }, lambda { |window| window.viewport.visible = true }],
      :closed => [lambda { |window| window.openness = 0 }, lambda { |window| window.openness = 48 }],
      :faded => [lambda { |window| window.contents_opacity = 0 }, lambda { |window| window.contents_opacity = 255 }],
    }
    $logged.clear
    untold = aways.map do |name, (away, back)|
      [false, true].map do |followed|
        window = Window_BenchStatus.new
        window.viewport = Viewport.new
        window.contents_opacity = 255
        drawing.followed(window) if followed
        hidden.install(window.class)
        hidden.follow(window, :followed, true) if followed
        away.call(window)
        runs = thrice.call(window)
        Graphics.update
        waits = window.runs
        back.call(window)
        count = drawing.drawn_count(window) if followed
        Graphics.update
        [name, runs, window.runs - waits, followed ? [count == drawing.drawn_count(window), drawing.ops(window).map { |op| op[5] }] : texts.call(window.contents)]
      end
    end.flatten(1)
    check("a window whose viewport hides, that is closed or faded refreshes once for all calls as it shows again, before the frame or its part draws it [how, runs away, runs as it shows, its text or, drawn by a part, " \
          "whether the count the part follows moved at once and the text]", untold + [$logged.grep(/painted what waited/).size], aways.keys.map { |name| [[name, 0, 1, ["88"]], [name, 0, 1, [true, ["88"]]]] }.flatten(1) + [0])

    # Whoever needs the picture or its recording, each on a window of its own.
    recorded = lambda { |window| window.contents.instance_variable_get(:@mf_ops).map { |op| op[5] } }
    readers = {
      :recording => lambda { |window| drawing.ops(window).map { |op| op[5] } },
      :version => lambda { |window| drawing.version(window); recorded.call(window) },
      :width => lambda { |window| drawing.drawn_width(window); recorded.call(window) },
      :copied => lambda { |window| Bitmap.new(160, 96).tap { |to| to.blt(0, 0, window.contents, window.contents.rect) }.texts.map { |text| text[2] } },
      :cloned => lambda { |window| texts.call(window.contents.clone) },
      :other_contents => lambda { |window| window.contents.tap { window.contents = Bitmap.new(80, 48) }.tap { |old| old.mf_ready }.texts.map { |text| text[2] } },
      :drawn_on => lambda { |window| window.contents.draw_text(0, 30, 100, 24, "more"); recorded.call(window) },
      :erased => lambda { |window| window.contents.clear_rect(0, 60, 10, 10); recorded.call(window) },
      :cleared => lambda { |window| window.contents.clear; hidden.follow(window, :map, false); recorded.call(window) },
    }
    read = readers.map do |name, reader|
      window = waiting.call(Window_BattleStatus)
      before = window.runs
      [name, reader.call(window), window.runs - before]
    end
    Graphics.update
    check("whoever reads or draws on the picture of a window out of sight gets the last refresh, run once, and a clear drops it [the reader, what it got, the refreshes that ran, " \
          "lines in the log of a window nobody asked for]", read + [$logged.grep(/only as it came on the screen/).size], [[:recording, ["88"], 1], [:version, ["88"], 1], [:width, ["88"], 1], [:copied, ["88"], 1], [:cloned, ["88"], 1], [:other_contents, ["88"], 1],
                 [:drawn_on, ["88", "more"], 1], [:erased, ["88"], 1], [:cleared, [], 0], 0])

    # A mod that sets a font of its own and then draws on a window out of sight.
    window = waiting.call(Window_BattleStatus)
    window.define_singleton_method(:draw_text) { |*args| contents.font.size = 20; contents.font.color = Color.new(255, 255, 255); super(*args) }
    window.contents.font.size = 16
    window.contents.font.color = Color.new(200, 0, 0)
    window.contents.draw_text(0, 30, 100, 24, "more")
    font = window.contents.font
    check("what a mod draws on a window out of sight has the font the mod set, though the refresh that waited sets its own [refreshes, size, color]",
          [window.runs, font.size, [font.color.red, font.color.green, font.color.blue]], [2, 16, [200, 0, 0]])

    # A window of the game read by a part of the UI, which draws at a scale of its own.
    window = waiting.call(Window_BattleStatus)
    window.define_singleton_method(:draw_text) { |*args| ($ran_in_ui ||= []) << Mod_Framework::Screen::Layer.ui?; super(*args) }
    Mod_Framework::Screen::Layer.in_ui { drawing.ops(window) }
    check("a refresh that waited runs at the scale of its window, though a part of the UI at another reads it [whether each ran at the UI's]", $ran_in_ui, [false])

    # A window freed with its picture, one given a new picture after the old was freed and one whose refresh fails do no harm.
    freed, resized, failing = 3.times.map { waiting.call(Window_BattleStatus) }
    freed.contents.dispose
    freed.dispose
    before = resized.runs
    resized.contents.dispose
    resized.contents = Bitmap.new(200, 48)
    $logged.clear
    Graphics.update
    after = [resized.runs - before, recorded.call(resized)]
    failing.define_singleton_method(:draw_text) { |*_args| raise "no data" }
    hidden.follow(failing, :map, false)
    Graphics.update
    check("a refresh that waits goes with a freed picture and reaches the log where it fails [run on the freed picture, the new one's drawings, lines in the log]",
          after + [$logged.grep(/the refresh that waited on a Window_BattleStatus FAILED: .*no data/).size], [0, [], 1])

    # Refreshes a mod has a part in: a class's own, one window's own, one a mod hooks, one a mod defines again later.
    own = thrice.call(waiting.call(Window_OwnStatus))
    single = waiting.call(Window_BattleStatus)
    single.define_singleton_method(:refresh) { super() }
    single = thrice.call(single)
    load_mod("Patch/Log_Marks.rb", 'Mod_Framework::Hooks.after(Window_BattleLog, :refresh, "Log Marks") { $marks = runs }')
    hooked = thrice.call(waiting.call(Window_BattleLog))
    load_mod("Patch/Status_Marks.rb", "class Window_BattleStatus; alias marks_refresh refresh; def refresh; marks_refresh; $marks = runs; end; end")
    aliased = thrice.call(waiting.call(Window_BattleStatus))
    load_mod("Patch/Own_Log.rb", "class Window_OwnLog < Window_Base; def refresh; end; end")
    check("a refresh a mod changes runs at each call out of sight too [its class's own, its window's own, hooked, defined again, who defines one of a mod's file]",
          [own, single, hooked, aliased, Mod_Framework::Hooks.changers(Window_OwnLog, :refresh)], [3, 3, 3, 3, ["Own_Log"]])
  end
end
