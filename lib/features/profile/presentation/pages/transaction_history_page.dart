import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/payment_repository.dart';

class TransactionHistoryPage extends StatefulWidget {
  final PaymentRepository? repository;

  const TransactionHistoryPage({super.key, this.repository});

  @override
  State<TransactionHistoryPage> createState() => _TransactionHistoryPageState();
}

class _TransactionHistoryPageState extends State<TransactionHistoryPage> {
  static const List<String> _filters = [
    'Semua',
    'Berhasil',
    'Menunggu',
    'Gagal',
  ];

  final ScrollController _scroll = ScrollController();
  // A payment may have been settled in another app meanwhile.
  late final AppLifecycleListener _lifecycle;
  String _selectedFilter = 'Semua';
  List<PaymentTransactionModel> _transactions = const [];
  int _page = 0;
  bool _hasMore = true;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _scroll.addListener(_loadMoreIfNeeded);
    _lifecycle = AppLifecycleListener(onResume: _reload);
    _load();
  }

  void _reload() {
    if (_loading) return;
    _page = 0;
    _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final page = _page + 1;
    try {
      final repo = widget.repository ?? PaymentRepository();
      final result = await repo.fetchTransactions(page: page);
      if (!mounted) return;
      // New purchases shift rows between pages, so a row can arrive twice.
      final known = page == 1 ? const <int>{} : {..._transactions.map((t) => t.id)};
      setState(() {
        _loading = false;
        _page = page;
        _hasMore = result.hasMore;
        _transactions = [
          if (page > 1) ..._transactions,
          ...result.items.where((t) => !known.contains(t.id)),
        ];
      });
      _loadMoreAfterLayout();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _loadMoreIfNeeded() {
    if (!mounted || _loading || _failed || !_hasMore) return;
    if (_scroll.hasClients && _scroll.position.extentAfter < 300) _load();
  }

  /// A short list never scrolls, so the next page has to be fetched for it.
  void _loadMoreAfterLayout() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadMoreIfNeeded());

  Future<void> _continuePayment(PaymentTransactionModel tx) async {
    await context.push('/payment-status', extra: {'transactionId': tx.id});
    if (mounted) _reload();
  }

  /// Pill colour and the filter chip a transaction belongs to.
  static (SirkuitStatusKind, String) _statusOf(String status) =>
      switch (status) {
        'settlement' => (SirkuitStatusKind.success, 'Berhasil'),
        'pending' => (SirkuitStatusKind.pending, 'Menunggu'),
        _ => (SirkuitStatusKind.failed, 'Gagal'),
      };

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _lifecycle.dispose();
    _scroll.dispose();
    super.dispose();
  }

  List<PaymentTransactionModel> get _filteredTransactions =>
      _selectedFilter == 'Semua'
      ? _transactions
      : _transactions
            .where((tx) => _statusOf(tx.status).$2 == _selectedFilter)
            .toList();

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
          controller: _scroll,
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
                            onTap: () {
                              setState(() => _selectedFilter = _filters[i]);
                              _loadMoreAfterLayout();
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),

                  // --- 2. Daftar Transaksi (`13:1148`–`13:1182`) ---
                  for (int i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(height: SirkuitSpacing.s12),
                    _buildTransactionCard(context, tokens, isDark, items[i]),
                  ],
                  if (_failed)
                    _transactions.isEmpty
                        ? SirkuitStatePresets.serverError(onRetry: _load)
                        : Padding(
                            padding: const EdgeInsets.only(
                              top: SirkuitSpacing.s12,
                            ),
                            child: SirkuitButton(
                              label: 'Coba lagi',
                              variant: SirkuitButtonVariant.tertiary,
                              onPressed: _load,
                            ),
                          )
                  else if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(SirkuitSpacing.s24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (items.isEmpty && !_hasMore)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: SirkuitStateView(
                        icon: SirkuitIconName.receipt,
                        hue: SirkuitIconHue.blue,
                        title: 'Belum ada transaksi',
                        description:
                            'Tidak ada riwayat transaksi dengan status yang dipilih.',
                      ),
                    ),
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
    PaymentTransactionModel tx,
  ) {
    final (kind, _) = _statusOf(tx.status);
    final created = tx.createdAt?.toLocal();
    final date = created == null
        ? '-'
        : '${created.day}/${created.month}/${created.year}';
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
                  tx.externalReference,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SirkuitTypography.labelMd(tokens.textTertiary),
                ),
              ),
              const SizedBox(width: SirkuitSpacing.s8),
              SirkuitStatusPill(
                status: kind,
                customLabel: tx.statusLabel,
              ),
            ],
          ),
          const SizedBox(height: SirkuitSpacing.s8),
          Text(
            tx.packageName,
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          const SizedBox(height: SirkuitSpacing.s8),
          Text(
            '$date · Midtrans · ${tx.paymentMethodLabel}',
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
                PaymentRepository.formatRupiah(tx.amount),
                style: SirkuitTypography.priceMd(tokens.textPrimary),
              ),
            ],
          ),
          if (kind == SirkuitStatusKind.pending) ...[
            const SizedBox(height: SirkuitSpacing.s8),
            SirkuitButton(
              label: 'Lanjutkan pembayaran',
              variant: SirkuitButtonVariant.secondary,
              onPressed: () => _continuePayment(tx),
            ),
          ],
          if (tx.canStartAgain) ...[
            const SizedBox(height: SirkuitSpacing.s8),
            SirkuitButton(
              label: 'Mulai lagi',
              variant: SirkuitButtonVariant.secondary,
              onPressed: () => context.push('/pricelist'),
            ),
          ],
        ],
      ),
    );
  }
}
