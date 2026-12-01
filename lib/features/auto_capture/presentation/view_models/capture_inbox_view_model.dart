import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/di/database_provider.dart';
import '../../domain/models/capture_item.dart';
import '../../domain/models/raw_notification.dart';
import '../../domain/repositories/capture_repository.dart';
import '../../domain/repositories/capture_control_repository.dart';

class CaptureInboxState {
  final List<CaptureItem> pendingItems;
  final List<CaptureItem> recentlyAutoAdded;
  final bool isMasterEnabled;
  final bool isPermissionGranted;
  final bool isLoading;
  final bool isRefreshing;
  final String? errorMessage;

  const CaptureInboxState({
    this.pendingItems = const [],
    this.recentlyAutoAdded = const [],
    this.isMasterEnabled = true,
    this.isPermissionGranted = true,
    this.isLoading = false,
    this.isRefreshing = false,
    this.errorMessage,
  });

  CaptureInboxState copyWith({
    List<CaptureItem>? pendingItems,
    List<CaptureItem>? recentlyAutoAdded,
    bool? isMasterEnabled,
    bool? isPermissionGranted,
    bool? isLoading,
    bool? isRefreshing,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CaptureInboxState(
      pendingItems: pendingItems ?? this.pendingItems,
      recentlyAutoAdded: recentlyAutoAdded ?? this.recentlyAutoAdded,
      isMasterEnabled: isMasterEnabled ?? this.isMasterEnabled,
      isPermissionGranted: isPermissionGranted ?? this.isPermissionGranted,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class CaptureInboxViewModel extends StateNotifier<CaptureInboxState> {
  final CaptureRepository _repository;
  final CaptureControlRepository _controlRepository;

  StreamSubscription<List<CaptureItem>>? _pendingSub;
  StreamSubscription<List<CaptureItem>>? _autoAddedSub;
  StreamSubscription<bool>? _masterEnabledSub;

  CaptureInboxViewModel(this._repository, this._controlRepository)
    : super(
        CaptureInboxState(
          isLoading: true,
          isMasterEnabled: _controlRepository.isMasterEnabled(),
        ),
      ) {
    _init();
  }

  void _init() {
    _pendingSub = _repository.watchPendingCaptures().listen(
      (items) {
        if (!mounted) return;
        state = state.copyWith(pendingItems: items, isLoading: false);
      },
      onError: (e) {
        if (!mounted) return;
        state = state.copyWith(
          errorMessage: 'Failed to load inbox items',
          isLoading: false,
        );
      },
    );

    _autoAddedSub = _repository.watchRecentlyAutoAdded().listen((items) {
      if (!mounted) return;
      state = state.copyWith(recentlyAutoAdded: items);
    }, onError: (_) {});

    _masterEnabledSub = _controlRepository.watchMasterEnabled().listen((
      enabled,
    ) {
      if (!mounted) return;
      state = state.copyWith(isMasterEnabled: enabled);
    }, onError: (_) {});

    checkPermission();
    drain();
  }

  Future<void> checkPermission() async {
    final granted = await _controlRepository.isPermissionGranted();
    if (!mounted) return;
    state = state.copyWith(isPermissionGranted: granted);
  }

  Future<void> setMasterEnabled(bool enabled) async {
    await _controlRepository.setMasterEnabled(enabled);
    if (!mounted) return;
    state = state.copyWith(isMasterEnabled: enabled);
    if (enabled) {
      await checkPermission();
      await drain();
    }
  }

  Future<void> drain() async {
    if (state.isRefreshing) return;
    state = state.copyWith(isRefreshing: true);
    try {
      await _controlRepository.drainNow();
    } finally {
      if (mounted) {
        state = state.copyWith(isRefreshing: false);
      }
    }
  }

  Future<void> dismiss(int id) async {
    await _repository.dismissCapture(id);
  }

  Future<void> undoDismiss(int id) async {
    await _repository.undoDismiss(id);
  }

  Future<void> undoAutoAdd(int id) async {
    await _repository.undoAutoAdd(id);
  }

  Future<void> ignoreSender(String sender) async {
    await _repository.ignoreSender(sender);
  }

  Future<void> ingestManualMessage(String text) async {
    await _repository.ingest([
      RawNotification(
        key: 'manual_${DateTime.now().millisecondsSinceEpoch}',
        packageName: 'com.google.android.apps.messaging',
        title: 'MANUAL-SMS',
        text: text,
        postTime: DateTime.now().millisecondsSinceEpoch,
      ),
    ]);
  }

  Future<void> openPermissionSettings() async {
    await _controlRepository.openPermissionSettings();
  }

  @override
  void dispose() {
    _pendingSub?.cancel();
    _autoAddedSub?.cancel();
    _masterEnabledSub?.cancel();
    super.dispose();
  }
}

final captureInboxViewModelProvider =
    StateNotifierProvider.autoDispose<CaptureInboxViewModel, CaptureInboxState>(
      (ref) {
        final repo = ref.watch(captureRepositoryProvider);
        final controlRepository = ref.watch(captureControlRepositoryProvider);
        return CaptureInboxViewModel(repo, controlRepository);
      },
    );

final pendingCaptureCountProvider = StreamProvider.autoDispose<int>((ref) {
  final repo = ref.watch(captureRepositoryProvider);
  return repo.watchPendingCount();
});
