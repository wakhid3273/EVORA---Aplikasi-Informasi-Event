import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';
import 'super_admin_ui.dart';

class ModerationPage extends StatefulWidget {
  final Profile me;
  final VoidCallback? onDataChanged;

  const ModerationPage({super.key, required this.me, this.onDataChanged});

  @override
  State<ModerationPage> createState() => _ModerationPageState();
}

class _ModerationPageState extends State<ModerationPage> {
  late Future<List<JMap>> _f = Api.openReports();
  String _filter = 'all';

  void _reload() => setState(() {
        _f = Api.openReports();
      });

  Future<void> _run(Future<void> Function() job, String ok) async {
    try {
      await job();
      if (mounted) toast(context, ok);
      _reload();
      widget.onDataChanged?.call();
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
            builder: (c, list) {
              final eventReports = list.where((r) => r['comments'] == null).length;
              final commentReports = list.where((r) => r['comments'] != null).length;
              final filtered = switch (_filter) {
                'event' => list.where((r) => r['comments'] == null).toList(),
                'comment' => list.where((r) => r['comments'] != null).toList(),
                _ => list,
              };

              return ListView(
                physics: saScrollPhysics,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 108),
                children: [
                  SaFilterChips(
                    selected: _filter,
                    onSelected: (v) => setState(() => _filter = v),
                    items: [
                      (value: 'all', label: 'Semua', count: list.length),
                      (value: 'event', label: 'Event', count: eventReports),
                      (value: 'comment', label: 'Komentar', count: commentReports),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 72),
                      child: EmptyState(
                        icon: Icons.verified_user_outlined,
                        text: list.isEmpty ? 'Tidak ada laporan terbuka. Semua aman!' : 'Tidak ada laporan pada filter ini',
                      ),
                    )
                  else
                    for (final r in filtered) _buildReportCard(r),
                ],
              );
            },
          ),
        ),
      );

  Widget _buildReportCard(JMap r) {
    final ev = r['events'] as Map?;
    final cm = r['comments'] as Map?;
    final isComment = cm != null;
    final accent = isComment ? SaColors.amber : SaColors.crimson;
    final accentBg = isComment ? SaColors.amberBg : SaColors.crimsonBg;

    return SaBentoCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.zero,
      borderColor: accent.withValues(alpha: .38),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 5, color: accent),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        saStatusPill(isComment ? 'Laporan Komentar' : 'Laporan Event', accent, accentBg),
                        const Spacer(),
                        Text(
                          fmtDate(DateTime.parse(r['created_at'])),
                          style: const TextStyle(fontSize: 11.5, color: SaColors.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: EvoraColors.lightBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: EvoraColors.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            isComment ? Icons.format_quote_rounded : Icons.event_outlined,
                            size: 18,
                            color: EvoraColors.primaryNavy,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isComment ? '"${cm['body']}"' : '${ev?['title'] ?? '-'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: EvoraColors.primaryNavy,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.report_problem_outlined, size: 16, color: EvoraColors.secondaryText),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Alasan pelapor: ${r['reason']}',
                            style: const TextStyle(fontSize: 13, color: EvoraColors.mainText),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (!isComment && ev != null)
                          OutlinedButton.icon(
                            onPressed: () => openEvent(context, widget.me, ev['id']),
                            icon: const Icon(Icons.visibility_outlined, size: 17),
                            label: const Text('Lihat Event'),
                          ),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: EvoraColors.danger),
                          onPressed: () async {
                            final ok = await confirm(
                              context,
                              isComment ? 'Hapus komentar ini?' : 'Turunkan event ini?',
                              isComment
                                  ? 'Komentar yang dihapus tidak dapat dikembalikan.'
                                  : 'Event akan disembunyikan dari seluruh pengguna.',
                            );
                            if (!ok) return;
                            await _run(() async {
                              if (isComment) {
                                await Api.deleteComment(cm['id']);
                              } else if (ev != null) {
                                await Api.softDeleteEvent(ev['id']);
                              }
                              await Api.resolveReport(r['id']);
                            }, isComment ? 'Komentar dihapus' : 'Event diturunkan');
                          },
                          icon: Icon(isComment ? Icons.delete_outline_rounded : Icons.unpublished_outlined, size: 17),
                          label: Text(isComment ? 'Hapus Komentar' : 'Turunkan Event'),
                        ),
                        OutlinedButton(
                          onPressed: () => _run(() => Api.resolveReport(r['id']), 'Laporan ditutup'),
                          child: const Text('Abaikan'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
