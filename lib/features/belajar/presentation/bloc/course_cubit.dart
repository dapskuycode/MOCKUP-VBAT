import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/session_manager.dart';
import '../../domain/repositories/course_repository.dart';
import 'course_state.dart';

class CourseCubit extends Cubit<CourseState> {
  final CourseRepository repository;
  int _generation = 0;
  String _scope = 'mine';
  int _page = 1;
  int? _courseId;
  CourseCubit({required this.repository}) : super(CourseInitial()) {
    SessionManager.isLoggedIn.addListener(_sessionChanged);
  }
  void _sessionChanged() {
    _generation++;
    if (!SessionManager.isLoggedIn.value) {
      emit(CourseSignedOut());
    } else {
      retry();
    }
  }

  Future<void> fetchCourses({String scope = 'mine', int page = 1}) async {
    _courseId = null;
    _scope = scope;
    _page = page;
    final generation = ++_generation;
    if (!SessionManager.isLoggedIn.value) {
      emit(CourseSignedOut());
      return;
    }
    emit(CourseLoading());
    final result = await repository.getCourses(scope: scope, page: page);
    if (isClosed || generation != _generation) return;
    result.fold(
      (error) => emit(CourseError(error.message)),
      (data) => emit(CourseLoaded(data)),
    );
  }

  Future<void> loadSyllabus(int courseId) async {
    _courseId = courseId;
    final generation = ++_generation;
    if (!SessionManager.isLoggedIn.value) {
      emit(CourseSignedOut());
      return;
    }
    emit(CourseLoading());
    final result = await repository.getSyllabus(courseId);
    if (isClosed || generation != _generation) return;
    result.fold(
      (error) => emit(CourseError(error.message)),
      (data) => emit(CourseSyllabusLoaded(data)),
    );
  }

  Future<void> retry() => _courseId == null
      ? fetchCourses(scope: _scope, page: _page)
      : loadSyllabus(_courseId!);
  @override
  Future<void> close() {
    _generation++;
    SessionManager.isLoggedIn.removeListener(_sessionChanged);
    return super.close();
  }
}
