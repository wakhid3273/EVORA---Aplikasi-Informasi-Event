import 'package:flutter/material.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';
import '../super_admin/super_admin_ui.dart';

class _JoinedData {
  final List<EventItem> events;
  final Set<String> bookmarkedIds;

  const _JoinedData({
    required this.events,
    required this.bookmarkedIds,
  });
}

class JoinedEventsPage extends StatefulWidget {
  final Profile me;
  const JoinedEventsPage({super.key, required this.me});

  @override
  State<JoinedEventsPage> createState() => _JoinedEventsPageState();
}

class _JoinedEventsPageState extends State<JoinedEventsPage> {
  late Future<_JoinedData> _f = _fetch();
  String _filter = 'all';
  Set<String> _bookmarkedIds = {};

  Future<_JoinedData> _fetch() async {
    final results = await Future.wait([
      Api.fetchJoinedEvents(),
      Api.myBookmarkedIds(),
    ]);
    final events = results[0] as List<EventItem>;
    final bm = results[1] as Set<String>;
    _bookmarkedIds = Set<String>.from(bm);
    return _JoinedData(events: events, bookmarkedIds: bm);
  }

  void _reload() => setState(() {
        _f = _fetch();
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

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: SaColors.navyAnchor,
        onRefresh: () async {
          _reload();
          await _f;
        },
        child: EvoraContainer(
          maxWidth: 1160,
          child: AsyncView<_JoinedData>(
            future: _f,
            onRetry: _reload,
            builder: (c, data) {
              final ongoingCount = data.events.where((e) => e.timeStatus == 'ongoing').length;
              final upcomingCount = data.events.where((e) => e.timeStatus == 'upcoming').length;
              final finishedCount = data.events.where((e) => e.timeStatus == 'finished').length;

              final filtered = _filter == 'all'
                  ? data.events
                  : data.events.where((e) => e.timeStatus == _filter).toList();

              return ListView(
                physics: saScrollPhysics,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 108),
                children: [
                  if (data.events.isNotEmpty) ...[
                    SaFilterChips(
                      selected: _filter,
                      onSelected: (v) => setState(() => _filter = v),
                      items: [
                        (value: 'all', label: 'Semua', count: data.events.length),
                        (value: 'ongoing', label: 'Berlangsung', count: ongoingCount),
                        (value: 'upcoming', label: 'Akan Datang', count: upcomingCount),
                        (value: 'finished', label: 'Selesai', count: finishedCount),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 72),
                      child: EmptyState(
                        icon: Icons.event_available_outlined,
                        text: data.events.isEmpty
                            ? 'Belum ada event yang kamu ikuti.\nKetuk "Daftar Sekarang" atau "Saya Akan Ikut" pada event di Beranda.'
                            : 'Tidak ada event pada filter ini',
                      ),
                    )
                  else
                    for (final ev in filtered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: EventCard(
                          e: ev,
                          isBookmarked: _bookmarkedIds.contains(ev.id),
                          onBookmarkTap: () => _toggleBookmark(ev),
                          isJoined: true,
                          onTap: () async {
                            await openEvent(c, widget.me, ev.id);
                            _reload();
                          },
                        ),
                      ),
                ],
              );
            },
          ),
        ),
      );
}
