import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/marketplace_redirect_dialog.dart';
import 'package:vbat_ponsel/core/widgets/profile_bubble_chat.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
  });

  testWidgets('all 46 SirkuitIconName SVGs render cleanly in Light & Dark modes', (
    tester,
  ) async {
    expect(SirkuitIconName.values.length, 46);
    expect(SirkuitIconName.values, contains(SirkuitIconName.quiz));
    expect(SirkuitIconName.values, contains(SirkuitIconName.unduhGaris));
    expect(SirkuitIconName.values, contains(SirkuitIconName.shieldCheck));

    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      ThemeManager.themeModeNotifier.value = mode;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeManager.lightTheme,
          darkTheme: ThemeManager.darkTheme,
          themeMode: mode,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final icon in SirkuitIconName.values)
                    SirkuitIcon(icon, size: 24),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('ProfileBubbleChat and MarketplaceRedirectDialog render cleanly in Dark Mode', (
    tester,
  ) async {
    ThemeManager.themeModeNotifier.value = ThemeMode.dark;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeManager.lightTheme,
        darkTheme: ThemeManager.darkTheme,
        themeMode: ThemeMode.dark,
        home: Scaffold(
          body: Column(
            children: [
              ProfileBubbleChat(onTap: () {}),
              const Expanded(
                child: MarketplaceRedirectDialog(
                  platform: 'Shopee',
                  storeName: 'BraderParts',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Lengkapi profile anda'), findsOneWidget);
    expect(find.text('Menghubungkan ke Shopee…'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
