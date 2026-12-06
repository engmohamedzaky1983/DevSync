import 'package:flutter_test/flutter_test.dart';
import 'package:dev_sync/models/project_model.dart';

void main() {
  group('ProjectModel Unit Tests', () {
    final now = DateTime.now();

    final projectMap = {
      'id': 'proj_101',
      'ownerId': 'user_456',
      'projectName': 'AI Code Review Assistant',
      'description': 'An automated code review bot using Gemini LLM.',
      'developmentTrack': 'AI/machine learning',
      'languagesAndTools': ['Python', 'TypeScript', 'Docker'],
      'frameworksAndPlatforms': ['FastAPI', 'GitHub Actions'],
      'projectSize': 'Medium',
      'dailyHours': '3-5',
      'projectDuration': 'Months',
      'requiredDevelopers': 3,
      'experienceLevel': 'Mid-level',
      'availability': 'Part-time',
      'createdAt': now.toIso8601String(),
    };

    test('fromMap parses JSON correctly into ProjectModel', () {
      final model = ProjectModel.fromMap(projectMap);

      expect(model.id, 'proj_101');
      expect(model.ownerId, 'user_456');
      expect(model.projectName, 'AI Code Review Assistant');
      expect(model.developmentTrack, 'AI/machine learning');
      expect(model.languagesAndTools, contains('Python'));
      expect(model.requiredDevelopers, 3);
      expect(model.experienceLevel, 'Mid-level');
    });

    test('toMap serializes ProjectModel correctly', () {
      final model = ProjectModel.fromMap(projectMap);
      final json = model.toMap();

      expect(json['id'], 'proj_101');
      expect(json['projectName'], 'AI Code Review Assistant');
      expect(json['languagesAndTools'], ['Python', 'TypeScript', 'Docker']);
      expect(json['createdAt'], now.toIso8601String());
    });

    test('Equatable props match for identical projects', () {
      final p1 = ProjectModel.fromMap(projectMap);
      final p2 = ProjectModel.fromMap(projectMap);

      expect(p1, equals(p2));
    });
  });
}
