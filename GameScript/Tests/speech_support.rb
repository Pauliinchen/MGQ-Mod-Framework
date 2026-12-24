#----------------------------------------------------------------
#  speech_support.rb
#
#  Changelog:
#      Paulinchen  2026-12-24: Made and read a save's contents, as the game's DataManager does
#                            - Let confirm start an event of the map, as the game's player checks the tile ahead
#                            - Told what a message asks of the player and the height of its contents
#                            - Told where a letter starts on the canvas
#      Paulinchen  2026-12-23: Sized the message's contents, placed it and set its font on each page, as the game does
#                            - Drew an icon of a text's \I code as the game's message does, its room after it
#                            - Handed out a character sheet from the game's cache, as a speaker's pin reads its figure from it
#                            - Let an interpreter run an event's page and tell its map and whether it runs, as the game's does
#                            - Shared the game's map, its party and their characters as Speech Bubbles reads them
#                            - Let an event lose its sheet, as an erased event does
#                            - Measured a letter on the canvas as wide as a test tells, and lined a text up on it
#                            - Created
#
#----------------------------------------------------------------

# What the tests of Speech Bubbles share: the game's message as far as game_speech.rbx hooks it, and
# a canvas that notes what the framework draws of it.

require_relative "layer_support"
require_relative "character_support"

# The game's cache of the character sheets: a sheet of eight characters, whose pixels these tests
# do not read.
module Cache
  # Hands out a character sheet.
  #
  # @param _name [String] The sheet's name.
  # @return [Bitmap] An empty sheet.
  def self.character(_name)
    Bitmap.new(96, 128)
  end
end

# The game's message as far as Speech Bubbles hooks it, with the game's wait for one letter as the
# battle replay's script last defines it, the skip key passing over it, and a line written letter
# by letter in the message's fiber, as process_all_text writes it; the game's processing of a text
# with a word wrap at the contents' width, as the game's message plugin wraps it, which the
# framework's measure of a page runs; and what the hooks of Speech Bubbles need of the game around
# it.
SPEECH_GAME = lambda do
  %w[Game_Message Game_Map Game_Interpreter Game_Player Window_Message Window_ChoiceList].each do |name|
    Object.send(:remove_const, name) if Object.const_defined?(name)
  end
  Object.class_eval <<-RUBY
    class Game_Message
      attr_accessor :background, :face_name, :position
      attr_writer :choices
      def choices; @choices || []; end
      def choice?; !choices.empty?; end
      def num_input?; false; end
      def item_choice?; false; end
      def add(text); end
      def clear; end
    end
    class Game_Map; def setup(map_id); end; end
    class Game_Interpreter; def initialize(depth = 0); end; def clear; end; def command_117; end; end
    module DataManager; def self.setup_new_game; end; def self.make_save_contents; { :party => $game_party }; end; def self.extract_save_contents(contents); $game_party = contents[:party]; end; end
    module Graphics; def self.frame_rate; 60; end; end
    class Window_Base
      def text_size(text); contents.text_size(text); end
      def process_character(c, text, pos)
        case c
        when "\\n" then process_new_line(text, pos)
        when "\\f" then process_new_page(text, pos)
        when "\\e"
          text.slice!(/\\AI\\[\\d+\\]/)
          process_draw_icon(0, pos)
        when " "
          word = text[/\\A\\S*/]
          pos[:x] + text_size(c + word).width > contents.width ? process_new_line(text, pos) : process_normal_character(c, pos)
        else process_normal_character(c, pos)
        end
      end
      def process_normal_character(c, pos)
        width = text_size(c).width
        draw_text(pos[:x], pos[:y], width * 2, pos[:height], c)
        pos[:x] += width
      end
      def process_draw_icon(index, pos); draw_icon(index, pos[:x], pos[:y]); pos[:x] += 24; end
      def draw_icon(_index, _x, _y, _enabled = true); end
      def process_new_line(text, pos); pos[:x] = pos[:new_x]; pos[:y] += pos[:height]; end
      def process_new_page(text, pos); end
    end
    class Window_ChoiceList < Window_Base; def line_height; 24; end; def reset_font_settings; end; end
    class Window_Message < Window_Base
      LETTER = 12
      def initialize; super(0, 0, 344, 120); self.contents = Bitmap.new(320, 96); end
      def new_page(text, pos); reset_font_settings; pos[:height] = [line_height, contents.font.size].max; end
      def process_all_text; end
      def close_and_wait; end
      def window_width; 344; end
      def window_height; 120; end
      def standard_padding; 12; end
      def fitting_height(lines); lines * line_height + 2 * standard_padding; end
      def contents_height; height - 2 * standard_padding; end
      def create_contents; self.contents = Bitmap.new(width - 2 * standard_padding, contents_height); end
      def update_placement; self.y = Graphics.height - height; end
      def line_height; 24; end
      def new_line_x; 0; end
      def draw_face_hue(*args); end
      def text_auto_reduce?; false; end
      def reset_font_settings; end
      def update_show_fast; @show_fast = true if Input.trigger?(:C); end
      def wait_for_one_character
        return if Input.press?(:X)

        update_show_fast
        Fiber.yield unless @show_fast || @line_show_fast
      end
      def write(line)
        @show_fast = false
        contents.clear
        @fiber = Fiber.new do
          line.each_char.with_index { |letter, place| contents.draw_text(place * LETTER, 0, LETTER * 2, 24, letter); wait_for_one_character }
          @fiber = nil
        end
      end
      def update; @fiber.resume if @fiber; end
    end
  RUBY
