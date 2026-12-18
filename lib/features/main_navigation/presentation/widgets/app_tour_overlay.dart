import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';

/// Definisi satu langkah pada Tour Aplikasi (`S8`).
class AppTourStep {
  final int logicalIndex;
  final String title;
  final String description;

  const AppTourStep({
    required this.logicalIndex,
    required this.title,
    required this.description,
  });
}

/// 4 langkah panduan interaktif navigasi utama sesuai Figma `93:6168` (`S8 Tour aplikasi`).
const List<AppTourStep> kVbatAppTourSteps = [
  AppTourStep(
    logicalIndex: 2,
    title: 'Semua kelasmu ada di Belajar',
    description:
        'Lanjutkan video, kerjakan ujian, baca e-book, dan buka unduhan offline dari tab ini.',
  ),
  AppTourStep(
    logicalIndex: 1,
    title: 'Cari alat & sparepart di Belanja',
    description:
        'Jelajahi katalog toko sponsor terpercaya, promo Best Deal, dan simpan barang favorit ke wishlist.',
  ),
  AppTourStep(
    logicalIndex: 3,
    title: 'Diskusi & pengumuman di Informasi',
    description:
        'Ikuti pengumuman resmi, forum tanya jawab teknisi, dan direktori alumni terverifikasi.',
  ),
  AppTourStep(
    logicalIndex: 4,
    title: 'Kartu KTA & profil di Akun',
    description:
        'Lihat KTA digital QR, kelola langganan, sertifikat kelulusan, dan unduhan materi offline.',
  ),
];

/// Coachmark spotlight 4 langkah (`S8`) yang menyorot tujuan navigasi utama (`VbatBottomNav` / `VbatNavRail`).
class AppTourOverlay extends StatefulWidget {
  final int stepIndex;
  final List<AppTourStep> steps;
  final bool useRail;
  final Map<int, GlobalKey> destinationKeys;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const AppTourOverlay({
    super.key,
    required this.stepIndex,
    this.steps = kVbatAppTourSteps,
    required this.useRail,
    required this.destinationKeys,
    required this.onNext,
    required this.onSkip,
  });

  @override
  State<AppTourOverlay> createState() => _AppTourOverlayState();
}

class _AppTourOverlayState extends State<AppTourOverlay> {
  final GlobalKey _rootKey = GlobalKey();
  Rect? _measuredRect;

