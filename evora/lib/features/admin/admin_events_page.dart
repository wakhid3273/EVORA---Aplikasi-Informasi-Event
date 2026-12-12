import 'package:flutter/material.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';
import '../super_admin/super_admin_ui.dart';
import 'event_form_page.dart';
import 'participants_page.dart';

class AdminEventsPage extends StatefulWidget {
  final Profile me;
  const AdminEventsPage({super.key, required this.me});

  @override
  State<AdminEventsPage> createState() => _AdminEventsPageState();
}

class _AdminEventsPageState extends State<AdminEventsPage> {
  late Future<Org?> _org = Api.myOrg();

  @override
  Widget build(BuildContext context) => AsyncView<Org?>(
        future: _org,
        onRetry: () => setState(() {
          _org = Api.myOrg();
        }),
        builder: (c, org) {
          if (org == null) {
            return const EmptyState(
              icon: Icons.link_off_rounded,
              text: 'Akun ini belum terhubung ke organisasi.\nHubungi super admin.',
            );
          }
          if (!org.isActive) {
            return const EmptyState(
              icon: Icons.block_rounded,
              text: 'Organisasi Anda dinonaktifkan oleh super admin.',
            );
          }
          return _List(org: org, me: widget.me);
        },
      );
}

class _List extends StatefulWidget {
  final Org org;
  final Profile me;
  const _List({required this.org, required this.me});

  @override
  State<_List> createState() => _ListState();
}

class _ListState extends State<_List> {
  late Future<List<EventItem>> _f = Api.myEvents(widget.org.id);
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _filter = 'all';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _reload() => setState(() {
        _f = Api.myEvents(widget.org.id);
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

  Future<void> _edit(EventItem? e) async {
    final r = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EventFormPage(org: widget.org, existing: e)),
    );
    if (r == true) _reload();
  }

