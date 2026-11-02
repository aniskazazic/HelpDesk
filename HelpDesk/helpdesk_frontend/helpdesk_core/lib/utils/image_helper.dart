import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class ImageHelper {
  ImageHelper._();

  static const int avatarMaxSize = 512;

  /// Smanji sliku na najviše 512px (čuva proporcije), ispravi rotaciju iz
  /// EXIF-a i kodiraj kao JPEG. Vraća base64 bez "data:" prefiksa.
  /// Baca [FormatException] ako fajl nije podržana slika.
  static Future<String> toAvatarBase64(Uint8List bytes) async {
    final encoded = await compute(_resizeToJpeg, bytes);
    if (encoded == null) {
      throw const FormatException('Odabrani fajl nije podržana slika.');
    }
    return base64Encode(encoded);
  }
}

Uint8List? _resizeToJpeg(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  var image = img.bakeOrientation(decoded);
  const limit = ImageHelper.avatarMaxSize;
  if (image.width > limit || image.height > limit) {
    image = image.width >= image.height
        ? img.copyResize(image, width: limit)
        : img.copyResize(image, height: limit);
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 85));
}
