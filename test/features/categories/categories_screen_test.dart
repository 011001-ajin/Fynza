import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/core/di/database_provider.dart';
import 'package:fynza/core/services/currency_service.dart';
import 'package:fynza/core/theme/app_theme.dart';
import 'package:fynza/features/categories/domain/repositories/category_repository.dart';
import 'package:fynza/features/categories/presentation/views/categories_screen.dart';
import 'package:fynza/features/categories/presentation/views/category_form_screen.dart';
import 'package:fynza/shared/models/appearance_preferences.dart';
import 'package:fynza/shared/models/category.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCategoryRepository implements CategoryRepository {
  final List<Category> categories;
  final List<Category> updated = [];

  _FakeCategoryRepository(this.categories);

  @override
  Stream<List<Category>> watchAllCategories() => Stream.value(categories);

  @override
  Stream<List<Category>> watchCategoriesByType({required bool isIncome}) =>
      Stream.value(
        categories.where((category) => category.isIncome == isIncome).toList(),
      );

  @override
  Future<List<Category>> getAllCategories() async => categories;

  @override
  Future<Category?> getCategoryById(int id) async {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  @override
  Future<int> addCategory({
    required String name,
    required String icon,
    required int color,
    required bool isIncome,
  }) async => throw UnimplementedError();

  @override
  Future<bool> updateCategory(Category category) async {
    updated.add(category);
    return true;
  }

  @override
  Future<int> deleteCategory(int id) async => throw UnimplementedError();
}

void main() {
  testWidgets(
    'shows categories in a square grid and keeps the new form route',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'app_appearance_preferences': const AppearancePreferences(
          categoryIconShape: CategoryIconShape.hexagon,
        ).encode(),
      });
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repository = _FakeCategoryRepository([
        const Category(
          id: 1,
          name: 'Groceries',
          icon: 'shopping_cart',
          color: 0xFFE65100,
          isIncome: false,
        ),
        const Category(
          id: 2,
          name: 'Salary',
          icon: 'payments',
          color: 0xFF2E7D32,
          isIncome: true,
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            categoryRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(home: CategoriesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Groceries'), findsOneWidget);
      expect(find.text('Salary'), findsNothing);
      expect(
        tester
            .widget<Icon>(
              find.descendant(
                of: find.byTooltip('Delete Groceries'),
                matching: find.byIcon(Icons.delete_outline_rounded),
              ),
            )
            .color,
        AppTheme.expenseAmountColor(Brightness.light),
      );
      final grid = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 3);
      expect(delegate.childAspectRatio, 1);

      await tester.tap(find.text('Groceries'));
      await tester.pumpAndSettle();
      expect(find.text('Edit category'), findsOneWidget);
      final categoryForm = tester.widget<CategoryFormScreen>(
        find.byType(CategoryFormScreen),
      );
      expect(categoryForm.iconShape, CategoryIconShape.hexagon);
      final iconOptionClip = tester.widget<ClipPath>(
        find.byKey(const ValueKey('category-icon-option-hexagon-restaurant')),
      );
      final iconOptionPath = iconOptionClip.clipper!.getClip(
        const Size(48, 48),
      );
      expect(iconOptionPath.contains(const Offset(1, 1)), isFalse);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        'Groceries',
      );
      await tester.enterText(find.byType(TextFormField), 'Food');
      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(repository.updated.single.name, 'Food');

      await tester.tap(find.byTooltip('Add Category'));
      await tester.pumpAndSettle();
      expect(find.text('New category'), findsOneWidget);
    },
  );

  testWidgets('uses the saved list layout for categories', (tester) async {
    SharedPreferences.setMockInitialValues({
      'app_appearance_preferences': const AppearancePreferences(
        categoryViewMode: ScreenViewMode.list,
      ).encode(),
    });
    final prefs = await SharedPreferences.getInstance();
    final repository = _FakeCategoryRepository([
      const Category(
        id: 1,
        name: 'Groceries',
        icon: 'shopping_cart',
        color: 0xFFE65100,
        isIncome: false,
      ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          categoryRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: CategoriesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Groceries'), findsOneWidget);
    expect(find.byType(ListView), findsOneWidget);
    expect(find.byType(GridView), findsNothing);
  });

  testWidgets('renders 4-column category grid on standard phone widths', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'app_appearance_preferences': const AppearancePreferences(
        categoryViewMode: ScreenViewMode.grid,
        categoryGridColumns: 4,
      ).encode(),
    });
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repository = _FakeCategoryRepository([
      for (var index = 0; index < 5; index++)
        Category(
          id: index + 1,
          name: 'Category ${index + 1}',
          icon: 'shopping_cart',
          color: 0xFFE65100,
          isIncome: false,
        ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          categoryRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(home: CategoriesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 4);
    expect(find.text('Category 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