  Widget _orgSummaryRow({required int approved, required int pending, required int draftOrRejected}) => Row(
        children: [
          Expanded(
            child: SaBentoCard(
              radius: 20,
              padding: EdgeInsets.zero,
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _stripCell('Tayang', approved, SaColors.emerald),
                    const VerticalDivider(width: 1, indent: 12, endIndent: 12, color: SaColors.border),
                    _stripCell('Menunggu', pending, pending > 0 ? SaColors.amber : SaColors.ink),
                    const VerticalDivider(width: 1, indent: 12, endIndent: 12, color: SaColors.border),
                    _stripCell('Draft', draftOrRejected, SaColors.muted),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 68,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: SaColors.navyAnchor,
                foregroundColor: SaColors.surface,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onPressed: () => _edit(null),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded, size: 22),
                  SizedBox(height: 2),
                  Text('Buat', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
        ],
      );

  Widget _stripCell(String label, int value, Color valueColor) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: SaColors.muted),
              ),
              const SizedBox(height: 2),
              Text(
                '$value',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: valueColor, letterSpacing: -0.5),
              ),
            ],
          ),
        ),
      );

  Widget _miniAction({
    required IconData icon,
    required String label,
    required Color color,
    bool filled = false,
    required VoidCallback onTap,
  }) =>
      Material(
        color: filled ? color : color.withValues(alpha: .11),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: filled ? SaColors.surface : color),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: filled ? SaColors.surface : color,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _footer(EventItem e) {
    final a = e.approval;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (a == 'rejected')
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: SaColors.crimsonBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.error_outline_rounded, size: 16, color: SaColors.crimson),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    e.rejectReason != null ? 'Ditolak: ${e.rejectReason}' : 'Ditolak tanpa alasan.',
                    style: const TextStyle(color: SaColors.crimson, fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            if (a != 'cancelled')
              _miniAction(
                icon: Icons.edit_outlined,
                label: 'Edit',
                color: SaColors.navyAnchor,
                onTap: () => _edit(e),
              ),
            if (a == 'draft' || a == 'rejected')
              _miniAction(
                icon: Icons.send_rounded,
                label: a == 'rejected' ? 'Ajukan Ulang' : 'Ajukan',
                color: SaColors.navyAnchor,
                filled: true,
                onTap: () => _run(() => Api.setEventApproval(e.id, 'pending'), 'Diajukan ke super admin'),
              ),
            if (a == 'approved' && e.type != 'donation')
              _miniAction(
                icon: Icons.people_alt_outlined,
                label: 'Peserta',
                color: SaColors.teal,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ParticipantsPage(eventId: e.id, title: e.title)),
                ),
              ),
            if (a == 'approved' || a == 'pending')
              _miniAction(
                icon: Icons.cancel_outlined,
                label: 'Batalkan',
                color: SaColors.amber,
                onTap: () async {
                  if (await confirm(context, 'Batalkan event?', 'Event tidak akan tampil lagi untuk pengguna.')) {
                    _run(() => Api.setEventApproval(e.id, 'cancelled'), 'Event dibatalkan');
                  }
                },
              ),
            if (a == 'draft' || a == 'rejected' || a == 'cancelled')
              _miniAction(
                icon: Icons.delete_outline_rounded,
                label: 'Hapus',
                color: SaColors.crimson,
                onTap: () async {
                  if (await confirm(context, 'Hapus event?', 'Event dihapus dari daftar Anda.')) {
                    _run(() => Api.softDeleteEvent(e.id), 'Event dihapus');
                  }
                },
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: SaColors.navyAnchor,
        onRefresh: () async {
          _reload();
          await _f;
        },
        child: EvoraContainer(
          maxWidth: 1160,
          child: AsyncView<List<EventItem>>(
            future: _f,
            onRetry: _reload,
            builder: (c, list) {
              final approved = list.where((e) => e.approval == 'approved').length;
              final pending = list.where((e) => e.approval == 'pending').length;
              final draft = list.where((e) => e.approval == 'draft').length;
              final rejected = list.where((e) => e.approval == 'rejected').length;
              final cancelled = list.where((e) => e.approval == 'cancelled').length;

              final filtered = list.where((e) {
                if (_filter != 'all' && e.approval != _filter) return false;
                if (_query.isEmpty) return true;
                return e.title.toLowerCase().contains(_query) || (e.location ?? '').toLowerCase().contains(_query);
              }).toList();

              return ListView(
                physics: saScrollPhysics,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 108),
                children: [
                  _orgSummaryRow(
                    approved: approved,
                    pending: pending,
                    draftOrRejected: draft + rejected,
                  ),
                  const SizedBox(height: 12),
                  SaSearchField(
                    controller: _searchCtrl,
                    hint: 'Cari event milik ${widget.org.name}...',
                    onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                  ),
                  const SizedBox(height: 12),
                  SaFilterChips(
                    selected: _filter,
                    onSelected: (v) => setState(() => _filter = v),
                    items: [
                      (value: 'all', label: 'Semua', count: list.length),
                      (value: 'approved', label: 'Disetujui', count: approved),
                      (value: 'pending', label: 'Menunggu', count: pending),
                      (value: 'draft', label: 'Draft', count: draft),
                      (value: 'rejected', label: 'Ditolak', count: rejected),
                      if (cancelled > 0) (value: 'cancelled', label: 'Dibatalkan', count: cancelled),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 56),
                      child: EmptyState(
                        icon: list.isEmpty ? Icons.event_note_outlined : Icons.search_off_rounded,
                        text: list.isEmpty
                            ? 'Belum ada event.\nKetuk "+ Buat" di atas untuk memulai.'
                            : 'Tidak ada event pada filter ini',
                      ),
                    )
                  else
                    for (final item in filtered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: EventCard(
                          e: item,
                          showApproval: true,
                          footer: _footer(item),
                          onTap: () async {
                            await openEvent(c, widget.me, item.id);
                            _reload();
                          },
                        ),
                      ),
                ],
              );
            },
          ),
        ),
      );
}
