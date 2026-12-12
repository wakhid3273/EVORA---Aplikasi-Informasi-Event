import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';
import 'super_admin_ui.dart';

class AllEventsPage extends StatefulWidget {
  final Profile me;
  const AllEventsPage({super.key, required this.me});

  @override
  State<AllEventsPage> createState() => _AllEventsPageState();
}

class _AllEventsPageState extends State<AllEventsPage> {
  static const _statuses = ['ongoing', 'upcoming', 'finished'];

  int _tab = 0;
  String _typeFilter = 'all';
  final _searchCtrl = TextEditingController();
  String _query = '';
  final List<int?> _counts = [null, null, null];
  final List<GlobalKey<_StatusListState>> _keys = [
    GlobalKey<_StatusListState>(),
    GlobalKey<_StatusListState>(),
    GlobalKey<_StatusListState>(),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _updateCount(int idx, int count) {
    if (!mounted || _counts[idx] == count) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _counts[idx] != count) {
        setState(() => _counts[idx] = count);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          EvoraContainer(
            maxWidth: 1160,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SaSearchField(
                    controller: _searchCtrl,
                    hint: 'Cari judul event, organisasi, atau lokasi...',
                    onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 10),
                  SaSegmentedTabs(
                    index: _tab,
                    onChanged: (v) => setState(() => _tab = v),
                    tabs: [
                      (label: 'Berlangsung', count: _counts[0]),
                      (label: 'Akan Datang', count: _counts[1]),
                      (label: 'Selesai', count: _counts[2]),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SaFilterChips(
                    selected: _typeFilter,
                    onSelected: (v) => setState(() => _typeFilter = v),
                    items: const [
                      (value: 'all', label: 'Semua Jenis', count: null),
                      (value: 'info', label: 'Event Umum', count: null),
                      (value: 'registration', label: 'Wajib Daftar', count: null),
                      (value: 'donation', label: 'Donasi', count: null),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                for (var i = 0; i < _statuses.length; i++)
                  _StatusList(
                    key: _keys[i],
                    me: widget.me,
                    status: _statuses[i],
                    typeFilter: _typeFilter,
                    query: _query,
                    onLoaded: (n) => _updateCount(i, n),
                  ),
              ],
            ),
          ),
        ],
      );
}

class _StatusList extends StatefulWidget {
  final Profile me;
  final String status;
  final String typeFilter;
  final String query;
  final ValueChanged<int> onLoaded;

  const _StatusList({
    super.key,
    required this.me,
    required this.status,
    required this.typeFilter,
    required this.query,
    required this.onLoaded,
  });

  @override
  State<_StatusList> createState() => _StatusListState();
}

class _StatusListState extends State<_StatusList> {
  late Future<List<EventItem>> _f = Api.fetchEvents(status: widget.status);

  void reload() => setState(() {
        _f = Api.fetchEvents(status: widget.status);
      });

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: EvoraColors.primaryBlue,
        onRefresh: () async {
          reload();
          await _f;
        },
        child: EvoraContainer(
          maxWidth: 1160,
          child: AsyncView<List<EventItem>>(
            future: _f,
            onRetry: reload,
            builder: (c, list) {
              widget.onLoaded(list.length);
              final q = widget.query;
              final filtered = list.where((e) {
                if (widget.typeFilter != 'all' && e.type != widget.typeFilter) return false;
                if (q.isEmpty) return true;
                return e.title.toLowerCase().contains(q) ||
                    e.orgName.toLowerCase().contains(q) ||
                    (e.location ?? '').toLowerCase().contains(q);
              }).toList();

              if (filtered.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    const SizedBox(height: 80),
                    EmptyState(
                      icon: q.isEmpty && widget.typeFilter == 'all'
                          ? Icons.event_busy_outlined
                          : Icons.search_off_rounded,
                      text: q.isEmpty && widget.typeFilter == 'all'
                          ? 'Tidak ada event pada kategori ini'
                          : 'Tidak ada event yang sesuai filter',
                    ),
                  ],
                );
              }

              return ResponsiveEventList(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 108),
                itemCount: filtered.length,
                itemBuilder: (c, i) => EventCard(
                  e: filtered[i],
                  onTap: () async {
                    await openEvent(c, widget.me, filtered[i].id);
                    reload();
                  },
                ),
              );
            },
          ),
        ),
      );
}
