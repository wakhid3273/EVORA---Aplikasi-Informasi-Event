import 'package:flutter/material.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';

class ModerationPage extends StatefulWidget {
  final Profile me;
  const ModerationPage({super.key, required this.me});
  @override
  State<ModerationPage> createState() => _ModerationPageState();
}

class _ModerationPageState extends State<ModerationPage> {
  late Future<List<JMap>> _f = Api.openReports();
  void _reload() => setState(() { _f = Api.openReports(); });

  Future<void> _run(Future<void> Function() job, String ok) async {
    try {
      await job();
      if (mounted) toast(context, ok);
      _reload();
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: () async { _reload(); await _f; },
        child: AsyncView<List<JMap>>(
          future: _f,
          onRetry: _reload,
          builder: (c, list) => list.isEmpty
              ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: const [
                  SizedBox(height: 100),
                  EmptyState(icon: Icons.verified_user, text: 'Tidak ada laporan terbuka'),
                ])
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length,
                  itemBuilder: (c, i) {
                    final r = list[i];
                    final ev = r['events'] as Map?;
                    final cm = r['comments'] as Map?;
                    final isComment = cm != null;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          pill(isComment ? 'Komentar' : 'Event', isComment ? Colors.orange : Colors.red),
                          const SizedBox(height: 6),
                          Text(isComment ? '"${cm!['body']}"' : '${ev?['title'] ?? '-'}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('Alasan pelapor: ${r['reason']}'),
                          Text(fmtDate(DateTime.parse(r['created_at'])), style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          Wrap(spacing: 8, children: [
                            if (!isComment && ev != null)
                              TextButton(onPressed: () => openEvent(context, widget.me, ev['id']), child: const Text('Lihat event')),
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: Colors.red),
                              onPressed: () => _run(() async {
                                if (isComment) {
                                  await Api.deleteComment(cm!['id']);
                                } else if (ev != null) {
                                  await Api.softDeleteEvent(ev['id']);
                                }
                                await Api.resolveReport(r['id']);
                              }, isComment ? 'Komentar dihapus' : 'Event diturunkan'),
                              child: Text(isComment ? 'Hapus komentar' : 'Turunkan event'),
                            ),
                            OutlinedButton(onPressed: () => _run(() => Api.resolveReport(r['id']), 'Laporan ditutup'), child: const Text('Abaikan')),
                          ]),
                        ]),
                      ),
                    );
                  },
                ),
        ),
      );
}
