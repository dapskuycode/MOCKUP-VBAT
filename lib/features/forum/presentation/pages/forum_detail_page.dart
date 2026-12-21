import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/safe_link.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/features/forum/data/repositories/info_repository.dart';

class ForumDetailPage extends StatefulWidget {
  final Map<String, dynamic>? data;

  /// Loads the item from the server when [data] is not given.
  final String? slug;
  final InfoRepository? repository;

  const ForumDetailPage({super.key, this.data, this.slug, this.repository});

  @override
  State<ForumDetailPage> createState() => _ForumDetailPageState();
}

class _ForumDetailPageState extends State<ForumDetailPage> {
  Map<String, dynamic>? _data;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _data = widget.data;
    if (_data == null && (widget.slug ?? '').isNotEmpty) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final item = await (widget.repository ?? InfoRepository()).find(
        widget.slug!,
      );
      if (!mounted) return;
      setState(() => _data = item?.toForumPostMap());
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _buildWithoutData() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_failed) return SirkuitStatePresets.serverError(onRetry: _load);
    return const SirkuitStateView(
      icon: SirkuitIconName.megaphone,
      title: 'Informasi tidak ditemukan',
      description: 'Informasi ini sudah dihapus atau tautannya keliru.',
    );
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _shareInfo(String title) async {
    await Clipboard.setData(ClipboardData(text: '$title — VBAT Ponsel'));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tautan informasi disalin ke clipboard')),
      );
    }
  }

  Future<void> _openPrimaryAction(
    String title, {
    String? externalUrl,
    String? whatsappNumber,
  }) async {
    final trimmedUrl = externalUrl?.trim() ?? '';
    if (trimmedUrl.isNotEmpty) {
      final uri = Uri.tryParse(trimmedUrl);
      if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
        if (!await SafeLink.open(context, trimmedUrl) && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal membuka tautan eksternal')),
          );
        }
        return;
      }
    }

    String digitsOf(String raw) => raw.replaceAll(RegExp(r'[^0-9]'), '');
    final own = digitsOf(whatsappNumber ?? '');
    final digits = own.isEmpty
        ? digitsOf(AppConfigStore.communityWhatsapp)
        : own;
    final text = Uri.encodeComponent(
      'Halo Admin VBAT Ponsel, saya ingin bertanya & bergabung terkait informasi: $title',
    );
    if (!mounted) return;
    if (!await SafeLink.open(context, 'https://wa.me/$digits?text=$text')) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuka WhatsApp')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final infoData = _data ?? const <String, dynamic>{};
    final bool hasData = _data != null;

    final String category = (infoData['category'] ?? 'Informasi').toString();
    final String date = (infoData['date'] ?? 'Baru saja').toString();
    final String title = (infoData['title'] ?? '').toString();
    final String content = (infoData['content'] ?? '').toString();
    final String? schedule = infoData['schedule'] as String?;
    final String? location = infoData['location'] as String?;
    final String? benefit = infoData['benefit'] as String?;
    final String actionLabel =
        (infoData['actionLabel'] as String?) ?? 'Gabung via WhatsApp';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          foregroundColor: tokens.textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/main');
              }
            },
          ),
          titleSpacing: 4,
          title: Text(
            'Detail informasi',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          actions: [
            if (hasData) TextButton(
              onPressed: () => _shareInfo(title),
              style: TextButton.styleFrom(
                foregroundColor: tokens.textBrand,
                padding: const EdgeInsets.symmetric(
                  horizontal: SirkuitSpacing.s16,
                ),
              ),
              child: Text(
                'Bagikan',
                style: SirkuitTypography.labelMd(tokens.textBrand),
              ),
            ),
          ],
          bottom: isDark
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(height: 1, color: tokens.borderDefault),
                )
              : null,
        ),
        body: !hasData ? _buildWithoutData() : SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: SirkuitAdaptiveBody(
            maxWidth: 740,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (infoData['imageAsset'] != null)
                  Image.asset(
                    infoData['imageAsset'].toString(),
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  )
                else if (infoData['imageUrl'] != null)
                  Image.network(
                    infoData['imageUrl'].toString(),
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                Container(
                  color: tokens.bgSurface,
                  padding: const EdgeInsets.fromLTRB(
                    SirkuitSpacing.s16,
                    SirkuitSpacing.s16,
                    SirkuitSpacing.s16,
                    SirkuitSpacing.s32,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: SirkuitSpacing.s8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.bgBrandSubtle,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              category,
                              style: SirkuitTypography.labelSm(
                                tokens.textBrand,
                              ),
                            ),
                          ),
                          const SizedBox(width: SirkuitSpacing.s8),
                          Expanded(
                            child: Text(
                              'Diposting admin VBAT · $date',
                              style: SirkuitTypography.bodySm(
                                tokens.textTertiary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      Text(
                        title,
                        style: SirkuitTypography.titleLg(tokens.textPrimary),
                      ),
                      if (schedule != null ||
                          location != null ||
                          benefit != null) ...[
                        const SizedBox(height: SirkuitSpacing.s12),
                        if (schedule != null) ...[
                          _buildMetaRow(
                            tokens,
                            icon: SirkuitIconName.clock,
                            text: schedule,
                          ),
                          const SizedBox(height: SirkuitSpacing.s12),
                        ],
                        if (location != null) ...[
                          _buildMetaRow(
                            tokens,
                            icon: SirkuitIconName.pin,
                            text: location,
                          ),
                          const SizedBox(height: SirkuitSpacing.s12),
                        ],
                        if (benefit != null)
                          _buildMetaRow(
                            tokens,
                            icon: SirkuitIconName.bestdeal,
                            text: benefit,
                          ),
                      ],
                      const SizedBox(height: SirkuitSpacing.s12),
                      Text(
                        content,
                        style: SirkuitTypography.bodyLg(tokens.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: !hasData ? null : Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            border: Border(
              top: BorderSide(color: tokens.borderDefault),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(SirkuitSpacing.s16),
              child: SirkuitButton(
                label: actionLabel,
                onPressed: () => _openPrimaryAction(
                  title,
                  externalUrl: infoData['externalUrl']?.toString(),
                  whatsappNumber: infoData['whatsappNumber']?.toString(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetaRow(
    SirkuitColors tokens, {
    required SirkuitIconName icon,
    required String text,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SirkuitIcon(icon, size: 20),
        const SizedBox(width: SirkuitSpacing.s8),
        Expanded(
          child: Text(
            text,
            style: SirkuitTypography.bodyMd(tokens.textPrimary),
          ),
        ),
      ],
    );
  }
}
