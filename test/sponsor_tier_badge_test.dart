import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';

void main() {
  group('SponsorTierBadge (Figma TierBadge 26:81)', () {
    testWidgets(
      'paints icon box on top of dark label pill using Stack z-order',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Center(
                child: SponsorTierBadge(
                  rawTier: 'Sponsor Platinum',
                  size: TierBadgeSize.m,
                ),
              ),
            ),
          ),
        );

        expect(find.text('Platinum'), findsOneWidget);

        // Outer Stack must place label Padding first (z:1) and icon Container second (z:2)
        final stack = tester.widget<Stack>(
          find.descendant(
            of: find.byType(SponsorTierBadge),
            matching: find.byType(Stack),
          ).first,
        );
        expect(stack.children.length, 2);
        expect(stack.children.first, isA<Padding>());
        expect(stack.children.last, isA<Container>());

        // Icon box size matches Figma Size=M (22x22)
        final iconSize = tester.getSize(
          find.descendant(
            of: find.byType(SponsorTierBadge),
            matching: find.byType(ClipRRect),
          ),
        );
        expect(iconSize, const Size(22, 22));
      },
    );

    testWidgets('supports Figma Size=S (18x18 icon only) and Size=L (28x28)', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SponsorTierBadge(
                  key: Key('badge_s'),
                  rawTier: 'Diamond',
                  size: TierBadgeSize.s,
                ),
                SponsorTierBadge(
                  key: Key('badge_l'),
                  rawTier: 'Gold',
                  size: TierBadgeSize.l,
                ),
              ],
            ),
          ),
        ),
      );

      // Size=S renders icon only (no 'Diamond' text)
      expect(find.text('Diamond'), findsNothing);
      expect(tester.getSize(find.byKey(const Key('badge_s'))), const Size(18, 18));

      // Size=L renders 'Gold' with 28x28 icon box
      expect(find.text('Gold'), findsOneWidget);
      final lIconSize = tester.getSize(
        find.descendant(
          of: find.byKey(const Key('badge_l')),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(lIconSize, const Size(28, 28));
    });

    test('returns official Figma vertical gradients for every tier', () {
      expect(
        SponsorTierBadge.getTierGradientColors('Diamond'),
        const [Color(0xFF38C8E1), Color(0xFF00A9C8)],
      );
      expect(
        SponsorTierBadge.getTierGradientColors('Platinum'),
        const [Color(0xFF9980E7), Color(0xFF7255CE)],
      );
      expect(
        SponsorTierBadge.getTierGradientColors('Gold'),
        const [Color(0xFFE7BB4D), Color(0xFFCE9B19)],
      );
      expect(
        SponsorTierBadge.getTierGradientColors('Silver'),
        const [Color(0xFFA4AEBB), Color(0xFF7F8B9B)],
      );
      expect(
        SponsorTierBadge.getTierGradientColors('Bronze'),
        const [Color(0xFFCF9D72), Color(0xFFB27744)],
      );
      expect(
        SponsorTierBadge.getTierGradientColors('Kontribusi'),
        const [Color(0xFF7FA8BB), Color(0xFF54849B)],
      );
      expect(
        SponsorTierBadge.getTierGradientColors('Free'),
        const [Color(0xFFB2B7C1), Color(0xFF9096A1)],
      );
    });
  });

  group('SirkuitBadge (Figma Badge 2:32)', () {
    testWidgets('renders all 4 official variants cleanly', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Wrap(
              spacing: 8,
              children: [
                SirkuitBadge(
                  label: 'BEST DEAL',
                  variant: SirkuitBadgeVariant.promo,
                ),
                SirkuitBadge(
                  label: 'PREMIUM',
                  variant: SirkuitBadgeVariant.premium,
                ),
                SirkuitBadge(
                  label: 'TERKUNCI',
                  variant: SirkuitBadgeVariant.locked,
                ),
                SirkuitBadge(
                  label: 'BARU',
                  variant: SirkuitBadgeVariant.newItem,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('BEST DEAL'), findsOneWidget);
      expect(find.text('PREMIUM'), findsOneWidget);
      expect(find.text('TERKUNCI'), findsOneWidget);
      expect(find.text('BARU'), findsOneWidget);
    });
  });
}
