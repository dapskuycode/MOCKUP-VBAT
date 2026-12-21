import 'package:flutter/material.dart';
import '../../../../core/utils/native_security_service.dart';
import 'learning_results_page.dart';

class HardwareSolutionPage extends StatefulWidget {
  final int? courseId;
  const HardwareSolutionPage({super.key, this.courseId});
  @override
  State<HardwareSolutionPage> createState() => _HardwareSolutionPageState();
}

class _HardwareSolutionPageState extends State<HardwareSolutionPage>
    with SecureScreenMixin {
  @override
  Widget build(BuildContext context) =>
      LearningResultsPage(section: 'hardware', courseId: widget.courseId);
}
