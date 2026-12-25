import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynza/shared/widgets/fading_scroll_boundary.dart';

import '../../../../core/constants/capture_constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/navigation/app_route_names.dart';
import '../../../../shared/models/transaction_type.dart';
import '../../../../shared/models/transaction_with_category.dart';
import '../../../../shared/providers/currency_provider.dart';
import '../../../../shared/providers/global_month_provider.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/fluid_segmented_control.dart';
import '../../../../shared/widgets/month_selector.dart';
import '../../../../shared/widgets/transaction_tile.dart';
import '../view_models/transactions_notifier.dart';
import '../widgets/transaction_date_header.dart';
import '../widgets/transaction_search_bar.dart';

/// Helper model representing transactions grouped by calendar day.
class _DateGroup {
  final DateTime date;
  final List<TransactionWithCategory> items;
  final int netAmountCents;

  const _DateGroup({
    required this.date,
    required this.items,
    required this.netAmountCents,
  });
}

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  late final TextEditingController _searchController;
  late final TextEditingController _minimumAmountController;
  late final TextEditingController _maximumAmountController;
  DateTimeRange? _advancedDateRange;
  int? _minimumAmountCents;
  int? _maximumAmountCents;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  String? _amountInputError;
  bool _showTypeFilter = true;

  @override
  void initState() {
    super.initState();
    final currentQuery = ref.read(transactionsNotifierProvider).searchQuery;
    _searchController = TextEditingController(text: currentQuery);
    _minimumAmountController = TextEditingController();
    _maximumAmountController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _minimumAmountController.dispose();
    _maximumAmountController.dispose();
    super.dispose();
  }

  Future<void> _showAdvancedSearch() async {
    _amountInputError = null;
    _minimumAmountController.text = _minimumAmountCents == null
        ? ''
        : (_minimumAmountCents! / 100).toStringAsFixed(2);
    _maximumAmountController.text = _maximumAmountCents == null
        ? ''
        : (_maximumAmountCents! / 100).toStringAsFixed(2);
    var selectedRange = _advancedDateRange;
    var selectedStartTime = _startTime;
    var selectedEndTime = _endTime;
    final amountFormKey = GlobalKey<FormState>();
    final currency = ref.read(selectedCurrencyProvider);

    final result =
        await showModalBottomSheet<
          ({
            DateTimeRange? range,
            String minimum,
            String maximum,
            TimeOfDay? startTime,
            TimeOfDay? endTime,
          })
        >(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (sheetContext) => StatefulBuilder(
            builder: (context, setSheetState) => Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                20 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Form(
                key: amountFormKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Advanced search',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final now = DateTime.now();
                          final picked = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(now.year + 10),
                            initialDateRange: selectedRange,
                          );
                          if (picked != null) {
                            setSheetState(() => selectedRange = picked);
                          }
                        },
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: Text(
                          selectedRange == null
                              ? 'Any date'
                              : '${DateFormatter.shortDate(selectedRange!.start)} – ${DateFormatter.shortDate(selectedRange!.end)}',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _minimumAmountController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              validator: _validateAmount,
                              decoration: InputDecoration(
                                labelText: 'Minimum amount',
                                prefixText: '${currency.symbol} ',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _maximumAmountController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              validator: _validateAmount,
                              decoration: InputDecoration(
                                labelText: 'Maximum amount',
                                prefixText: '${currency.symbol} ',
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_amountInputError != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          _amountInputError!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final value = await showTimePicker(
                                  context: context,
                                  initialTime:
                                      selectedStartTime ?? TimeOfDay.now(),
                                );
                                if (value != null) {
                                  setSheetState(
                                    () => selectedStartTime = value,
                                  );
                                }
                              },
                              icon: const Icon(Icons.schedule_rounded),
                              label: Text(
                                selectedStartTime == null
                                    ? 'Any time'
                                    : 'From ${selectedStartTime!.format(context)}',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final value = await showTimePicker(
                                  context: context,
                                  initialTime:
                                      selectedEndTime ?? TimeOfDay.now(),
                                );
                                if (value != null) {
                                  setSheetState(() => selectedEndTime = value);
                                }
                              },
                              icon: const Icon(Icons.schedule_rounded),
                              label: Text(
                                selectedEndTime == null
                                    ? 'Any time'
                                    : 'To ${selectedEndTime!.format(context)}',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(sheetContext, (
                              range: null,
                              minimum: '',
                              maximum: '',
                              startTime: null,
                              endTime: null,
                            )),
                            child: const Text('Clear filters'),
                          ),
                          const Spacer(),
                          FilledButton(
                            onPressed: () {
                              if (!amountFormKey.currentState!.validate()) {
                                return;
                              }
                              final min = _parseAmount(
                                _minimumAmountController.text,
                              );
                              final max = _parseAmount(
                                _maximumAmountController.text,
                              );
                              if (min != null && max != null && min > max) {
                                setSheetState(
                                  () => _amountInputError =
                                      'Minimum must not exceed maximum',
                                );
                                return;
                              }
                              Navigator.pop(sheetContext, (
                                range: selectedRange,
                                minimum: _minimumAmountController.text,
                                maximum: _maximumAmountController.text,
                                startTime: selectedStartTime,
                                endTime: selectedEndTime,
                              ));
                            },
                            child: const Text('Apply'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

    if (result == null || !mounted) return;
    setState(() {
      _advancedDateRange = result.range;
      _minimumAmountCents = _parseAmount(result.minimum);
      _maximumAmountCents = _parseAmount(result.maximum);
      _startTime = result.startTime;
      _endTime = result.endTime;
      if (_minimumAmountCents != null &&
          _maximumAmountCents != null &&
          _minimumAmountCents! > _maximumAmountCents!) {
        final minimum = _minimumAmountCents;
        _minimumAmountCents = _maximumAmountCents;
        _maximumAmountCents = minimum;
      }
    });
  }

  int? _parseAmount(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) return null;
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(normalized);
    if (match == null) return null;
    final whole = int.tryParse(match.group(1)!);
    if (whole == null) return null;
    final fraction = int.parse((match.group(2) ?? '').padRight(2, '0'));
    return whole * 100 + fraction;
  }

  bool get _hasAdvancedFilters =>
      _advancedDateRange != null ||
      _minimumAmountCents != null ||
      _maximumAmountCents != null ||
      _startTime != null ||
      _endTime != null;

  void _clearAdvancedFilters() {
    setState(() {
      _advancedDateRange = null;
      _minimumAmountCents = null;
      _maximumAmountCents = null;
      _startTime = null;
      _endTime = null;
    });
  }

  double _filterScrollDistance = 0;

  bool _handleListScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    final atTop =
        notification.metrics.pixels <=
        notification.metrics.minScrollExtent + 0.5;
    if (atTop) {
      _filterScrollDistance = 0;
      if (!_showTypeFilter && mounted) {
        setState(() => _showTypeFilter = true);
      }
      return false;
    }

    if (notification is! ScrollUpdateNotification) return false;
    _filterScrollDistance += notification.scrollDelta ?? 0;
    if (_filterScrollDistance >= 18 && _showTypeFilter) {
      _filterScrollDistance = 0;
      setState(() => _showTypeFilter = false);
    } else if (_filterScrollDistance <= -18 && !_showTypeFilter) {
      _filterScrollDistance = 0;
      setState(() => _showTypeFilter = true);
    }
    return false;
  }

  void _restoreTypeFilter() {
    if (!_showTypeFilter) setState(() => _showTypeFilter = true);
  }

  String? _validateAmount(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (_parseAmount(value) == null) {
      return 'Enter a non-negative amount with up to 2 decimals';
    }
    return null;
  }

  List<_DateGroup> _groupByDate(List<TransactionWithCategory> items) {
    if (items.isEmpty) return const [];

    final Map<DateTime, List<TransactionWithCategory>> map = {};
    for (final item in items) {
      final d = item.transaction.date;
      final dayKey = DateTime(d.year, d.month, d.day);
      map.putIfAbsent(dayKey, () => []).add(item);
    }

    final groups = <_DateGroup>[];
    for (final entry in map.entries) {
      int net = 0;
      for (final item in entry.value) {
        if (item.transaction.type == TransactionType.income) {
          net += item.transaction.amount;
        } else {
          net -= item.transaction.amount;
        }
      }
      groups.add(
        _DateGroup(date: entry.key, items: entry.value, netAmountCents: net),
      );
    }

    // Ensure sorted descending by date
    groups.sort((a, b) => b.date.compareTo(a.date));
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(transactionsNotifierProvider);
    final notifier = ref.read(transactionsNotifierProvider.notifier);
    final selectedMonth = ref.watch(globalMonthProvider);
    final monthNotifier = ref.read(globalMonthProvider.notifier);

    final filtered = state.filteredTransactions.where((item) {
      final date = item.transaction.date;
      final range = _advancedDateRange;
      if (range != null &&
          (date.isBefore(
                DateTime(range.start.year, range.start.month, range.start.day),
              ) ||
              date.isAfter(
                DateTime(
                  range.end.year,
                  range.end.month,
                  range.end.day,
                  23,
                  59,
                  59,
                  999,
                ),
              ))) {
        return false;
      }
      final amount = item.transaction.amount;
      if (_startTime != null || _endTime != null) {
        final time = TimeOfDay.fromDateTime(date);
        final minute = time.hour * 60 + time.minute;
        final start = _startTime == null
            ? 0
            : _startTime!.hour * 60 + _startTime!.minute;
        final end = _endTime == null
            ? 1439
            : _endTime!.hour * 60 + _endTime!.minute;
        final matches = start <= end
            ? minute >= start && minute <= end
            : minute >= start || minute <= end;
        if (!matches) return false;
      }
      if (_minimumAmountCents != null && amount < _minimumAmountCents!) {
        return false;
      }
      if (_maximumAmountCents != null && amount > _maximumAmountCents!) {
        return false;
      }
      return true;
    }).toList();
    final groups = _groupByDate(filtered);

    // Sync search controller if state is reset externally
    if (_searchController.text != state.searchQuery) {
      _searchController.value = TextEditingValue(
        text: state.searchQuery,
        selection: TextSelection.collapsed(offset: state.searchQuery.length),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          Consumer(
            builder: (context, ref, _) {
              final isAutoCaptureEnabled = state.autoCaptureEnabled;
              final count = state.pendingCaptureCount;
              if (!CaptureConstants.isEnabled ||
                  (!isAutoCaptureEnabled && count == 0)) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: 'Capture Inbox',
                icon: Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  backgroundColor: AppTheme.expenseAccent,
                  child: const Icon(Icons.inbox_outlined),
                ),
                onPressed: () {
                  Navigator.of(
                    context,
                  ).pushNamed<void>(AppRouteNames.captureInbox);
                },
              );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: MonthSelector(
            selectedDate: selectedMonth,
            onPrevious: () {
              _restoreTypeFilter();
              monthNotifier.previousMonth();
            },
            onNext: () {
              _restoreTypeFilter();
              monthNotifier.nextMonth();
            },
          ),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),

          // Apple-style Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                IconButton.filledTonal(
                  tooltip: 'Advanced search',
                  onPressed: _showAdvancedSearch,
                  icon: Badge(
                    isLabelVisible: _hasAdvancedFilters,
                    child: const Icon(Icons.tune_rounded),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TransactionSearchBar(
                    controller: _searchController,
                    onChanged: (query) {
                      _restoreTypeFilter();
                      notifier.setSearchQuery(query);
                    },
                    onClear: () => notifier.setSearchQuery(''),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          ClipRect(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _showTypeFilter
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FluidSegmentedControl<TransactionType?>(
                          items: const [
                            null,
                            TransactionType.expense,
                            TransactionType.income,
                          ],
                          selectedItem: state.typeFilter,
                          onSelectedItemChanged: (type) =>
                              notifier.setTypeFilter(type),
                          labelBuilder: (type) => type == null
                              ? 'All'
                              : (type.isExpense ? 'Expenses' : 'Income'),
                          iconBuilder: (type) => type == null
                              ? null
                              : (type.isExpense
                                    ? Icons.arrow_upward_rounded
                                    : Icons.arrow_downward_rounded),
                        ),
                        const SizedBox(height: 4),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ),

          // Main Content
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: _handleListScroll,
              child: state.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                  ? (state.searchQuery.isNotEmpty ||
                            state.typeFilter != null ||
                            _hasAdvancedFilters
                        ? EmptyState(
                            icon: Icons.search_off_rounded,
                            title: 'No Matching Transactions',
                            subtitle:
                                'Try adjusting your search query or type filter.',
                            action: FilledButton.tonalIcon(
                              onPressed: () {
                                notifier.setSearchQuery('');
                                notifier.setTypeFilter(null);
                                _clearAdvancedFilters();
                              },
                              icon: const Icon(Icons.clear_rounded),
                              label: const Text('Reset Filters'),
                            ),
                          )
                        : EmptyState(
                            icon: Icons.receipt_long_outlined,
                            title: 'No Transactions',
                            subtitle:
                                'No records found for ${DateFormatter.monthYear(selectedMonth)}',
                            action: FilledButton.tonalIcon(
                              onPressed: () {
                                Navigator.of(context).pushNamed<void>(
                                  AppRouteNames.transactionForm,
                                );
                              },
                              icon: const Icon(Icons.add),
                              label: const Text('Add Transaction'),
                            ),
                          ))
                  : FadingScrollBoundary(
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        itemCount: groups.length,
                        itemBuilder: (context, groupIndex) {
                          final group = groups[groupIndex];
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TransactionDateHeader(
                                date: group.date,
                                netAmountCents: group.netAmountCents,
                              ),
                              const SizedBox(height: 4),
                              ...group.items.map((item) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8.0),
                                  child: Dismissible(
                                    key: ValueKey(item.transaction.id),
                                    direction: DismissDirection.endToStart,
                                    onUpdate: (details) {
                                      if (details.reached &&
                                          !details.previousReached) {
                                        HapticFeedback.mediumImpact();
                                      }
                                    },
                                    background: Container(
                                      alignment: Alignment.centerRight,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.error,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          Text(
                                            'Delete',
                                            style: theme.textTheme.labelLarge
                                                ?.copyWith(
                                                  color:
                                                      theme.colorScheme.onError,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                          const SizedBox(width: 8),
                                          Icon(
                                            Icons.delete_outline_rounded,
                                            color: theme.colorScheme.onError,
                                          ),
                                        ],
                                      ),
                                    ),
                                    confirmDismiss: (direction) async {
                                      return await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text(
                                            'Delete Transaction?',
                                          ),
                                          content: const Text(
                                            'Are you sure you want to delete this transaction?',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.of(
                                                context,
                                              ).pop(false),
                                              child: const Text('Cancel'),
                                            ),
                                            FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor:
                                                    theme.colorScheme.error,
                                              ),
                                              onPressed: () => Navigator.of(
                                                context,
                                              ).pop(true),
                                              child: const Text('Delete'),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                    onDismissed: (_) {
                                      notifier.deleteTransaction(
                                        item.transaction.id,
                                      );
                                    },
                                    child: TransactionTile(
                                      item: item,
                                      onTap: () {
                                        Navigator.of(context).pushNamed<void>(
                                          AppRouteNames.transactionForm,
                                          arguments: TransactionFormRouteArgs(
                                            initial: item,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(height: 6),
                            ],
                          );
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
