import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';

class EventPromoCarousel extends StatefulWidget {
  final List<Map<String, dynamic>> events;
  final EdgeInsetsGeometry margin;
  final void Function(Map<String, dynamic> event)? onTap;

  const EventPromoCarousel({
    super.key,
    required this.events,
    this.margin = const EdgeInsets.fromLTRB(16, 8, 16, 0),
    this.onTap,
  });

  @override
  State<EventPromoCarousel> createState() => _EventPromoCarouselState();
}

class _EventPromoCarouselState extends State<EventPromoCarousel> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant EventPromoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.events.length != widget.events.length) {
      setState(() {
        _currentIndex = 0;
      });
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.events.length > 1) {
      _timer = Timer.periodic(const Duration(milliseconds: 4500), (_) {
        if (!mounted || !_pageController.hasClients) return;
        final next = (_currentIndex + 1) % widget.events.length;
        _pageController.animateToPage(
          next,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeInOutCubic,
        );
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _handleTap(Map<String, dynamic> event) {
    if (widget.onTap != null) {
      widget.onTap!(event);
    } else {
      context.push('/discount-event', extra: event);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.events.isEmpty) return const SizedBox.shrink();

    final tokens = ThemeManager.tokens(context);

    // Jika hanya 1 event, tampilkan banner tunggal statis yang rapi
    if (widget.events.length == 1) {
      return Container(
        margin: widget.margin,
        child: SizedBox(
          height: 72,
          child: _buildBannerItem(widget.events.first),
        ),
      );
    }

    // Jika >= 2 event, tampilkan Carousel Slider otomatis (Figma 56:4630)
    return Container(
      margin: widget.margin,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 72,
            child: PageView.builder(
              controller: _pageController,
              physics: const BouncingScrollPhysics(),
              itemCount: widget.events.length,
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              itemBuilder: (context, index) {
                return _buildBannerItem(widget.events[index]);
              },
            ),
          ),
          const SizedBox(height: 6),
          // Dot Indicators (Figma 56:4639: aktif 16x4 #F25C05, pasif 4x4 borderDefault)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              widget.events.length,
              (idx) => AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                height: 4,
                width: _currentIndex == idx ? 16 : 4,
                decoration: BoxDecoration(
                  color: _currentIndex == idx
                      ? const Color(0xFFF25C05)
                      : tokens.borderDefault,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerItem(Map<String, dynamic> event) {
    final String name = event['name'] ?? 'Flash Event VBAT';
    final dynamic rawValue = event['value'];
    final String discountLabel = event['type'] == 'fixed_nominal'
        ? 'POTONGAN'
        : 'HEMAT ${rawValue != null ? (rawValue is num ? rawValue.round() : rawValue) : '15'}%';
    final String bannerText =
        event['banner_text'] ?? 'Hemat semua part resmi';

    return GestureDetector(
      onTap: () => _handleTap(event),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFF25C05), Color(0xFFFF9800)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SirkuitTypography.titleMd(Colors.white).copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
                        ),
                        child: Text(
                          discountLabel,
                          style: SirkuitTypography.labelSm(
                            const Color(0xFFE8590C),
                          ).copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          bannerText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SirkuitTypography.bodySm(Colors.white).copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right_rounded,
              color: Colors.white,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
