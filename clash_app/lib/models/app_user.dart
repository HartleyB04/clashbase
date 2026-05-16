import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a registered user stored in Firestore.
class AppUser {
  final String uid;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String? bio;
  final DateTime createdAt;

  const AppUser({
    required this.uid,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    this.bio,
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
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Returns a copy of this user with the given fields replaced.
  AppUser copyWith({
    String? username,
    String? displayName,
    String? avatarUrl,
    String? bio,
  }) {
    return AppUser(
      uid: uid,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      createdAt: createdAt,
    );
  }
}