#----------------------------------------------------------------
#  theme_saves.rbx
#
#  Changelog:
#      Paulinchen  2026-12-02: Gave the New dialog no own colors where its caller gives none
#                            - Logged a theme made with the script's tag once
#                            - Made a theme of the colors the Theme window shows, which Reset there loads again
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The themes the player makes in the Theme window: New makes a theme of the look the window
      # shows with the colors it shows, which C# keeps as a preset that starts from that look, puts
      # it to use, and the look gets its own colors back. The settings keep each theme made once for
      # every save, and it is put back as the game starts.
      module ThemeSaves
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "theme"

        # What the settings that keep a theme start with, before its name.
        PREFIX = "theme."

        # Who adds the themes the player makes, for C#'s refusals.
        MAKER = "Theme window"

        # The longest name of a theme.
        LONGEST = 24

        # The characters a theme's name takes.
        NAME_CHARACTERS = /[A-Za-z0-9 '\-]/

        # The themes whose look C# did not know yet, since a mod that adds it had not loaded yet.
        @pending = []

        # Makes a theme of a look with own colors and puts it to use.
        #
        # @param name [String] The theme's name.
        # @param look [String] The look it starts from.
        # @param roles [Hash{String => String}] The own colors by role, each "#RRGGBB".
        # @return [String, nil] Why it was not made, as the window shows it; nil once made.
        def self.make(name, look, roles)
          name = name.to_s.strip
          return "Name the theme." if name.empty?
          return "A theme is at most #{LONGEST} characters long." if name.size > LONGEST
          return "Use letters, digits, spaces, apostrophes and hyphens." unless name.chars.all? { |character| character =~ NAME_CHARACTERS }
          return "A theme named #{name} is there already." if Theme.names.any? { |each| each.casecmp(name).zero? }

          answer = ThemeColors.preview(look, roles)
          palette = answer ? answer["changed"] : {}
          refused = Theme.add_preset(name, { :from => look, :palette => palette }, MAKER)
          return log("the theme #{name} was refused: #{refused}") && "The theme could not be made." if refused

          store(name, look, palette)
          ThemeColors.change(look, { "roles" => {} }, "#{look} took its own colors back for the new theme #{name}")
          Theme.choose(name)
          log("made #{name} from #{look} with #{palette.size} own color(s)")
          nil
        end

        # Tells a name the New dialog offers: the first "My Theme" with a number no theme has.
        #
        # @return [String] The name.
        def self.next_name
          number = 1
          number += 1 while Theme.names.any? { |each| each.casecmp("My Theme #{number}").zero? }
          "My Theme #{number}"
        end

        # Keeps a theme in the settings: the look it starts from and its colors.
        #
        # @param name [String] The theme's name.
        # @param look [String] The look it starts from.
        # @param palette [Hash{String => Array<Integer>}] Its colors by role, each [r, g, b, a].
        def self.store(name, look, palette)
          parts = ["from=#{look}"] + palette.map { |role, rgba| "#{role}=#{rgba.join(' ')}" }
          log("the theme #{name} is not kept") unless Settings.store(PREFIX + name, parts.join(","))
        end

        # Hands C# the themes the settings keep, before the look is put to use.
        def self.restore
          Settings.keys_under(PREFIX).each { |name| restore_theme(name) }
        end

        # Hands C# the themes whose look it did not know before, once a look was added.
        def self.restore_pending
          @pending.dup.each { |name| restore_theme(name) }
        end

        # Hands C# one theme the settings keep; one whose look is not added yet waits.
        #
        # @param name [String] The theme's name.
        def self.restore_theme(name)
          pairs = Settings.setting(PREFIX + name).to_s.split(",").map { |pair| pair.split("=", 2) }.select { |pair| pair.size == 2 }
          kept = Hash[pairs]
          palette = Hash[kept.reject { |role, _value| role == "from" }.map { |role, value| [role, value.split(" ").map { |part| part.to_i }] }]
          @pending.delete(name)
          return @pending << name unless Theme.names.include?(kept["from"])

          refused = Theme.add_preset(name, { :from => kept["from"], :palette => palette }, MAKER)
          log(refused ? "the theme #{name} kept was refused: #{refused}" : "the theme #{name} kept is back")
        rescue => e
          log_once([:restore, name], "putting the theme #{name} back FAILED: #{e.class}: #{e.message}")
        end

        # Puts the themes kept back before the look is put to use, and again for a look a mod adds
        # later; without the DLL, which keeps the looks, nothing.
        def self.start
          return unless Theme.with_model?

          restore
          Hooks.after(Theme.singleton_class, :forget, LOG_TAG) { Mod_Framework::UI::Engine::ThemeSaves.restore_pending }
        end

        Run.on_start("theme saves", :first => true) { Mod_Framework::UI::Engine::ThemeSaves.start }
      end
    end
  end

  # The New dialog of the Theme window: the name of the theme to make of the look and the colors
  # the window shows, Save and Cancel, and why a name was refused.
  class ThemeNameDialog < UI::Component
    # The name typed.
    state(:name) { UI::Engine::ThemeSaves.next_name }

    # Why the name was refused, nil while it was not.
    state :refusal

    # The look the theme starts from.
    param :look

    # The own colors it takes, by role.
    param(:roles) { {} }

    # Runs once the theme was made, such as to show it in the window.
    event :made

    # Describes the dialog.
    def render
      dialog "New Theme", id: :mf_theme_new, width: 240 do
        text_field "Name", bind: :name, max_length: UI::Engine::ThemeSaves::LONGEST, allowed: UI::Engine::ThemeSaves::NAME_CHARACTERS, on_submit: -> { save }
        text refusal.to_s, color: :error, visible: !refusal.nil?
        stack row: true, justify: :end do
          button "Cancel", on_click: :close
          button "Save", variant: :filled, on_click: -> { save }
        end
      end
    end

    private

    # Makes the theme and closes, or shows why the name was refused.
    def save
      self.refusal = UI::Engine::ThemeSaves.make(name, look, roles)
      return if refusal

      emit :made, name
      close
    end
  end
end
