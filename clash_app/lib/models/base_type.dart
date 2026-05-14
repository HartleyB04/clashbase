/// The purpose or game mode a base is designed for.
enum BaseType {
  war,
  cwl,
  ranked,
  farming,
  fun;

  /// Human-readable label shown in the UI.
  String get label {
    switch (this) {
      case BaseType.war:     return 'War';
      case BaseType.cwl:     return 'CWL';
      case BaseType.ranked:  return 'Ranked';
      case BaseType.farming: return 'Farming';
      case BaseType.fun:     return 'Fun';
    }
  }

  /// Parses a string value from Firestore into a [BaseType].
  /// Returns [BaseType.war] as a safe default for unknown values.
  static BaseType fromString(String value) {
    return BaseType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => BaseType.war,
    );
  }
}