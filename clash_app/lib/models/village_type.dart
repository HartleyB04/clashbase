/// Which village a base belongs to in Clash of Clans.
enum VillageType {
  home,
  builder;

  String get label {
    switch (this) {
      case VillageType.home:    return 'Home Village';
      case VillageType.builder: return 'Builder Base';
    }
  }

  static VillageType fromString(String value) {
    return VillageType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => VillageType.home,
    );
  }
}