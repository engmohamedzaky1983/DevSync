import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../models/similar_project_model.dart';
import '../services/ai_search_service.dart';

abstract class SimilarProjectsState extends Equatable {
  @override
  List<Object?> get props => [];
}

class SimilarProjectsInitial extends SimilarProjectsState {}

class SimilarProjectsLoading extends SimilarProjectsState {}

class SimilarProjectsSuccess extends SimilarProjectsState {
  final List<SimilarProjectModel> projects;
  final String projectName;
  final String description;

  SimilarProjectsSuccess({
    required this.projects,
    required this.projectName,
    required this.description,
  });

  @override
  List<Object?> get props => [projects, projectName, description];
}

class SimilarProjectsError extends SimilarProjectsState {
  final String message;

  SimilarProjectsError(this.message);

  @override
  List<Object?> get props => [message];
}

class SimilarProjectsCubit extends Cubit<SimilarProjectsState> {
  final AiSearchService _aiSearchService;

  SimilarProjectsCubit({AiSearchService? aiSearchService})
      : _aiSearchService = aiSearchService ?? AiSearchService(),
        super(SimilarProjectsInitial());

  Future<void> searchSimilarProjects({
    required String projectName,
    required String description,
    List<String>? languagesAndTools,
    List<String>? frameworksAndPlatforms,
  }) async {
    if (projectName.trim().isEmpty && description.trim().isEmpty) {
      emit(SimilarProjectsError("Please provide a project name or description."));
      return;
    }

    emit(SimilarProjectsLoading());
    try {
      final results = await _aiSearchService.findSimilarProjects(
        projectName: projectName,
        description: description,
        languagesAndTools: languagesAndTools,
        frameworksAndPlatforms: frameworksAndPlatforms,
      );
      emit(SimilarProjectsSuccess(
        projects: results,
        projectName: projectName,
        description: description,
      ));
    } catch (e) {
      emit(SimilarProjectsError(e.toString().replaceAll('Exception: ', '')));
    }
  }
}
