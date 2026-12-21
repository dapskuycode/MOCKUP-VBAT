import 'package:equatable/equatable.dart';

class CourseAccess extends Equatable {
  final bool hasAccess;
  final String state;
  final String reason;
  final DateTime? expiresAt;
  const CourseAccess(this.hasAccess, this.state, this.reason, this.expiresAt);

  /// An alumnus whose account an admin has not confirmed yet.
  bool get awaitsConfirmation => !hasAccess && reason == 'email_unverified';
  @override
  List<Object?> get props => [hasAccess, state, reason, expiresAt];
}

class CourseEntity extends Equatable {
  final int id;
  final String title;
  final String description;
  final String type;
  final String? imageUrl;
  final int totalModules;
  final int totalMaterials;
  final int revision;
  final CourseAccess access;
  final bool progressAvailable;
  final double? progressPercent;
  const CourseEntity({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.imageUrl,
    required this.totalModules,
    required this.totalMaterials,
    required this.revision,
    required this.access,
    required this.progressAvailable,
    required this.progressPercent,
  });
  @override
  List<Object?> get props => [
    id,
    title,
    description,
    type,
    imageUrl,
    totalModules,
    totalMaterials,
    revision,
    access,
    progressAvailable,
    progressPercent,
  ];
}

class CoursePage {
  final List<CourseEntity> courses;
  final String scope;
  final int page;
  final int lastPage;
  const CoursePage(this.courses, this.scope, this.page, this.lastPage);
}

class CourseActivity {
  final int id;
  final int courseId;
  final int moduleId;
  final String kind;
  final String title;
  final String? materialType;
  final bool canOpen;
  final String reason;
  final bool required;
  final double? progressPercent;
  final bool completed;
  final bool pendingReview;
  final bool returned;
  const CourseActivity({
    required this.id,
    required this.courseId,
    required this.moduleId,
    required this.kind,
    required this.title,
    required this.materialType,
    required this.canOpen,
    required this.reason,
    required this.required,
    this.progressPercent,
    this.completed = false,
    this.pendingReview = false,
    this.returned = false,
  });
}

class CourseModule {
  final int id;
  final String title;
  final String description;
  final List<CourseActivity> activities;
  final double? progressPercent;
  const CourseModule(
    this.id,
    this.title,
    this.description,
    this.activities, {
    this.progressPercent,
  });
}

class CourseSyllabus {
  final CourseEntity course;
  final List<CourseModule> modules;
  final CourseActivity? nextUnit;
  const CourseSyllabus(this.course, this.modules, {this.nextUnit});
}
