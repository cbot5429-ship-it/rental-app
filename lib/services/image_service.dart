import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Picking and uploading listing photos. Client and picker are injectable so
/// tests can supply fakes.
class ImageService {
  ImageService(this._db, {ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final SupabaseClient _db;
  final ImagePicker _picker;

  Future<XFile?> pickSingle() =>
      _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);

  Future<List<XFile>> pickMultiple() =>
      _picker.pickMultiImage(imageQuality: 70, limit: 5);

  Future<List<String>> uploadAll(List<XFile> files, String ownerId) async {
    final urls = <String>[];
    for (final f in files) {
      final Uint8List bytes = await f.readAsBytes();
      // Keep the real extension so the storage object and its public URL
      // agree on the file type, then send the matching MIME type.
      final extension = _extension(f.name);
      final baseName = f.name
          .replaceAll(RegExp(r'\.[^.]+$'), '')
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
      final path =
          '$ownerId/${DateTime.now().microsecondsSinceEpoch}_$baseName.$extension';

      await _db.storage
          .from('property-images')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: _mimeFor(extension)),
          );

      urls.add(_db.storage.from('property-images').getPublicUrl(path));
    }
    return urls;
  }

  /// Lower-case file extension without the leading dot.
  static String _extension(String name) {
    final dot = name.lastIndexOf('.');
    if (dot < 0 || dot == name.length - 1) return 'jpg';
    return name.substring(dot + 1).toLowerCase();
  }

  /// Maps common photo formats to their MIME type. Defaults to JPEG so an
  /// unknown extension still produces a usable image URL.
  static String _mimeFor(String extension) => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    'heic' || 'heif' => 'image/heic',
    _ => 'image/jpeg',
  };
}
