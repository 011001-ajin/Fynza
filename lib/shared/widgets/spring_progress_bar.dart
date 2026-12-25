import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class SpringProgressBar extends StatelessWidget {
  final double value;
  final bool isOverBudget;
  final double height;
  final Color? backgroundColor;

  const SpringProgressBar({
    super.key,
    required this.value,
    this.isOverBudget = false,
    this.height = 8,
    this.backgroundColor,
  });

  /// Uses the expense color only when the budget is exceeded.
  static Color colorForValue(
    ColorScheme colorScheme,
    double value, {
    bool isOverBudget = false,
  }) {
    if (isOverBudget || value > 1) {
      return AppTheme.expenseAmountColor(colorScheme.brightness);
    }
    if (value >= 0.8) {
      return colorScheme.tertiary;
    }
    return colorScheme.primary;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final progressColor = colorForValue(
      colorScheme,
      value,
      isOverBudget: isOverBudget,
    );

    return LinearProgressIndicator(
      value: value.clamp(0, 1),
      minHeight: height,
      color: progressColor,
      backgroundColor: backgroundColor ?? colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(height / 2),
    );
  }
}
