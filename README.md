# Field Visit Tracker

An offline-first Flutter application for field agents to log shop visits, track visit outcomes, and automatically synchronize records with a backend stub when connectivity is available.

---

## Features

- **Today's Visits Screen:** Displays all visits logged today in a timeline layout with live outcome breakdown and last-synced timestamp.
- **Add / Edit / Delete Visits:** Record visits with **Shop Name**, **Outcome** (`Order Placed`, `Follow-up Needed`, `Not Interested`, `Closed`), and **Notes**. Tap the edit icon on any card to update or delete a visit.
- **Offline-First Local Persistence:** Uses SQLite (`sqflite`) on mobile so all visits survive app restarts. (Includes an in-memory fallback when running on Web/Chrome for quick UI previewing.)
- **Sync Status Tracking:** Every visit displays a color-coded sync status badge: `Pending`, `Synced`, or `Failed`.
- **Search & Filter:** Filter today's visits by `All`, `Synced`, `Pending`, or `Failed`, and search by shop name.
- **Deterministic Mock Sync & Auto-Retry:** Simulates network latency and offline/failure states, with automatic exponential-backoff retries and retry on app restart.

---

## Technologies

- **Flutter & Dart** (Material 3)
- **sqflite** & **path** for local SQLite persistence
- **ChangeNotifier** & **ListenableBuilder** for lightweight state management

---

## Folder Structure

```text
lib/
├── main.dart                         # App entry point and storage initialization
├── models/
│   └── visit.dart                    # Visit model, VisitOutcome & SyncStatus enums
├── services/
│   ├── local_storage_service.dart    # SQLite (sqflite) CRUD operations
│   └── mock_sync_service.dart        # Deterministic mock API stub
├── state/
│   └── visit_store.dart              # State management, sync queue & auto-retry logic
└── screens/
    ├── todays_visits_screen.dart     # Today's Visits timeline, filters & sync controls
    └── add_visit_screen.dart         # Add / Edit / Delete Visit form
test/
├── visit_store_test.dart             # Unit tests for offline-first & retry logic
└── widget_test.dart                  # Widget test for Today's Visits & Add Visit flow
```

---

## Setup & Running the App

1. **Prerequisites:** Ensure Flutter SDK (`>= 3.x`) is installed and on your `PATH`.
2. **Install dependencies:**
   ```bash
   flutter pub get
   ```
3. **Run on Android / iOS (recommended for full SQLite persistence):**
   ```bash
   flutter run
   ```
4. **Run on Chrome (UI preview with in-memory storage fallback):**
   ```bash
   flutter run -d chrome
   ```

---

## Offline Storage & Synchronization Logic

1. **Local-First Writes:** When a user saves or edits a visit, it is immediately persisted to SQLite (`field_visits.db`) with `sync_status = pending` and rendered in the UI before any network request is attempted.
2. **Background Sync:** `VisitStore.syncPendingVisits()` queries all `pending` and `failed` visits from SQLite and sends them sequentially to `MockSyncService`.
3. **Failure & Automatic Retry:**
   - If a sync fails (e.g., when **Offline** mode is toggled on), the visit is updated in SQLite to `failed` with an incremented `retry_count` and `last_error`.
   - `VisitStore` schedules an automatic retry using exponential backoff (`2s`, `4s`, `8s`, `16s`, `32s`) up to `maxAutoRetries`.
   - On app restart, `VisitStore.init()` loads all persisted visits from SQLite and immediately retries any `pending` or `failed` visits from previous sessions.

---

## Running Tests

Run static analysis and the test suite:

```bash
flutter analyze
flutter test
```

---

## Future Improvements

With additional development time, the following enhancements could be added:
- **Real REST/GraphQL API Integration:** Replace `MockSyncService` with an HTTP client (`dio` or `http`) connected to a live backend.
- **Connectivity Listener:** Integrate `connectivity_plus` to automatically trigger `syncPendingVisits()` when the device regains internet access.
- **Background Sync WorkManager:** Use `workmanager` (Android) / `BGTaskScheduler` (iOS) to sync pending visits even when the app is terminated.
- **Conflict Resolution & Pagination:** Add server timestamps/versioning for multi-device edits and pagination for historical visits.
