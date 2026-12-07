import 'package:flutter/material.dart';
import '../../core/theme.dart';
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
  void _reload() => setState(() {
        _f = Api.openReports();
      });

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
        color: EvoraColors.primaryBlue,
        onRefresh: () async {
          _reload();
          await _f;
        },
        child: EvoraContainer(
          maxWidth: 880,
          child: AsyncView<List<JMap>>(
            future: _f,
            onRetry: _reload,
            builder: (c, list) => list.isEmpty
                ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: const [
                    SizedBox(height: 100),
                    EmptyState(icon: Icons.verified_user_outlined, text: 'Tidak ada laporan terbuka'),
                  ])
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    itemBuilder: (c, i) {
                      final r = list[i];
                      final ev = r['events'] as Map?;
                      final cm = r['comments'] as Map?;
                      final isComment = cm != null;
                      return EvoraCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(18),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            pill(isComment ? 'Komentar' : 'Event', isComment ? EvoraColors.warning : EvoraColors.danger),
                            const Spacer(),
                            Text(
                              fmtDate(DateTime.parse(r['created_at'])),
                              style: const TextStyle(fontSize: 12, color: EvoraColors.secondaryText),
                            ),
                          ]),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: EvoraColors.lightBackground,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: EvoraColors.border),
                            ),
                            child: Text(
                              isComment ? '"${cm['body']}"' : '${ev?['title'] ?? '-'}',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5, color: EvoraColors.mainText),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Alasan pelapor: ${r['reason']}',
                            style: const TextStyle(fontSize: 13.5, color: EvoraColors.mainText),
                          ),
                          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            if (!isComment && ev != null)
                              TextButton.icon(
                                onPressed: () => openEvent(context, widget.me, ev['id']),
                                icon: const Icon(Icons.visibility_outlined, size: 17),
                                label: const Text('Lihat event'),
                              ),
                            FilledButton(
                              style: FilledButton.styleFrom(backgroundColor: EvoraColors.danger),
                              onPressed: () => _run(() async {
                                if (isComment) {
                                  await Api.deleteComment(cm['id']);
                                } else if (ev != null) {
                                  await Api.softDeleteEvent(ev['id']);
                                }
                                await Api.resolveReport(r['id']);
                              }, isComment ? 'Komentar dihapus' : 'Event diturunkan'),
                              child: Text(isComment ? 'Hapus komentar' : 'Turunkan event'),
                            ),
                            OutlinedButton(
                              onPressed: () => _run(() => Api.resolveReport(r['id']), 'Laporan ditutup'),
                              child: const Text('Abaikan'),
                            ),
                          ]),
                        ]),
                      );
                    },
                  ),
          ),
        ),
      );
}
