import 'package:flutter/material.dart';

import '../models/visit.dart';
import '../state/visit_store.dart';
import 'add_visit_screen.dart';

class TodaysVisitsScreen extends StatefulWidget {
  const TodaysVisitsScreen({super.key, required this.store});

  final VisitStore store;

  @override
  State<TodaysVisitsScreen> createState() => _TodaysVisitsScreenState();
}

class _TodaysVisitsScreenState extends State<TodaysVisitsScreen> {
  String _searchQuery = '';
  SyncStatus? _selectedFilter;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final allToday = widget.store.todaysVisits;

        final filteredVisits = allToday.where((v) {
          final matchesFilter =
              _selectedFilter == null || v.syncStatus == _selectedFilter;
          final matchesSearch = _searchQuery.isEmpty ||
              v.shopName.toLowerCase().contains(_searchQuery.toLowerCase());
          return matchesFilter && matchesSearch;
        }).toList();

        return Scaffold(
          backgroundColor: const Color(0xFFF8FAFC),
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            title: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Today's Visits",
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                    letterSpacing: -0.5,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  'Offline-first Field Tracker',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            actions: [
              _NetworkTogglePill(
                isOffline: widget.store.isOffline,
                onChanged: (online) => widget.store.setOffline(!online),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Sync Now',
                onPressed: widget.store.isSyncing
                    ? null
                    : widget.store.syncPendingVisits,
                icon: widget.store.isSyncing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Color(0xFF059669),
                        ),
                      )
                    : const Icon(Icons.sync_rounded, color: Color(0xFF059669)),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: widget.store.isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF14B8A6)),
                )
              : Column(
                  children: [
                    _OutcomeAndDateCard(
                      visits: allToday,
                      lastSyncedAt: widget.store.lastSyncedAt,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                      child: TextField(
                        onChanged: (value) =>
                            setState(() => _searchQuery = value.trim()),
                        decoration: InputDecoration(
                          hintText: 'Search shop name...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
                          isDense: true,
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                        ),
                      ),
                    ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'All',
                            selected: _selectedFilter == null,
                            onTap: () => setState(() => _selectedFilter = null),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Synced',
                            selected: _selectedFilter == SyncStatus.synced,
                            onTap: () => setState(
                              () => _selectedFilter = SyncStatus.synced,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Pending',
                            selected: _selectedFilter == SyncStatus.pending,
                            onTap: () => setState(
                              () => _selectedFilter = SyncStatus.pending,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _FilterChip(
                            label: 'Failed',
                            selected: _selectedFilter == SyncStatus.failed,
                            onTap: () => setState(
                              () => _selectedFilter = SyncStatus.failed,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: widget.store.syncPendingVisits,
                        child: filteredVisits.isEmpty
                            ? ListView(
                                children: const [
                                  SizedBox(height: 60),
                                  _EmptyState(),
                                ],
                              )
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 8, 16, 96),
                                itemCount: filteredVisits.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final visit = filteredVisits[index];
                                  final isLast =
                                      index == filteredVisits.length - 1;
                                  return _TimelineVisitRow(
                                    visit: visit,
                                    isLast: isLast,
                                    onTap: () => _openEditVisit(context, visit),
                                    onRetry: widget.store.syncPendingVisits,
                                  );
                                },
                              ),
                      ),
                    ),
                  ],
                ),
          floatingActionButton: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4338CA), Color(0xFF2563EB), Color(0xFF0EA5E9)],
              ),
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: FloatingActionButton.extended(
              onPressed: () => _openAddVisit(context),
              backgroundColor: Colors.transparent,
              foregroundColor: Colors.white,
              elevation: 0,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Add Visit',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        );
      },
    );
  }

  void _openAddVisit(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddVisitScreen(store: widget.store),
      ),
    );
  }

  void _openEditVisit(BuildContext context, Visit visit) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddVisitScreen(
          store: widget.store,
          existingVisit: visit,
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: const Color(0xFF0F172A),
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: selected ? Colors.white : const Color(0xFF475569),
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: selected ? const Color(0xFF0F172A) : const Color(0xFFE2E8F0),
      ),
      onSelected: (_) => onTap(),
    );
  }
}

class _NetworkTogglePill extends StatelessWidget {
  const _NetworkTogglePill({
    required this.isOffline,
    required this.onChanged,
  });

  final bool isOffline;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final bgColor = isOffline
        ? const Color(0xFFEF4444).withValues(alpha: 0.16)
        : const Color(0xFF10B981).withValues(alpha: 0.16);
    final fgColor =
        isOffline ? const Color(0xFFF87171) : const Color(0xFF34D399);

