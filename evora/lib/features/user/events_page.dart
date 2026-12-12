import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';
import '../super_admin/super_admin_ui.dart';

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

  String _firstName() {
    final name = (widget.me.fullName ?? '').trim();
    if (name.isEmpty) return 'Mahasiswa';
    return name.split(RegExp(r'\s+')).first;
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

  Widget _heroBanner(_FeedData? data) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Halo, ${_firstName()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: EvoraColors.mainText,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            if (data != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: EvoraColors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: EvoraColors.border),
                ),
                child: Text(
                  '${data.events.length} event · ${data.joinedIds.length} diikuti',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: EvoraColors.secondaryText),
                ),
              ),
          ],
        ),
      );

  Widget _filterPanel() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SaSearchField(
              controller: _q,
              hint: 'Cari event, seminar, atau organisasi...',
              onChanged: (_) {
                setState(() {});
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 400), _reload);
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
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
              ],
            ),
            const SizedBox(height: 10),
            SaFilterChips(
              selected: _type ?? 'all',
              onSelected: (v) {
                _type = v == 'all' ? null : v;
                _reload();
              },
              items: const [
                (value: 'all', label: 'Semua Jenis', count: null),
                (value: 'info', label: 'Event Umum', count: null),
                (value: 'registration', label: 'Wajib Daftar', count: null),
                (value: 'donation', label: 'Donasi', count: null),
              ],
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
              final data = snap.hasData ? snap.data : null;
              final slivers = <Widget>[
                SliverToBoxAdapter(child: _heroBanner(data)),
                SliverToBoxAdapter(child: _filterPanel()),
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
                          child: SaBentoCard(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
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
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: EvoraColors.primaryNavy),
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
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              } else {
                final feed = snap.data!;
                if (feed.events.isEmpty) {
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
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 108),
                      itemCount: feed.events.length,
                      itemBuilder: (c, i) {
                        final ev = feed.events[i];
                        return EventCard(
                          e: ev,
                          isBookmarked: _bookmarkedIds.contains(ev.id),
                          onBookmarkTap: () => _toggleBookmark(ev),
                          isJoined: feed.joinedIds.contains(ev.id),
                          donation: feed.donations[ev.id],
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
                physics: saScrollPhysics,
                slivers: slivers,
              );
            },
          ),
        ),
      );
}
