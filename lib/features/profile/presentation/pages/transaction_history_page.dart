import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class TransactionHistoryPage extends StatefulWidget {
  const TransactionHistoryPage({super.key});

  @override
  State<TransactionHistoryPage> createState() => _TransactionHistoryPageState();
}

class _TransactionHistoryPageState extends State<TransactionHistoryPage> {
  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Riwayat Transaksi',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        children: [
          SirkuitAdaptiveBody(
            maxWidth: 720,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _buildTransactionCard(
                  tokens,
                  id: 'TRX-001234',
                  title: 'Langganan Kelas Online Teknisi iPhone',
                  date: '14 Feb 2024, 10:30 WIB',
                  amount: 'Rp2.000.000',
                  status: SirkuitStatusKind.success,
                  statusLabel: 'Berhasil',
                  icon: SirkuitIconName.course,
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                _buildTransactionCard(
                  tokens,
                  id: 'TRX-001180',
                  title: 'Pembelian: Blower Quick 850A',
                  date: '02 Feb 2024, 14:15 WIB',
                  amount: 'Rp650.000',
                  status: SirkuitStatusKind.failed,
                  statusLabel: 'Dibatalkan',
                  icon: SirkuitIconName.shop,
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                _buildTransactionCard(
                  tokens,
                  id: 'TRX-001095',
                  title: 'Langganan Kelas Online Teknisi Android',
                  date: '10 Jan 2024, 09:00 WIB',
                  amount: 'Rp800.000',
                  status: SirkuitStatusKind.success,
                  statusLabel: 'Berhasil',
                  icon: SirkuitIconName.course,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(
    SirkuitColors tokens, {
    required String id,
    required String title,
    required String date,
    required String amount,
    required SirkuitStatusKind status,
    required String statusLabel,
    required SirkuitIconName icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(SirkuitSpacing.s16),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        border: Border.all(color: tokens.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(id, style: SirkuitTypography.labelMd(tokens.textSecondary)),
              SirkuitStatusPill(status: status, customLabel: statusLabel),
            ],
          ),
          const SizedBox(height: SirkuitSpacing.s12),
          Row(
            children: [
              SirkuitIconTile(
                icon: icon,
                hue: SirkuitIconHue.blue,
                size: SirkuitIconTileSize.s40,
              ),
              const SizedBox(width: SirkuitSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: SirkuitTypography.titleSm(tokens.textPrimary),
                    ),
                    const SizedBox(height: SirkuitSpacing.s4),
                    Text(
                      date,
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: SirkuitSpacing.s12),
          Divider(height: 1, color: tokens.borderDefault),
          const SizedBox(height: SirkuitSpacing.s12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Pembayaran',
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
              Text(
                amount,
                style: SirkuitTypography.priceMd(tokens.textBrand),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
