import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';

class _SavedData {
  final List<EventItem> events;
  final Set<String> joinedIds;
  final Map<String, DonationDetail> donations;
  _SavedData({
    required this.events,
    required this.joinedIds,
    required this.donations,
  });
}

class SavedPage extends StatefulWidget {
  final Profile me;
  const SavedPage({super.key, required this.me});
  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  late Future<_SavedData> _f = _fetch();

  Future<_SavedData> _fetch() async {
    final events = await Api.fetchBookmarked();
    final donationIds = [for (final e in events) if (e.type == 'donation') e.id];
    final results = await Future.wait([
      Api.myJoinedEventIds(),
      Api.fetchDonationsByEventIds(donationIds),
    ]);
    return _SavedData(
      events: events,
      joinedIds: results[0] as Set<String>,
      donations: results[1] as Map<String, DonationDetail>,
    );
  }

  void _reload() => setState(() {
        _f = _fetch();
      });

  Future<void> _unbookmark(EventItem e) async {
    try {
      await Api.setBookmark(e.id, false);
      _reload();
    } catch (err) {
      if (mounted) toast(context, errMsg(err));
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: EvoraColors.primaryBlue,
        onRefresh: () async {
          _reload();
          await _f;
        },
        child: EvoraContainer(
          maxWidth: 1160,
          child: AsyncView<_SavedData>(
            future: _f,
            onRetry: _reload,
            builder: (c, data) => data.events.isEmpty
                ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: const [
                    SizedBox(height: 120),
                    EmptyState(icon: Icons.bookmark_border_rounded, text: 'Belum ada event tersimpan'),
                  ])
                : ResponsiveEventList(
                    itemCount: data.events.length,
                    itemBuilder: (c, i) {
                      final ev = data.events[i];
                      return EventCard(
                        e: ev,
                        isBookmarked: true,
                        onBookmarkTap: () => _unbookmark(ev),
                        isJoined: data.joinedIds.contains(ev.id),
                        donation: data.donations[ev.id],
                        onTap: () async {
                          await openEvent(c, widget.me, ev.id);
                          _reload();
                        },
                      );
                    },
                  ),
          ),
        ),
      );
}
