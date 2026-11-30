import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../data/api.dart';
import '../../widgets/common.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late Future<Map<String, dynamic>> _f = Api.fetchStats();
  void _reload() => setState(() { _f = Api.fetchStats(); });

  Widget _stat(String label, int v, IconData i, Color c) => SizedBox(
        width: 160,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(i, color: c),
              const SizedBox(height: 8),
              Text('$v', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: c)),
              Text(label, style: const TextStyle(fontSize: 12)),
            ]),
          ),
        ),
      );

  Widget _bars(String title, Map<String, int> data, String Function(String) label) {
    final max = data.values.fold<int>(1, (a, b) => b > a ? b : a);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final e in data.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                SizedBox(width: 90, child: Text(label(e.key), style: const TextStyle(fontSize: 12))),
                Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: e.value / max, minHeight: 14))),
                SizedBox(width: 30, child: Text('${e.value}', textAlign: TextAlign.end)),
              ]),
            ),
        ]),
      ),
    );
  }

  String _month(String k) {
    final p = k.split('-');
    return DateFormat('MMM yy', 'id_ID').format(DateTime(int.parse(p[0]), int.parse(p[1])));
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        onRefresh: () async { _reload(); await _f; },
        child: AsyncView<Map<String, dynamic>>(
          future: _f,
          onRetry: _reload,
          builder: (c, s) => ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(12), children: [
            Wrap(spacing: 4, runSpacing: 4, children: [
              _stat('Sedang berlangsung', s['ongoing'], Icons.play_circle, Colors.orange.shade800),
              _stat('Akan dilaksanakan', s['upcoming'], Icons.upcoming, Colors.teal.shade700),
              _stat('Telah selesai', s['finished'], Icons.check_circle, Colors.grey.shade700),
              _stat('Event menunggu ACC', s['pending_events'], Icons.pending_actions, Colors.amber.shade900),
              _stat('Pengajuan organisasi', s['pending_orgs'], Icons.how_to_reg, Colors.red.shade700),
              _stat('Organisasi aktif', s['orgs'], Icons.groups, Colors.indigo),
              _stat('Pengguna', s['users'], Icons.person, Colors.blue.shade700),
            ]),
            const SizedBox(height: 8),
            _bars('Event per jenis', Map<String, int>.from(s['by_type']), typeLabel),
            _bars('Event per bulan (6 bulan terakhir)', Map<String, int>.from(s['by_month']), _month),
          ]),
        ),
      );
}
