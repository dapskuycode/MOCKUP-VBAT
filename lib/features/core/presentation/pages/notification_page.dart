import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class NotificationPage extends StatelessWidget {
  const NotificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final SirkuitColors tokens = ThemeManager.tokens(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          foregroundColor: tokens.textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Notifikasi',
            style: SirkuitTypography.titleMd(tokens.textPrimary),
          ),
          centerTitle: true,
          bottom: TabBar(
            labelColor: tokens.textBrand,
            unselectedLabelColor: tokens.textSecondary,
            indicatorColor: tokens.actionPrimary,
            dividerColor: tokens.borderDefault,
            tabs: const [
              Tab(text: 'Aktivitas'),
              Tab(text: 'Promo'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildNotificationList(tokens, true),
            _buildNotificationList(tokens, false),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationList(SirkuitColors tokens, bool isActivity) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final bool isUnread = index == 0;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isUnread ? tokens.bgBrandSubtle : tokens.bgSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tokens.borderDefault),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: tokens.bgMuted,
                  shape: BoxShape.circle,
                ),
                child: SirkuitIcon(
                  isActivity ? SirkuitIconName.box : SirkuitIconName.bestdeal,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isActivity ? 'Pesanan Dikirim' : 'Flash Sale!',
                          style: SirkuitTypography.labelLg(tokens.textPrimary)
                              .copyWith(
                                fontWeight: isUnread
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                        ),
                        Text(
                          '2 jam lalu',
                          style: SirkuitTypography.bodySm(tokens.textTertiary)
                              .copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isActivity
                          ? 'Paket Anda sedang dalam perjalanan menuju alamat.'
                          : 'Diskon hingga 50% untuk sparepart LCD pilihan!',
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
