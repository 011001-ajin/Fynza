import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/core/di/database_provider.dart';
import 'package:fynza/features/reports/domain/models/report_options.dart';
import 'package:fynza/features/reports/domain/repositories/financial_report_repository.dart';
import 'package:fynza/features/reports/presentation/views/report_export_view.dart';

void main() {
  testWidgets('selects report period and starts PDF sharing', (tester) async {
    final repository = _FakeFinancialReportRepository();
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          financialReportRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: ReportExportView()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Export financial report'), findsOneWidget);
    expect(find.text('Selected month'), findsOneWidget);

    await tester.tap(find.text('Range'));
    await tester.pumpAndSettle();
    expect(find.text('From'), findsOneWidget);
    expect(find.text('To'), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Quiet rose'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Quiet rose'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Create and share PDF'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Create and share PDF'));
    await tester.pumpAndSettle();

    expect(repository.callCount, 1);
    expect(repository.lastStartMonth, isNull);
    expect(repository.lastEndMonth, isNull);
    expect(repository.lastCharts, ReportChartOption.values.toSet());
    expect(repository.lastPalette, ReportColorPalette.quietRose);
  });
}

class _FakeFinancialReportRepository implements FinancialReportRepository {
  int callCount = 0;
  DateTime? lastStartMonth;
  DateTime? lastEndMonth;
  Set<ReportChartOption>? lastCharts;
  ReportColorPalette? lastPalette;

  @override
  Future<String> sharePdf({
    DateTime? startMonth,
    DateTime? endMonth,
    required Set<ReportChartOption> charts,
    required ReportColorPalette palette,
  }) async {
    callCount++;
    lastStartMonth = startMonth;
    lastEndMonth = endMonth;
    lastCharts = charts;
    lastPalette = palette;
    return 'fynza_report.pdf';
  }
}
