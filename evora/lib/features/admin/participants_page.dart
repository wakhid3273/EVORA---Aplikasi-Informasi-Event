import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../widgets/common.dart';
import '../super_admin/super_admin_ui.dart';

class ParticipantsPage extends StatefulWidget {
  final String eventId, title;
  const ParticipantsPage({super.key, required this.eventId, required this.title});

  @override
  State<ParticipantsPage> createState() => _ParticipantsPageState();
}

class _ParticipantsPageState extends State<ParticipantsPage> {
  late Future<List<JMap>> _f = Api.fetchParticipants(widget.eventId);
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() => setState(() {
        _f = Api.fetchParticipants(widget.eventId);
      });

  Future<void> _copyCsv(List<JMap> list) async {
    final buf = StringBuffer('No,Nama,Email,Status,Waktu Daftar\n');
    for (var i = 0; i < list.length; i++) {
      final p = list[i];
      final name = ((p['full_name'] ?? p['email'] ?? '-') as String).replaceAll(',', ' ');
      final email = ((p['email'] ?? '-') as String).replaceAll(',', ' ');
      final status = p['kind'] == 'registered' ? 'Terdaftar' : 'Berminat';
      final date = fmtDate(DateTime.parse(p['created_at'] as String)).replaceAll(',', ' ');
      buf.writeln('${i + 1},$name,$email,$status,$date');
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (mounted) toast(context, 'Daftar peserta (${list.length} orang) disalin dalam format CSV');
  }

  Widget _stripCell(String label, int value, Color color) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: SaColors.muted),
              ),
              const SizedBox(height: 2),
              Text(
                '$value',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: color, letterSpacing: -0.5),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: SaColors.canvas,
        body: Column(
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                child: Row(
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        color: SaColors.surface,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Color(0x14161E2E), blurRadius: 10, offset: Offset(0, 3)),
                        ],
                      ),
                      child: IconButton(
                        tooltip: 'Kembali',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: SaColors.ink),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Daftar Peserta',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: SaColors.ink,
                              letterSpacing: -0.4,
                            ),
                          ),
                          Text(
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: SaColors.muted, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: SaColors.navyAnchor,
                onRefresh: () async {
                  _reload();
                  await _f;
                },
                child: EvoraContainer(
                  maxWidth: 820,
                  child: AsyncView<List<JMap>>(
                    future: _f,
                    onRetry: _reload,
                    builder: (c, list) {
                      if (list.isEmpty) {
                        return ListView(
                          physics: saScrollPhysics,
                          children: const [
                            SizedBox(height: 90),
                            EmptyState(icon: Icons.people_outline_rounded, text: 'Belum ada peserta yang bergabung'),
                          ],
                        );
                      }

                      final registered = list.where((p) => p['kind'] == 'registered').length;
                      final interested = list.length - registered;
                      final filtered = _query.isEmpty
                          ? list
                          : list.where((p) {
                              final name = ((p['full_name'] ?? '') as String).toLowerCase();
                              final email = ((p['email'] ?? '') as String).toLowerCase();
                              return name.contains(_query) || email.contains(_query);
                            }).toList();

                      return ListView(
                        physics: saScrollPhysics,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          SaBentoCard(
                            radius: 20,
                            padding: EdgeInsets.zero,
                            child: IntrinsicHeight(
                              child: Row(
                                children: [
                                  _stripCell('Total', list.length, SaColors.ink),
                                  const VerticalDivider(width: 1, indent: 12, endIndent: 12, color: SaColors.border),
                                  _stripCell('Terdaftar', registered, SaColors.navyAnchor),
                                  const VerticalDivider(width: 1, indent: 12, endIndent: 12, color: SaColors.border),
                                  _stripCell('Berminat', interested, SaColors.teal),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: SaSearchField(
                                  controller: _searchCtrl,
                                  hint: 'Cari nama atau email peserta...',
                                  onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SizedBox(
                                height: 46,
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: SaColors.navyAnchor,
                                    foregroundColor: SaColors.surface,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                    padding: const EdgeInsets.symmetric(horizontal: 13),
                                  ),
                                  onPressed: () => _copyCsv(filtered),
                                  icon: const Icon(Icons.copy_all_rounded, size: 17),
                                  label: const Text('CSV', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (filtered.isEmpty)
                            const Padding(
                              padding: EdgeInsets.only(top: 56),
                              child: EmptyState(icon: Icons.search_off_rounded, text: 'Peserta tidak ditemukan'),
                            )
                          else
                            SaBentoCard(
                              radius: 22,
                              padding: EdgeInsets.zero,
                              child: Column(
                                children: [
                                  for (var i = 0; i < filtered.length; i++) ...[
                                    if (i > 0) const Divider(height: 1, indent: 62, endIndent: 16, color: SaColors.border),
                                    _participantRow(i + 1, filtered[i]),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _participantRow(int number, JMap p) {
    final name = (p['full_name'] ?? p['email'] ?? '-') as String;
    final email = (p['email'] ?? '-') as String;
    final isRegistered = p['kind'] == 'registered';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isRegistered ? SaColors.softBlue : SaColors.canvas,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: SaColors.navyAnchor),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: SaColors.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  style: const TextStyle(fontSize: 12.5, color: SaColors.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  fmtDate(DateTime.parse(p['created_at'] as String)),
                  style: const TextStyle(fontSize: 11, color: SaColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          saStatusPill(
            isRegistered ? 'Terdaftar' : 'Berminat',
            isRegistered ? SaColors.navyAnchor : SaColors.teal,
            isRegistered ? SaColors.softBlue : SaColors.emeraldBg,
          ),
        ],
      ),
    );
  }
}
