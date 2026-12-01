import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynza/core/di/database_provider.dart';
import 'package:fynza/core/services/currency_service.dart';
import 'package:fynza/data/db/app_database.dart';
import 'package:fynza/features/auto_capture/domain/models/capture_item.dart';
import 'package:fynza/features/auto_capture/domain/models/capture_status.dart';
import 'package:fynza/features/auto_capture/domain/models/raw_notification.dart';
import 'package:fynza/features/auto_capture/domain/repositories/capture_control_repository.dart';
import 'package:fynza/features/auto_capture/domain/repositories/capture_repository.dart';
import 'package:fynza/features/auto_capture/presentation/views/capture_inbox_view.dart';
import 'package:fynza/features/navigation/app_route_factory.dart';
import 'package:fynza/shared/models/transaction_type.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _WidgetFakeCaptureRepository implements CaptureRepository {
  final _pendingController = StreamController<List<CaptureItem>>.broadcast();
  final _autoAddedController = StreamController<List<CaptureItem>>.broadcast();

  final CaptureItem pendingItem = CaptureItem(
    id: 1,
    amountCents: 25000,
    type: TransactionType.expense,
    counterparty: 'Swiggy',
    accountLast4: '1234',
    reference: 'REF123456789012',
    occurredAt: DateTime(2026, 11, 20),
    capturedAt: DateTime(2026, 11, 20),
    sourcePackage: 'com.google.android.apps.messaging',
    sender: 'VM-HDFCBK',
    dedupeKey: 'k1',
    status: CaptureStatus.pending,
    duplicateCount: 1,
  );

  final CaptureItem autoAddedItem = CaptureItem(
    id: 2,
    amountCents: 15000,
    type: TransactionType.expense,
    counterparty: 'Uber',
    occurredAt: DateTime(2026, 11, 20),
    capturedAt: DateTime(2026, 11, 20),
    sourcePackage: 'com.google.android.apps.messaging',
    sender: 'VM-ICICIB',
    dedupeKey: 'k2',
    status: CaptureStatus.confirmed,
    transactionId: 10,
  );

  int? dismissedId;
  int? undoneAutoAddId;

  @override
  Stream<List<CaptureItem>> watchPendingCaptures() async* {
    yield [pendingItem];
    yield* _pendingController.stream;
  }

  @override
  Stream<int> watchPendingCount() => Stream.value(1);

  @override
  Stream<List<CaptureItem>> watchRecentlyAutoAdded({int limit = 10}) async* {
    yield [autoAddedItem];
    yield* _autoAddedController.stream;
  }

  @override
  Future<void> dismissCapture(int captureId) async {
    dismissedId = captureId;
  }

  @override
  Future<void> undoAutoAdd(int id) async {
    undoneAutoAddId = id;
  }

  @override
  Future<void> confirmCapture(
    int captureId, {
    required int categoryId,
    String? note,
    DateTime? date,
    int? amountCents,
    TransactionType? type,
  }) async {}

  @override
  Future<void> deleteAllCapturedData() async {}

  @override
  Future<int?> getSuggestedCategory(String counterparty) async => null;

  @override
  Future<void> ignoreSender(String sender) async {}

  @override
  Future<void> ingest(List<RawNotification> notifications) async {}

  @override
  Future<void> purgeOldCaptures({
    Duration retentionPeriod = const Duration(days: 90),
  }) async {}

  @override
  Future<void> undoDismiss(int id) async {}

  void dispose() {
    _pendingController.close();
    _autoAddedController.close();
  }
}

class _WidgetFakeControlRepository implements CaptureControlRepository {
  bool enabled = false;
  bool granted = false;
  int openSettingsCalls = 0;
  int drainCalls = 0;
  final _enabledController = StreamController<bool>.broadcast();

  @override
  CaptureMode getMode() => CaptureMode.reviewFirst;

  @override
  Future<void> setMode(CaptureMode mode) async {}

  @override
  bool isMasterEnabled() => enabled;

