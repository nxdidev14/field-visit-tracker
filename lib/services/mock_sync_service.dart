import '../models/visit.dart';

class SyncException implements Exception {
  const SyncException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class SyncService {
  bool get isOffline;
  set isOffline(bool value);
  Future<void> syncVisit(Visit visit);
}

/// Deterministic mock API endpoint / local stub.
/// Supports toggling [isOffline] or queuing scripted outcomes for testing.
class MockSyncService implements SyncService {
  MockSyncService({
    this.isOffline = false,
    this.latency = const Duration(seconds: 2),
    List<bool>? scriptedOutcomes,
  }) : _scriptedOutcomes = scriptedOutcomes != null
            ? List<bool>.from(scriptedOutcomes)
            : <bool>[];

  @override
  bool isOffline;

  final Duration latency;
  final List<bool> _scriptedOutcomes;

  void enqueueOutcomes(Iterable<bool> outcomes) {
    _scriptedOutcomes.addAll(outcomes);
  }

  @override
  Future<void> syncVisit(Visit visit) async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }

    if (isOffline) {
      throw const SyncException('Network unavailable (offline mode)');
    }

    if (_scriptedOutcomes.isNotEmpty) {
      final shouldSucceed = _scriptedOutcomes.removeAt(0);
      if (!shouldSucceed) {
        throw const SyncException('Server error (503 Service Unavailable)');
      }
    }
  }
}
