import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/payment_repository.dart';

class TransactionHistoryPage extends StatefulWidget {
  final PaymentRepository? repository;

  const TransactionHistoryPage({super.key, this.repository});

  @override
  State<TransactionHistoryPage> createState() => _TransactionHistoryPageState();
}

class _TransactionItem {
  final String id;
  final String title;
  final String meta;
  final String amount;
  final SirkuitStatusKind status;
  final String statusLabel;
  final String filterCategory;

  const _TransactionItem({
    required this.id,
    required this.title,
    required this.meta,
    required this.amount,
    required this.status,
    required this.statusLabel,
    required this.filterCategory,
  });
}

class _TransactionHistoryPageState extends State<TransactionHistoryPage> {
  static const List<String> _filters = [
    'Semua',
    'Berhasil',
    'Menunggu',
    'Gagal',
  ];

  static const List<_TransactionItem> _transactions = [
    _TransactionItem(
      id: 'TRX-001234',
      title: 'Kelas Android',
      meta: '12 Des 2026 · Midtrans · BCA VA',
      amount: 'Rp800.000',
      status: SirkuitStatusKind.success,
      statusLabel: 'Berhasil',
      filterCategory: 'Berhasil',
    ),
    _TransactionItem(
      id: 'TRX-001180',
      title: 'Langganan materi 1 tahun',
      meta: '02 Des 2026 · QRIS',
      amount: 'Rp100.000',
      status: SirkuitStatusKind.pending,
      statusLabel: 'Menunggu pembayaran',
      filterCategory: 'Menunggu',
    ),
    _TransactionItem(
      id: 'TRX-001095',
      title: 'Kelas iPhone',
      meta: '20 Nov 2026 · GoPay',
      amount: 'Rp2.000.000',
      status: SirkuitStatusKind.failed,
      statusLabel: 'Dibatalkan',
      filterCategory: 'Gagal',
    ),
  ];

  String _selectedFilter = 'Semua';
  List<_TransactionItem> _remoteTransactions = const [];
  bool _hasRemoteData = false;

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _loadRemoteTransactions();
  }

  Future<void> _loadRemoteTransactions() async {
    try {
      final repo = widget.repository ?? PaymentRepository();
      final list = await repo.fetchTransactions();
      if (!mounted) return;
      setState(() {
        _hasRemoteData = true;
        _remoteTransactions = list.map((tx) {
          final (SirkuitStatusKind kind, String label, String cat) =
              switch (tx.status) {
                'settlement' => (
                  SirkuitStatusKind.success,
                  'Berhasil',
                  'Berhasil',
                ),
                'pending' => (
                  SirkuitStatusKind.pending,
                  'Menunggu pembayaran',
                  'Menunggu',
                ),
                _ => (SirkuitStatusKind.failed, 'Dibatalkan', 'Gagal'),
              };
          final dateStr = tx.createdAt != null
              ? '${tx.createdAt!.day}/${tx.createdAt!.month}/${tx.createdAt!.year}'
              : '-';
          return _TransactionItem(
            id: tx.externalReference,
            title: tx.packageName,
            meta: '$dateStr · Midtrans · ${tx.paymentMethod.toUpperCase()}',
            amount: PaymentRepository.formatRupiah(tx.amount),
            status: kind,
            statusLabel: label,
            filterCategory: cat,
          );
        }).toList(growable: false);
      });
    } catch (_) {
      // Keep fallback UI gracefully when offline / unauthenticated in tests.
    }
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  List<_TransactionItem> get _filteredTransactions {
    final source = _hasRemoteData ? _remoteTransactions : _transactions;
    if (_selectedFilter == 'Semua') return source;
    return source
        .where((item) => item.filterCategory == _selectedFilter)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final items = _filteredTransactions;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          foregroundColor: tokens.textPrimary,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle:
              isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
          shape: isDark
              ? Border(bottom: BorderSide(color: tokens.borderDefault))
              : null,
          titleSpacing: 4,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () => context.pop(),
          ),
          title: Text(
            'Riwayat Transaksi',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- 1. Filter Chips (`13:1139`) ---
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        for (int i = 0; i < _filters.length; i++) ...[
                          if (i > 0) const SizedBox(width: SirkuitSpacing.s8),
                          SirkuitChip(
                            label: _filters[i],
                            selected: _selectedFilter == _filters[i],
                            onTap: () =>
                                setState(() => _selectedFilter = _filters[i]),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),

                  // --- 2. Daftar Transaksi (`13:1148`–`13:1182`) ---
                  if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: SirkuitStateView(
                        icon: SirkuitIconName.receipt,
                        hue: SirkuitIconHue.blue,
                        title: 'Belum ada transaksi',
                        description:
                            'Tidak ada riwayat transaksi dengan status yang dipilih.',
                      ),
                    )
                  else
                    for (int i = 0; i < items.length; i++) ...[
                      if (i > 0) const SizedBox(height: SirkuitSpacing.s12),
                      _buildTransactionCard(context, tokens, isDark, items[i]),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionCard(
    BuildContext context,
    SirkuitColors tokens,
    bool isDark,
    _TransactionItem item,
  ) {
    return Container(
      padding: const EdgeInsets.all(SirkuitSpacing.s16),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        border: isDark ? Border.all(color: tokens.borderDefault) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SirkuitTypography.labelMd(tokens.textTertiary),
                ),
              ),
              const SizedBox(width: SirkuitSpacing.s8),
              SirkuitStatusPill(
                status: item.status,
                customLabel: item.statusLabel,
              ),
            ],
          ),
          const SizedBox(height: SirkuitSpacing.s8),
          Text(
            item.title,
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          const SizedBox(height: SirkuitSpacing.s8),
          Text(
            item.meta,
            style: SirkuitTypography.bodySm(tokens.textSecondary),
          ),
          const SizedBox(height: SirkuitSpacing.s8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total pembayaran',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SirkuitTypography.bodySm(tokens.textSecondary),
                ),
              ),
              const SizedBox(width: SirkuitSpacing.s8),
              Text(
                item.amount,
                style: SirkuitTypography.priceMd(tokens.textPrimary),
              ),
            ],
          ),
          if (item.status == SirkuitStatusKind.pending) ...[
            const SizedBox(height: SirkuitSpacing.s8),
            SirkuitButton(
              label: 'Lanjutkan pembayaran',
              variant: SirkuitButtonVariant.secondary,
              onPressed: () => context.push('/subscription'),
            ),
          ],
        ],
      ),
    );
  }
}
