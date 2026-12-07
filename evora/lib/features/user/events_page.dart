import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';

class _FeedData {
  final List<EventItem> events;
  final Set<String> bookmarkedIds;
  final Set<String> joinedIds;
  final Map<String, DonationDetail> donations;
  _FeedData({
    required this.events,
    required this.bookmarkedIds,
    required this.joinedIds,
    required this.donations,
  });
}

class EventsPage extends StatefulWidget {
  final Profile me;
  const EventsPage({super.key, required this.me});
  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  final _q = TextEditingController();
  Timer? _debounce;
  String? _type, _status, _org;
  late Future<_FeedData> _f;
  late final Future<List<Org>> _orgs = Api.activeOrgs();
  Set<String> _bookmarkedIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  Future<_FeedData> _fetchFeed() async {
    final events = await Api.fetchEvents(q: _q.text, type: _type, status: _status, orgId: _org);
    final donationIds = [for (final e in events) if (e.type == 'donation') e.id];
    final results = await Future.wait([
      Api.myBookmarkedIds(),
      Api.myJoinedEventIds(),
      Api.fetchDonationsByEventIds(donationIds),
    ]);
    final bm = results[0] as Set<String>;
    final joined = results[1] as Set<String>;
    final donations = results[2] as Map<String, DonationDetail>;
    _bookmarkedIds = Set<String>.from(bm);
    return _FeedData(events: events, bookmarkedIds: bm, joinedIds: joined, donations: donations);
  }

  void _load() {
    _f = _fetchFeed();
  }

  void _reload() => setState(() {
        _load();
      });

  Future<void> _toggleBookmark(EventItem e) async {
    final wasSaved = _bookmarkedIds.contains(e.id);
    setState(() {
      if (wasSaved) {
        _bookmarkedIds.remove(e.id);
      } else {
        _bookmarkedIds.add(e.id);
      }
    });
    try {
      await Api.setBookmark(e.id, !wasSaved);
    } catch (err) {
      if (!mounted) return;
      setState(() {
        if (wasSaved) {
          _bookmarkedIds.add(e.id);
        } else {
          _bookmarkedIds.remove(e.id);
        }
      });
      toast(context, errMsg(err));
    }
  }

  Widget _searchField() => TextField(
        controller: _q,
        decoration: InputDecoration(
          hintText: 'Cari event, organisasi...',
          fillColor: EvoraColors.lightBackground,
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: _q.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 18),
                  onPressed: () {
                    _q.clear();
                    _reload();
                  },
                ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        onChanged: (_) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 400), _reload);
        },
      );

  Widget _filterHeader() => Container(
        decoration: const BoxDecoration(
          color: EvoraColors.white,
          border: Border(bottom: BorderSide(color: EvoraColors.border)),
        ),
        padding: const EdgeInsets.fromLTRB(0, 12, 0, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _searchField(),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Expanded(
                  child: FutureBuilder<List<Org>>(
                    future: _orgs,
                    builder: (c, s) {
                      final orgs = s.data ?? [];
                      return EvoraDropdown<String?>(
                        value: _org,
                        icon: Icons.groups_outlined,
                        items: [
                          (null, 'Semua organisasi'),
                          for (final o in orgs) (o.id, '${o.name} - ${o.faculty}'),
                        ],
                        onChanged: (v) {
                          _org = v;
                          _reload();
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: EvoraDropdown<String?>(
                    value: _status,
                    icon: Icons.schedule_outlined,
                    items: const [
                      (null, 'Aktif'),
                      ('ongoing', 'Berlangsung'),
                      ('upcoming', 'Akan datang'),
                      ('finished', 'Selesai'),
                    ],
                    onChanged: (v) {
                      _status = v;
                      _reload();
                    },
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                for (final it in const [
                  (null, 'Semua jenis'),
                  ('info', 'Event Umum'),
                  ('donation', 'Donasi'),
                  ('registration', 'Wajib Daftar'),
                ])
                  Padding(
                    padding: EdgeInsets.only(right: it.$1 == 'registration' ? 0 : 8),
                    child: ChoiceChip(
                      label: Text(it.$2),
                      selected: _type == it.$1,
                      onSelected: (_) {
                        _type = it.$1;
                        _reload();
                      },
                    ),
                  ),
              ]),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: EvoraColors.primaryBlue,
        onRefresh: () async {
          _reload();
          await _f;
        },
        child: EvoraContainer(
          maxWidth: 1160,
          child: FutureBuilder<_FeedData>(
            future: _f,
            builder: (c, snap) {
              final slivers = <Widget>[
                SliverToBoxAdapter(child: _filterHeader()),
              ];

              if (snap.connectionState != ConnectionState.done) {
                slivers.add(
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator(color: EvoraColors.primaryBlue)),
                  ),
                );
              } else if (snap.hasError) {
                slivers.add(
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 380),
                          child: EvoraCard(
                            padding: const EdgeInsets.all(24),
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: const BoxDecoration(
                                  color: EvoraColors.dangerSoft,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.wifi_off_rounded, size: 28, color: EvoraColors.danger),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Gagal memuat data',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: EvoraColors.mainText),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                errMsg(snap.error!),
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 13, color: EvoraColors.secondaryText),
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: _reload,
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: const Text('Coba lagi'),
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              } else {
                final data = snap.data!;
                if (data.events.isEmpty) {
                  slivers.add(
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyState(
                        icon: Icons.event_busy_outlined,
                        text: 'Belum ada event yang cocok.\nCoba ubah kata kunci atau filter.',
                      ),
                    ),
                  );
                } else {
                  slivers.add(
                    SliverResponsiveEventList(
                      itemCount: data.events.length,
                      itemBuilder: (c, i) {
                        final ev = data.events[i];
                        return EventCard(
                          e: ev,
                          isBookmarked: _bookmarkedIds.contains(ev.id),
                          onBookmarkTap: () => _toggleBookmark(ev),
                          isJoined: data.joinedIds.contains(ev.id),
                          donation: data.donations[ev.id],
                          onTap: () async {
                            await openEvent(c, widget.me, ev.id);
                            _reload();
                          },
                        );
                      },
                    ),
                  );
                }
              }

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: slivers,
              );
            },
          ),
        ),
      );
}