  @override
  Stream<bool> watchMasterEnabled() async* {
    yield enabled;
    yield* _enabledController.stream;
  }

  @override
  Future<void> setMasterEnabled(bool value) async {
    enabled = value;
    _enabledController.add(value);
  }

  @override
  List<String> getIgnoredSenders() => const [];

  @override
  Future<void> removeIgnoredSender(String sender) async {}

  @override
  Future<bool> isPermissionGranted() async => granted;

  @override
  Future<bool> openPermissionSettings() async {
    openSettingsCalls++;
    return true;
  }

  @override
  Future<void> drainNow() async {
    drainCalls++;
  }

  void dispose() {
    _enabledController.close();
  }
}

void main() {
  testWidgets(
    'CaptureInboxView buttons enable auto-capture, refresh permission on resume, dismiss, and undo auto-add',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = _WidgetFakeCaptureRepository();
      final controlRepo = _WidgetFakeControlRepository();
      addTearDown(() {
        repo.dispose();
        controlRepo.dispose();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            captureRepositoryProvider.overrideWithValue(repo),
            captureControlRepositoryProvider.overrideWithValue(controlRepo),
          ],
          child: const MaterialApp(home: CaptureInboxView()),
        ),
      );
      await tester.pumpAndSettle();

      // Master switch is OFF -> Enable banner shown
      expect(find.text('Auto-Capture is Turned Off'), findsOneWidget);
      await tester.tap(find.text('Enable'));
      await tester.pumpAndSettle();
      expect(controlRepo.enabled, isTrue);

      // Permission is NOT granted -> Permission banner shown
      expect(find.text('Notification Access Needed'), findsOneWidget);
      await tester.tap(find.text('Fix'));
      await tester.pumpAndSettle();
      expect(controlRepo.openSettingsCalls, 1);

      // Simulate granting permission in Android settings and returning to app
      controlRepo.granted = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Notification Access Needed'), findsNothing);

      // Dismiss pending item
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(repo.dismissedId, 1);

      // Undo auto-added item
      await tester.ensureVisible(find.text('Undo'));
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(repo.undoneAutoAddId, 2);
    },
  );

  testWidgets(
    'CaptureInboxView Add button opens TransactionFormScreen and confirms capture into database',
    (tester) async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      SharedPreferences.setMockInitialValues({
        'auto_capture_master_enabled': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final testDb = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(testDb.close);

      await testDb.captureDao.insertCapture(
        CapturedTransactionsCompanion.insert(
          amountCents: 35000,
          type: TransactionType.expense,
          counterparty: const Value('Swiggy'),
          accountLast4: const Value('1234'),
          reference: const Value('REF99887766'),
          occurredAt: DateTime(2026, 11, 20),
          capturedAt: DateTime(2026, 11, 20),
          sourcePackage: 'com.google.android.apps.messaging',
          sender: 'VM-HDFCBK',
          dedupeKey: 'add_btn_test_1',
          status: CaptureStatus.pending,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(testDb),
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: const MaterialApp(
            onGenerateRoute: AppRouteFactory.onGenerateRoute,
            home: CaptureInboxView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Swiggy'), findsOneWidget);

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      // TransactionFormScreen opened with prefilled details
      expect(find.text('New transaction'), findsOneWidget);
      expect(find.text('350.00'), findsOneWidget);

      // Select a category and save
      await tester.tap(find.text('Bills & Utilities'));
      await tester.pumpAndSettle();

      final submitButton = find.text('Add transaction');
      await tester.ensureVisible(submitButton);
      await tester.pumpAndSettle();
      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      // Back on CaptureInboxView; pending capture is confirmed and transaction saved
      expect(find.text('Capture Inbox'), findsOneWidget);
      expect(find.text('Pending Review (1)'), findsNothing);
      final txs = await testDb.select(testDb.transactions).get();
      expect(txs, hasLength(1));
      expect(txs.single.amount, 35000);
      expect(txs.single.note, 'Swiggy');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}
