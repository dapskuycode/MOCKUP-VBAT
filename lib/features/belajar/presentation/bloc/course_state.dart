import 'package:equatable/equatable.dart';
import '../../domain/entities/course_entity.dart';

abstract class CourseState extends Equatable {
  const CourseState();
  @override
  List<Object?> get props => [];
}

class CourseInitial extends CourseState {}

class CourseLoading extends CourseState {}

class CourseSignedOut extends CourseState {}

class CourseLoaded extends CourseState {
  final CoursePage result;
  const CourseLoaded(this.result);
  @override
  List<Object?> get props => [result];
}

class CourseSyllabusLoaded extends CourseState {
  final CourseSyllabus syllabus;
  const CourseSyllabusLoaded(this.syllabus);
  @override
  List<Object?> get props => [syllabus];
}

class CourseError extends CourseState {
  final String message;
  const CourseError(this.message);
  @override
  List<Object?> get props => [message];
}
