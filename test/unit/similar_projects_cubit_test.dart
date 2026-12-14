import 'package:flutter_test/flutter_test.dart';
import 'package:dev_sync/cubits/similar_projects_cubit.dart';
import 'package:dev_sync/models/similar_project_model.dart';
import 'package:dev_sync/services/ai_search_service.dart';

void main() {
  group('SimilarProjectsCubit Unit Tests', () {
    test('Initial state is SimilarProjectsInitial', () {
      final cubit = SimilarProjectsCubit();
      expect(cubit.state, isA<SimilarProjectsInitial>());
      cubit.close();
    });

    test('Emits SimilarProjectsError when project name and description are empty', () async {
      final cubit = SimilarProjectsCubit();
      await cubit.searchSimilarProjects(projectName: '', description: '');

      expect(cubit.state, isA<SimilarProjectsError>());
      final errorState = cubit.state as SimilarProjectsError;
      expect(errorState.message, contains('Please provide a project name or description'));
      cubit.close();
    });

    test('SimilarProjectsSuccess state props contain projects and input details', () {
      const repo = SimilarProjectModel(
        id: 'r1',
        name: 'test-repo',
        fullName: 'user/test-repo',
        ownerLogin: 'user',
        ownerAvatarUrl: 'https://avatar.url',
        description: 'Test Repo Description',
        repoUrl: 'https://github.com/user/test-repo',
        matchScore: 90,
      );

      final state = SimilarProjectsSuccess(
        projects: const [repo],
        projectName: 'Test App',
        description: 'App Description',
      );

      expect(state.projects, [repo]);
      expect(state.projectName, 'Test App');
      expect(state.description, 'App Description');
      expect(state.props, [
        const [repo],
        'Test App',
        'App Description',
      ]);
    });

    test('AiSearchService ranks repositories matching name & description above high-star unrelated repos', () {
      final service = AiSearchService();
      final results = service.rankSimilarReposLocally(
        [
          {
            'id': '1',
            'name': 'awesome-python',
            'fullName': 'vinta/awesome-python',
            'ownerLogin': 'vinta',
            'ownerAvatarUrl': '',
            'description': 'A curated list of awesome Python frameworks and libraries.',
            'stars': 200000,
            'forks': 25000,
            'language': 'Python',
            'topics': ['python', 'awesome'],
            'repoUrl': 'https://github.com/vinta/awesome-python',
            'updatedAt': '2026-01-01',
          },
          {
            'id': '2',
            'name': 'code-review-assistant',
            'fullName': 'dev/code-review-assistant',
            'ownerLogin': 'dev',
            'ownerAvatarUrl': '',
            'description': 'Automated pull request code review bot using Gemini AI.',
            'stars': 45,
            'forks': 8,
            'language': 'Dart',
            'topics': ['code-review', 'gemini', 'pull-request'],
            'repoUrl': 'https://github.com/dev/code-review-assistant',
            'updatedAt': '2026-01-01',
          },
        ],
        projectName: 'AI Code Review Assistant',
        description: 'Automated pull request code review bot powered by Gemini',
        skills: ['Dart', 'Gemini'],
      );

      expect(results.first.name, 'code-review-assistant');
      expect(results.first.matchScore, greaterThan(results.last.matchScore));
    });
  });
}
