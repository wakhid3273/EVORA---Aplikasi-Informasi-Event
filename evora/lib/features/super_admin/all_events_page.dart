import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';

class AllEventsPage extends StatelessWidget {
  final Profile me;
  const AllEventsPage({super.key, required this.me});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Column(children: [
          Container(
            decoration: const BoxDecoration(
              color: EvoraColors.white,
              border: Border(bottom: BorderSide(color: EvoraColors.border)),
            ),
            child: const EvoraContainer(
              maxWidth: 1160,
              child: TabBar(
                tabs: [Tab(text: 'Berlangsung'), Tab(text: 'Akan datang'), Tab(text: 'Selesai')],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(children: [
              for (final s in const ['ongoing', 'upcoming', 'finished']) _StatusList(me: me, status: s),
            ]),
          ),
        ]),
      );
}

class _StatusList extends StatefulWidget {
  final Profile me;
  final String status;
  const _StatusList({required this.me, required this.status});
  @override
  State<_StatusList> createState() => _StatusListState();
}

class _StatusListState extends State<_StatusList> with AutomaticKeepAliveClientMixin {
  late Future<List<EventItem>> _f = Api.fetchEvents(status: widget.status);
  void _reload() => setState(() {
        _f = Api.fetchEvents(status: widget.status);
      });

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RefreshIndicator(
      color: EvoraColors.primaryBlue,
      onRefresh: () async {
        _reload();
        await _f;
      },
      child: EvoraContainer(
        maxWidth: 1160,
        child: AsyncView<List<EventItem>>(
          future: _f,
          onRetry: _reload,
          builder: (c, list) => list.isEmpty
              ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: const [
                  SizedBox(height: 100),
                  EmptyState(icon: Icons.event_busy_outlined, text: 'Tidak ada event'),
                ])
              : ResponsiveEventList(
                  itemCount: list.length,
                  itemBuilder: (c, i) => EventCard(
                    e: list[i],
                    onTap: () async {
                      await openEvent(c, widget.me, list[i].id);
                      _reload();
                    },
                  ),
                ),
        ),
      ),
    );
  }
}