end

# A canvas that notes each text drawn on it with the columns and the opacity it is copied at, and
# each picture copied with its place, and measures a letter as the game's message does or as wide
# as a test tells, as a canvas at its scale draws a text wider or narrower.
class SpeechCanvas
  # @return [Array<Array>] Each text drawn: [text, columns or nil, opacity or nil].
  attr_reader :drawn

  # @return [Array<Array>] Each picture copied: [x, y].
  attr_reader :copies

  # Makes the canvas, nothing drawn on it.
  #
  # @param letter [Integer] How wide it draws a letter.
  def initialize(letter = Window_Message::LETTER)
    @letter = letter
    @drawn = []
    @copies = []
  end

  # Tells its width, past every line a test writes.
  #
  # @return [Integer] The pixels.
  def width
    4000
  end

  # Tells its height, the message's four rows.
  #
  # @return [Integer] The pixels.
  def height
    96
  end

  # Notes a text.
  #
  # @param _x [Integer] Its box's left.
  # @param _y [Integer] Its top.
  # @param _width [Integer] Its width.
  # @param _height [Integer] Its height.
  # @param text [String] The text.
  # @param options [Hash] The options of Canvas#text.
  # @return [Boolean] False, nothing cut.
  def text(_x, _y, _width, _height, text, options = {})
    @drawn << [text, options[:span] ? options[:span].dup : nil, options[:alpha]]
    false
  end

  # Notes a picture copied.
  #
  # @param x [Integer] Its left.
  # @param y [Integer] Its top.
  # @param _source [Bitmap] The picture.
  # @param _rect [Rect] Its part.
  # @param _opacity [Integer] Its opacity.
  def blt(x, y, _source, _rect = nil, _opacity = 255)
    @copies << [x, y]
  end

  # Measures a text a letter each as wide as it draws one.
  #
  # @param text [String] The text.
  # @param _size [Integer, nil] The font size.
  # @return [Integer] The pixels.
  def shown_width(text, _size = nil)
    text.size * @letter
  end

  # Tells where the letter behind a part of a text starts, see Canvas#letter_left.
  #
  # @param before [String] The part of the text before it.
  # @param size [Integer, nil] The font size.
  # @return [Integer] The pixels.
  def letter_left(before, size = nil)
    shown_width(before, size)
  end

  # Tells where a text lined up left draws in a box, see Canvas#text_span.
  #
  # @param x [Integer] The box's left.
  # @param width [Integer] Its width.
  # @param text [String] The text.
  # @param _options [Hash] The options of Canvas#text.
  # @return [Array<Integer>] The text's left and its width.
  def text_span(x, width, text, _options = {})
    [x, [shown_width(text), width].min]
  end
end

# The game's map, its party and their characters as far as Speech Bubbles reads them, and the
# game's message open, as the game opens it to show a page.
SPEECH_MAP = lambda do
  SPEECH_GAME.call
  %w[Scene_Map Game_Event].each { |name| Object.send(:remove_const, name) if Object.const_defined?(name) }
  Object.class_eval <<-RUBY
    class Scene_Map < CharacterScene; def start; end; end
    class Window_Message
      attr_accessor :viewport, :active, :pause, :arrows_visible, :ox, :oy
      alias_method :closed_initialize, :initialize
      def initialize
        closed_initialize
        @openness, @visible, @opacity, @contents_opacity, @active, @pause, @arrows_visible, @ox, @oy = 255, true, 255, 255, false, false, true, 0, 0
      end
    end
    class Game_Interpreter
      def setup(list, event_id = 0); clear; @map_id, @event_id, @list, @index = $game_map.map_id, event_id, list, 0; @fiber = true; end
      def running?; !@fiber.nil?; end
      def event_id; @event_id.to_i; end
      def same_map?; @map_id == $game_map.map_id; end
    end
    class Game_Message; attr_accessor :face_index, :face_hue; end
    class Game_Player < SpeechPlayer
      def check_action_event; $game_map.setup_starting_event; end
    end
    class Game_Event < FakeCharacter
      attr_reader :id
      attr_accessor :character_name
      def initialize(id, screen_x, screen_y); super(screen_x, screen_y); @id = id; @character_name = "Slime"; end
      def character_index; 0; end
      def tile_id; 0; end
    end
  RUBY
end

# A party member: its name.
Member = Struct.new(:name)

# The game's player: a character with the party's followers, none of whom shows.
class SpeechPlayer < FakeCharacter
  # Tells the followers.
  #
  # @return [Array] None.
  def followers
    []
  end

  # Tells its sheet.
  #
  # @return [String] The sheet.
  def character_name
    "Hero"
  end
end
