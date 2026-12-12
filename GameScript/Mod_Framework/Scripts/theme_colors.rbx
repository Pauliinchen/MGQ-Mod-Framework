#----------------------------------------------------------------
#  theme_colors.rbx
#
#  Changelog:
#      Paulinchen  2026-12-03: Took each part with the one role it sets
#                            - Logged the kept colors of roles no part sets, which are left out
#      Paulinchen  2026-12-02: Worked out the colors the Theme window shows before they are applied, and applied them at once
#                            - Dropped the part of the game's window color, which follows Background
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    module Engine
      # The player's own colors of the looks, which the Theme window shows part by part and applies
      # at once: C#'s ThemeModel keeps them per look and works each look out with them, every other
      # role worked out from the parts (ThemeParts); this module asks it for the colors shown,
      # hands it the colors applied, keeps them once for every save in the framework's settings and
      # puts the look to use again, so every window wears them.
      module ThemeColors
        extend Logging

        # What starts this script's lines in the log.
        LOG_TAG = "theme"

        # The topics of ThemeModel in C#.
        PARTS_TOPIC = "ui.theme.parts"
        EDIT_TOPIC = "ui.theme.edit"

        # What the settings that keep a look's own colors start with, before the look's name.
        PREFIX = "theme_colors."

        # One part the window colors: its heading, its name, the role it sets and what it colors.
        Part = Struct.new(:group, :name, :role, :help)

        # The parts as C# listed them; nil until asked.
        @parts = nil

        # The player's own colors of each look as C# told them last, {role => "#RRGGBB"} by the
        # look's name.
        @edits = {}

        # The looks whose kept colors C# refused, since a mod that adds them had not loaded yet.
        @pending = []

        # Each look's palette without the player's own colors, by the look's name; asked once.
        @own = {}

        # Lists the parts the window colors, in its order.
        #
        # @return [Array<Part>] The parts, none without the DLL.
        def self.parts
          @parts ||= (ask(PARTS_TOPIC, nil) || []).map { |group, name, role, help| Part.new(group, name, role, help) }
        end

        # Finds a part by its name.
        #
        # @param name [String] The name.
        # @return [Part, nil] The part, nil for none.
        def self.part(name)
          parts.find { |each| each.name == name }
        end

        # Tells a part's color in the look in use.
        #
        # @param part [Part] The part.
        # @return [String, nil] The color as "#RRGGBB".
        def self.color_of(part)
          ColorPicker.hex(part.role.to_sym)
        end

        # Tells a part's color in a look as the look itself holds it, without the player's own colors.
        #
        # @param part [Part] The part.
        # @param look [String] The look's name.
        # @return [String, nil] The color as "#RRGGBB", nil for a role the look leaves to the game's
        #   window.
        def self.own_color_of(part, look)
          @own[look] ||= (ask(EDIT_TOPIC, "preset" => look) || {})["own"] || {}
          rgba = @own[look][part.role]
          rgba && ColorPicker.hex(rgba[0, 3])
        end

        # Tells the player's own colors of a look.
        #
        # @param name [String] The look's name.
        # @return [Hash{String => String}] The colors by role.
        def self.edits_of(name)
          @edits[name] || {}
        end

        # Works a look out with own colors shown before they are applied, keeping none of them.
        #
        # @param look [String] The look's name.
        # @param roles [Hash{String => String}] The own colors by role, each "#RRGGBB".
        # @return [Hash, nil] "changed", each role they change with the roles that follow, and
        #   "resolved", the look as Theme works it out; nil without the DLL or refused.
        def self.preview(look, roles)
          answer = ask(EDIT_TOPIC, "preset" => look, "roles" => roles, "preview" => true)
          answer.is_a?(Hash) ? answer : log_once([:preview, look], "the colors shown in #{look} were refused: #{answer || 'no DLL'}") && nil
        end

        # Applies a look's own colors in every window at once, keeps them and logs each part changed.
        #
        # @param look [String] The look's name.
        # @param roles [Hash{String => String}] The own colors by role, each "#RRGGBB".
        # @return [Boolean] Whether anything changed.
        def self.apply(look, roles)
          before = edits_of(look)
          return false if before == roles

          lines = parts.map do |part|
            role = part.role
            next if roles[role] == before[role]

            own = own_color_of(part, look)
            "#{look} #{part.name} #{roles[role] || own} (was #{before[role] || own})"
          end
          change(look, { "roles" => roles }, lines.compact.join("; "))
        end

        # Picks a look, which fills every part with its colors.
        #
        # @param name [String] The look's name.
        def self.pick(name)
          Theme.choose(name)
        end

        # Hands C# a change of a look's own colors, keeps them and puts the look to use again.
        #
        # @param look [String] The look's name.
        # @param request [Hash] The change, see ThemeTopics.EditTopic.
        # @param line [String] What changed, for the log.
        # @return [Boolean] Whether C# took it.
        def self.change(look, request, line)
          answer = ask(EDIT_TOPIC, request.merge("preset" => look))
          return log("#{line} refused: #{answer || 'no DLL'}") && false unless answer.is_a?(Hash)

          keep(look, answer["roles"])
          log(line)
          refresh("its own colors changed")
          true
        rescue => e
          log_once([:change, look], "changing the colors of #{look} FAILED: #{e.class}: #{e.message}")
          false
        end

        # Puts the look in use to use again, worked out with its own colors.
        #
        # @param why [String] What changed, for the log.
        def self.refresh(why)
          @own = {}
          Theme.forget
          Theme.apply(Theme.current.name, why)
        end

        # Keeps a look's own colors in the settings, or drops the setting once it has none.
        #
        # @param look [String] The look's name.
        # @param roles [Hash{String => String}] The colors by role.
        def self.keep(look, roles)
          @edits[look] = roles
          setting = PREFIX + look
          kept = roles.empty? ? Settings.forget(setting) : Settings.store(setting, roles.map { |role, color| "#{role}=#{color}" }.join(","))
          log("the own colors of #{look} are not kept") unless kept
        end

        # Hands C# the own colors the settings keep for every look, before the look is put to use.
        def self.restore
          Settings.keys_under(PREFIX).each { |look| restore_look(look) }
        end

        # Hands C# the own colors of the looks it refused before, once a look was added.
        def self.restore_pending
          @pending.dup.each { |look| restore_look(look) }
        end

        # Hands C# the own colors the settings keep for one look; a look not added yet waits.
        #
        # @param look [String] The look's name.
        def self.restore_look(look)
          roles = Hash[Settings.setting(PREFIX + look).to_s.split(",").map { |pair| pair.split("=", 2).map { |part| part.strip } }.select { |pair| pair.size == 2 }]
          answer = ask(EDIT_TOPIC, "preset" => look, "roles" => roles)
          @pending.delete(look)
          return @pending << look unless answer.is_a?(Hash)

          @edits[look] = answer["roles"]
          left_out = roles.keys - answer["roles"].keys
          log("own colors of #{look} kept: #{answer['roles'].size}#{left_out.empty? ? '' : ", left out as no part sets them: #{left_out.join(', ')}"}")
        rescue => e
          log_once([:restore, look], "putting the own colors of #{look} back FAILED: #{e.class}: #{e.message}")
        end

        # Asks C#'s ThemeModel.
        #
        # @param topic [String] The topic.
        # @param request [Object] The request.
        # @return [Object, nil] The answer, nil without the DLL.
        def self.ask(topic, request)
          return nil unless Theme.with_model? && Mod_Framework.bridge.has?(topic)

          Theme.ask(topic, request)
        end

        # Puts the kept colors back before the look is put to use, and again for a look a mod adds
        # later; without the DLL, which keeps the looks, nothing.
        def self.start
          return unless Theme.with_model?

          restore
          Hooks.after(Theme.singleton_class, :forget, LOG_TAG) { Mod_Framework::UI::Engine::ThemeColors.restore_pending }
        end

        Run.on_start("theme colors", :first => true) { Mod_Framework::UI::Engine::ThemeColors.start }
      end
    end
  end
end
