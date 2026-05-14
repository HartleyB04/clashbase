import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:uuid/uuid.dart';

/// Handles image uploads to Cloudinary using an unsigned upload preset.
/// No API secret is required — uploads are gated by the preset rules
/// configured on the Cloudinary dashboard.
class StorageService {
  static const String _cloudName = 'djlm4vipv';
  static const String _uploadPreset = 'clashbase_uploads';
  static const String _folder = 'clashbase/bases';

  static String get _uploadUrl =>
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload';

  /// Uploads [imageFile] to Cloudinary and returns the secure download URL.
  /// Throws a [StorageException] on failure.
  Future<String> uploadBaseImage(File imageFile) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(_uploadUrl));

      request.fields['upload_preset'] = _uploadPreset;
      request.fields['folder'] = _folder;
      request.fields['public_id'] = const Uuid().v4();

      request.files.add(await http.MultipartFile.fromPath(
        'file',
        imageFile.path,
      ));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode != 200) {
        throw StorageException('Upload failed: ${response.statusCode}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return data['secure_url'] as String;
    } on StorageException {
      rethrow;
    } catch (e) {
      throw StorageException('Failed to upload image. Please try again.');
    }
  }

  /// Deletes an image from Cloudinary by its public ID.
  /// Note: deletion from client-side requires a signed request, so for this
  /// app we skip deletion and rely on Cloudinary's auto-cleanup rules.
  /// The Firestore document is deleted regardless.
  void deleteImage(String url) {
    // Deletion handled server-side via Cloudinary dashboard cleanup rules.
    // In a production app this would go through a backend endpoint.
  }
}

/// Thrown when a Cloudinary storage operation fails.
class StorageException implements Exception {
  final String message;
  const StorageException(this.message);

  @override
  String toString() => message;
}