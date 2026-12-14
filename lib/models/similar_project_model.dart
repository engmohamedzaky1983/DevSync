import 'package:equatable/equatable.dart';

class SimilarProjectModel extends Equatable {
  final String id;
  final String name;
  final String fullName;
  final String ownerLogin;
  final String ownerAvatarUrl;
  final String description;
  final int stars;
  final int forks;
  final String language;
  final List<String> topics;
  final String repoUrl;
  final int matchScore;
  final String aiSummary;
  final String updatedAt;

  const SimilarProjectModel({
    required this.id,
    required this.name,
    required this.fullName,
    required this.ownerLogin,
    required this.ownerAvatarUrl,
    required this.description,
    this.stars = 0,
    this.forks = 0,
    this.language = '',
    this.topics = const [],
    required this.repoUrl,
    this.matchScore = 80,
    this.aiSummary = '',
    this.updatedAt = '',
  });

  factory SimilarProjectModel.fromMap(Map<String, dynamic> map) {
    return SimilarProjectModel(
      id: map['id']?.toString() ?? '',
      name: map['name'] ?? '',
      fullName: map['fullName'] ?? map['full_name'] ?? map['name'] ?? '',
      ownerLogin: map['ownerLogin'] ?? (map['owner'] is Map ? map['owner']['login'] : ''),
      ownerAvatarUrl: map['ownerAvatarUrl'] ?? (map['owner'] is Map ? map['owner']['avatar_url'] : ''),
      description: map['description'] ?? 'No description provided.',
      stars: map['stars'] ?? map['stargazers_count'] ?? 0,
      forks: map['forks'] ?? map['forks_count'] ?? 0,
      language: map['language'] ?? 'General',
      topics: List<String>.from(map['topics'] ?? []),
      repoUrl: map['repoUrl'] ?? map['html_url'] ?? '',
      matchScore: map['matchScore'] ?? 85,
      aiSummary: map['aiSummary'] ?? '',
      updatedAt: map['updatedAt'] ?? map['updated_at'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'fullName': fullName,
      'ownerLogin': ownerLogin,
      'ownerAvatarUrl': ownerAvatarUrl,
      'description': description,
      'stars': stars,
      'forks': forks,
      'language': language,
      'topics': topics,
      'repoUrl': repoUrl,
      'matchScore': matchScore,
      'aiSummary': aiSummary,
      'updatedAt': updatedAt,
    };
  }

  SimilarProjectModel copyWith({
    String? id,
    String? name,
    String? fullName,
    String? ownerLogin,
    String? ownerAvatarUrl,
    String? description,
    int? stars,
    int? forks,
    String? language,
    List<String>? topics,
    String? repoUrl,
    int? matchScore,
    String? aiSummary,
    String? updatedAt,
  }) {
    return SimilarProjectModel(
      id: id ?? this.id,
      name: name ?? this.name,
      fullName: fullName ?? this.fullName,
      ownerLogin: ownerLogin ?? this.ownerLogin,
      ownerAvatarUrl: ownerAvatarUrl ?? this.ownerAvatarUrl,
      description: description ?? this.description,
      stars: stars ?? this.stars,
      forks: forks ?? this.forks,
      language: language ?? this.language,
      topics: topics ?? this.topics,
      repoUrl: repoUrl ?? this.repoUrl,
      matchScore: matchScore ?? this.matchScore,
      aiSummary: aiSummary ?? this.aiSummary,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        fullName,
        ownerLogin,
        ownerAvatarUrl,
        description,
        stars,
        forks,
        language,
        topics,
        repoUrl,
        matchScore,
        aiSummary,
        updatedAt,
      ];
}
