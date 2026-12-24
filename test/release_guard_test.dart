import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Gradle cannot run in this suite, so this reads the guard it would apply.
void main() {
  test('Gradle refuses a release without the defines tool/build_release.ps1 requires', () {
    final script = File('tool/build_release.ps1').readAsStringSync();
    final scriptList = RegExp(r"\$required = ([^\n]+\n[^\n]+)").firstMatch(script)!.group(1)!;
    final required = RegExp(r"'([A-Z_]+)'").allMatches(scriptList).map((m) => m.group(1)).toSet();
    expect(required, contains('APP_LINK_HOST'));

    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final guard = RegExp(r'val requiredReleaseDefines = listOf\(([^)]*)\)').firstMatch(gradle);
    expect(guard, isNotNull, reason: 'build.gradle.kts lists the defines a release needs');
    final gradleList = RegExp(r'"([A-Z_]+)"').allMatches(guard!.group(1)!).map((m) => m.group(1)).toSet();
    expect(gradleList, required);
    // The check runs inside the release guard, next to the https check.
    final whenReady = gradle.substring(gradle.indexOf('gradle.taskGraph.whenReady'));
    expect(whenReady, contains('requiredReleaseDefines'));
    expect(whenReady, contains('throw GradleException'));
  });

  test('CI tests every pushed branch and compiles the release path on demand', () {
    final ci = File('.github/workflows/tests.yml').readAsStringSync();
    final on = ci.substring(ci.indexOf('\non:'), ci.indexOf('\npermissions:'));
    expect(on, contains('push:'));
    expect(on, contains('workflow_dispatch:'));
    expect(on, isNot(contains('branches:')));
    final test = ci.substring(ci.indexOf('\n  test:'), ci.indexOf('\n  build-android:'));
    expect(test, isNot(contains('if:')));
    // The APKs only for a manual run or a release tag, not on every push.
    final build = ci.substring(ci.indexOf('\n  build-android:'));
    expect(
      build,
      contains(
        "if: github.event_name == 'workflow_dispatch' || (github.event_name == 'push' && startsWith(github.ref, 'refs/tags/v'))",
      ),
    );
    expect(ci, contains('flutter build apk --release --obfuscate'));
    expect(ci, contains('keytool -genkeypair'));
  });
}
