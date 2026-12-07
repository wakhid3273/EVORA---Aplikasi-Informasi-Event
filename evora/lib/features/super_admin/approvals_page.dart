import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';

class ApprovalsPage extends StatelessWidget {
  final Profile me;
  const ApprovalsPage({super.key, required this.me});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Column(children: [
          Container(
            decoration: const BoxDecoration(
              color: EvoraColors.white,
              border: Border(bottom: BorderSide(color: EvoraColors.border)),
            ),
            child: const EvoraContainer(
              maxWidth: 1160,
              child: TabBar(tabs: [Tab(text: 'Pengajuan Organisasi'), Tab(text: 'Event Menunggu ACC')]),
            ),
          ),
          Expanded(child: TabBarView(children: [const _OrgRequests(), _PendingEvents(me: me)])),
        ]),
      );
}

class _OrgRequests extends StatefulWidget {
  const _OrgRequests();
  @override
  State<_OrgRequests> createState() => _OrgRequestsState();
}

class _OrgRequestsState extends State<_OrgRequests> with AutomaticKeepAliveClientMixin {
  late Future<List<OrgRequest>> _f = Api.allRequests();
  void _reload() => setState(() {
        _f = Api.allRequests();
      });

  @override
  bool get wantKeepAlive => true;

  String _suggestEmail(OrgRequest r) {
    final slug = '${r.orgName} ${r.faculty}'.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '.').replaceAll(RegExp(r'^\.+|\.+$'), '');
    return '$slug@evora.id';
  }

  Future<void> _approve(OrgRequest r) async {
    final email = TextEditingController(text: _suggestEmail(r));
    final pass = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Setujui ${r.orgName}'),
        content: SizedBox(
          width: 380,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(controller: email, decoration: const InputDecoration(labelText: 'Email akun organisasi')),
            const SizedBox(height: 12),
            TextField(controller: pass, decoration: const InputDecoration(labelText: 'Password awal (kosong = dibuat otomatis)')),
            const SizedBox(height: 12),
            Text(
              'Email & password dikirim ke notifikasi ${r.requesterEmail ?? 'pemohon'}.',
              style: const TextStyle(fontSize: 12, color: EvoraColors.secondaryText),
            ),
          ]),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        actions: [
          OutlinedButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Setujui')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Api.approveRequest(r.id, email.text.trim(), pass.text.trim());
      if (mounted) toast(context, 'Disetujui. Kredensial terkirim ke notifikasi pemohon.');
      _reload();
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    }
  }

  Future<void> _reject(OrgRequest r) async {
    final reason = await askText(context, 'Tolak pengajuan', 'Alasan (opsional)', multiline: true, okText: 'Tolak');
    if (reason == null) return;
    try {
      await Api.rejectRequest(r.id, reason.isEmpty ? null : reason);
      if (mounted) toast(context, 'Pengajuan ditolak');
      _reload();
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    }
  }

  Widget _meta(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 16, color: EvoraColors.secondaryText),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, color: EvoraColors.mainText))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RefreshIndicator(
      color: EvoraColors.primaryBlue,
      onRefresh: () async {
        _reload();
        await _f;
      },
      child: EvoraContainer(
        maxWidth: 880,
        child: AsyncView<List<OrgRequest>>(
          future: _f,
          onRetry: _reload,
          builder: (c, list) => list.isEmpty
              ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: const [
                  SizedBox(height: 100),
                  EmptyState(icon: Icons.inbox_outlined, text: 'Belum ada pengajuan'),
                ])
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  itemBuilder: (c, i) {
                    final r = list[i];
                    final st = r.status;
                    return EvoraCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(18),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(
                            child: Text(
                              r.orgName,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16, color: EvoraColors.mainText),
                            ),
                          ),
                          const SizedBox(width: 8),
                          pill(
                            switch (st) { 'approved' => 'Disetujui', 'rejected' => 'Ditolak', _ => 'Menunggu' },
                            switch (st) {
                              'approved' => EvoraColors.success,
                              'rejected' => EvoraColors.danger,
                              _ => EvoraColors.warning
                            },
                          ),
                        ]),
                        const SizedBox(height: 10),
                        _meta(Icons.account_balance_outlined, 'Fakultas: ${r.faculty}'),
                        _meta(Icons.person_outline_rounded, 'Ketua: ${r.leaderName}'),
                        _meta(Icons.phone_outlined, 'Kontak: ${r.phone}'),
                        _meta(Icons.mail_outline_rounded, 'Pengaju: ${r.requesterName ?? '-'} (${r.requesterEmail ?? '-'})'),
                        const SizedBox(height: 4),
                        Text(fmtDate(r.createdAt), style: const TextStyle(fontSize: 12, color: EvoraColors.secondaryText)),
                        if (r.rejectReason != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: EvoraColors.dangerSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text('Alasan: ${r.rejectReason}', style: const TextStyle(fontSize: 13, color: EvoraColors.danger)),
                          ),
                        ],
                        if (st == 'pending') ...[
                          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            TextButton.icon(
                              onPressed: () => openWhatsapp(
                                r.phone,
                                text: 'Halo, kami dari tim Evora ingin memverifikasi pengajuan organisasi ${r.orgName}.',
                              ),
                              icon: const Icon(Icons.chat_outlined, size: 17),
                              label: const Text('Verifikasi via WA'),
                            ),
                            FilledButton(onPressed: () => _approve(r), child: const Text('Setujui')),
                            OutlinedButton(onPressed: () => _reject(r), child: const Text('Tolak')),
                          ]),
                        ],
                      ]),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _PendingEvents extends StatefulWidget {
  final Profile me;
  const _PendingEvents({required this.me});
  @override
  State<_PendingEvents> createState() => _PendingEventsState();
}

class _PendingEventsState extends State<_PendingEvents> with AutomaticKeepAliveClientMixin {
  late Future<List<EventItem>> _f = Api.pendingEvents();
  void _reload() => setState(() {
        _f = Api.pendingEvents();
      });

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RefreshIndicator(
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
                  EmptyState(icon: Icons.task_alt_rounded, text: 'Tidak ada event yang menunggu persetujuan'),
                ])
              : ResponsiveEventList(
                  itemCount: list.length,
                  itemBuilder: (c, i) => EventCard(
                    e: list[i],
                    showApproval: true,
                    onTap: () async {
                      await openEvent(c, widget.me, list[i].id);
                      _reload();
                    },
                  ),
                ),
        ),
      ),
    );
  }
}
