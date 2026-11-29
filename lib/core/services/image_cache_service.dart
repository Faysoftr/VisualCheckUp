import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';

class ImageCacheService {
  const ImageCacheService._();

  static Future<Uint8List> generateThumbnail(
    Uint8List original, {
    int size = 128,
  }) {
    return FlutterImageCompress.compressWithList(
      original,
      minWidth: size,
      minHeight: size,
      quality: 70,
      format: CompressFormat.jpeg,
    );
  }
}
