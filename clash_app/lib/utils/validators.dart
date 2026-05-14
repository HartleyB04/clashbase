/// Form field validators used across the app.
class Validators {
  Validators._();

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
    if (value == null || value.trim().isEmpty) return 'Copy link is required';
    final urlRegex = RegExp(r'^https?:\/\/.+');
    if (!urlRegex.hasMatch(value.trim())) {
      return 'Enter a valid URL starting with http(s)://';
    }
    return null;
  }
}