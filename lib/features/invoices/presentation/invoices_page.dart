import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/data/mock_data.dart';
import '../../../shared/models/invoice.dart';
import '../../../shared/widgets/app_badge.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/page_scaffold.dart';
import '../../../shared/widgets/stat_card.dart';

class InvoicesPage extends StatelessWidget {
  const InvoicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: '\$', decimalDigits: 0);
    final paid = MockData.invoices
        .where((i) => i.status == InvoiceStatus.paid)
        .fold<double>(0, (s, i) => s + i.amount);
    final pending = MockData.invoices
        .where((i) =>
            i.status == InvoiceStatus.sent ||
            i.status == InvoiceStatus.overdue)
        .fold<double>(0, (s, i) => s + i.amount);

    return PageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppPageHeader(
            title: 'Invoices',
            subtitle: 'Billing and revenue overview',
            actions: [
              AppButton(
                label: 'Create Invoice',
                icon: Icons.add_rounded,
                onPressed: () {},
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'Total Revenue',
                  value: currency.format(paid + pending),
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: StatCard(
                  label: 'Collected',
                  value: currency.format(paid),
                  trend: '${MockData.invoices.where((i) => i.status == InvoiceStatus.paid).length} paid',
                  trendUp: true,
                  icon: Icons.check_circle_outline,
                  delay: 50,
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: StatCard(
                  label: 'Outstanding',
                  value: currency.format(pending),
                  icon: Icons.schedule_outlined,
                  delay: 100,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          _InvoicesTable(currency: currency),
        ],
      ),
    );
  }
}

class _InvoicesTable extends StatelessWidget {
  const _InvoicesTable({required this.currency});

  final NumberFormat currency;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final dateFormat = DateFormat.MMMd();

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xl,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: border)),
            ),
            child: const Row(
              children: [
                Expanded(flex: 2, child: _Header('Invoice')),
                Expanded(flex: 3, child: _Header('Client')),
                Expanded(flex: 2, child: _Header('Amount')),
                Expanded(flex: 2, child: _Header('Status')),
                Expanded(flex: 2, child: _Header('Due')),
              ],
            ),
          ),
          ...MockData.invoices.asMap().entries.map((e) {
            final inv = e.value;
            return Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md + 2,
              ),
              decoration: BoxDecoration(
                border: e.key < MockData.invoices.length - 1
                    ? Border(bottom: BorderSide(color: border))
                    : null,
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(inv.id,
                        style: const TextStyle(
                            fontWeight: FontWeight.w500, fontSize: 13)),
                  ),
                  Expanded(flex: 3, child: Text(inv.clientName, style: const TextStyle(fontSize: 13))),
                  Expanded(
                    flex: 2,
                    child: Text(
                      currency.format(inv.amount),
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: AppBadge(
                      label: _statusLabel(inv.status),
                      variant: _statusVariant(inv.status),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(dateFormat.format(inv.dueDate),
                        style: const TextStyle(fontSize: 13)),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: (e.key * 40).ms);
          }),
        ],
      ),
    );
  }

  String _statusLabel(InvoiceStatus s) => switch (s) {
        InvoiceStatus.draft => 'Draft',
        InvoiceStatus.sent => 'Sent',
        InvoiceStatus.paid => 'Paid',
        InvoiceStatus.overdue => 'Overdue',
      };

  BadgeVariant _statusVariant(InvoiceStatus s) => switch (s) {
        InvoiceStatus.paid => BadgeVariant.success,
        InvoiceStatus.sent => BadgeVariant.accent,
        InvoiceStatus.overdue => BadgeVariant.danger,
        InvoiceStatus.draft => BadgeVariant.default_,
      };
}

class _Header extends StatelessWidget {
  const _Header(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
    );
  }
}
