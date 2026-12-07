import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme.dart';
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
    _q.dispose();
    super.dispose();
  }

  void _load() {
    _f = Api.fetchEvents(q: _q.text, type: _type, status: _status, orgId: _org);
  }

  void _reload() => setState(() {
        _load();
      });

  Widget _chips<T>(List<(T, String)> items, T selected, void Function(T) onSel) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          for (final it in items)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(it.$2),
                selected: selected == it.$1,
                onSelected: (_) => onSel(it.$1),
              ),
            ),
        ]),
      );

  Widget _searchField() => TextField(
        controller: _q,
        decoration: InputDecoration(
          hintText: 'Cari event, organisasi...',
          fillColor: EvoraColors.lightBackground,
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: _q.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 18),
                  onPressed: () {
                    _q.clear();
                    _reload();
                  },
                ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        onChanged: (_) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 400), _reload);
        },
      );

  Widget _orgDropdown(List<Org> orgs) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: EvoraColors.lightBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: EvoraColors.border),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String?>(
            isExpanded: true,
            value: _org,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: EvoraColors.secondaryText),
            style: const TextStyle(fontSize: 14, color: EvoraColors.mainText),
            items: [
              const DropdownMenuItem(value: null, child: Text('Semua organisasi')),
              for (final o in orgs)
                DropdownMenuItem(
                  value: o.id,
                  child: Text('${o.name} - ${o.faculty}', overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) {
              _org = v;
              _reload();
            },
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
          decoration: const BoxDecoration(
            color: EvoraColors.white,
            border: Border(bottom: BorderSide(color: EvoraColors.border)),
          ),
          padding: const EdgeInsets.only(top: 12, bottom: 12),
          child: EvoraContainer(
            maxWidth: 1160,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 680;
                      return FutureBuilder<List<Org>>(
                        future: _orgs,
                        builder: (c, s) {
                          final orgs = s.data ?? [];
                          if (wide && orgs.isNotEmpty) {
                            return Row(children: [
                              Expanded(flex: 3, child: _searchField()),
                              const SizedBox(width: 12),
                              Expanded(flex: 2, child: _orgDropdown(orgs)),
                            ]);
                          }
                          return Column(children: [
                            _searchField(),
                            if (orgs.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              _orgDropdown(orgs),
                            ],
                          ]);
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                _chips<String?>(
                  const [(null, 'Semua jenis'), ('info', 'Event Umum'), ('donation', 'Donasi'), ('registration', 'Wajib Daftar')],
                  _type,
                  (v) {
                    _type = v;
                    _reload();
                  },
                ),
                const SizedBox(height: 6),
                _chips<String?>(
                  const [(null, 'Aktif'), ('ongoing', 'Berlangsung'), ('upcoming', 'Akan datang'), ('finished', 'Selesai')],
                  _status,
                  (v) {
                    _status = v;
                    _reload();
                  },
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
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
                        SizedBox(height: 80),
                        EmptyState(icon: Icons.event_busy_outlined, text: 'Belum ada event yang cocok.\nCoba ubah kata kunci atau filter.'),
                      ])
                    : ResponsiveEventList(
                        itemCount: list.length,
                        itemBuilder: (c, i) => EventCard(
                          e: list[i],
                          onTap: () => openEvent(c, widget.me, list[i].id),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ]);
}
