#----------------------------------------------------------------
#  theme_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-11: Checked that gold follows Monarch's tertiary
#      Paulinchen  2026-12-03: Checked that Game Screens alone decides the look of the game's windows and the Theme window alone picks the look
#      Paulinchen  2026-12-02: Checked the game's windows in the window color that shows Monarch's Background
#                            - Checked the window color kept before handed over to the settings Settings keeps for every save
#      Paulinchen  2026-11-16: Checked the roles Monarch leaves to C# without the DLL
#      Paulinchen  2026-11-15: Answered the looks as C# works them out, which the theme no longer does without the DLL
#      Paulinchen  2026-11-07: Checked a plugin's Options > Default that leaves the window's tone alone
#      Paulinchen  2026-11-06: Called the engine's classes by their names under UI::Engine
#      Paulinchen  2026-11-05: Dropped the game's windows left to an older MGQ Online
#      Paulinchen  2026-11-04: Kept a few flows of the looks a player picks and checked each outcome on its own
#                            - Rewrote the checks as flow tests of the looks a player picks
#      Paulinchen  2026-10-28: Checked only the look rows beside MGQ Online 0.6.9
#                            - Moved into the Mod Framework from the theme part of ui_layout_test.rb
#                            - Checked each window dressed by its own theme
#                            - Checked the look kept in the framework's ini and its Mod Config rows
#                            - Checked the game's windows in Monarch without the DLL, nothing stored
#                            - Checked the game's windows left to an MGQ Online release that dresses them
#      Paulinchen  2026-10-24: Checked the Game's Default look and the game's windows wearing the look
#                            - Checked turning the look on the game's windows off
#      Paulinchen  2026-10-12: Counted the scrollbar track among the preset colors
#      Paulinchen  2026-10-11: Created
#
#----------------------------------------------------------------

# Covers theme.rbx in a booted game: the presets set in place on Style's colors and a pick kept in
# the framework's ini, the game's own look following the window color, the game's windows dressed or
# left alone, the window color kept before handed over to Settings and the game's windows in Monarch without the
# DLL.

require_relative "boot_support"

STANDALONE = "Patch/Mod_Framework"

# The game's default window color.
GAME_TONE = [-34, 0, 68, 0]

# The window color that shows Monarch's Background on the game's window skin.
MONARCH_TONE = [-24, -50, -46, 0]

# Boots the framework in the current game folder and runs the game's run step, with Mod Config
# Remake and a save's system in its default window color.
#
# @param fake [FakeBridge] The DLL's side.
# @param options [Hash] :dll (false for a copy without its DLL).
def boot_theme(fake, options = {})
  new_session
  Object.send(:remove_const, :NWConst) if defined?(NWConst)
  Object.class_eval <<-RUBY
    module NWConst; module Config; MOD_CONTENTS = [{ :key => :return }]; end; end
  RUBY
  $dll = fake
  $game_system = Struct.new(:window_tone, :conf).new(Tone.new(*GAME_TONE), {})
  install_stub
  install_copy(STANDALONE, "0.1.0", :real => true, :dll => options[:dll])
  run_patch_loader
  SceneManager.run
end

# Makes the DLL's side with an ini that $files keeps by path.
#
# @return [FakeBridge] The DLL's side.
def theme_dll
  fake = FakeBridge.new
  fake.build = "0.1.0"
  fake.answer("log.write") { |(_time, line)| $logged << line; nil }
  fake.answer("log.flush") { |_request| nil }
  fake.answer("ini.read") { |(path)| $files[path] || {} }
  fake.answer("ini.write") { |(path, values)| $files[path] = values; true }
  fake
end

# Adds C#'s theme topics for the framework's looks: each look handed over is kept, a pick of no
# look takes the first, and a look holds its own palette over that of the look it starts from,
# while the game's own look leaves the box colors to the game's window.
#
# @param fake [FakeBridge] The DLL's side.
# @return [FakeBridge] The same.
def theme_topics(fake)
  looks = []
  fake.answer("ui.theme.preset") { |request| looks << request; nil }
  fake.answer("ui.theme.names") { |_request| [looks.map { |each| each["name"] }, []] }
  fake.answer("ui.theme.game") { |_colors| nil }
  fake.answer("ui.theme.pick") do |name|
    look = looks.find { |each| each["name"].casecmp(name.to_s).zero? }
    look ? [look["name"], nil] : [looks.first["name"], name && "#{name} is no preset now."]
  end
  fake.answer("ui.theme.resolve") do |name|
    look = looks.find { |each| each["name"] == name }
    from = looks.find { |each| each["name"] == look["from"] }
    palette = look["game"] ? {} : (from ? from["palette"] : {}).merge(look["palette"] || {})
    { "name" => name, "game" => look["game"] == true, "palette" => palette, "colors" => {}, "typography" => {}, "spacing" => 4, "rows" => [24, 20] }
  end
  fake
end

