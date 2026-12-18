import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'models/visit.dart';
import 'screens/todays_visits_screen.dart';
import 'services/local_storage_service.dart';
import 'services/mock_sync_service.dart';
import 'state/visit_store.dart';

class _WebMemoryStorage implements VisitStorage {
  final Map<String, Visit> _items = {};

  @override
  Future<void> insertVisit(Visit visit) async => _items[visit.id] = visit;

  @override
  Future<void> updateVisit(Visit visit) async => _items[visit.id] = visit;

  @override
  Future<void> deleteVisit(String id) async => _items.remove(id);

  @override
  Future<List<Visit>> getAllVisits() async =>
      _items.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<List<Visit>> getPendingOrFailedVisits() async =>
      _items.values.where((v) => v.syncStatus != SyncStatus.synced).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  @override
  Future<void> close() async {}
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final VisitStorage storage = kIsWeb
      ? _WebMemoryStorage()
      : LocalStorageService();
  final syncService = MockSyncService();
  final store = VisitStore(storage: storage, syncService: syncService);
  store.init();

  runApp(FieldVisitTrackerApp(store: store));
}

class FieldVisitTrackerApp extends StatelessWidget {
  const FieldVisitTrackerApp({super.key, required this.store});

  final VisitStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Field Visit Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: TodaysVisitsScreen(store: store),
    );
  }
}
