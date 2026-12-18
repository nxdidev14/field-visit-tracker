import 'package:flutter_test/flutter_test.dart';

import 'package:field_visit_tracker/models/visit.dart';
import 'package:field_visit_tracker/services/local_storage_service.dart';
import 'package:field_visit_tracker/services/mock_sync_service.dart';
import 'package:field_visit_tracker/state/visit_store.dart';

class InMemoryVisitStorage implements VisitStorage {
  final Map<String, Visit> _items = {};

  @override
  Future<void> insertVisit(Visit visit) async {
    _items[visit.id] = visit;
  }

  @override
  Future<void> updateVisit(Visit visit) async {
    _items[visit.id] = visit;
  }

  @override
  Future<void> deleteVisit(String id) async {
    _items.remove(id);
  }

  @override
  Future<List<Visit>> getAllVisits() async {
    final list = _items.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<List<Visit>> getPendingOrFailedVisits() async {
    final list = _items.values
        .where((v) => v.syncStatus != SyncStatus.synced)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  @override
  Future<void> close() async {}
}

void main() {
  group('VisitStore offline-first & retry behavior', () {
    test('saves visit locally as pending before sync completes', () async {
      final storage = InMemoryVisitStorage();
      final syncService = MockSyncService(
        latency: const Duration(milliseconds: 50),
      );
      final store = VisitStore(storage: storage, syncService: syncService);

      await store.addVisit(
        shopName: 'Sunrise Mart',
        outcome: VisitOutcome.orderPlaced,
        note: 'Ordered 10 cases',
      );

      // Immediately after addVisit returns, it is persisted locally as pending.
      final persisted = await storage.getAllVisits();
      expect(persisted.length, 1);
      expect(persisted.first.shopName, 'Sunrise Mart');
      expect(persisted.first.syncStatus, SyncStatus.pending);

      // After sync completes, it transitions to synced.
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(store.todaysVisits.first.syncStatus, SyncStatus.synced);
    });

    test('retries failed syncs automatically and succeeds', () async {
      final storage = InMemoryVisitStorage();
      // First attempt fails, second attempt succeeds.
      final syncService = MockSyncService(
        latency: Duration.zero,
        scriptedOutcomes: [false, true],
      );
      final store = VisitStore(
        storage: storage,
        syncService: syncService,
        baseRetryDelay: const Duration(milliseconds: 30),
      );

      await store.addVisit(
        shopName: 'Corner Grocer',
        outcome: VisitOutcome.followUpNeeded,
        note: 'Owner was busy',
      );

      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(store.todaysVisits.first.syncStatus, SyncStatus.failed);
      expect(store.todaysVisits.first.retryCount, 1);

      // Wait for automatic retry timer to fire.
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(store.todaysVisits.first.syncStatus, SyncStatus.synced);
    });

    test('retries pending and failed visits on app restart (init)', () async {
      final storage = InMemoryVisitStorage();
      await storage.insertVisit(
        Visit(
          id: 'v1',
          shopName: 'Metro Pharmacy',
          outcome: VisitOutcome.closed,
          note: 'Closed for lunch',
          createdAt: DateTime.now(),
          syncStatus: SyncStatus.failed,
          retryCount: 2,
          lastError: 'Offline',
        ),
      );

      final syncService = MockSyncService(latency: Duration.zero);
      final store = VisitStore(storage: storage, syncService: syncService);

      await store.init();

      expect(store.todaysVisits.length, 1);
      expect(store.todaysVisits.first.syncStatus, SyncStatus.synced);
    });
  });
}
