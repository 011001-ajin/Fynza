import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fynza/core/services/currency_service.dart'
    show sharedPreferencesProvider;
import 'package:fynza/shared/models/category.dart';
import 'package:fynza/shared/widgets/category_picker_sheet.dart';

void main() {
  testWidgets(
    'CategoryPickerSheet shrinks grid above soft keyboard without overflow',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(390, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final categories = List.generate(
        18,
        (index) => Category(
          id: index + 1,
          name: 'Category ${index + 1}',
          icon: 'restaurant',
          color: 0xFFE65100,
          isIncome: false,
        ),
      );

      int? selectedId;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 720),
                viewInsets: EdgeInsets.only(bottom: 340),
              ),
              child: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () async {
                      selectedId = await showCategoryPickerSheet(
                        context: context,
                        categories: categories,
                      );
                    },
                    child: const Text('Open sheet'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open sheet'));
      await tester.pumpAndSettle();

      final searchField = find.byKey(const Key('category_picker_search_field'));
      expect(searchField, findsOneWidget);
      final searchRect = tester.getRect(searchField);
      // Search bar and sheet content remain above the 340px keyboard inset (720 - 340 = 380).
      expect(searchRect.bottom, lessThanOrEqualTo(380));

      await tester.enterText(searchField, 'Category 14');
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(GridView),
          matching: find.text('Category 14'),
        ),
      );
      await tester.pumpAndSettle();

      expect(selectedId, 14);
    },
  );
}
