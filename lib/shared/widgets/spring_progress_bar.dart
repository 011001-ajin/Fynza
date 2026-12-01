import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class SpringProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final Color? backgroundColor;

  const SpringProgressBar({
    super.key,
    required this.value,
    this.height = 8,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progressColor = value > 1
        ? AppTheme.expenseAmountColor(theme.brightness)
        : value >= 0.8
        ? AppTheme.budgetWarningAccent
        : AppTheme.incomeAmountColor(theme.brightness);

    return LinearProgressIndicator(
      value: value.clamp(0, 1),
      minHeight: height,
      color: progressColor,
      backgroundColor:
          backgroundColor ?? theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(height / 2),
    );
  }
}
