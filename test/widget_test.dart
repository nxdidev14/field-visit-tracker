import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:field_visit_tracker/main.dart';
import 'package:field_visit_tracker/services/mock_sync_service.dart';
import 'package:field_visit_tracker/state/visit_store.dart';

import 'visit_store_test.dart';

void main() {
  testWidgets('Today\'s Visits and Add Visit flow', (tester) async {
    final storage = InMemoryVisitStorage();
    final syncService = MockSyncService(latency: Duration.zero);
    final store = VisitStore(storage: storage, syncService: syncService);
    await store.init();

    await tester.pumpWidget(FieldVisitTrackerApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text("Today's Visits"), findsOneWidget);
    expect(find.text('No visits logged today'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('Add Visit'), findsWidgets);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Shop Name'),
      'Alpha Store',
    );
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Visit'));
    await tester.pumpAndSettle();

    expect(find.text('Alpha Store'), findsOneWidget);
    expect(find.text('Synced'), findsWidgets);
  });
}
