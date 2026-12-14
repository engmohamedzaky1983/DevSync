import 'package:flutter_test/flutter_test.dart';
import 'package:dev_sync/models/similar_project_model.dart';

void main() {
  group('SimilarProjectModel Unit Tests', () {
    final repoMap = {
      'id': 'repo_123',
      'name': 'devsync-assistant',
      'fullName': 'devsync/devsync-assistant',
      'ownerLogin': 'devsync-org',
      'ownerAvatarUrl': 'https://avatars.githubusercontent.com/u/99',
      'description': 'AI collaborator match engine for open source projects.',
      'stars': 350,
      'forks': 42,
      'language': 'Dart',
      'topics': ['flutter', 'ai', 'github'],
      'repoUrl': 'https://github.com/devsync/devsync-assistant',
      'matchScore': 95,
      'aiSummary': 'Shares identical AI matching architecture and Flutter UI stack.',
      'updatedAt': '2025-01-15',
    };

    test('fromMap parses JSON correctly into SimilarProjectModel', () {
      final model = SimilarProjectModel.fromMap(repoMap);

      expect(model.id, 'repo_123');
      expect(model.name, 'devsync-assistant');
      expect(model.fullName, 'devsync/devsync-assistant');
      expect(model.ownerLogin, 'devsync-org');
      expect(model.stars, 350);
      expect(model.forks, 42);
      expect(model.language, 'Dart');
      expect(model.topics, contains('flutter'));
      expect(model.matchScore, 95);
      expect(model.aiSummary, contains('AI matching architecture'));
    });

    test('toMap serializes SimilarProjectModel correctly', () {
      final model = SimilarProjectModel.fromMap(repoMap);
      final json = model.toMap();

      expect(json['id'], 'repo_123');
      expect(json['name'], 'devsync-assistant');
      expect(json['stars'], 350);
      expect(json['matchScore'], 95);
    });

    test('copyWith creates modified copy correctly', () {
      final model = SimilarProjectModel.fromMap(repoMap);
      final updated = model.copyWith(matchScore: 98, stars: 400);

      expect(updated.matchScore, 98);
      expect(updated.stars, 400);
      expect(updated.name, model.name);
    });

    test('Equatable props match for identical objects', () {
      final p1 = SimilarProjectModel.fromMap(repoMap);
      final p2 = SimilarProjectModel.fromMap(repoMap);

      expect(p1, equals(p2));
    });
  });
}
