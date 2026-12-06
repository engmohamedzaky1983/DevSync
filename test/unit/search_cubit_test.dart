import 'package:flutter_test/flutter_test.dart';
import 'package:dev_sync/cubits/search_cubit.dart';
import 'package:dev_sync/models/developer_model.dart';
import 'package:dev_sync/models/project_model.dart';

void main() {
  group('SearchCubit & States Unit Tests', () {
    final testProject = ProjectModel(
      id: 'p1',
      ownerId: 'o1',
      projectName: 'Test Project',
      description: 'Test Description',
      developmentTrack: 'Full Stack',
      createdAt: DateTime.now(),
    );

    final testDev = const DeveloperModel(
      id: 'd1',
      name: 'Test Dev',
      email: 'dev@test.com',
      githubUrl: 'https://github.com/test',
    );

    test('SearchInitial state props are empty', () {
      final state = SearchInitial();
      expect(state.props, isEmpty);
    });

    test('SearchLoading state props are empty', () {
      final state = SearchLoading();
      expect(state.props, isEmpty);
    });

    test('SearchSuccess state props contain developers and project', () {
      final state = SearchSuccess([testDev], testProject);

      expect(state.developers, [testDev]);
      expect(state.project, testProject);
      expect(state.props, [
        [testDev],
        testProject
      ]);
    });

    test('SearchError state props contain error message', () {
      final state = SearchError('AI Search Failed');

      expect(state.message, 'AI Search Failed');
      expect(state.props, ['AI Search Failed']);
    });

    test('SearchCubit starts with SearchInitial state', () {
      final cubit = SearchCubit();
      expect(cubit.state, isA<SearchInitial>());
      cubit.close();
    });
  });
}
