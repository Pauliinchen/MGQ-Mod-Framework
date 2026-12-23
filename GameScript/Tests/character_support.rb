#----------------------------------------------------------------
#  character_support.rb
#
#  Changelog:
#      Paulinchen  2026-12-23: Created
#
#----------------------------------------------------------------

# The map characters and the map scene the tests of roots that follow a character share.

require_relative "tree_support"

# A map character as the scenes' sprites show it: its place on the screen and on the map.
class FakeCharacter
  attr_accessor :screen_x, :screen_y, :x, :y, :transparent

  # Makes a character standing at a place.
  #
  # @param screen_x [Integer] Its middle on the screen.
  # @param screen_y [Integer] Its feet on the screen.
  def initialize(screen_x, screen_y)
    @screen_x, @screen_y, @x, @y = screen_x, screen_y, 5, 7
  end
end

# A character's sprite, 32 pixels high.
class FakeCharacterSprite < Sprite
  attr_reader :character

  # Makes the sprite of a character on a viewport.
  #
  # @param character [FakeCharacter] The character.
  # @param viewport [Viewport] The viewport.
  def initialize(character, viewport)
    super(viewport)
    @character = character
    @src_rect = Rect.new(0, 0, 32, 32)
  end
end

# A map scene with a spriteset of characters on a viewport the map shakes and tints, under its top
# viewport.
class CharacterScene
  # @return [Viewport] The viewport of the map and its characters.
  attr_reader :map

  # @return [Viewport] Its top viewport, which the map neither shakes nor tints.
  attr_reader :top

  # Makes the scene with the characters' sprites.
  #
  # @param characters [Array<FakeCharacter>] The characters.
  def initialize(characters)
    @map = Viewport.new
    @top = Viewport.new
    @spriteset = Object.new
    @spriteset.instance_variable_set(:@viewport1, @map)
    @spriteset.instance_variable_set(:@viewport3, @top)
    @spriteset.instance_variable_set(:@character_sprites, characters.map { |character| FakeCharacterSprite.new(character, @map) })
  end
end
