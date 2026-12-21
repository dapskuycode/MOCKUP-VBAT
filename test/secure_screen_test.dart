import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vbat_ponsel/core/utils/native_security_service.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/assignment_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/ebook_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/hardware_solution_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/material_text_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/offline_downloads_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/quiz_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/video_player_page.dart';

class _Page extends StatefulWidget {
  final String name;
  final bool secure;
  const _Page(this.name, {this.secure = true});
  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> with SecureScreenMixin {
  @override
  bool get secureScreen => widget.secure;
  @override
  Widget build(BuildContext context) => Scaffold(body: Text(widget.name));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('id.nawa.vbat.vbat_ponsel/security');
  final calls = <String>[];
  var failEnable = false;

  setUp(() {
    calls.clear();
    failEnable = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          if (failEnable && call.method == 'enableSecureMode') {
            throw PlatformException(code: 'FLAG_SECURE_ERROR');
          }
          return true;
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  testWidgets('every premium page turns the protection on, a free one does not', (
    tester,
  ) async {
    final license = OfflinePdfLicense(
      licenseId: 'l',
      userId: 1,
      deviceId: 'd',
      materialId: 1,
      contentRevision: 1,
      sha256: '',
      sizeBytes: 0,
      issuedAt: DateTime(2027),
      expiresAt: DateTime(2027),
      status: 'active',
      downloadUrl: '',
      lastVerifiedServerTime: DateTime(2027),
    );
    final pages = <Widget, bool>{
      const VideoPlayerPage(): true,
      const VideoPlayerPage(isFreeClass: true): false,
      const EbookPage(): true,
      const EbookPage(isFreeClass: true): false,
      OfflinePdfReader(license: license, bytes: Uint8List(0)): true,
      const MaterialTextPage(courseId: 1, materialId: 1): true,
      const QuizPage(): true,
      const AssignmentPage(): true,
      const HardwareSolutionPage(): true,
    };
    for (final MapEntry(key: page, value: secure) in pages.entries) {
      calls.clear();
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pump();
      expect(
        calls,
        secure ? ['enableSecureMode'] : isEmpty,
        reason: '$page',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(NativeSecurityService.isSecureActive, isFalse, reason: '$page');
    }
    await tester.pump(const Duration(minutes: 2)); // timers the pages left
  });
  testWidgets('closing one protected page keeps the one below protected', (
    tester,
  ) async {
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: nav, home: const Text('beranda')),
    );
    nav.currentState!.push(MaterialPageRoute(builder: (_) => const _Page('video')));
    await tester.pumpAndSettle();
    expect(calls, ['enableSecureMode']);

    // Quiz, a free page and a dialog on top of the video, then back.
    nav.currentState!.push(MaterialPageRoute(builder: (_) => const _Page('kuis')));
    await tester.pumpAndSettle();
    nav.currentState!.push(
      MaterialPageRoute(builder: (_) => const _Page('gratis', secure: false)),
    );
    await tester.pumpAndSettle();
    showDialog<void>(
      context: nav.currentContext!,
      builder: (_) => const AlertDialog(content: Text('dialog')),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      nav.currentState!.pop();
      await tester.pumpAndSettle();
    }
    expect(find.text('video'), findsOneWidget);
    expect(calls, ['enableSecureMode']);
    expect(NativeSecurityService.isSecureActive, isTrue);

    nav.currentState!.pop();
    await tester.pumpAndSettle();
    expect(calls, ['enableSecureMode', 'disableSecureMode']);
    expect(NativeSecurityService.isSecureActive, isFalse);
  });

  testWidgets('a failed start still counts, so nothing is uncovered early', (
    tester,
  ) async {
    failEnable = true;
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: nav, home: const Text('beranda')),
    );
    nav.currentState!.push(MaterialPageRoute(builder: (_) => const _Page('pdf')));
    await tester.pumpAndSettle();
    failEnable = false;
    nav.currentState!.push(MaterialPageRoute(builder: (_) => const _Page('kuis')));
    await tester.pumpAndSettle();
    nav.currentState!.pop();
    await tester.pumpAndSettle();
    expect(calls, ['enableSecureMode']);
    nav.currentState!.pop();
    await tester.pumpAndSettle();
    expect(calls, ['enableSecureMode', 'disableSecureMode']);
  });

  testWidgets('a replaced page hands over without a gap', (tester) async {
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: nav, home: const Text('beranda')),
    );
    nav.currentState!.push(MaterialPageRoute(builder: (_) => const _Page('a')));
    await tester.pumpAndSettle();
    nav.currentState!.pushReplacement(
      MaterialPageRoute(builder: (_) => const _Page('b')),
    );
    await tester.pumpAndSettle();
    expect(calls, ['enableSecureMode']);
    nav.currentState!.pop();
    await tester.pumpAndSettle();
    expect(calls, ['enableSecureMode', 'disableSecureMode']);
  });
}
