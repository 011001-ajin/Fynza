import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../shared/providers/app_alert_provider.dart';
import '../../../../shared/widgets/fading_scroll_boundary.dart';
import '../../domain/models/report_options.dart';
import '../view_models/report_export_view_model.dart';

class ReportExportView extends ConsumerWidget {
  const ReportExportView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(reportExportViewModelProvider);
    final viewModel = ref.read(reportExportViewModelProvider.notifier);

    ref.listen<ReportExportState>(reportExportViewModelProvider, (
      previous,
      next,
    ) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        ref
            .read(appAlertProvider.notifier)
            .show(next.errorMessage!, tone: AppAlertTone.error);
        viewModel.clearMessages();
      } else if (next.successMessage != null &&
          next.successMessage != previous?.successMessage) {
        ref
            .read(appAlertProvider.notifier)
            .show(next.successMessage!, tone: AppAlertTone.success);
        viewModel.clearMessages();
      }
    });

    final currentMonth = DateTime(DateTime.now().year, DateTime.now().month);
    return Scaffold(
      appBar: AppBar(title: const Text('Export financial report')),
      body: FadingScrollBoundary(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Text(
              'Create a visual PDF of your finances. Reports are generated on '
              'your device and shared using your system share options.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'REPORT PERIOD',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<ReportPeriodMode>(
              segments: const [
                ButtonSegment(
                  value: ReportPeriodMode.singleMonth,
                  label: Text('Month'),
                  icon: Icon(Icons.calendar_month_outlined),
                ),
                ButtonSegment(
                  value: ReportPeriodMode.monthRange,
                  label: Text('Range'),
                  icon: Icon(Icons.date_range_outlined),
                ),
                ButtonSegment(
                  value: ReportPeriodMode.allMonths,
                  label: Text('All'),
                  icon: Icon(Icons.all_inclusive_rounded),
                ),
              ],
              selected: {state.periodMode},
              onSelectionChanged: (selection) =>
                  viewModel.setPeriodMode(selection.first),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: switch (state.periodMode) {
                  ReportPeriodMode.singleMonth => _MonthSelection(
                    label: 'Selected month',
                    month: state.startMonth,
                    onTap: () =>
                        _selectMonth(
                          context,
                          initialMonth: state.startMonth,
                          firstMonth: DateTime(2000),
                          lastMonth: currentMonth,
                        ).then((month) {
                          if (month != null) viewModel.setStartMonth(month);
                        }),
                  ),
                  ReportPeriodMode.monthRange => Row(
                    children: [
                      Expanded(
                        child: _MonthSelection(
                          label: 'From',
                          month: state.startMonth,
                          onTap: () =>
                              _selectMonth(
                                context,
                                initialMonth: state.startMonth,
                                firstMonth: DateTime(2000),
                                lastMonth: state.endMonth,
                              ).then((month) {
                                if (month != null) {
                                  viewModel.setStartMonth(month);
                                }
                              }),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _MonthSelection(
                          label: 'To',
                          month: state.endMonth,
                          onTap: () =>
                              _selectMonth(
                                context,
                                initialMonth: state.endMonth,
                                firstMonth: state.startMonth,
                                lastMonth: currentMonth,
                              ).then((month) {
                                if (month != null) viewModel.setEndMonth(month);
                              }),
                        ),
                      ),
                    ],
                  ),
                  ReportPeriodMode.allMonths => Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Include every month from your first to latest transaction.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                },
              ),
            ),
            const SizedBox(height: 20),
            _SectionLabel(label: 'Charts and graphs'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${state.selectedCharts.length} selected',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: viewModel.selectAllCharts,
                  child: const Text('Select all'),
                ),
                TextButton(
                  onPressed: viewModel.clearCharts,
                  child: const Text('Clear'),
                ),
              ],
            ),
            Card(
              child: Column(
                children: [
                  for (
                    var index = 0;
                    index < ReportChartOption.values.length;
                    index++
                  ) ...[
                    CheckboxListTile(
                      value: state.selectedCharts.contains(
                        ReportChartOption.values[index],
                      ),
                      onChanged: (_) => viewModel.toggleChart(
                        ReportChartOption.values[index],
                      ),
                      title: Text(ReportChartOption.values[index].title),
                      subtitle: Text(
                        ReportChartOption.values[index].description,
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                      dense: true,
                    ),
                    if (index != ReportChartOption.values.length - 1)
                      const Divider(height: 1, indent: 64),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            const _SectionLabel(label: 'Report colors'),
            const SizedBox(height: 8),
            Text(
              'Muted chart tones keep amounts and labels easy to read.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final palette in ReportColorPalette.values)
                  ChoiceChip(
                    selected: state.palette == palette,
                    onSelected: (_) => viewModel.setPalette(palette),
                    avatar: CircleAvatar(
                      radius: 8,
                      backgroundColor: Color(palette.accentColorValue),
                    ),
                    label: Text(palette.label),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            const _SectionLabel(label: 'Report contents'),
            const SizedBox(height: 8),
            const _ReportContentPreview(),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: state.isBusy ? null : viewModel.sharePdf,
              icon: state.isBusy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf_outlined),
              label: Text(
                state.isBusy ? 'Creating PDF…' : 'Create and share PDF',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<DateTime?> _selectMonth(
    BuildContext context, {
    required DateTime initialMonth,
    required DateTime firstMonth,
    required DateTime lastMonth,
  }) {
    return showDialog<DateTime>(
      context: context,
      builder: (_) => _MonthPickerDialog(
        initialMonth: initialMonth,
        firstMonth: firstMonth,
        lastMonth: lastMonth,
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      label.toUpperCase(),
      style: theme.textTheme.labelSmall?.copyWith(
        color: theme.colorScheme.primary,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _MonthSelection extends StatelessWidget {
  final String label;
  final DateTime month;
  final VoidCallback onTap;

  const _MonthSelection({
    required this.label,
    required this.month,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        const SizedBox(height: 6),
        OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            padding: const EdgeInsets.symmetric(horizontal: 10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  DateFormat('MMM yyyy').format(month),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.arrow_drop_down_rounded),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReportContentPreview extends StatelessWidget {
  const _ReportContentPreview();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const items = [
      (
        icon: Icons.summarize_outlined,
        title: 'Period summary',
        subtitle: 'Income, expenses, and net balance',
      ),
      (
        icon: Icons.bar_chart_rounded,
        title: 'Selected charts',
        subtitle: 'Only the graphs you check will be included',
      ),
      (
        icon: Icons.receipt_long_outlined,
        title: 'Transactions',
        subtitle: 'Entries grouped under their month',
      ),
    ];

    return Card(
      child: Column(
        children: [
          for (var index = 0; index < items.length; index++) ...[
            ListTile(
              leading: Icon(
                items[index].icon,
                color: theme.colorScheme.primary,
              ),
              title: Text(items[index].title),
              subtitle: Text(items[index].subtitle),
              dense: true,
            ),
            if (index != items.length - 1) const Divider(height: 1, indent: 64),
          ],
        ],
      ),
    );
  }
}

class _MonthPickerDialog extends StatefulWidget {
  final DateTime initialMonth;
  final DateTime firstMonth;
  final DateTime lastMonth;

  const _MonthPickerDialog({
    required this.initialMonth,
    required this.firstMonth,
    required this.lastMonth,
  });

  @override
  State<_MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<_MonthPickerDialog> {
  late int _year;

  int get _firstIndex => widget.firstMonth.year * 12 + widget.firstMonth.month;
  int get _lastIndex => widget.lastMonth.year * 12 + widget.lastMonth.month;

  @override
  void initState() {
    super.initState();
    _year = widget.initialMonth.year;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Choose month'),
      content: SizedBox(
        width: 320,
        height: 330,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  tooltip: 'Previous year',
                  onPressed: _year <= widget.firstMonth.year
                      ? null
                      : () => setState(() => _year--),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  '$_year',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  tooltip: 'Next year',
                  onPressed: _year >= widget.lastMonth.year
                      ? null
                      : () => setState(() => _year++),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: GridView.count(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (var month = 1; month <= 12; month++)
                    _monthButton(context, month),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Widget _monthButton(BuildContext context, int month) {
    final date = DateTime(_year, month);
    final index = _year * 12 + month;
    final isEnabled = index >= _firstIndex && index <= _lastIndex;
    final isSelected =
        date.year == widget.initialMonth.year &&
        date.month == widget.initialMonth.month;

    return FilledButton.tonal(
      onPressed: isEnabled ? () => Navigator.of(context).pop(date) : null,
      style: FilledButton.styleFrom(
        padding: EdgeInsets.zero,
        backgroundColor: isSelected
            ? Theme.of(context).colorScheme.primaryContainer
            : null,
        foregroundColor: isSelected
            ? Theme.of(context).colorScheme.onPrimaryContainer
            : null,
      ),
      child: Text(DateFormat('MMM').format(date)),
    );
  }
}
