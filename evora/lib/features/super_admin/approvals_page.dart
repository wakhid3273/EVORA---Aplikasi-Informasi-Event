import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../common/event_detail_page.dart';
import 'super_admin_ui.dart';

class ApprovalsPage extends StatefulWidget {
  final Profile me;
  final VoidCallback? onDataChanged;

  const ApprovalsPage({super.key, required this.me, this.onDataChanged});

  @override
  State<ApprovalsPage> createState() => _ApprovalsPageState();
}

class _ApprovalsPageState extends State<ApprovalsPage> {
  int _tab = 0;
  int? _pendingOrgCount;
  int? _pendingEventCount;

  void _setOrgCount(int n) {
    if (!mounted || _pendingOrgCount == n) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pendingOrgCount != n) setState(() => _pendingOrgCount = n);
    });
  }

  void _setEventCount(int n) {
    if (!mounted || _pendingEventCount == n) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pendingEventCount != n) setState(() => _pendingEventCount = n);
    });
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          EvoraContainer(
            maxWidth: 1160,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: SaSegmentedTabs(
                index: _tab,
                onChanged: (v) => setState(() => _tab = v),
                tabs: [
                  (label: 'Pengajuan Organisasi', count: _pendingOrgCount),
                  (label: 'Event Menunggu ACC', count: _pendingEventCount),
                ],
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                _OrgRequests(
                  onCountChanged: _setOrgCount,
                  onDataChanged: widget.onDataChanged,
                ),
                _PendingEvents(
                  me: widget.me,
                  onCountChanged: _setEventCount,
                  onDataChanged: widget.onDataChanged,
                ),
              ],
            ),
          ),
        ],
      );
}

class _OrgRequests extends StatefulWidget {
  final ValueChanged<int> onCountChanged;
  final VoidCallback? onDataChanged;

  const _OrgRequests({required this.onCountChanged, this.onDataChanged});

  @override
  State<_OrgRequests> createState() => _OrgRequestsState();
}

class _OrgRequestsState extends State<_OrgRequests> {
  late Future<List<OrgRequest>> _f = Api.allRequests();
  String _filter = 'all';

  void _reload() => setState(() {
        _f = Api.allRequests();
      });

