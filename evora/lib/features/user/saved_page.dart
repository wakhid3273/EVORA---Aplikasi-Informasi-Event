import 'package:flutter/material.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';

class SavedPage extends StatefulWidget {
  final Profile me;
  const SavedPage({super.key, required this.me});
  @override
  State<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends State<SavedPage> {
  late Future<List<EventItem>> _f = Api.fetchBookmarked();
  void _reload() => setState(() { _f = Api.fetchBookmarked(); });

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: () async { _reload(); await _f; },
        child: AsyncView<List<EventItem>>(
          future: _f,
          onRetry: _reload,
          builder: (c, list) => list.isEmpty
              ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: const [
                  SizedBox(height: 120),
                  EmptyState(icon: Icons.bookmark_border, text: 'Belum ada event tersimpan'),
                ])
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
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
      );
}
