import 'dart:io';
import 'package:clash_app/models/village_type.dart';

/// Form field validators and utility parsers used across the app.
class Validators {
  Validators._();

  static const String _cocLinkPrefix =
      'https://link.clashofclans.com/en/?action=OpenLayout';

  /// Max image size: 5MB
  static const int _maxImageBytes = 5 * 1024 * 1024;

  /// Allowed image extensions
  static const List<String> _allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  /// Returns an error string if [value] is not a valid email, null otherwise.
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) return 'Email is required';
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(value.trim())) return 'Enter a valid email address';
    return null;
  }

  /// Returns an error string if [value] is shorter than 6 characters.
  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  /// Returns an error string if [value] does not match [password].
  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'Please confirm your password';
    if (value != password) return 'Passwords do not match';
    return null;
  }

  /// Returns an error string if [value] is not a valid username.
  /// Usernames must be 3-20 characters, alphanumeric and underscores only.
  static String? username(String? value) {
    if (value == null || value.trim().isEmpty) return 'Username is required';
    if (value.contains(' ')) return 'Username cannot contain spaces';
    if (value.trim().length < 3) return 'Username must be at least 3 characters';
    if (value.trim().length > 20) return 'Username must be 20 characters or less';
    final usernameRegex = RegExp(r'^[a-zA-Z0-9_]+$');
    if (!usernameRegex.hasMatch(value.trim())) {
      return 'Username can only contain letters, numbers and underscores';
    }
    return null;
  }

  /// Returns an error string if [value] is empty.
  static String? required(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) return '$fieldName is required';
    return null;
  }

  /// Returns an error string if [value] is not a valid URL.
  static String? url(String? value) {
    if (value == null || value.trim().isEmpty) return 'URL is required';
    final urlRegex = RegExp(r'^https?:\/\/.+');
    if (!urlRegex.hasMatch(value.trim())) {
      return 'Enter a valid URL starting with http(s)://';
    }
    return null;
  }

  /// Returns an error string if [value] is not a valid CoC base link.
  static String? cocLink(String? value) {
    if (value == null || value.trim().isEmpty) return 'Base link is required';
    if (!value.trim().startsWith(_cocLinkPrefix)) {
      return 'Must be a valid Clash of Clans base link';
    }
    if (!value.contains('id=TH')) {
      return 'Link must contain a base layout ID (copy from in-game)';
    }
    return null;
  }

  /// Parses the Town Hall level from a CoC base link.
  /// Returns null if the level cannot be determined or is out of range.
  /// Supports both Home Village (max TH18) and Builder Base (max TH10).
  /// add global variables for max TH Levels *************************************************************////HERE-READ\\\\
  static int? parseTownHallLevel(String link) {
    final thRegex = RegExp(r'id=TH(\d+)');
    final match = thRegex.firstMatch(link);
    if (match == null) return null;
    final level = int.tryParse(match.group(1) ?? '');
    if (level == null || level < 1) return null;

    // Builder Base max is TH10, Home Village max is TH18.
    final isBuilder = link.contains('%3ABB') || link.contains(':BB');
    final max = isBuilder ? 10 : 18;
    if (level > max) return null;

    return level;
  }

  /// Parses the village type from a CoC base link.
  /// Returns [VillageType.builder] if the link contains a BB identifier,
  /// [VillageType.home] otherwise.
  static VillageType parseVillageType(String link) {
    if (link.contains('%3ABB') || link.contains(':BB')) {
      return VillageType.builder;
    }
    return VillageType.home;
  }

  /// Returns an error string if [value] is not a valid title.
  static String? title(String? value) {
    if (value == null || value.trim().isEmpty) return 'Title is required';
    if (value.trim().length < 3) return 'Title must be at least 3 characters';
    if (value.trim().length > 60) return 'Title must be 60 characters or less';
    return null;
  }

  /// Validates an image file for size and type before upload.
  /// Returns null if valid, error string if not.
  static String? imageFile(File? file) {
    if (file == null) return 'Please select an image';

    // Check file size.
    final bytes = file.lengthSync();
    if (bytes > _maxImageBytes) {
      final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
      return 'Image is too large (${mb}MB). Maximum size is 5MB';
    }

    // Check file extension.
    final extension = file.path.split('.').last.toLowerCase();
    if (!_allowedExtensions.contains(extension)) {
      return 'Only JPG, PNG and WebP images are allowed';
    }

    return null;
  }
}