  String _suggestEmail(OrgRequest r) {
    final slug = '${r.orgName} ${r.faculty}'
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '.')
        .replaceAll(RegExp(r'^\.+|\.+$'), '');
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(controller: email, decoration: const InputDecoration(labelText: 'Email akun organisasi')),
              const SizedBox(height: 12),
              TextField(
                controller: pass,
                decoration: const InputDecoration(labelText: 'Password awal (kosong = dibuat otomatis)'),
              ),
              const SizedBox(height: 12),
              Text(
                'Email & password dikirim ke notifikasi ${r.requesterEmail ?? 'pemohon'}.',
                style: const TextStyle(fontSize: 12, color: EvoraColors.secondaryText),
              ),
            ],
          ),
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
      widget.onDataChanged?.call();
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
      widget.onDataChanged?.call();
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    }
  }

  Widget _metaRow(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 15, color: EvoraColors.secondaryText),
            const SizedBox(width: 8),
            Text(
              '$label: ',
              style: const TextStyle(fontSize: 12.5, color: EvoraColors.secondaryText, fontWeight: FontWeight.w500),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(fontSize: 12.5, color: EvoraColors.mainText, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => RefreshIndicator(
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
            builder: (c, list) {
              final pendingCount = list.where((r) => r.status == 'pending').length;
              final approvedCount = list.where((r) => r.status == 'approved').length;
              final rejectedCount = list.where((r) => r.status == 'rejected').length;
              widget.onCountChanged(pendingCount);

              final sorted = [...list]..sort((a, b) {
                  if (a.status == 'pending' && b.status != 'pending') return -1;
                  if (b.status == 'pending' && a.status != 'pending') return 1;
                  return b.createdAt.compareTo(a.createdAt);
                });

              final filtered = _filter == 'all' ? sorted : sorted.where((r) => r.status == _filter).toList();

              return ListView(
                physics: saScrollPhysics,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 108),
                children: [
                  SaFilterChips(
                    selected: _filter,
                    onSelected: (v) => setState(() => _filter = v),
                    items: [
                      (value: 'all', label: 'Semua', count: list.length),
                      (value: 'pending', label: 'Menunggu', count: pendingCount),
                      (value: 'approved', label: 'Disetujui', count: approvedCount),
                      (value: 'rejected', label: 'Ditolak', count: rejectedCount),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 72),
                      child: EmptyState(icon: Icons.inbox_outlined, text: 'Tidak ada pengajuan pada filter ini'),
                    )
                  else
                    for (final r in filtered) _buildRequestCard(r),
                ],
              );
            },
          ),
        ),
      );

  Widget _buildRequestCard(OrgRequest r) {
    final st = r.status;
    final initial = (r.orgName.trim().isNotEmpty ? r.orgName.trim()[0] : 'O').toUpperCase();
    final (statusLabel, fg, bg) = switch (st) {
      'approved' => ('Disetujui', SaColors.emerald, SaColors.emeraldBg),
      'rejected' => ('Ditolak', SaColors.crimson, SaColors.crimsonBg),
      _ => ('Menunggu', SaColors.amber, SaColors.amberBg),
    };

    return SaBentoCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      borderColor: st == 'pending' ? SaColors.accentBlue.withValues(alpha: .45) : SaColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: st == 'pending' ? SaColors.softBlue : SaColors.canvas,
                child: Text(
                  initial,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: SaColors.navyAnchor),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.orgName,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: SaColors.ink),
                    ),
                    Text(
                      fmtDate(r.createdAt),
                      style: const TextStyle(fontSize: 11.5, color: SaColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              saStatusPill(statusLabel, fg, bg),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _metaRow(Icons.account_balance_outlined, 'Fakultas', r.faculty),
                _metaRow(Icons.person_outline_rounded, 'Ketua', r.leaderName),
                _metaRow(Icons.phone_outlined, 'Kontak', r.phone),
                _metaRow(Icons.mail_outline_rounded, 'Pengaju', '${r.requesterName ?? '-'} (${r.requesterEmail ?? '-'})'),
              ],
            ),
          ),
          if (r.rejectReason != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: EvoraColors.dangerSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('Alasan penolakan: ${r.rejectReason}', style: const TextStyle(fontSize: 12.5, color: EvoraColors.danger)),
            ),
          ],
          if (st == 'pending') ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: EvoraColors.teal,
                    side: BorderSide(color: EvoraColors.teal.withValues(alpha: .4)),
                  ),
                  onPressed: () => openWhatsapp(
                    r.phone,
                    text: 'Halo, kami dari tim Evora ingin memverifikasi pengajuan organisasi ${r.orgName}.',
                  ),
                  icon: const Icon(Icons.chat_outlined, size: 17),
                  label: const Text('Verifikasi WA'),
                ),
                FilledButton.icon(
                  onPressed: () => _approve(r),
                  icon: const Icon(Icons.check_rounded, size: 17),
                  label: const Text('Setujui'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: EvoraColors.danger,
                    side: BorderSide(color: EvoraColors.danger.withValues(alpha: .4)),
                  ),
                  onPressed: () => _reject(r),
                  icon: const Icon(Icons.close_rounded, size: 17),
                  label: const Text('Tolak'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PendingEvents extends StatefulWidget {
  final Profile me;
  final ValueChanged<int> onCountChanged;
  final VoidCallback? onDataChanged;

  const _PendingEvents({required this.me, required this.onCountChanged, this.onDataChanged});

  @override
  State<_PendingEvents> createState() => _PendingEventsState();
}

class _PendingEventsState extends State<_PendingEvents> {
  late Future<List<EventItem>> _f = Api.pendingEvents();

  void _reload() => setState(() {
        _f = Api.pendingEvents();
      });

  @override
  Widget build(BuildContext context) => RefreshIndicator(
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
            builder: (c, list) {
              widget.onCountChanged(list.length);
              if (list.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 90),
                    EmptyState(icon: Icons.task_alt_rounded, text: 'Tidak ada event yang menunggu persetujuan'),
                  ],
                );
              }
              return ResponsiveEventList(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 108),
                itemCount: list.length,
                itemBuilder: (c, i) => EventCard(
                  e: list[i],
                  showApproval: true,
                  onTap: () async {
                    await openEvent(c, widget.me, list[i].id);
                    _reload();
                    widget.onDataChanged?.call();
                  },
                ),
              );
            },
          ),
        ),
      );
}
