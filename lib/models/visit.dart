enum VisitOutcome {
  orderPlaced('Order Placed'),
  followUpNeeded('Follow-up Needed'),
  notInterested('Not Interested'),
  closed('Closed');

  const VisitOutcome(this.label);
  final String label;

  static VisitOutcome fromString(String value) {
    return VisitOutcome.values.firstWhere(
      (e) => e.name == value,
      orElse: () => VisitOutcome.followUpNeeded,
    );
  }
}

enum SyncStatus {
  pending('Pending'),
  synced('Synced'),
  failed('Failed');

  const SyncStatus(this.label);
  final String label;

  static SyncStatus fromString(String value) {
    return SyncStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SyncStatus.pending,
    );
  }
}

class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.createdAt,
    this.syncStatus = SyncStatus.pending,
    this.retryCount = 0,
    this.lastError,
  });

  final String id;
  final String shopName;
  final VisitOutcome outcome;
  final String note;
  final DateTime createdAt;
  final SyncStatus syncStatus;
  final int retryCount;
  final String? lastError;

  bool get isToday {
    final now = DateTime.now();
    return createdAt.year == now.year &&
        createdAt.month == now.month &&
        createdAt.day == now.day;
  }

  Visit copyWith({
    String? id,
    String? shopName,
    VisitOutcome? outcome,
    String? note,
    DateTime? createdAt,
    SyncStatus? syncStatus,
    int? retryCount,
    String? lastError,
    bool clearError = false,
  }) {
    return Visit(
      id: id ?? this.id,
      shopName: shopName ?? this.shopName,
      outcome: outcome ?? this.outcome,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      retryCount: retryCount ?? this.retryCount,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'shop_name': shopName,
      'outcome': outcome.name,
      'note': note,
      'created_at': createdAt.toIso8601String(),
      'sync_status': syncStatus.name,
      'retry_count': retryCount,
      'last_error': lastError,
    };
  }

  factory Visit.fromMap(Map<String, Object?> map) {
    return Visit(
      id: map['id'] as String,
      shopName: map['shop_name'] as String,
      outcome: VisitOutcome.fromString(map['outcome'] as String),
      note: (map['note'] as String?) ?? '',
      createdAt: DateTime.parse(map['created_at'] as String),
      syncStatus: SyncStatus.fromString(map['sync_status'] as String),
      retryCount: (map['retry_count'] as int?) ?? 0,
      lastError: map['last_error'] as String?,
    );
  }
}