    return InkWell(
      onTap: () => onChanged(isOffline),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: fgColor.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: fgColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: fgColor.withValues(alpha: 0.7),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              isOffline ? 'Offline' : 'Online',
              style: TextStyle(
                color: fgColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutcomeAndDateCard extends StatelessWidget {
  const _OutcomeAndDateCard({
    required this.visits,
    required this.lastSyncedAt,
  });

  final List<Visit> visits;
  final DateTime? lastSyncedAt;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final dateStr = '${now.day} ${months[now.month - 1]} ${now.year}';
    final syncStr = lastSyncedAt == null
        ? 'Not synced yet'
        : 'Last synced at ${lastSyncedAt!.hour.toString().padLeft(2, '0')}:${lastSyncedAt!.minute.toString().padLeft(2, '0')}';

    final orderCount =
        visits.where((v) => v.outcome == VisitOutcome.orderPlaced).length;
    final followUpCount =
        visits.where((v) => v.outcome == VisitOutcome.followUpNeeded).length;
    final closedCount =
        visits.where((v) => v.outcome == VisitOutcome.closed).length;
    final notInterestedCount =
        visits.where((v) => v.outcome == VisitOutcome.notInterested).length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4338CA), Color(0xFF2563EB), Color(0xFF0EA5E9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_today_rounded,
                  color: Colors.white, size: 15),
              const SizedBox(width: 6),
              Text(
                dateStr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                syncStr,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 8,
              child: visits.isEmpty
                  ? Container(color: Colors.white.withValues(alpha: 0.25))
                  : Row(
                      children: [
                        if (orderCount > 0)
                          Expanded(
                            flex: orderCount,
                            child: Container(color: const Color(0xFF34D399)),
                          ),
                        if (followUpCount > 0)
                          Expanded(
                            flex: followUpCount,
                            child: Container(color: const Color(0xFFFBBF24)),
                          ),
                        if (closedCount > 0)
                          Expanded(
                            flex: closedCount,
                            child: Container(color: const Color(0xFFA78BFA)),
                          ),
                        if (notInterestedCount > 0)
                          Expanded(
                            flex: notInterestedCount,
                            child: Container(color: const Color(0xFFF87171)),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              _LegendDot(
                color: const Color(0xFF34D399),
                label: 'Order ($orderCount)',
              ),
              _LegendDot(
                color: const Color(0xFFFBBF24),
                label: 'Follow-up ($followUpCount)',
              ),
              _LegendDot(
                color: const Color(0xFFA78BFA),
                label: 'Closed ($closedCount)',
              ),
              _LegendDot(
                color: const Color(0xFFF87171),
                label: 'No ($notInterestedCount)',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.92),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF14B8A6).withValues(alpha: 0.4),
                ),
              ),
              child: const Icon(
                Icons.storefront_rounded,
                size: 48,
                color: Color(0xFF2DD4BF),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No visits logged today',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tap "+ Add Visit" below to record a shop visit. Visits are saved locally and synced automatically.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF94A3B8),
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineVisitRow extends StatelessWidget {
  const _TimelineVisitRow({
    required this.visit,
    required this.isLast,
    required this.onTap,
    required this.onRetry,
  });

  final Visit visit;
  final bool isLast;
  final VoidCallback onTap;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final dotColor = switch (visit.syncStatus) {
      SyncStatus.synced => const Color(0xFF16A34A),
      SyncStatus.pending => const Color(0xFFD97706),
      SyncStatus.failed => const Color(0xFFDC2626),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                const SizedBox(height: 18),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: dotColor.withValues(alpha: 0.4),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: const Color(0xFFCBD5E1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _VisitCard(
              visit: visit,
              onTap: onTap,
              onRetry: onRetry,
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({
    required this.visit,
    required this.onTap,
    required this.onRetry,
  });

  final Visit visit;
  final VoidCallback onTap;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final timeString =
        '${visit.createdAt.hour.toString().padLeft(2, '0')}:${visit.createdAt.minute.toString().padLeft(2, '0')}';

    final accentColor = switch (visit.syncStatus) {
      SyncStatus.synced => const Color(0xFF34D399),
      SyncStatus.pending => const Color(0xFFFBBF24),
      SyncStatus.failed => const Color(0xFFF87171),
    };

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              left: BorderSide(color: accentColor, width: 4),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.store_rounded,
                        color: Color(0xFF059669),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            visit.shopName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${visit.outcome.label} • $timeString',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _SyncStatusBadge(status: visit.syncStatus),
                    IconButton(
                      tooltip: 'Edit Visit',
                      onPressed: onTap,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                if (visit.note.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      visit.note,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF334155),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
                if (visit.syncStatus == SyncStatus.failed &&
                    visit.lastError != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: Color(0xFFF87171),
                      ),
                      const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Retry #${visit.retryCount}: ${visit.lastError}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFF87171),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF059669),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    ),
  ),
);
  }
}

class _SyncStatusBadge extends StatelessWidget {
  const _SyncStatusBadge({required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (status) {
      SyncStatus.pending => (
          const Color(0xFFFBBF24).withValues(alpha: 0.15),
          const Color(0xFFFBBF24),
          Icons.schedule_rounded,
        ),
      SyncStatus.synced => (
          const Color(0xFF34D399).withValues(alpha: 0.15),
          const Color(0xFF34D399),
          Icons.check_circle_rounded,
        ),
      SyncStatus.failed => (
          const Color(0xFFF87171).withValues(alpha: 0.15),
          const Color(0xFFF87171),
          Icons.error_rounded,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
