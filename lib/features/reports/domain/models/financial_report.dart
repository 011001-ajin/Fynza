import '../../../../shared/models/budget_overview.dart';
import '../../../../shared/models/transaction_type.dart';
import '../../../../shared/models/transaction_with_category.dart';

class FinancialReport {
  final DateTime startMonth;
  final DateTime endMonth;
  final List<FinancialReportMonth> months;

  const FinancialReport({
    required this.startMonth,
    required this.endMonth,
    required this.months,
  });

  int get totalIncomeCents =>
      months.fold(0, (total, month) => total + month.incomeCents);

  int get totalExpenseCents =>
      months.fold(0, (total, month) => total + month.expenseCents);

  int get netBalanceCents => totalIncomeCents - totalExpenseCents;

  factory FinancialReport.fromTransactions({
    required List<TransactionWithCategory> transactions,
    required DateTime startMonth,
    required DateTime endMonth,
    Map<int, List<BudgetOverview>> budgetsByMonth = const {},
  }) {
    final normalizedStart = DateTime(startMonth.year, startMonth.month);
    final normalizedEnd = DateTime(endMonth.year, endMonth.month);
    if (normalizedStart.isAfter(normalizedEnd)) {
      throw ArgumentError(
        'The report start month must not follow the end month.',
      );
    }

    final transactionsByMonth = <int, List<TransactionWithCategory>>{};
    for (final item in transactions) {
      final date = item.transaction.date;
      final monthKey = date.year * 12 + date.month;
      transactionsByMonth.putIfAbsent(monthKey, () => []).add(item);
    }

    final months = <FinancialReportMonth>[];
    var month = normalizedStart;
    while (!month.isAfter(normalizedEnd)) {
      final monthKey = month.year * 12 + month.month;
      months.add(
        FinancialReportMonth.fromTransactions(
          month: month,
          transactions: transactionsByMonth[monthKey] ?? const [],
          budgets: budgetsByMonth[monthKey] ?? const [],
        ),
      );
      month = DateTime(month.year, month.month + 1);
    }

    return FinancialReport(
      startMonth: normalizedStart,
      endMonth: normalizedEnd,
      months: List.unmodifiable(months),
    );
  }
}

class FinancialReportMonth {
  final DateTime month;
  final List<TransactionWithCategory> transactions;
  final int incomeCents;
  final int expenseCents;
  final List<FinancialReportCategory> expenseCategories;
  final List<FinancialReportDay> dailySpending;
  final List<int> weekdayAverageExpenseCents;
  final List<FinancialReportBudget> budgets;

  const FinancialReportMonth({
    required this.month,
    required this.transactions,
    required this.incomeCents,
    required this.expenseCents,
    required this.expenseCategories,
    required this.dailySpending,
    required this.weekdayAverageExpenseCents,
    required this.budgets,
  });

  int get netBalanceCents => incomeCents - expenseCents;

  factory FinancialReportMonth.fromTransactions({
    required DateTime month,
    required List<TransactionWithCategory> transactions,
    required List<BudgetOverview> budgets,
  }) {
    var incomeCents = 0;
    var expenseCents = 0;
    final categoryAmounts = <int, FinancialReportCategory>{};
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final dailyExpenses = List<int>.filled(daysInMonth, 0);
    final dailyTransactionCounts = List<int>.filled(daysInMonth, 0);
    final weekdayExpenses = List<int>.filled(7, 0);
    final weekdayCounts = List<int>.filled(7, 0);

    for (var day = 1; day <= daysInMonth; day++) {
      weekdayCounts[DateTime(month.year, month.month, day).weekday - 1]++;
    }

    for (final item in transactions) {
      final transaction = item.transaction;
      final date = transaction.date;
      if (transaction.type == TransactionType.income) {
        incomeCents += transaction.amount;
        continue;
      }

      dailyTransactionCounts[date.day - 1]++;
      expenseCents += transaction.amount;
      dailyExpenses[date.day - 1] += transaction.amount;
      weekdayExpenses[date.weekday - 1] += transaction.amount;
      final existing = categoryAmounts[transaction.categoryId];
      categoryAmounts[transaction.categoryId] = FinancialReportCategory(
        categoryId: transaction.categoryId,
        name: item.category.name,
        colorValue: item.category.color,
        amountCents: (existing?.amountCents ?? 0) + transaction.amount,
      );
    }

    final sortedTransactions = List<TransactionWithCategory>.of(transactions)
      ..sort((a, b) => b.transaction.date.compareTo(a.transaction.date));
    final expenseCategories = categoryAmounts.values.toList()
      ..sort((a, b) => b.amountCents.compareTo(a.amountCents));
    final dailySpending = List<FinancialReportDay>.generate(
      daysInMonth,
      (index) => FinancialReportDay(
        date: DateTime(month.year, month.month, index + 1),
        expenseCents: dailyExpenses[index],
        transactionCount: dailyTransactionCounts[index],
      ),
    );
    final weekdayAverageExpenseCents = List<int>.generate(
      7,
      (index) => weekdayCounts[index] == 0
          ? 0
          : weekdayExpenses[index] ~/ weekdayCounts[index],
    );
    final sortedBudgets =
        budgets
            .map(
              (item) => FinancialReportBudget(
                categoryId: item.category.id,
                categoryName: item.category.name,
                colorValue: item.category.color,
                limitCents: item.budget.amountLimit,
                spentCents: item.spentCents,
              ),
            )
            .toList()
          ..sort((a, b) => a.categoryName.compareTo(b.categoryName));

    return FinancialReportMonth(
      month: DateTime(month.year, month.month),
      transactions: List.unmodifiable(sortedTransactions),
      incomeCents: incomeCents,
      expenseCents: expenseCents,
      expenseCategories: List.unmodifiable(expenseCategories),
      dailySpending: List.unmodifiable(dailySpending),
      weekdayAverageExpenseCents: List.unmodifiable(weekdayAverageExpenseCents),
      budgets: List.unmodifiable(sortedBudgets),
    );
  }
}

class FinancialReportDay {
  final DateTime date;
  final int expenseCents;
  final int transactionCount;

  const FinancialReportDay({
    required this.date,
    required this.expenseCents,
    required this.transactionCount,
  });
}

class FinancialReportBudget {
  final int categoryId;
  final String categoryName;
  final int colorValue;
  final int limitCents;
  final int spentCents;

  const FinancialReportBudget({
    required this.categoryId,
    required this.categoryName,
    required this.colorValue,
    required this.limitCents,
    required this.spentCents,
  });
}

class FinancialReportCategory {
  final int categoryId;
  final String name;
  final int colorValue;
  final int amountCents;

  const FinancialReportCategory({
    required this.categoryId,
    required this.name,
    required this.colorValue,
    required this.amountCents,
  });
}
