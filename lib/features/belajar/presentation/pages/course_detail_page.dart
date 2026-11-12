import 'package:flutter/material.dart';
import 'course_syllabus_page.dart';

class CourseDetailPage extends StatelessWidget {
  final int? courseId;
  final int? lessonId;
  const CourseDetailPage({super.key, this.courseId, this.lessonId});
  @override
  Widget build(BuildContext context) =>
      CourseSyllabusPage(courseId: courseId, moduleId: lessonId ?? -1);
}
