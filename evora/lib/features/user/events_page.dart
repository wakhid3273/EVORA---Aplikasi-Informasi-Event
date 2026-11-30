import 'dart:async';
import 'package:flutter/material.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';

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
  late Future<List<EventItem>> _f;
  late final Future<List<Org>> _orgs = Api.activeOrgs();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _load() {
    _f = Api.fetchEvents(q: _q.text, type: _type, status: _status, orgId: _org);
  }
  void _reload() => setState(() { _load(); });

  Widget _chips<T>(List<(T, String)> items, T selected, void Function(T) onSel) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(children: [
          for (final it in items)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(label: Text(it.$2), selected: selected == it.$1, onSelected: (_) => onSel(it.$1)),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            controller: _q,
            decoration: InputDecoration(
              hintText: 'Cari event, organisasi...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _q.text.isEmpty
                  ? null
                  : IconButton(icon: const Icon(Icons.clear), onPressed: () { _q.clear(); _reload(); }),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onChanged: (_) {
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 400), _reload);
            },
          ),
        ),
        _chips<String?>(const [(null, 'Semua jenis'), ('info', 'Event Umum'), ('donation', 'Donasi'), ('registration', 'Wajib Daftar')],
            _type, (v) { _type = v; _reload(); }),
        _chips<String?>(const [(null, 'Aktif'), ('ongoing', 'Berlangsung'), ('upcoming', 'Akan datang'), ('finished', 'Selesai')],
            _status, (v) { _status = v; _reload(); }),
        FutureBuilder<List<Org>>(
          future: _orgs,
          builder: (c, s) {
            final orgs = s.data ?? [];
            if (orgs.isEmpty) return const SizedBox(height: 4);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: DropdownButton<String?>(
                isExpanded: true,
                value: _org,
                items: [
                  const DropdownMenuItem(value: null, child: Text('Semua organisasi')),
                  for (final o in orgs) DropdownMenuItem(value: o.id, child: Text('${o.name} - ${o.faculty}', overflow: TextOverflow.ellipsis)),
                ],
                onChanged: (v) { _org = v; _reload(); },
              ),
            );
          },
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async { _reload(); await _f; },
            child: AsyncView<List<EventItem>>(
              future: _f,
              onRetry: _reload,
              builder: (c, list) => list.isEmpty
                  ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: const [
                      SizedBox(height: 80),
                      EmptyState(icon: Icons.event_busy, text: 'Belum ada event yang cocok.\nCoba ubah kata kunci atau filter.'),
                    ])
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(12),
                      itemCount: list.length,
                      itemBuilder: (c, i) => EventCard(e: list[i], onTap: () => openEvent(c, widget.me, list[i].id)),
                    ),
            ),
          ),
        ),
      ]);
}
