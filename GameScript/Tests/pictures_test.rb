#----------------------------------------------------------------
#  pictures_test.rb
#
#  Changelog:
#      Paulinchen  2026-12-10: Created
#
#----------------------------------------------------------------

# Covers pictures.rbx: a picture greyed by the DLL in one call on the PC, named by its address, and
# on JoiPlay through the engine's own pixel calls around one call of the DLL; without the DLL the
# picture stays as it was.

require_relative "bridge_support"
require_relative "game_support"

load_scripts "logging", "hooks", "frame_times", "run", "bridge", "settings", "engine", "input", "controls", "text", "pictures", "style", "theme_presets", "theme"
pictures = Mod_Framework::UI::Pictures
Mod_Framework::Log.define_singleton_method(:write) { |_line| nil }

# A picture of 2 by 1 pixels as the engine reads and writes them: an opaque red and a see-through
# green.
class TwoPixels < Bitmap
  attr_reader :written

  def initialize
    super(2, 1)
    @pixels = [Color.new(255, 0, 0, 255), Color.new(0, 255, 0, 0)]
    @written = []
  end

  def get_pixel(x, _y)
    @pixels[x]
  end

  def set_pixel(x, y, color)
    @written << [x, y, color.to_a]
  end
end

back = Color.new(32, 32, 40)
picture = TwoPixels.new
asked = []
fake = FakeBridge.new
fake.answer("pictures.grey") do |request|
  asked << request
  request["pixels"] ? request["pixels"].unpack("C*").each_slice(4).map { |_blue, _green, _red, alpha| [55, 55, 55, alpha] }.flatten.pack("C*") : true
end

# Without the DLL nothing is asked and the picture stays.
check("without the DLL a picture is not greyed [answer, asked]", [pictures.grey(picture, back), asked.size], [false, 0])

# On the PC one call names the picture by its address and size, with the window's back.
Mod_Framework.bridge.open(fake)
check("on the PC a picture greys in one call of the DLL, named by its address",
      [pictures.grey(picture, back), asked.last, picture.written], [true, { "bitmap" => picture.object_id * 2, "back" => [32, 32, 40, 255], "size" => [2, 1] }, []])

# On JoiPlay get_pixel reads every pixel into the one call, and set_pixel writes the greyed ones back.
Mod_Framework.platform = Mod_Framework::JOIPLAY
check("on JoiPlay the engine reads the pixels for one call and writes back each one that shows [answer, pixels asked, written]",
      [pictures.grey(picture, back), asked.last["pixels"].unpack("C*"), picture.written], [true, [0, 0, 255, 255, 0, 255, 0, 0], [[0, 0, [55.0, 55.0, 55.0, 255.0]]]])