  @override
  void initState() {
    super.initState();
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant AppTourOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stepIndex != widget.stepIndex ||
        oldWidget.useRail != widget.useRail) {
      _measuredRect = null;
      _scheduleMeasure();
    }
  }

  void _scheduleMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final Rect? next = _computeTargetRect();
      if (next != _measuredRect) {
        setState(() {
          _measuredRect = next;
        });
      }
    });
  }

  Rect? _computeTargetRect() {
    final step = widget.steps[widget.stepIndex.clamp(0, widget.steps.length - 1)];
    final rootContext = _rootKey.currentContext;
    final targetContext = widget.destinationKeys[step.logicalIndex]?.currentContext;
    if (rootContext == null || targetContext == null) return null;
    final rootBox = rootContext.findRenderObject() as RenderBox?;
    final targetBox = targetContext.findRenderObject() as RenderBox?;
    if (rootBox == null ||
        targetBox == null ||
        !rootBox.hasSize ||
        !targetBox.hasSize) {
      return null;
    }
    final Offset topLeft = targetBox.localToGlobal(
      Offset.zero,
      ancestor: rootBox,
    );
    final Size size = targetBox.size;

    if (widget.useRail) {
      return Rect.fromLTWH(
        topLeft.dx - 6,
        topLeft.dy - 4,
        size.width + 12,
        size.height + 8,
      );
    }

    // Untuk tombol tengah Belajar pada BottomNav, sertakan lingkaran menonjol top: -20.
    if (step.logicalIndex == 2) {
      return Rect.fromLTWH(
        topLeft.dx - 4,
        topLeft.dy - 22,
        size.width + 8,
        size.height + 24,
      );
    }
    return Rect.fromLTWH(
      topLeft.dx + 2,
      topLeft.dy + 2,
      size.width - 4,
      size.height - 4,
    );
  }

  Rect _fallbackRect(Size screen, EdgeInsets viewPadding, AppTourStep step) {
    if (widget.useRail) {
      return const Rect.fromLTWH(10, 140, 76, 68);
    }
    final visualIndex = switch (step.logicalIndex) {
      0 => 0,
      1 => 1,
      2 => 2,
      3 => 3,
      _ => 4,
    };
    final slotWidth = screen.width / 5;
    final barTop = screen.height - viewPadding.bottom - 64;
    if (step.logicalIndex == 2) {
      return Rect.fromLTWH(
        slotWidth * visualIndex - 4,
        barTop - 22,
        slotWidth + 8,
        88,
      );
    }
    return Rect.fromLTWH(
      slotWidth * visualIndex + 2,
      barTop + 2,
      slotWidth - 4,
      60,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final media = MediaQuery.of(context);
    final clampedIndex = widget.stepIndex.clamp(0, widget.steps.length - 1);
    final step = widget.steps[clampedIndex];
    final isLast = clampedIndex + 1 >= widget.steps.length;

    return Semantics(
      container: true,
      label: 'Tour aplikasi langkah ${clampedIndex + 1} dari ${widget.steps.length}',
      child: LayoutBuilder(
        key: _rootKey,
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final targetRect =
              _measuredRect ?? _fallbackRect(size, media.viewPadding, step);

          final Widget card = Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                border: isDark ? Border.all(color: tokens.borderDefault) : null,
                boxShadow: SirkuitShadows.card(isDark),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${clampedIndex + 1} dari ${widget.steps.length}',
                    style: SirkuitTypography.labelMd(tokens.textBrand),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    step.title,
                    style: SirkuitTypography.titleSm(
                      tokens.textPrimary,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    step.description,
                    style: SirkuitTypography.bodyMd(
                      tokens.textSecondary,
                    ).copyWith(fontSize: 13, height: 18 / 13),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var i = 0; i < widget.steps.length; i++) ...[
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: i == clampedIndex ? 16 : 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: i == clampedIndex
                                    ? tokens.textBrand
                                    : tokens.borderDefault,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            if (i < widget.steps.length - 1)
                              const SizedBox(width: 5),
                          ],
                        ],
                      ),
                      Flexible(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            GestureDetector(
                              onTap: widget.onSkip,
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 8,
                                ),
                                child: Text(
                                  'Lewati',
                                  style: SirkuitTypography.labelLg(
                                    tokens.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            Material(
                              color: tokens.actionPrimary,
                              borderRadius: BorderRadius.circular(18),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: widget.onNext,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 9,
                                  ),
                                  child: Text(
                                    isLast ? 'Selesai' : 'Lanjut',
                                    style: SirkuitTypography.labelLg(
                                      tokens.actionOnPrimary,
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );

          if (widget.useRail) {
            final double maxCardWidth = math.min(
              math.max(220.0, size.width - targetRect.right - 32),
              340.0,
            );
            final double bubbleLeft = targetRect.right + 10;
            final double topBound = math.max(
              media.padding.top + 16,
              math.min(targetRect.top - 16, size.height - 230),
            );
            return Stack(
              fit: StackFit.expand,
              children: [
                GestureDetector(
                  onTap: () {},
                  behavior: HitTestBehavior.opaque,
                  child: CustomPaint(
                    painter: _SpotlightScrimPainter(
                      targetRect: targetRect,
                      ringRadius: 14,
                    ),
                  ),
                ),
                Positioned(
                  left: bubbleLeft,
                  top: topBound,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(
                          top: math.max(
                            16,
                            targetRect.center.dy - topBound - 8,
                          ),
                        ),
                        child: CustomPaint(
                          size: const Size(10, 16),
                          painter: _PointerTrianglePainter(
                            color: tokens.bgSurface,
                            direction: _PointerDirection.left,
                          ),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: maxCardWidth,
                          maxHeight: math.max(150, size.height - topBound - 16),
                        ),
                        child: SingleChildScrollView(child: card),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          final double cardWidth = math.min(size.width - 32, 329.0);
          final double idealLeft = targetRect.center.dx - (cardWidth / 2);
          final double cardLeft = idealLeft.clamp(
            16.0,
            math.max(16.0, size.width - cardWidth - 16),
          );
          final double pointerLeft = (targetRect.center.dx - cardLeft - 8)
              .clamp(16.0, math.max(16.0, cardWidth - 32));
          final double bubbleBottom = size.height - (targetRect.top - 8);
          final double maxBubbleHeight = math.max(
            150.0,
            targetRect.top - media.padding.top - 24,
          );

          return Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                onTap: () {},
                behavior: HitTestBehavior.opaque,
                child: CustomPaint(
                  painter: _SpotlightScrimPainter(
                    targetRect: targetRect,
                    ringRadius: 14,
                  ),
                ),
              ),
              Positioned(
                left: cardLeft,
                bottom: bubbleBottom,
                width: cardWidth,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxBubbleHeight),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: SingleChildScrollView(child: card),
                      ),
                      SizedBox(
                        width: cardWidth,
                        height: 10,
                        child: Stack(
                          children: [
                            Positioned(
                              left: pointerLeft,
                              top: 0,
                              child: CustomPaint(
                                size: const Size(16, 10),
                                painter: _PointerTrianglePainter(
                                  color: tokens.bgSurface,
                                  direction: _PointerDirection.down,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SpotlightScrimPainter extends CustomPainter {
  final Rect targetRect;
  final double ringRadius;

  const _SpotlightScrimPainter({
    required this.targetRect,
    required this.ringRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final outer = Path()..addRect(Offset.zero & size);
    final holeRRect = RRect.fromRectAndRadius(
      targetRect,
      Radius.circular(ringRadius),
    );
    final hole = Path()..addRRect(holeRRect);
    final scrim = Path.combine(PathOperation.difference, outer, hole);

    canvas.drawPath(
      scrim,
      Paint()..color = const Color(0x9E0F141C),
    );
    canvas.drawRRect(
      holeRRect,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _SpotlightScrimPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.ringRadius != ringRadius;
  }
}

enum _PointerDirection { down, left }

class _PointerTrianglePainter extends CustomPainter {
  final Color color;
  final _PointerDirection direction;

  const _PointerTrianglePainter({
    required this.color,
    required this.direction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    if (direction == _PointerDirection.down) {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height)
        ..close();
    } else {
      path
        ..moveTo(size.width, 0)
        ..lineTo(0, size.height / 2)
        ..lineTo(size.width, size.height)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _PointerTrianglePainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.direction != direction;
  }
}
