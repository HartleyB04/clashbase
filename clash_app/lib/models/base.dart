import 'package:cloud_firestore/cloud_firestore.dart';
import 'base_type.dart';

/// A base layout shared by a user.
class Base {
  final String baseId;
  final String authorId;
  final String authorName;
  final String title;
  final String? description;
  final int townHallLevel;
  final BaseType baseType;
  final String imageUrl;
  final String copyLink;
  final int upvoteCount;
  final int saveCount;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Base({
    required this.baseId,
    required this.authorId,
    required this.authorName,
    required this.title,
    this.description,
    required this.townHallLevel,
    required this.baseType,
    required this.imageUrl,
    required this.copyLink,
    required this.upvoteCount,
    required this.saveCount,
    required this.tags,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a [Base] from a Firestore document snapshot.
  factory Base.fromJson(Map<String, dynamic> json) {
    return Base(
      baseId: json['baseId'] as String,
      authorId: json['authorId'] as String,
      authorName: json['authorName'] as String? ?? 'Unknown',
      title: json['title'] as String,
      description: json['description'] as String?,
      townHallLevel: (json['townHallLevel'] as num).toInt(),
      baseType: BaseType.fromString(json['baseType'] as String),
      imageUrl: json['imageUrl'] as String,
      copyLink: json['copyLink'] as String,
      upvoteCount: (json['upvoteCount'] as num?)?.toInt() ?? 0,
      saveCount: (json['saveCount'] as num?)?.toInt() ?? 0,
      tags: List<String>.from(json['tags'] as List? ?? []),
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      updatedAt: (json['updatedAt'] as Timestamp).toDate(),
    );
  }

  /// Serialises this base to a Firestore-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'baseId': baseId,
      'authorId': authorId,
      'authorName': authorName,
      'title': title,
      'description': description,
      'townHallLevel': townHallLevel,
      'baseType': baseType.name,
      'imageUrl': imageUrl,
      'copyLink': copyLink,
      'upvoteCount': upvoteCount,
      'saveCount': saveCount,
      'tags': tags,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  /// Returns a copy of this base with the given fields replaced.
  Base copyWith({
    String? title,
    String? description,
    int? townHallLevel,
    BaseType? baseType,
    String? imageUrl,
    String? copyLink,
    int? upvoteCount,
    int? saveCount,
    List<String>? tags,
    DateTime? updatedAt,
  }) {
    return Base(
      baseId: baseId,
      authorId: authorId,
      authorName: authorName,
      title: title ?? this.title,
      description: description ?? this.description,
      townHallLevel: townHallLevel ?? this.townHallLevel,
      baseType: baseType ?? this.baseType,
      imageUrl: imageUrl ?? this.imageUrl,
      copyLink: copyLink ?? this.copyLink,
      upvoteCount: upvoteCount ?? this.upvoteCount,
      saveCount: saveCount ?? this.saveCount,
      tags: tags ?? this.tags,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}