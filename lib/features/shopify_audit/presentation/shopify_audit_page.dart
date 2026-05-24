import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/validation/input_validators.dart';
import '../../clients/data/client_repository.dart';
import '../../clients/domain/client_entity.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/page_scaffold.dart';
import '../../../shared/widgets/skeleton_loader.dart';
import '../data/audit_repository.dart';
import '../domain/audit_entity.dart';
import '../domain/audit_score_utils.dart';
import '../services/audit_pdf_service.dart';
import 'widgets/pagespeed_score_card.dart';

class ShopifyAuditPage extends ConsumerStatefulWidget {
  const ShopifyAuditPage({super.key});

  @override
  ConsumerState<ShopifyAuditPage> createState() => _ShopifyAuditPageState();
}

class _ShopifyAuditPageState extends ConsumerState<ShopifyAuditPage> {
  final _urlController = TextEditingController();
  bool _running = false;
  AuditEntity? _latestResult;
  String? _selectedClientId;
  bool _exportingPdf = false;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(auditsListProvider);
      ref.invalidate(clientsListProvider);
      await ref.read(auditsListProvider.future);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not refresh: $e')),
      );
      rethrow;
    }
  }

  Future<void> _runAudit() async {
    final url = _urlController.text.trim();
    final err = InputValidators.shopifyUrl(url);
    if (url.isEmpty || err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err ?? 'Enter a Shopify store URL')),
      );
      return;
    }

    if (_selectedClientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a client')),
      );
      return;
    }

    setState(() {
      _running = true;
      _latestResult = null;
    });

    try {
      final normalized = InputValidators.normalizeShopifyUrl(url);
      final audit = await ref.read(auditRepositoryProvider).runAudit(
            storeUrl: normalized,
            clientId: _selectedClientId!,
          );
      if (!mounted) return;
      setState(() => _latestResult = audit);
      ref.invalidate(auditsListProvider);
      if (_selectedClientId != null) {
        ref.invalidate(clientAuditsProvider(_selectedClientId!));
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PageSpeed audit completed')),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().replaceFirst('Exception: ', '');
      if (msg.contains('subscription_required')) {
        context.go(AppRoutes.pricing);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              msg.contains('Could not reach')
                  ? msg
                  : 'Could not reach this store. Check the URL and try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  ClientEntity? _selectedClient(List<ClientEntity> clients) {
    if (_selectedClientId == null) return null;
    for (final c in clients) {
      if (c.id == _selectedClientId) return c;
    }
    return null;
  }

  Future<void> _exportPdf({required bool share}) async {
    final audit = _latestResult;
    if (audit == null) return;

    final clients = ref.read(clientsListProvider).asData?.value ?? [];
    final client = _selectedClient(clients);
    if (client == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Client not found for this audit')),
      );
      return;
    }

    setState(() => _exportingPdf = true);
    try {
      final bytes = await AuditPdfService.buildReport(
        audit: audit,
        client: client,
      );
      final filename =
          'audit-${client.name.replaceAll(' ', '-').toLowerCase()}.pdf';
      if (share) {
        await AuditPdfService.sharePdf(bytes: bytes, filename: filename);
      } else {
        await AuditPdfService.downloadPdf(bytes: bytes, filename: filename);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF export failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auditsAsync = ref.watch(auditsListProvider);
    final clientsAsync = ref.watch(clientsListProvider);

    return PageScaffold(
      maxWidth: 1200,
      onRefresh: _refresh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppPageHeader(
            title: 'Shopify Audit',
            subtitle: 'Real Google PageSpeed Insights — mobile performance',
          ),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Store URL',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _urlController,
                  enabled: !_running,
                  decoration: const InputDecoration(
                    hintText: 'mystore.myshopify.com',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text(
                  'Client',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSpacing.md),
                clientsAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Could not load clients: $e'),
                  data: (clients) => _ClientDropdown(
                    clients: clients,
                    value: _selectedClientId,
                    enabled: !_running,
                    onChanged: (id) => setState(() => _selectedClientId = id),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                if (_running)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: AppSpacing.md),
                          Text(
                            'Running PageSpeed audit… This may take 5–15 seconds.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  AppButton(
                    label: 'Run Audit',
                    variant: AppButtonVariant.accent,
                    isExpanded: true,
                    onPressed: _runAudit,
                  ),
              ],
            ),
          ),
          if (_latestResult != null) ...[
            const SizedBox(height: AppSpacing.xl),
            _AuditResultCard(
              audit: _latestResult!,
              exportingPdf: _exportingPdf,
              onDownloadPdf: () => _exportPdf(share: false),
              onSharePdf: () => _exportPdf(share: true),
            ),
          ],
          const SizedBox(height: AppSpacing.xxl),
          Text('Audit history', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          AsyncView(
            value: auditsAsync,
            loading: const _AuditListSkeleton(),
            errorBuilder: (e) => EmptyState(
              title: 'Could not load audits',
              description: e.toString(),
              icon: Icons.cloud_off_outlined,
              actionLabel: 'Retry',
              onAction: () => ref.invalidate(auditsListProvider),
            ),
            builder: (audits) {
              if (audits.isEmpty) {
                return const EmptyState(
                  title: 'No audits yet',
                  description:
                      'Select a client, enter a store URL, and run your first PageSpeed audit.',
                  icon: Icons.analytics_outlined,
                );
              }
              return Column(
                children:
                    audits.map((a) => _AuditListTile(audit: a)).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ClientDropdown extends StatelessWidget {
  const _ClientDropdown({
    required this.clients,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final List<ClientEntity> clients;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (clients.isEmpty) {
      return const Text('Add a client first to run audits.');
    }

    return DropdownButtonFormField<String>(
      value: value,
      decoration: const InputDecoration(
        hintText: 'Select client',
      ),
      items: clients
          .map(
            (c) => DropdownMenuItem(
              value: c.id,
              child: Text(c.name),
            ),
          )
          .toList(),
      onChanged: enabled ? onChanged : null,
    );
  }
}

class _AuditListSkeleton extends StatelessWidget {
  const _AuditListSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        3,
        (_) => const Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.sm),
          child: SkeletonBox(height: 72, radius: 16),
        ),
      ),
    );
  }
}

class _AuditResultCard extends StatelessWidget {
  const _AuditResultCard({
    required this.audit,
    required this.onDownloadPdf,
    required this.onSharePdf,
    this.exportingPdf = false,
  });

  final AuditEntity audit;
  final VoidCallback onDownloadPdf;
  final VoidCallback onSharePdf;
  final bool exportingPdf;

  @override
  Widget build(BuildContext context) {
    final score = audit.performanceScore;
    if (score == null) return const SizedBox.shrink();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: PerformanceScoreHero(score: score)),
          const SizedBox(height: AppSpacing.xl),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final cols = w > 700 ? 4 : 2;
              final metrics = [
                if (audit.fcp != null) ('FCP', audit.fcp!),
                if (audit.lcp != null) ('LCP', audit.lcp!),
                if (audit.tbt != null) ('TBT', audit.tbt!),
                if (audit.speedIndex != null)
                  ('Speed Index', audit.speedIndex!),
              ];
              return Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: metrics
                    .map(
                      (m) => SizedBox(
                        width: cols == 4
                            ? (w - AppSpacing.md * 3) / 4
                            : (w - AppSpacing.md) / 2,
                        child: PageSpeedScoreCard(
                          label: m.$1,
                          value: m.$2,
                          score: score,
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          if (audit.recommendations.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            Text('Recommendations',
                style: Theme.of(context).textTheme.titleSmall),
            ...audit.recommendations.map(
              (r) => ListTile(
                dense: true,
                leading: Icon(
                  Icons.check_circle_outline,
                  size: 18,
                  color: AuditScoreUtils.colorForScore(score),
                ),
                title: Text(r.title, style: const TextStyle(fontSize: 13)),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Download PDF',
                  icon: Icons.download_outlined,
                  variant: AppButtonVariant.secondary,
                  isLoading: exportingPdf,
                  onPressed: exportingPdf ? null : onDownloadPdf,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: AppButton(
                  label: 'Share PDF',
                  icon: Icons.ios_share_outlined,
                  variant: AppButtonVariant.accent,
                  isLoading: exportingPdf,
                  onPressed: exportingPdf ? null : onSharePdf,
                ),
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn();
  }
}

class _AuditListTile extends StatelessWidget {
  const _AuditListTile({required this.audit});

  final AuditEntity audit;

  @override
  Widget build(BuildContext context) {
    final score = audit.performanceScore;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.lg,
        ),
        child: Row(
          children: [
            if (score != null) ...[
              SizedBox(
                width: 44,
                height: 44,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: score / 100,
                      strokeWidth: 3,
                      color: AuditScoreUtils.colorForScore(score),
                      backgroundColor:
                          AuditScoreUtils.colorForScore(score).withValues(
                        alpha: 0.15,
                      ),
                    ),
                    Text(
                      '$score',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AuditScoreUtils.colorForScore(score),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (audit.clientName != null)
                    Text(
                      audit.clientName!,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  Text(
                    audit.storeUrl,
                    style: const TextStyle(fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    DateFormat.MMMd().add_jm().format(audit.createdAt),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            if (score != null)
              Text(
                AuditScoreUtils.labelForScore(score),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AuditScoreUtils.colorForScore(score),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
