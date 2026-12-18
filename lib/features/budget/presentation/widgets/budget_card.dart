import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/providers/currency_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/models/budget_overview.dart';
import '../../../../shared/widgets/category_icon.dart';
import '../../../../shared/widgets/spring_progress_bar.dart';

class BudgetCard extends ConsumerWidget {
  final BudgetOverview overview;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final bool isListLayout;
  final bool isCompactGrid;

  const BudgetCard({
    super.key,
    required this.overview,
    this.onTap,
    this.onDelete,
    this.isListLayout = false,
    this.isCompactGrid = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currency = ref.watch(selectedCurrencyProvider);
    final category = overview.category;
    final budget = overview.budget;
    final progress = overview.progress;
    final isOver = overview.isOverBudget;
    final percentInt = (progress * 100).toInt();

    final statusColor = SpringProgressBar.colorForValue(
      theme.colorScheme,
      progress,
      isOverBudget: isOver,
    );

    if (isListLayout) {
      return Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Color(category.color).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: CategoryIcon(
                    iconKey: category.icon,
                    colorValue: category.color,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              category.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isOver ? 'Over' : '$percentInt%',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Spent ${CurrencyFormatter.formatCents(overview.spentCents, currency)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppTheme.expenseAmountColor(
                                  theme.brightness,
                                ),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Limit ${CurrencyFormatter.formatCents(budget.amountLimit, currency)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SpringProgressBar(
                        value: progress,
                        isOverBudget: isOver,
                        height: 6,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isOver
                            ? 'Over budget by ${CurrencyFormatter.formatCents(overview.spentCents - budget.amountLimit, currency)}'
                            : '${CurrencyFormatter.formatCents(overview.remainingCents, currency)} remaining',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isOver
                              ? AppTheme.expenseAmountColor(theme.brightness)
                              : AppTheme.incomeAmountColor(theme.brightness),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onDelete != null)
                  IconButton(
                    tooltip: 'Delete budget',
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline_rounded),
                    color: theme.colorScheme.error,
                    iconSize: 20,
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(
                      width: 32,
                      height: 32,
                    ),
                    padding: EdgeInsets.zero,
                  ),
              ],
            ),
          ),
        ),
      );
    }

    if (isCompactGrid) {
      return Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: Color(category.color).withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: CategoryIcon(
                        iconKey: category.icon,
                        colorValue: category.color,
                        size: 14,
                      ),
                    ),
                    const Spacer(),
                    if (onDelete != null)
                      IconButton(
                        tooltip: 'Delete budget',
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline_rounded),
                        color: theme.colorScheme.error,
                        iconSize: 16,
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints.tightFor(
                          width: 24,
                          height: 24,
                        ),
                        padding: EdgeInsets.zero,
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    CurrencyFormatter.formatCents(
                      overview.spentCents,
                      currency,
                    ),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppTheme.expenseAmountColor(theme.brightness),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                SpringProgressBar(
                  value: progress,
                  isOverBudget: isOver,
                  height: 6,
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    isOver
                        ? 'Over budget by ${CurrencyFormatter.formatCents(overview.spentCents - budget.amountLimit, currency)}'
                        : '${CurrencyFormatter.formatCents(overview.remainingCents, currency)} remaining',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Limit ${CurrencyFormatter.formatCents(budget.amountLimit, currency)}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Color(category.color).withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: CategoryIcon(
                      iconKey: category.icon,
                      colorValue: category.color,
                      size: 21,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isOver ? 'Over' : '$percentInt%',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.1,
                      ),
                    ),
                  ),
                  if (onDelete != null)
                    IconButton(
                      tooltip: 'Delete budget',
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded),
                      color: theme.colorScheme.error,
                      iconSize: 20,
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                      padding: EdgeInsets.zero,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Spent',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                CurrencyFormatter.formatCents(overview.spentCents, currency),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: AppTheme.expenseAmountColor(theme.brightness),
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const Spacer(),
              SpringProgressBar(
                value: progress,
                isOverBudget: isOver,
                height: 8,
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isOver
                          ? 'Over budget by ${CurrencyFormatter.formatCents(overview.spentCents - budget.amountLimit, currency)}'
                          : '${CurrencyFormatter.formatCents(overview.remainingCents, currency)} remaining',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isOver
                            ? AppTheme.expenseAmountColor(theme.brightness)
                            : AppTheme.incomeAmountColor(theme.brightness),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Limit ${CurrencyFormatter.formatCents(budget.amountLimit, currency)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
