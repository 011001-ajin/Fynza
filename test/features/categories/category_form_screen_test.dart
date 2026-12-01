import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/features/categories/presentation/views/category_form_screen.dart';
import 'package:fynza/shared/models/category.dart';
import 'package:fynza/shared/widgets/category_icon.dart';

void main() {
  group('CategoryFormScreen Widget Tests', () {
    testWidgets('renders a custom emoji as the category icon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CategoryIcon(iconKey: 'custom:🌱', colorValue: 0xFF238244),
        ),
      );

      expect(find.text('🌱'), findsOneWidget);
    });

    testWidgets('renders all category form elements', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: CategoryFormScreen()));

      await tester.pumpAndSettle();

      expect(find.text('New category'), findsOneWidget);
      expect(find.text('Expense'), findsOneWidget);
      expect(find.text('Income'), findsOneWidget);
      expect(find.text('Category Name'), findsOneWidget);
      expect(find.text('Select Icon'), findsOneWidget);
      expect(find.text('Select Color'), findsOneWidget);
      expect(find.text('Save category'), findsOneWidget);
    });

    testWidgets('entering name and tapping save pops result', (tester) async {
      CategoryFormData? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<CategoryFormData>(
                    MaterialPageRoute(
                      builder: (_) => const CategoryFormScreen(),
                    ),
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField), 'Subscriptions');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save category'));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.name, 'Subscriptions');
      expect(result!.isIncome, isFalse);
    });

    testWidgets('allows saving a custom emoji as the category icon', (
      tester,
    ) async {
      CategoryFormData? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await Navigator.of(context).push<CategoryFormData>(
                  MaterialPageRoute(builder: (_) => const CategoryFormScreen()),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('custom_category_icon_option')),
      );
      await tester.tap(find.byKey(const Key('custom_category_icon_option')));
      await tester.pumpAndSettle();

      final customIconField = find.byKey(
        const Key('category_custom_icon_field'),
      );
      expect(customIconField, findsOneWidget);
      await tester.enterText(customIconField, '🌱');
      expect(find.text('🌱'), findsWidgets);
      await tester.enterText(find.byType(TextFormField).first, 'Plants');

      await tester.ensureVisible(find.text('Save category'));
      await tester.tap(find.text('Save category'));
      await tester.pumpAndSettle();

      expect(result?.icon, 'custom:🌱');
    });

    testWidgets('loads and preserves a custom icon when editing', (
      tester,
    ) async {
      const category = Category(
        id: 8,
        name: 'Plants',
        icon: 'custom:🌱',
        color: 0xFF238244,
        isIncome: false,
      );
      CategoryFormData? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await Navigator.of(context).push<CategoryFormData>(
                  MaterialPageRoute(
                    builder: (_) =>
                        const CategoryFormScreen(initialCategory: category),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Edit category'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const Key('category_custom_icon_field')),
            )
            .controller!
            .text,
        '🌱',
      );
      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();

      expect(result?.icon, 'custom:🌱');
    });
  });
}
