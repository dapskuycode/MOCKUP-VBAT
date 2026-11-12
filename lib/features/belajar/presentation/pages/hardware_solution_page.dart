import 'package:flutter/material.dart';
import 'learning_results_page.dart';

class HardwareSolutionPage extends StatelessWidget {
  final int? courseId;
  const HardwareSolutionPage({super.key, this.courseId});
  @override
  Widget build(BuildContext context) =>
      LearningResultsPage(section: 'hardware', courseId: courseId);
}
