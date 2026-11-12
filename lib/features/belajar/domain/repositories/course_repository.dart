import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/course_entity.dart';

abstract class CourseRepository {
  Future<Either<Failure, CoursePage>> getCourses({
    String scope = 'mine',
    int page = 1,
  });
  Future<Either<Failure, CourseSyllabus>> getSyllabus(int courseId);
}
