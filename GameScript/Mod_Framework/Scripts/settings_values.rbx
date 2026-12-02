#----------------------------------------------------------------
#  settings_values.rbx
#
#  Changelog:
#      Paulinchen  2026-12-02: Asked Options whether a row lies on a tab of its own
#                            - Left a kept setting the installed game has no row or value for out of the game
#                            - Showed at the title the settings a new game starts with
#                            - Remembered the rows of mods for the title, handed picks made there over and left rules in the save
#                            - Created
#
#----------------------------------------------------------------

module Mod_Framework
  # The game's settings kept once for every save: the game keeps its Config in each save
  # ($game_system.conf), so the framework keeps a copy of the keys the player changed on Settings in
  # Mod_Framework.ini and writes it into every game it makes or loads, whose update_config keeps
  # them. A key the player never changed keeps the save's value, and so does a rule of one
  # playthrough. Which keys there are comes from the game's DEFAULT table at run time, so every row
  # the installed game, its translation and the mods add counts the same, also one a plugin's own
  # window changes.
  #
  # The options rows of mods that load only on entering a game are remembered as they were last,
  # so Settings shows them at the title too: a pick there goes into the copy for a row the save
  # keeps, or waits as pending for a row its mod keeps itself, until the mod adds the row again.
  module SettingsValues
    # What the copy's settings start with, followed by the key.
    PREFIX = "game_setting."

    # What a remembered row's setting starts with, followed by its key.
    REMEMBERED = "option."

    # What the setting of a value picked at the title for a row its mod keeps starts with, followed
    # by the row's key.
    PENDING = "option_pending."

    # The kinds of a remembered row: a row the save keeps, a rule of one playthrough, a row its mod
    # keeps itself.
    SAVE = "save"
    RULE = "rule"
    OWN = "own"

    # The fields of a remembered row before its values, each value then [value, name, help].
    FIELDS = [:mod, :kind, :list, :name, :help, :value]

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "settings values"

    # Reads the copy.
    #
    # @return [Hash{Symbol => Object}] The values by key; a value the settings cannot read is left out.
    def self.copy
      kept = {}
      Settings.keys_under(PREFIX).each do |name|
        value = Settings.decode(Settings.setting(PREFIX + name))
        value.equal?(Settings::UNREADABLE) ? log_once([:unreadable, name], "left out #{name}: its kept value is unreadable") : kept[name.to_sym] = value
      end
      kept
    end

    # Keeps values in the copy.
    #
    # @param values [Hash{Symbol => Object}] The values by key.
    # @return [Boolean] Whether the settings keep them.
    def self.keep(values)
      Settings.change(Hash[values.map { |key, value| [PREFIX + key.to_s, Settings.encode(value)] }]) ? true : false
    end

    # Writes the copy into the game's settings and has the windows take their color from them anew,
    # as the game's Config does after a change. A kept setting the installed game has no row for, or
    # whose value its row no longer offers, stays out and stays in the copy.
    #
    # @remarks The copy may come from another translation, the untranslated game or a mod removed
    #   since, and the game's update_config only adds its defaults to what the save holds.
    # @param why [String] What made or loaded the game, for the log.
    def self.apply(why)
      conf = game_conf
      return unless conf

      kept = copy
      keys = config_keys
      taken = kept.select { |key, value| keys.include?(key) && offered?(key, value) }
      left = kept.reject { |key, _value| taken.key?(key) }
      log("#{why}: left out #{left.map { |key, value| "#{key}=#{value.inspect}" }.join(', ')}, which this game has no setting or value for; the framework keeps them") unless left.empty?
      return if taken.empty?

      taken.each { |key, value| conf[key] = value }
      refresh_tone
      log("#{why}: put #{taken.size} setting(s) kept for every save into the game: #{taken.keys.join(', ')}")
    end

    # Tells whether a setting's row offers a value: any value for a row of no list, such as a volume.
    #
    # @param key [Symbol] The setting's key.
    # @param value [Object] The value.
    # @return [Boolean] Whether it does.
    def self.offered?(key, value)
      row = Options.rows.find { |each| each[:key] == key } || { :key => key }
      values = Options.values_of(row)
      values.empty? || Options.index_of(values, value) ? true : false
    end
    private_class_method :offered?

    # Puts the game's settings back to those a new game starts with, as Settings opens at the title,
    # where the settings of a game played before would otherwise show: the game's defaults with the
    # copy over them.
    def self.ready_for_title
      return unless $game_system && $game_system.respond_to?(:init_config)

      $game_system.init_config
      refresh_tone
      apply("Settings opened at the title")
    end

    # Notes the game's settings as Settings opens.
    def self.opened
      conf = game_conf
      @before = conf ? conf.dup : nil
    end

    # Keeps in the copy every key of the game's DEFAULT table whose value changed since Settings
    # opened, as Settings closes.
    def self.closed
      before = @before
      @before = nil
      conf = game_conf
      return unless before && conf

      rules = Options.rows.select { |row| row[:rule] }.map { |row| row[:key] }
      changed = config_keys.select { |key| conf[key] != before[key] && !rules.include?(key) }
      return if changed.empty?

      kept = keep(Hash[changed.map { |key| [key, conf[key]] }])
      log("kept #{changed.map { |key| "#{key}=#{conf[key].inspect}" }.join(', ')} for every save#{kept ? '' : ', which the settings could not keep'}")
    end

    # Lists the keys of the game's DEFAULT table, which every row of the game, its translation and
    # the mods that the save keeps adds to.
    #
    # @return [Array<Symbol>] The keys, none while the game has no Config.
    def self.config_keys
      defined?(::NWConst::Config::DEFAULT) ? ::NWConst::Config::DEFAULT.keys : []
    end
    private_class_method :config_keys

    # Finds the game's settings.
    #
    # @return [Hash, nil] They, nil while no game object holds them.
    def self.game_conf
      conf = $game_system && $game_system.respond_to?(:conf) ? $game_system.conf : nil
      conf.is_a?(Hash) ? conf : nil
    end
    private_class_method :game_conf

    # Has the windows take their color from the game's settings, through the game's own Config.
    def self.refresh_tone
      return unless defined?(::Scene_Config) && ::Scene_Config.method_defined?(:tone_refresh)

      ::Scene_Config.allocate.tone_refresh
    rescue => e
      log_once([:tone, e.class], "the windows' color was not taken from the settings: #{Logging.failure(e)}")
    end
    private_class_method :refresh_tone

    # Remembers the options rows of mods that run as they are now, for the title, where those that
    # load only on entering a game do not run, and forgets a remembered row such a mod no longer
    # adds, with its pending value. A row its mod shows only now and then (if:) or greys out
    # (disabled:) is none, since only the running game can tell.
    #
    # @param mods [Array<String>] The names of the mods that run.
    def self.remember_rows(mods)
      return if mods.empty? || !Mod_Framework.available?

      names = mods.map { |name| name.to_s.downcase }
      rows = Options.rows.select { |row| row[:mod] && names.include?(row[:mod].to_s.downcase) && rememberable?(row) }
      changes = {}
      rows.each do |row|
        text = remembered_text(row)
        changes[REMEMBERED + row[:key].to_s] = text unless Settings.setting(REMEMBERED + row[:key].to_s) == text
      end
      remembered_entries.each do |entry|
        next if rows.any? { |row| row[:key] == entry[:key] } || !names.include?(entry[:mod].downcase)

        changes.update(REMEMBERED + entry[:key].to_s => nil, PENDING + entry[:key].to_s => nil)
        log("forgot the row #{entry[:name]} (#{entry[:key]}) of #{entry[:mod]}, which the mod no longer adds")
      end
      return if changes.empty?

      kept = Settings.change(changes)
      log("remembered #{rows.size} options row(s) of #{mods.join(', ')} for the title#{kept ? '' : ', which the settings could not keep'}")
    rescue => e
      log("remembering the mods' options rows FAILED: #{Logging.failure(e)}")
    end

    # Lists the remembered rows Settings shows at the title: those of the mods that are on in the
    # Mod List but do not run, without a row a running mod has now.
    #
    # @return [Array<Hash>] The rows, as Options.rows gives them; none once a game is loaded.
    def self.title_rows
      return [] unless Options.title? && Mod_Framework.available?

      on = Mods.on_names.map { |name| name.downcase }
      live = Options.rows.map { |row| row[:key] }
      remembered_entries.select { |entry| on.include?(entry[:mod].downcase) && !Mods.running?(entry[:mod]) && !live.include?(entry[:key]) }.map do |entry|
        title_row(entry)
      end
    end

    # Hands a value picked at the title to a row its mod keeps itself, as the mod adds the row, once.
    #
    # @param row [Hash] The row.
    def self.hand_over(row)
      setting = PENDING + row[:key].to_s
      text = Settings.setting(setting)
      return unless text

      Settings.forget(setting)
      value = Settings.decode(text)
      values = Options.values_of(row)
      at = Options.index_of(values, value)
      return log("dropped #{value.inspect}, picked at the title for the row #{row[:key]}: the row no longer offers it") unless at

      Options.pick(row, values[at])
      log("handed #{value.inspect}, picked at the title, to the row #{row[:key]} of #{row[:mod] || 'no mod'}")
    end

    # Tells the value a remembered row shows: a pick kept for every save or pending, else the value
    # it was remembered with, a row the save keeps by its default.
    #
    # @param entry [Hash] The remembered row, see entry_of.
    # @return [Object] The value.
    def self.remembered_value(entry)
      if entry[:kind] == OWN
        text = Settings.setting(PENDING + entry[:key].to_s)
        value = text ? Settings.decode(text) : Settings::UNREADABLE
      else
        kept = copy
        value = kept.key?(entry[:key]) ? kept[entry[:key]] : Settings::UNREADABLE
      end
      value.equal?(Settings::UNREADABLE) ? entry[:value] : value
    end

    # Takes a value picked at the title for a remembered row: into the copy for a row the save
    # keeps, else pending until its mod adds the row.
    #
    # @param entry [Hash] The remembered row, see entry_of.
    # @param name [String] The value's name.
    def self.pick_remembered(entry, name)
      found = entry[:values].find { |_value, named, _help| named == name }
      return log("refused #{name} for the remembered row #{entry[:key]}: it offers no such value") unless found

      value = found[0]
      kept = entry[:kind] == OWN ? Settings.change(PENDING + entry[:key].to_s => Settings.encode(value)) : keep(entry[:key] => value)
      where = entry[:kind] == OWN ? "kept until #{entry[:mod]} adds the row" : "kept for every save"
      log("picked #{value.inspect} at the title for the row #{entry[:key]} of #{entry[:mod]}, #{where}#{kept ? '' : ', which the settings could not keep'}")
    end

    # Tells whether a row can be remembered: a row of values, no key row and no row of another tab,
    # shown and changeable always, each of its values one a setting can keep.
    #
    # @param row [Hash] The row.
    # @return [Boolean] Whether it can.
    def self.rememberable?(row)
      return false unless row[:sub] && !Options.key_row?(row) && !Options.tab_row?(row) && !row[:if] && !row[:enable]

      values = Options.values_of(row)
      !values.empty? && values.all? { |value| Settings.encode(value) }
    end
    private_class_method :rememberable?

    # Writes a row as one remembered line: its fields, then each value with its name and help.
    #
    # @param row [Hash] The row.
    # @return [String] The line.
    def self.remembered_text(row)
      own = Options.kept_by_mod?(row)
      named = own ? {} : (::NWConst::Config::DATA_TEXT[row[:key]] || {})
      shown = own ? Options.current(row) : ::NWConst::Config::DEFAULT[row[:key]]
      fields = [row[:mod], own ? OWN : (row[:rule] ? RULE : SAVE), row[:list] ? "1" : "", Options.text(row[:name]), Options.text(row[:help]), Settings.encode(shown)]
      Options.values_of(row).each do |value|
        text = named[value].is_a?(Hash) ? named[value] : {}
        fields.concat([Settings.encode(value), (text[:name] || value).to_s, text[:help].to_s])
      end
      fields.map { |field| Settings.escaped(field) }.join("\t")
    end
    private_class_method :remembered_text

    # Lists the remembered rows.
    #
    # @return [Array<Hash>] Each, see entry_of.
    def self.remembered_entries
      Settings.keys_under(REMEMBERED).map { |key| entry_of(key) }.compact
    end
    private_class_method :remembered_entries

    # Reads a remembered row.
    #
    # @param key [String] Its key.
    # @return [Hash, nil] {:key, :mod, :kind, :list, :name, :help, :value, :values ([value, name, help]
    #   each)}; nil for one not remembered or unreadable.
    def self.entry_of(key)
      text = Settings.setting(REMEMBERED + key.to_s)
      fields = text ? text.split("\t", -1).map { |field| Settings.unescaped(field) } : []
      return nil if fields.size < FIELDS.size

      entry = Hash[FIELDS.zip(fields.first(FIELDS.size))]
      entry.update(:key => key.to_sym, :list => entry[:list] == "1", :value => Settings.decode(entry[:value]))
      values = fields.drop(FIELDS.size).each_slice(3).map { |value, name, help| [Settings.decode(value), name.to_s, help.to_s] }
      entry[:values] = values.reject { |value, _name, _help| value.equal?(Settings::UNREADABLE) }
      entry
    end
    private_class_method :entry_of

    # Makes the row Settings shows at the title for a remembered row: its values by their names,
    # changed through pick_remembered, greyed out for a rule of one playthrough.
    #
    # @param entry [Hash] The remembered row, see entry_of.
    # @return [Hash] The row.
    def self.title_row(entry)
      names = entry[:values].map { |_value, name, _help| name }
      { :key => entry[:key], :name => entry[:name], :sub => true, :list => entry[:list] || nil, :mod => entry[:mod], :remembered => true,
        :rule => entry[:kind] == RULE || nil, :mod_stored => true, :values => lambda { names },
        :value => lambda { Mod_Framework::SettingsValues.remembered_name(entry) },
        :help => lambda { Mod_Framework::SettingsValues.remembered_help(entry) },
        :on_change => lambda { |name| Mod_Framework::SettingsValues.pick_remembered(entry, name) } }
    end
    private_class_method :title_row

    # Names the value a remembered row shows.
    #
    # @param entry [Hash] The remembered row, see entry_of.
    # @return [String] The value's name.
    def self.remembered_name(entry)
      value = remembered_value(entry)
      found = entry[:values].find { |each, _name, _help| each == value }
      found ? found[1] : value.to_s
    end

    # Writes a remembered row's help: its own, then its value's.
    #
    # @param entry [Hash] The remembered row, see entry_of.
    # @return [String] The help.
    def self.remembered_help(entry)
      value = remembered_value(entry)
      found = entry[:values].find { |each, _name, _help| each == value }
      found && !found[2].empty? ? "#{entry[:help]}\r\n#{found[2]}" : entry[:help]
    end

    # Hooks the game's making and loading of its objects and the opening and closing of Settings.
    def self.install
      return log("the game keeps no settings, so none are kept for every save") unless defined?(::DataManager) && defined?(::Scene_Config)

      data = ::DataManager.singleton_class
      Hooks.after(data, :create_game_objects, LOG_TAG) { Mod_Framework::SettingsValues.apply("the game's objects were made") }
      Hooks.after(data, :extract_save_contents, LOG_TAG) { |_contents| Mod_Framework::SettingsValues.apply("a save loaded") }
      Hooks.before(::Scene_Config, :start, LOG_TAG) { Mod_Framework::SettingsValues.opened }
      Hooks.before(::Scene_Config, :terminate, LOG_TAG) { Mod_Framework::SettingsValues.closed }
    end

    Run.on_start(LOG_TAG, :dll => true) { Mod_Framework::SettingsValues.install }
  end
end
