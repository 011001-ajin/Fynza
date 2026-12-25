import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/features/categories/presentation/views/category_form_screen.dart';
import 'package:fynza/shared/models/category.dart';
import 'package:fynza/shared/models/appearance_preferences.dart';
import 'package:fynza/shared/widgets/category_icon.dart';
import 'package:fynza/shared/widgets/fluid_segmented_control.dart';

void main() {
  group('CategoryFormScreen Widget Tests', () {
    testWidgets('renders a custom emoji as the category icon', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: CategoryIcon(
              iconKey: 'custom:🌱',
              colorValue: 0xFF238244,
              shape: CategoryIconShape.diamond,
            ),
          ),
        ),
      );

      expect(find.text('🌱'), findsOneWidget);
    });

    testWidgets('renders the selected diamond icon background', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: CategoryIcon(
              iconKey: 'restaurant',
              colorValue: 0xFF238244,
              shape: CategoryIconShape.diamond,
            ),
          ),
        ),
      );

      final clipper = tester.widget<ClipPath>(find.byType(ClipPath)).clipper!;
      final diamond = clipper.getClip(const Size(40, 40));
      expect(diamond.contains(const Offset(1, 1)), isFalse);
      expect(diamond.contains(const Offset(20, 20)), isTrue);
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

    testWidgets('icon picker backgrounds use the selected icon shape', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: CategoryFormScreen(iconShape: CategoryIconShape.hexagon),
        ),
      );

      final optionSurface = find.byKey(
        const ValueKey('category-icon-option-hexagon-restaurant'),
      );
      final clipper = tester.widget<ClipPath>(optionSurface).clipper!;
      final iconShapePath = clipper.getClip(const Size(48, 48));
      expect(iconShapePath.contains(const Offset(1, 1)), isFalse);
      expect(iconShapePath.contains(const Offset(24, 24)), isTrue);
      expect(tester.getSize(optionSurface), const Size(48, 48));
      final materialSurface = tester.widget<Material>(
        find.descendant(of: optionSurface, matching: find.byType(Material)),
      );
      final formContext = tester.element(find.byType(CategoryFormScreen));
      expect(
        materialSurface.color,
        Theme.of(formContext).colorScheme.primaryContainer,
      );
    });

    testWidgets('custom category color replaces the final preset option', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: CategoryFormScreen()));

      expect(find.byTooltip('Color option 24'), findsNothing);
      expect(find.byTooltip('Custom color'), findsOneWidget);
    });

    testWidgets('custom color picker applies its selected color', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: CategoryFormScreen()));

      await tester.tap(find.byKey(const Key('custom_category_color_button')));
      await tester.pumpAndSettle();
      expect(find.text('Custom category color'), findsOneWidget);

      final hueSlider = find.byKey(const Key('custom_category_hue_slider'));
      await tester.drag(hueSlider, const Offset(100, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('apply_custom_category_color')));
      await tester.pumpAndSettle();

      final customColorButton = tester.widget<IconButton>(
        find.byKey(const Key('custom_category_color_button')),
      );
      final selectedColor = customColorButton.style!.backgroundColor!.resolve(
        {},
      );
      expect(selectedColor, isNotNull);
      expect(
        CategoryIcon.availableColors
            .take(CategoryIcon.availableColors.length - 1)
            .map(Color.new),
        isNot(contains(selectedColor)),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('custom_category_color_button')),
          matching: find.byIcon(Icons.check_rounded),
        ),
        findsOneWidget,
      );
    });

    testWidgets('horizontal swipe toggles expense and income', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: CategoryFormScreen()));

      var selector = tester.widget<FluidSegmentedControl<bool>>(
        find.byType(FluidSegmentedControl<bool>),
      );
      expect(selector.selectedItem, isFalse);

      await tester.fling(
        find.byType(FluidSegmentedControl<bool>),
        const Offset(-180, 0),
        900,
      );
      await tester.pumpAndSettle();

      selector = tester.widget<FluidSegmentedControl<bool>>(
        find.byType(FluidSegmentedControl<bool>),
      );
      expect(selector.selectedItem, isTrue);

      await tester.fling(
        find.byType(FluidSegmentedControl<bool>),
        const Offset(180, 0),
        900,
      );
      await tester.pumpAndSettle();

      selector = tester.widget<FluidSegmentedControl<bool>>(
        find.byType(FluidSegmentedControl<bool>),
      );
      expect(selector.selectedItem, isFalse);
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