# Mod Config Remake, which reads the value of a row a mod keeps.
module ModConfigRemake; def self.mod_stored?(entry); entry[:mod_stored] ? true : false; end; end

$logged = []
$files = {}
INI = "Patch/Mod_Framework/Mod_Framework.ini"

# Without the DLL the game's windows wear Monarch, and nothing is read, stored or offered.
in_game_folder do
  $files = { INI => { "ui_preset" => "Legacy", "ui_game_screens" => "0" } }
  fake = theme_dll
  boot_theme(fake, :dll => false)
  theme = Mod_Framework::UI::Engine::Theme
  window = Window_Base.new
  window.update
  check("without the DLL a game window wears Monarch untinted",
        [theme.current.name, window.windowskin.equal?(theme.skin), window.tone.to_a], ["Monarch", true, [0, 0, 0, 0]])
  $game_system.conf = { :tone_r => 10, :tone_g => -20, :tone_b => 30 }
  Graphics.update
  check("without the DLL no ini is read or written", fake.calls.map { |call| call[0] }.grep(/\Aini\./), [])
  check("without the DLL a role Monarch leaves out takes the color of the role it follows [ally, gold, default]",
        [:ally, :gold, :default].map { |name| Mod_Framework::UI.color_now(name).to_a }, [[92, 184, 92, 255], [255, 200, 64, 255], [255, 255, 255, 255]])
end

# The player picks the presets and the game's look, the windows each look dresses, and the window
# color kept before Settings kept every game setting handed over to it.
in_game_folder do
  $files = { INI => { "window_color" => "10,-20,30" } }
  $logged = []
  boot_theme(theme_topics(theme_dll))
  theme = Mod_Framework::UI::Engine::Theme
  style = Mod_Framework::UI::Engine::Style

  # A preset sets Style's colors in place, an unknown name takes the first, and the Theme window's
  # pick is kept in the ini, the only place that picks the look.
  back = style::BACK
  theme.apply("legacy", "a test")
  check("a preset sets Style's colors in place", [style::BACK.equal?(back), back.to_a], [true, [0, 0, 0, 170]])
  theme.apply("Nonsense", "a test")
  check("an unknown name takes the first preset", theme.current.name, "Monarch")
  theme.choose("Legacy")
  Graphics.update
  check("a pick of the Theme window is kept in the ini, and Settings offers no second row that picks the look or its windows " \
        "[the look, kept, rows of Interface Look and Look on Game Windows]",
        [theme.current.name, $files[INI]["ui_preset"], NWConst::Config::MOD_CONTENTS.map { |row| row[:key] } & [:mf_ui_preset, :mf_ui_game_windows]],
        ["Legacy", "Legacy", []])

  # The game's look takes the skin's background in the window color and colors the boxes anew on the
  # frame after the window color changed.
  theme.apply("game's default", "a test")
  serial = theme.serial
  $game_system.window_tone = Tone.new(40, 0, 0, 0)
  Graphics.update
  check("a changed window color colors the boxes anew", [style::BACK.to_a, theme.serial - serial], [[100, 60, 60, 192], 1])
  $game_system.window_tone = Tone.new(*GAME_TONE)
  Graphics.update

  # A game window wears the look under Game Screens New Look, until Old Look gives it the game's skin
  # back, in the window color that shows Monarch's Background (36, 10, 14) on the skin's back (60, 60, 60).
  game_window = Window_Base.new
  theme.apply("Monarch", "a test")
  game_window.update
  check("with a preset a game window wears its skin untinted, keeping its opacity",
        [game_window.windowskin.equal?(theme.skin), game_window.tone.to_a, game_window.back_opacity], [true, [0, 0, 0, 0], 192])
  screens = NWConst::Config::MOD_CONTENTS.find { |row| row[:key] == :mf_ui_game_screens }
  screens[:on_change].call("Old Look")
  game_window.update
  Graphics.update
  check("Game Screens Old Look gives a game window the game's look back",
        [game_window.windowskin.equal?(Cache::SKIN), game_window.tone.to_a], [true, MONARCH_TONE])
  screens[:on_change].call("New Look")

  # The window color kept before went to the game settings Settings keeps for every save, which now
  # keep the one that follows Monarch's Background.
  check("the window color kept for every save [the old setting, red, green, blue]",
        $files[INI].values_at("window_color", "game_setting.tone_r", "game_setting.tone_g", "game_setting.tone_b"), [nil, "i:-24", "i:-50", "i:-46"])

  # The translation's Options > Default sets the options' values back without putting the color on.
  $game_system.conf = { :tone_r => 10, :tone_g => -20, :tone_b => 30 }
  Graphics.update
  { :tone_r => -34, :tone_g => 0, :tone_b => 68 }.each { |key, value| $game_system.conf[key] = value }
  2.times { Graphics.update }
  check("a plugin's Options > Default puts the default color on", $game_system.window_tone.to_a.first(3), GAME_TONE.first(3))
end
