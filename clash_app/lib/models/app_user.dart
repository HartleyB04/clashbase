import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a registered user stored in Firestore.
class AppUser {
  final String uid;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String? bio;
  final int totalUpvotes;
  final int baseCount;
  final DateTime createdAt;

  const AppUser({
    required this.uid,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    this.bio,
    required this.totalUpvotes,
    required this.baseCount,
    required this.createdAt,
  });

  /// Creates an [AppUser] from a Firestore document snapshot.
  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      uid: json['uid'] as String,
      username: json['username'] as String,
      displayName: json['displayName'] as String,
      avatarUrl: json['avatarUrl'] as String?,
      bio: json['bio'] as String?,
      totalUpvotes: (json['totalUpvotes'] as num?)?.toInt() ?? 0,
      baseCount: (json['baseCount'] as num?)?.toInt() ?? 0,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
    );
  }

  /// Serialises this user to a Firestore-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'username': username,
      'displayName': displayName,
      'avatarUrl': avatarUrl,
      'bio': bio,
      'totalUpvotes': totalUpvotes,
      'baseCount': baseCount,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Returns a copy of this user with the given fields replaced.
  AppUser copyWith({
    String? username,
    String? displayName,
    String? avatarUrl,
    String? bio,
    int? totalUpvotes,
    int? baseCount,
  }) {
    return AppUser(
      uid: uid,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      totalUpvotes: totalUpvotes ?? this.totalUpvotes,
      baseCount: baseCount ?? this.baseCount,
      createdAt: createdAt,
    );
  }
}