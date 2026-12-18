import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/visit.dart';
import '../services/local_storage_service.dart';
import '../services/mock_sync_service.dart';

class VisitStore extends ChangeNotifier {
  VisitStore({
    required VisitStorage storage,
    required SyncService syncService,
    this.baseRetryDelay = const Duration(seconds: 2),
    this.maxAutoRetries = 5,
  })  : _storage = storage,
        _syncService = syncService;

  final VisitStorage _storage;
  final SyncService _syncService;
  final Duration baseRetryDelay;
  final int maxAutoRetries;

  List<Visit> _visits = [];
  bool _isLoading = false;
  bool _isSyncing = false;
  DateTime? _lastSyncedAt;
  Timer? _retryTimer;

  List<Visit> get allVisits => List.unmodifiable(_visits);
  List<Visit> get todaysVisits =>
      _visits.where((v) => v.isToday).toList(growable: false);
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  bool get isOffline => _syncService.isOffline;

  int get pendingOrFailedCount => _visits
      .where((v) => v.syncStatus != SyncStatus.synced)
      .length;

  /// Loads persisted visits from SQLite and immediately retries any
  /// pending or failed visits from previous sessions.
  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    _visits = await _storage.getAllVisits();
    _isLoading = false;
    notifyListeners();

    await syncPendingVisits();
  }

  /// Saves the visit locally first, updates the UI, then attempts sync.
  Future<void> addVisit({
    required String shopName,
    required VisitOutcome outcome,
    required String note,
  }) async {
    final now = DateTime.now();
    final visit = Visit(
      id: '${now.microsecondsSinceEpoch}',
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim(),
      createdAt: now,
      syncStatus: SyncStatus.pending,
    );

    // 1. Persist locally before any sync request is attempted.
    await _storage.insertVisit(visit);
    _visits = [visit, ..._visits];
    notifyListeners();

    // 2. Attempt background sync.
    unawaited(syncPendingVisits());
  }

  Future<void> updateVisit({
    required Visit visit,
    required String shopName,
    required VisitOutcome outcome,
    required String note,
  }) async {
    final updated = visit.copyWith(
      shopName: shopName.trim(),
      outcome: outcome,
      note: note.trim(),
      syncStatus: SyncStatus.pending,
      clearError: true,
    );

    await _storage.updateVisit(updated);
    _replaceVisitInMemory(updated);
    notifyListeners();

    unawaited(syncPendingVisits());
  }

  Future<void> deleteVisit(String id) async {
    await _storage.deleteVisit(id);
    _visits = _visits.where((v) => v.id != id).toList();
    notifyListeners();
  }

  void setOffline(bool offline) {
    _syncService.isOffline = offline;
    notifyListeners();

    if (!offline) {
      unawaited(syncPendingVisits());
    }
  }

  Future<void> syncPendingVisits() async {
    if (_isSyncing) return;
    _retryTimer?.cancel();
    _retryTimer = null;

    final toSync = await _storage.getPendingOrFailedVisits();
    if (toSync.isEmpty) return;

    _isSyncing = true;
    notifyListeners();

    var anyFailed = false;
    var maxRetryCountSeen = 0;

    for (final visit in toSync) {
      try {
        await _syncService.syncVisit(visit);
        final synced = visit.copyWith(
          syncStatus: SyncStatus.synced,
          clearError: true,
        );
        await _storage.updateVisit(synced);
        _replaceVisitInMemory(synced);
        _lastSyncedAt = DateTime.now();
      } catch (e) {
        anyFailed = true;
        final nextRetry = visit.retryCount + 1;
        if (nextRetry > maxRetryCountSeen) {
          maxRetryCountSeen = nextRetry;
        }
        final failed = visit.copyWith(
          syncStatus: SyncStatus.failed,
          retryCount: nextRetry,
          lastError: e.toString(),
        );
        await _storage.updateVisit(failed);
        _replaceVisitInMemory(failed);
      }
      notifyListeners();
    }

    _isSyncing = false;
    notifyListeners();

    if (anyFailed && maxRetryCountSeen <= maxAutoRetries) {
      _scheduleRetry(maxRetryCountSeen);
    }
  }

  void _scheduleRetry(int retryAttempt) {
    _retryTimer?.cancel();
    final multiplier = 1 << (retryAttempt - 1).clamp(0, 4);
    final delay = baseRetryDelay * multiplier;
    _retryTimer = Timer(delay, () {
      unawaited(syncPendingVisits());
    });
  }

  void _replaceVisitInMemory(Visit updated) {
    final index = _visits.indexWhere((v) => v.id == updated.id);
    if (index != -1) {
      _visits[index] = updated;
    }
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }
}
