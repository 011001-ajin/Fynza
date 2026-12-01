import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/database_provider.dart';
import '../../domain/repositories/financial_report_repository.dart';
import '../../domain/models/report_options.dart';

enum ReportPeriodMode { singleMonth, monthRange, allMonths }

class ReportExportState {
  final ReportPeriodMode periodMode;
  final DateTime startMonth;
  final DateTime endMonth;
  final Set<ReportChartOption> selectedCharts;
  final ReportColorPalette palette;
  final bool isBusy;
  final String? errorMessage;
  final String? successMessage;

  const ReportExportState({
    required this.periodMode,
    required this.startMonth,
    required this.endMonth,
    required this.selectedCharts,
    required this.palette,
    this.isBusy = false,
    this.errorMessage,
    this.successMessage,
  });

  ReportExportState copyWith({
    ReportPeriodMode? periodMode,
    DateTime? startMonth,
    DateTime? endMonth,
    Set<ReportChartOption>? selectedCharts,
    ReportColorPalette? palette,
    bool? isBusy,
    String? errorMessage,
    bool clearError = false,
    String? successMessage,
    bool clearSuccess = false,
  }) {
    return ReportExportState(
      periodMode: periodMode ?? this.periodMode,
      startMonth: startMonth ?? this.startMonth,
      endMonth: endMonth ?? this.endMonth,
      selectedCharts: Set.unmodifiable(selectedCharts ?? this.selectedCharts),
      palette: palette ?? this.palette,
      isBusy: isBusy ?? this.isBusy,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess
          ? null
          : (successMessage ?? this.successMessage),
    );
  }
}

class ReportExportViewModel extends StateNotifier<ReportExportState> {
  final FinancialReportRepository _repository;

  ReportExportViewModel(this._repository) : super(_initialState());

  static ReportExportState _initialState() {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    return ReportExportState(
      periodMode: ReportPeriodMode.singleMonth,
      startMonth: currentMonth,
      endMonth: currentMonth,
      selectedCharts: const {
        ReportChartOption.incomeVsExpenses,
        ReportChartOption.expenseTrend,
        ReportChartOption.spendingByCategory,
      },
      palette: ReportColorPalette.mutedSage,
    );
  }

  void setPeriodMode(ReportPeriodMode mode) {
    state = state.copyWith(
      periodMode: mode,
      endMonth: mode == ReportPeriodMode.singleMonth
          ? state.startMonth
          : state.endMonth,
      clearError: true,
      clearSuccess: true,
    );
  }

  void setStartMonth(DateTime month) {
    final normalizedMonth = DateTime(month.year, month.month);
    state = state.copyWith(
      startMonth: normalizedMonth,
      endMonth: normalizedMonth.isAfter(state.endMonth)
          ? normalizedMonth
          : state.endMonth,
      clearError: true,
      clearSuccess: true,
    );
  }

  void setEndMonth(DateTime month) {
    final normalizedMonth = DateTime(month.year, month.month);
    if (normalizedMonth.isBefore(state.startMonth)) return;
    state = state.copyWith(
      endMonth: normalizedMonth,
      clearError: true,
      clearSuccess: true,
    );
  }

  void toggleChart(ReportChartOption chart) {
    final selectedCharts = Set<ReportChartOption>.of(state.selectedCharts);
    if (!selectedCharts.add(chart)) selectedCharts.remove(chart);
    state = state.copyWith(selectedCharts: selectedCharts);
  }

  void selectAllCharts() {
    state = state.copyWith(
      selectedCharts: Set.unmodifiable(ReportChartOption.values),
    );
  }

  void clearCharts() {
    state = state.copyWith(selectedCharts: const {});
  }

  void setPalette(ReportColorPalette palette) {
    state = state.copyWith(palette: palette);
  }

  Future<void> sharePdf() async {
    if (state.isBusy) return;

    state = state.copyWith(isBusy: true, clearError: true, clearSuccess: true);
    try {
      final allMonths = state.periodMode == ReportPeriodMode.allMonths;
      final fileName = await _repository.sharePdf(
        startMonth: allMonths ? null : state.startMonth,
        endMonth: allMonths
            ? null
            : state.periodMode == ReportPeriodMode.singleMonth
            ? state.startMonth
            : state.endMonth,
        charts: state.selectedCharts,
        palette: state.palette,
      );
      state = state.copyWith(
        isBusy: false,
        successMessage: 'PDF opened for sharing: $fileName',
      );
    } on FinancialReportNoDataException {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'There are no transactions in the selected period.',
      );
    } catch (error) {
      state = state.copyWith(
        isBusy: false,
        errorMessage: 'Could not create the PDF report: $error',
      );
    }
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearSuccess: true);
  }
}

final reportExportViewModelProvider =
    StateNotifierProvider.autoDispose<ReportExportViewModel, ReportExportState>(
      (ref) {
        return ReportExportViewModel(
          ref.watch(financialReportRepositoryProvider),
        );
      },
    );
