import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/core/services/currency_service.dart';
import 'package:fynza/features/budget/domain/models/budget.dart';
import 'package:fynza/features/budget/domain/repositories/budget_repository.dart';
import 'package:fynza/features/budget/presentation/view_models/budget_notifier.dart';
import 'package:fynza/features/budget/presentation/views/budget_screen.dart';
import 'package:fynza/features/categories/domain/models/category.dart';
import 'package:fynza/shared/models/appearance_preferences.dart';
import 'package:fynza/shared/models/budget_overview.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBudgetRepository implements BudgetRepository {
  final List<BudgetOverview> items = [];
  final _controller = StreamController<List<BudgetOverview>>.broadcast();

  void emit() => _controller.add(List.unmodifiable(items));

  Future<void> close() => _controller.close();

  @override
  Stream<List<BudgetOverview>> watchBudgetOverviews({
    required int month,
    required int year,
  }) => _controller.stream;

  @override
  Future<Budget?> getBudgetForCategory({
    required int categoryId,
    required int month,
    required int year,
  }) async => null;

  @override
  Future<int> setBudget({
    required int categoryId,
    required int amountLimitCents,
    required int month,
    required int year,
  }) async => 0;

  @override
  Future<int> deleteBudget(int id) async => 0;
}

void main() {
  testWidgets('renders budget cards in the saved grid column count', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'app_appearance_preferences': const AppearancePreferences(
        budgetGridColumns: 4,
      ).encode(),
    });
    final prefs = await SharedPreferences.getInstance();
    final repository = _FakeBudgetRepository()..items.add(_sampleOverview());
    addTearDown(repository.close);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          budgetNotifierProvider.overrideWith(
            (ref) => BudgetNotifier(repository),
          ),
        ],
        child: const MaterialApp(home: BudgetScreen()),
      ),
    );
    repository.emit();
    await tester.pumpAndSettle();

    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 4);
    expect(find.text('Dining'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders budget cards in the saved list layout', (tester) async {
    SharedPreferences.setMockInitialValues({
      'app_appearance_preferences': const AppearancePreferences(
        budgetViewMode: ScreenViewMode.list,
      ).encode(),
    });
    final prefs = await SharedPreferences.getInstance();
    final repository = _FakeBudgetRepository()..items.add(_sampleOverview());
    addTearDown(repository.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          budgetNotifierProvider.overrideWith(
            (ref) => BudgetNotifier(repository),
          ),
        ],
        child: const MaterialApp(home: BudgetScreen()),
      ),
    );
    repository.emit();
    await tester.pumpAndSettle();

    expect(find.byType(GridView), findsNothing);
    expect(find.byType(ListView), findsOneWidget);
    expect(find.text('Dining'), findsOneWidget);
    expect(find.textContaining('Spent'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

BudgetOverview _sampleOverview() {
  const category = Category(
    id: 1,
    name: 'Dining',
    icon: 'restaurant',
    color: 0xFFE65100,
    isIncome: false,
  );
  const budget = Budget(
    id: 1,
    categoryId: 1,
    month: 1,
    year: 2026,
    amountLimit: 10000,
  );
  return const BudgetOverview(
    budget: budget,
    category: category,
    spentCents: 4500,
  );
}
