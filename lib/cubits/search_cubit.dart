import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../models/developer_model.dart';
import '../models/project_model.dart';
import '../services/ai_search_service.dart';

abstract class SearchState extends Equatable {
  @override
  List<Object?> get props => [];
}

class SearchInitial extends SearchState {}
class SearchLoading extends SearchState {}
class SearchSuccess extends SearchState {
  final List<DeveloperModel> developers;
  final ProjectModel project;
  SearchSuccess(this.developers, this.project);

  @override
  List<Object?> get props => [developers, project];
}
class SearchError extends SearchState {
  final String message;
  SearchError(this.message);

  @override
  List<Object?> get props => [message];
}

class SearchCubit extends Cubit<SearchState> {
  final AiSearchService _aiSearchService = AiSearchService();

  SearchCubit() : super(SearchInitial());

  Future<void> searchCollaborators(ProjectModel project) async {
    try {
      emit(SearchLoading());
      final results = await _aiSearchService.findMatchingDevelopers(project);
      emit(SearchSuccess(results, project));
    } catch (e) {
      emit(SearchError('AI Search failed: $e'));
    }
  }
}