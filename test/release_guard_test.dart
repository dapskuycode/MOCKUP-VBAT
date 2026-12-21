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

  test('CI runs on every pushed branch and compiles the release path', () {
    final ci = File('.github/workflows/tests.yml').readAsStringSync();
    final on = ci.substring(ci.indexOf('\non:'), ci.indexOf('\npermissions:'));
    expect(on, contains('push:'));
    expect(on, isNot(contains('branches:')));
    expect(ci, contains('flutter build apk --release --obfuscate'));
    expect(ci, contains('keytool -genkeypair'));
  });
}
