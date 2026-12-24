#----------------------------------------------------------------
#  pictures.rbx
#
#  Changelog:
#      Paulinchen  2026-12-24: Blurred a picture around its middle in the DLL
#                            - Told the id and the address of a picture without a script's asking for it
#      Paulinchen  2026-12-10: Created
#
#----------------------------------------------------------------

module Mod_Framework
  module UI
    # The pixels of a picture, a Bitmap, worked in one pass by the framework's DLL instead of a
    # script's call per pixel (GamePictures in C#), which reads and writes them where the engine
    # keeps them. JoiPlay's engine keeps them where the DLL cannot find them, so there the engine's
    # own get_pixel reads them, the DLL works them in one call and set_pixel writes them back.
    module Pictures
      # The topic that greys a picture, PictureTopics.GreyTopic in C#.
      GREY_TOPIC = "pictures.grey"

      # The topic that blurs a picture around its middle, PictureTopics.RadialBlurTopic in C#.
      RADIAL_BLUR_TOPIC = "pictures.radial_blur"

      # Tells the id of a picture for the framework's own lists and keys.
      #
      # @remarks A script that asks the picture itself may write its pixels from then on, so the
      #   engine paints it even while it is clear (Bitmap#object_id).
      # @param bitmap [Bitmap] The picture.
      # @return [Integer] Its object id.
      def self.id_of(bitmap)
        bitmap.respond_to?(:mf_native_object_id) ? bitmap.mf_native_object_id : bitmap.object_id
      end

      # Tells the address of a picture the DLL is about to draw on or read, which counts as drawn on
      # from now until it is cleared.
      #
      # @param bitmap [Bitmap] The picture.
      # @return [Integer] The address.
      def self.address(bitmap)
        bitmap.mf_drawn if bitmap.respond_to?(:mf_drawn)
        id_of(bitmap) * 2
      end

      # Greys a picture in place as a part that takes no input draws it, see GreyedPalette: each
      # pixel turned to its grey and moved halfway toward the grey of a window's back, its alpha
      # kept; a wholly see-through pixel stays as it is. A picture drawn larger than the game's
      # pixels, as above 640x480, greys each of the game's pixels as get_pixel reads it and set_pixel
      # writes it.
      #
      # @param bitmap [Bitmap] The picture.
      # @param back [Color] The window's back.
      # @return [Boolean] Whether it greyed; false for a disposed picture and without the framework's
      #   DLL.
      def self.grey(bitmap, back)
        return false if bitmap.disposed?
        return grey_each(bitmap, back) if Mod_Framework.platform == Mod_Framework::JOIPLAY

        request = { "bitmap" => address(bitmap), "back" => Engine::Theme.plain_color(back) }
        if bitmap.respond_to?(:mf_scale_value) && bitmap.mf_scale_value != 1
          request["size"] = [bitmap.mf_native_width, bitmap.mf_native_height]
          request["across"] = bitmap.mf_game_pixels(true)
          request["down"] = bitmap.mf_game_pixels(false)
        else
          request["size"] = [bitmap.width, bitmap.height]
        end
        Mod_Framework.bridge.call(GREY_TOPIC, request) == true
      end

      # Blurs a picture's own pixels around its middle as the engine's radial_blur does.
      #
      # @param bitmap [Bitmap] The picture.
      # @param angle [Integer] How far it spins, in degrees.
      # @param division [Integer] How many copies it blends.
      # @return [Boolean] Whether it blurred; false on JoiPlay and without the framework's DLL.
      def self.radial_blur(bitmap, angle, division)
        Mod_Framework.bridge.call(RADIAL_BLUR_TOPIC, [address(bitmap), bitmap.mf_native_width, bitmap.mf_native_height, angle.to_i, division.to_i]) == true
      end

      # Greys a picture through the engine's own pixel calls, the pixels greyed by the DLL in one
      # call between the reads and the writes.
      #
      # @param bitmap [Bitmap] The picture.
      # @param back [Color] The window's back.
      # @return [Boolean] Whether it greyed; false where the engine reads no pixel and without the
      #   framework's DLL.
      def self.grey_each(bitmap, back)
        return false unless bitmap.respond_to?(:get_pixel)

        width = bitmap.width
        height = bitmap.height
        bytes = []
        height.times do |y|
          width.times do |x|
            pixel = bitmap.get_pixel(x, y)
            bytes.push(pixel.blue.to_i, pixel.green.to_i, pixel.red.to_i, pixel.alpha.to_i)
          end
        end
        greyed = Mod_Framework.bridge.call(GREY_TOPIC, "pixels" => bytes.pack("C*"), "back" => Engine::Theme.plain_color(back))
        return false unless greyed.is_a?(String)

        pixel = Color.new
        height.times do |y|
          width.times do |x|
            at = (y * width + x) * 4
            alpha = greyed.getbyte(at + 3)
            next if alpha == 0

            pixel.set(greyed.getbyte(at + 2), greyed.getbyte(at + 1), greyed.getbyte(at), alpha)
            bitmap.set_pixel(x, y, pixel)
          end
        end
        true
      end
      private_class_method :grey_each
    end
  end
end
