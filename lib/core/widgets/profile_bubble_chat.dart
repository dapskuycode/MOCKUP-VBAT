import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';

/// Bubble chat tooltip "Lengkapi profile anda" dengan ekor penunjuk ke simbol pensil
class ProfileBubbleChat extends StatefulWidget {
  final VoidCallback onTap;

  const ProfileBubbleChat({
    super.key,
    required this.onTap,
  });

  @override
  State<ProfileBubbleChat> createState() => _ProfileBubbleChatState();
}

class _ProfileBubbleChatState extends State<ProfileBubbleChat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatController;
  late final Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _floatAnimation = Tween<double>(begin: -1.5, end: 1.5).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = ThemeManager.isDark(context);
    final tokens = ThemeManager.tokens(context);
    final List<Color> gradientColors = isDark
        ? const [Color(0xFF3A250A), Color(0xFF2B1B07)]
        : const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)];
    final Color borderColor = isDark
        ? tokens.statusWarning
        : const Color(0xFFF59E0B);
    final Color dotColor = isDark
        ? tokens.textWarning
        : const Color(0xFFD97706);
    final Color textColor = isDark
        ? const Color(0xFFFDE68A)
        : const Color(0xFF92400E);
    final Color tailColor = isDark
        ? const Color(0xFF2B1B07)
        : const Color(0xFFFEF3C7);

    return AnimatedBuilder(
      animation: _floatAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _floatAnimation.value),
          child: child,
        );
      },
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Kontainer Utama Bubble
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradientColors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: borderColor,
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: borderColor.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dotColor,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "Lengkapi profile anda",
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
            // Ekor Bubble (Segitiga lancip mengarah ke kanan / tombol pensil)
            CustomPaint(
              size: const Size(6, 10),
              painter: _BubbleTailPainter(
                color: tailColor,
                borderColor: borderColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BubbleTailPainter extends CustomPainter {
  final Color color;
  final Color borderColor;

  _BubbleTailPainter({
    required this.color,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, fillPaint);
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
