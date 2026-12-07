import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';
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
        context, MaterialPageRoute(builder: (_) => EventFormPage(org: widget.org, existing: e)));
    if (r == true) _reload();
  }

  Widget _footer(EventItem e) {
    final a = e.approval;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (a == 'rejected')
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: EvoraColors.dangerSoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            e.rejectReason != null ? 'Ditolak: ${e.rejectReason}' : 'Ditolak tanpa alasan.',
            style: const TextStyle(color: EvoraColors.danger, fontSize: 12.5),
          ),
        ),
      Wrap(spacing: 4, runSpacing: 4, children: [
        if (a != 'cancelled')
          TextButton.icon(
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Edit'),
            onPressed: () => _edit(e),
          ),
        if (a == 'draft' || a == 'rejected')
          TextButton.icon(
            icon: const Icon(Icons.send_outlined, size: 16),
            label: Text(a == 'rejected' ? 'Ajukan ulang' : 'Ajukan'),
            onPressed: () => _run(() => Api.setEventApproval(e.id, 'pending'), 'Diajukan ke super admin'),
          ),
        if (a == 'approved' && e.type != 'donation')
          TextButton.icon(
            icon: const Icon(Icons.people_outline_rounded, size: 16),
            label: const Text('Peserta'),
            onPressed: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => ParticipantsPage(eventId: e.id, title: e.title))),
          ),
        if (a == 'approved' || a == 'pending')
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: EvoraColors.warning),
            icon: const Icon(Icons.cancel_outlined, size: 16),
            label: const Text('Batalkan'),
            onPressed: () async {
              if (await confirm(context, 'Batalkan event?', 'Event tidak akan tampil lagi untuk pengguna.')) {
                _run(() => Api.setEventApproval(e.id, 'cancelled'), 'Event dibatalkan');
              }
            },
          ),
        if (a == 'draft' || a == 'rejected' || a == 'cancelled')
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: EvoraColors.danger),
            icon: const Icon(Icons.delete_outline_rounded, size: 16),
            label: const Text('Hapus'),
            onPressed: () async {
              if (await confirm(context, 'Hapus event?', 'Event dihapus dari daftar Anda.')) {
                _run(() => Api.softDeleteEvent(e.id), 'Event dihapus');
              }
            },
          ),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _edit(null),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Buat Event'),
        ),
        body: RefreshIndicator(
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
                      SizedBox(height: 100),
                      EmptyState(icon: Icons.event_note_outlined, text: 'Belum ada event.\nKetuk "Buat Event" untuk memulai.'),
                    ])
                  : ResponsiveEventList(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 92),
                      itemCount: list.length,
                      itemBuilder: (c, i) => EventCard(
                        e: list[i],
                        showApproval: true,
                        footer: _footer(list[i]),
                        onTap: () async {
                          await openEvent(c, widget.me, list[i].id);
                          _reload();
                        },
                      ),
                    ),
            ),
          ),
        ),
      );
}
