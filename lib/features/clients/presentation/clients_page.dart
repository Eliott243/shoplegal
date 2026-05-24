import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/validation/input_validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/async_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/page_scaffold.dart';
import '../../../shared/widgets/skeleton_loader.dart';
import '../../shopify_audit/data/audit_repository.dart';
import '../../shopify_audit/domain/audit_score_utils.dart';
import '../data/client_repository.dart';
import '../domain/client_entity.dart';

class ClientsPage extends ConsumerStatefulWidget {
  const ClientsPage({super.key});

  @override
  ConsumerState<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends ConsumerState<ClientsPage> {
  String _query = '';
  String? _deletingId;

  Future<void> _refresh() async {
    try {
      ref.invalidate(clientsListProvider);
      await ref.read(clientsListProvider.future);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not refresh: $e')),
      );
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final clientsAsync = ref.watch(clientsListProvider);

    return PageScaffold(
      onRefresh: _refresh,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppPageHeader(
            title: 'Clients',
            subtitle: 'Shopify clients you manage',
            actions: [
              AppButton(
                label: 'Add client',
                icon: Icons.person_add_outlined,
                onPressed: () => _showClientDialog(context),
              ),
            ],
          ),
          AppSearchField(
            hint: 'Search clients...',
            onChanged: (v) => setState(() => _query = v.toLowerCase()),
          ),
          const SizedBox(height: AppSpacing.lg),
          AsyncView(
            value: clientsAsync,
            loading: const _ClientsSkeleton(),
            errorBuilder: (e) => EmptyState(
              title: 'Could not load clients',
              description: e.toString(),
              icon: Icons.cloud_off_outlined,
              actionLabel: 'Retry',
              onAction: () => ref.invalidate(clientsListProvider),
            ),
            builder: (clients) {
              final filtered = clients.where((c) {
                if (_query.isEmpty) return true;
                return c.name.toLowerCase().contains(_query) ||
                    (c.email?.toLowerCase().contains(_query) ?? false) ||
                    (c.company?.toLowerCase().contains(_query) ?? false) ||
                    (c.shopifyStoreUrl?.toLowerCase().contains(_query) ?? false);
              }).toList();

              if (filtered.isEmpty) {
                return EmptyState(
                  title: clients.isEmpty ? 'No clients yet' : 'No results',
                  description: clients.isEmpty
                      ? 'Add your first Shopify client to link audits and AI conversations.'
                      : 'Try a different search term.',
                  actionLabel: clients.isEmpty ? 'Add client' : null,
                  onAction: clients.isEmpty
                      ? () => _showClientDialog(context)
                      : null,
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filtered.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (_, i) {
                  final c = filtered[i];
                  return _ClientTile(
                    client: c,
                    isDeleting: _deletingId == c.id,
                    onEdit: () => _showClientDialog(context, client: c),
                    onDelete: () => _deleteClient(c),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _deleteClient(ClientEntity client) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete client?'),
        content: Text('Remove "${client.name}" permanently?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _deletingId = client.id);
    try {
      await ref.read(clientRepositoryProvider).delete(client.id);
      ref.invalidate(clientsListProvider);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete: $e')),
      );
    } finally {
      if (mounted) setState(() => _deletingId = null);
    }
  }

  Future<void> _showClientDialog(
    BuildContext context, {
    ClientEntity? client,
  }) async {
    final isEdit = client != null;
    final nameCtrl = TextEditingController(text: client?.name ?? '');
    final emailCtrl = TextEditingController(text: client?.email ?? '');
    final companyCtrl = TextEditingController(text: client?.company ?? '');
    final storeCtrl =
        TextEditingController(text: client?.shopifyStoreUrl ?? '');
    final notesCtrl = TextEditingController(text: client?.internalNotes ?? '');
    final formKey = GlobalKey<FormState>();
    var saving = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Edit client' : 'Add client'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Name *'),
                      validator: (v) =>
                          InputValidators.requiredText(v, field: 'Name'),
                    ),
                    TextFormField(
                      controller: emailCtrl,
                      decoration: const InputDecoration(labelText: 'Email'),
                      validator: (v) =>
                          v == null || v.isEmpty ? null : InputValidators.email(v),
                    ),
                    TextFormField(
                      controller: companyCtrl,
                      decoration: const InputDecoration(labelText: 'Company'),
                    ),
                    TextFormField(
                      controller: storeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Shopify store URL',
                        hintText: 'store.myshopify.com',
                      ),
                      validator: InputValidators.shopifyUrl,
                    ),
                    TextFormField(
                      controller: notesCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Internal notes'),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() => saving = true);
                      try {
                        final repo = ref.read(clientRepositoryProvider);
                        if (isEdit) {
                          await repo.update(
                            id: client.id,
                            name: nameCtrl.text,
                            email: emailCtrl.text,
                            company: companyCtrl.text,
                            shopifyStoreUrl: storeCtrl.text,
                            internalNotes: notesCtrl.text,
                          );
                        } else {
                          await repo.create(
                            name: nameCtrl.text,
                            email: emailCtrl.text.isEmpty
                                ? null
                                : emailCtrl.text,
                            company: companyCtrl.text.isEmpty
                                ? null
                                : companyCtrl.text,
                            shopifyStoreUrl: storeCtrl.text.isEmpty
                                ? null
                                : storeCtrl.text,
                            internalNotes: notesCtrl.text.isEmpty
                                ? null
                                : notesCtrl.text,
                          );
                        }
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (e) {
                        setDialogState(() => saving = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('Could not save: $e')),
                          );
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(isEdit ? 'Update' : 'Save'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    emailCtrl.dispose();
    companyCtrl.dispose();
    storeCtrl.dispose();
    notesCtrl.dispose();

    if (ok == true && mounted) {
      ref.invalidate(clientsListProvider);
    }
  }
}

class _ClientTile extends ConsumerStatefulWidget {
  const _ClientTile({
    required this.client,
    required this.onEdit,
    required this.onDelete,
    this.isDeleting = false,
  });

  final ClientEntity client;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool isDeleting;

  @override
  ConsumerState<_ClientTile> createState() => _ClientTileState();
}

class _ClientTileState extends ConsumerState<_ClientTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final auditsAsync = _expanded
        ? ref.watch(clientAuditsProvider(widget.client.id))
        : null;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        const Color(0xFF6366F1).withValues(alpha: 0.15),
                    child: Text(
                      widget.client.name.isNotEmpty
                          ? widget.client.name[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: Color(0xFF6366F1),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.client.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (widget.client.company != null &&
                            widget.client.company!.isNotEmpty)
                          Text(
                            widget.client.company!,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        if (widget.client.email != null)
                          Text(widget.client.email!,
                              style: const TextStyle(fontSize: 13)),
                        if (widget.client.shopifyStoreUrl != null)
                          Text(
                            widget.client.shopifyStoreUrl!,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        Text(
                          'Added ${DateFormat.MMMd().format(widget.client.createdAt)}',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.expand_less
                        : Icons.expand_more,
                  ),
                  if (widget.isDeleting)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else ...[
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: widget.onEdit,
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20),
                      onPressed: widget.onDelete,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: auditsAsync == null
                  ? const SizedBox.shrink()
                  : auditsAsync.when(
                      loading: () => const Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: LinearProgressIndicator(),
                      ),
                      error: (e, _) => Text('Audits: $e'),
                      data: (audits) {
                        if (audits.isEmpty) {
                          return const Text(
                            'No audits for this client yet.',
                            style: TextStyle(fontSize: 13),
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Audit history',
                              style: Theme.of(context).textTheme.labelLarge,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            ...audits.map((a) {
                              final score = a.performanceScore;
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            a.storeUrl,
                                            style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          Text(
                                            DateFormat.MMMd()
                                                .format(a.createdAt),
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (score != null)
                                      Text(
                                        '$score · ${AuditScoreUtils.labelForScore(score)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AuditScoreUtils.colorForScore(
                                            score,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        );
                      },
                    ),
            ),
        ],
      ),
    );
  }
}

class _ClientsSkeleton extends StatelessWidget {
  const _ClientsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(
        4,
        (_) => const Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.sm),
          child: SkeletonBox(height: 88, radius: 16),
        ),
      ),
    );
  }
}
