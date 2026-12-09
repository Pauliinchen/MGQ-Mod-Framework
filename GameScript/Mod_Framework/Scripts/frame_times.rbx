#----------------------------------------------------------------
#  frame_times.rbx
#
#  Changelog:
#      Paulinchen  2026-12-09: Created
#
#----------------------------------------------------------------

module Mod_Framework
  # Tells C# who runs in each tick of the game, so the framework's log tells every few seconds where
  # the ticks go (FrameTimes in C#): the update, the game's Graphics.update, Ruby's collections and
  # each mod's hooks on the methods the game calls once a tick.
  #
  # Hooks hands over each block it runs on such a method, and the wrap of Graphics.update the
  # start of the game's own Graphics.update. A change of who runs is one call of the DLL, which keeps
  # every number; nothing here makes a text or a list per tick.
  #
  # The wraps that time the originals install as the framework loads, before any mod, so a mod's
  # hook on these methods always wraps them from outside.
  module FrameTimes
    # The account of the code outside every timed hook, FrameTimes.Other in C#.
    OTHER = 0

    # The account of the game's own Graphics.update, FrameTimes.Engine in C#.
    ENGINE = 1

    # The method whose original runs as ENGINE, as Hooks names it.
    ENGINE_METHOD = "Graphics.update"

    # The methods that show frames of their own without Graphics.update, whose originals count
    # under TRANSITIONS, as Hooks names them.
    TRANSITION_METHODS = ["Graphics.transition", "Graphics.fadeout", "Graphics.fadein"]

    # The name the time of TRANSITION_METHODS is summed under.
    TRANSITIONS = "Screen transitions"

    # The export that lets an account run from now on, in Win32API notation.
    OWNER_EXPORT = ["mf_time_owner", "l", "l"]

    # The export that tells the game's Graphics.update starts, in Win32API notation.
    FRAME_EXPORT = ["mf_time_frame", "lll", "l"]

    # The topic that names the accounts and scenes, FrameTimes.NamesTopic in C#.
    NAMES_TOPIC = "times.names"

    # The game's methods called once a tick, as Hooks names them, whose hooks are timed.
    #
    # @remarks A hook on a method called many times a tick, such as each character's sprite's
    #   update, is not timed, since a call of the DLL on each would cost more than the hook; its time
    #   counts for the code that calls the method.
    FRAME_METHODS = /\A(Graphics\.update|Input\.update|Scene_\w+#update(_basic|_scene)?|Spriteset_(Map|Battle)#update|Game_(Map|Player|Screen|Troop)#update)\z/

    # The name the framework's own hooks are summed under.
    FRAMEWORK = "Mod Framework"

    # The ids of the accounts and scenes by their names.
    @ids = {}

    # The [id, name] pairs not handed to C# yet.
    @unsent = []

    # The id of each scene's class.
    @scenes = {}

    # The account that runs now.
    @current = OTHER

    # The two exports, nil until start.
    @owner = nil
    @frame = nil

    extend Logging

    # What starts this script's lines in the log.
    LOG_TAG = "frame times"

    # Starts the timing once the bridge to the DLL is open.
    #
    # @param dll [String] The DLL's path, relative to the game's folder.
    def self.start(dll)
      @owner = Win32API.new(dll, *OWNER_EXPORT)
      @frame = Win32API.new(dll, *FRAME_EXPORT)
      log("the frame times go into this log every few seconds")
    rescue => e
      @owner = @frame = nil
      log("the frame times are off: #{e.class}: #{e.message}")
    end

    # Wraps the game's methods whose originals are timed, see original_account.
    def self.install
      return unless Object.const_defined?(:Graphics)

      ([ENGINE_METHOD] + TRANSITION_METHODS).each do |method|
        name = method.split(".").last.to_sym
        Hooks.follow(::Graphics.singleton_class, name) if ::Graphics.respond_to?(name)
      end
    rescue => e
      log("the screen's methods could not be timed: #{e.class}: #{e.message}")
    end

    # Tells the account a method's original runs under.
    #
    # @param method [String] The method as Hooks names it, such as "Graphics.update".
    # @return [Integer, nil] ENGINE for ENGINE_METHOD, the account of TRANSITIONS for
    #   TRANSITION_METHODS, nil for any other.
    def self.original_account(method)
      return ENGINE if method == ENGINE_METHOD

      TRANSITION_METHODS.include?(method) ? id_of(TRANSITIONS) : nil
    end

    # Tells whether the hooks of a method are timed.
    #
    # @param method [String] The method as Hooks names it, such as "Scene_Map#update".
    # @return [Boolean] Whether it is one of FRAME_METHODS.
    def self.timed?(method)
      FRAME_METHODS =~ method ? true : false
    end

    # Tells the account of a hook's block: the framework's for a block of its own scripts, else the
    # mod whose file holds the block, else the tag.
    #
    # @param block [Proc] The block.
    # @param tag [String] Who registered it.
    # @return [Integer] The account's id.
    def self.account_of(block, tag)
      file = block.source_location && block.source_location[0].to_s.tr("\\", "/")
      name = if file && file.start_with?("#{Mod_Framework::FOLDER.tr('\\', '/')}/") then FRAMEWORK
             elsif file && defined?(Mods) && Mods.respond_to?(:name_of) then Mods.name_of(file) || tag.to_s
             else tag.to_s
             end
      id_of(name)
    end

    # Lets an account run from now on.
    #
    # @param account [Integer] The account.
    # @return [Integer] The account that ran until now, which the caller lets run again once its
    #   block ends.
    def self.enter(account)
      previous = @current
      return previous if account == previous

      @current = account
      @owner.call(account) if @owner
      previous
    end

    # Tells C# that the game's own Graphics.update starts, which ends the tick's update; the account
    # the caller lets run again as it ends starts the next tick. A failure stops the timing for the
    # session, since nothing may throw into the game's Graphics.update.
    #
    # @return [Integer] The account that ran until now.
    def self.drawing
      previous = @current
      @current = ENGINE
      return previous unless @frame

      scene = scene_id
      hand_names unless @unsent.empty?
      @frame.call(GC.count, $game_map ? $game_map.map_id.to_i : 0, scene)
      previous
    rescue => e
      @owner = @frame = nil
      log("the frame times stopped: #{e.class}: #{e.message}")
      previous
    end

    # Tells the id of the running scene's class, made once per class.
    #
    # @return [Integer] The id; OTHER without a scene.
    def self.scene_id
      scene = Object.const_defined?(:SceneManager) ? ::SceneManager.scene : nil
      return OTHER unless scene

      @scenes[scene.class] ||= id_of(scene.class.name.to_s)
    end
    private_class_method :scene_id

    # Tells the id of a name, made once per name, past ENGINE.
    #
    # @param name [String] The name.
    # @return [Integer] The id.
    def self.id_of(name)
      @ids[name] ||= begin
        id = ENGINE + 1 + @ids.size
        @unsent << [id, name]
        id
      end
    end
    private_class_method :id_of

    # Hands the names C# has not had yet over with the next batch.
    def self.hand_names
      Mod_Framework.bridge.stage(NAMES_TOPIC, @unsent)
      @unsent = []
    end
    private_class_method :hand_names
  end
end

Mod_Framework::FrameTimes.install
