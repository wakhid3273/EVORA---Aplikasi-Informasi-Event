import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../data/api.dart';
import '../../widgets/common.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<Map<String, dynamic>> _f = Api.fetchStats();
  void _reload() => setState(() {
        _f = Api.fetchStats();
      });

  Widget _stat(String label, int v, IconData i, Color c) => EvoraCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: c.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(i, color: c, size: 20),
            ),
            const Spacer(),
          ]),
          const SizedBox(height: 14),
          Text(
            '$v',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: EvoraColors.mainText,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: EvoraColors.secondaryText),
          ),
        ]),
      );

  Widget _bars(String title, Map<String, int> data, String Function(String) label) {
    final max = data.values.fold<int>(1, (a, b) => b > a ? b : a);
    return EvoraCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 14),
        for (final e in data.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              SizedBox(
                width: 96,
                child: Text(
                  label(e.key),
                  style: const TextStyle(fontSize: 12.5, color: EvoraColors.secondaryText, fontWeight: FontWeight.w500),
                ),
              ),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: e.value / max,
                    minHeight: 10,
                    backgroundColor: EvoraColors.softBlue.withValues(alpha: .6),
                    color: EvoraColors.primaryBlue,
                  ),
                ),
              ),
              SizedBox(
                width: 36,
                child: Text(
                  '${e.value}',
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: EvoraColors.mainText),
                ),
              ),
            ]),
          ),
      ]),
    );
  }

  String _month(String k) {
    final p = k.split('-');
    return DateFormat('MMM yy', 'id_ID').format(DateTime(int.parse(p[0]), int.parse(p[1])));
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
          child: AsyncView<Map<String, dynamic>>(
            future: _f,
            onRetry: _reload,
            builder: (c, s) {
              final stats = [
                ('Sedang berlangsung', s['ongoing'] as int, Icons.play_circle_outline_rounded, EvoraColors.warning),
                ('Akan dilaksanakan', s['upcoming'] as int, Icons.upcoming_outlined, EvoraColors.teal),
                ('Telah selesai', s['finished'] as int, Icons.check_circle_outline_rounded, EvoraColors.secondaryText),
                ('Event menunggu ACC', s['pending_events'] as int, Icons.pending_actions_outlined, EvoraColors.primaryBlue),
                ('Pengajuan organisasi', s['pending_orgs'] as int, Icons.how_to_reg_outlined, EvoraColors.danger),
                ('Organisasi aktif', s['orgs'] as int, Icons.groups_outlined, EvoraColors.primaryNavy),
                ('Pengguna', s['users'] as int, Icons.person_outline_rounded, EvoraColors.purple),
              ];
              final byType = Map<String, int>.from(s['by_type']);
              final byMonth = Map<String, int>.from(s['by_month']);

              return LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final cols = w >= 1000 ? 4 : (w >= 640 ? 3 : 2);
                  const gap = 12.0;
                  final cardW = (w - 32 - gap * (cols - 1)) / cols;

                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final item in stats)
                            SizedBox(
                              width: cardW,
                              child: _stat(item.$1, item.$2, item.$3, item.$4),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (w >= 780)
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(child: _bars('Event per jenis', byType, typeLabel)),
                          const SizedBox(width: 14),
                          Expanded(child: _bars('Event per bulan (6 bulan terakhir)', byMonth, _month)),
                        ])
                      else ...[
                        _bars('Event per jenis', byType, typeLabel),
                        const SizedBox(height: 14),
                        _bars('Event per bulan (6 bulan terakhir)', byMonth, _month),
                      ],
                    ],
                  );
                },
              );
            },
          ),
        ),
      );
}
