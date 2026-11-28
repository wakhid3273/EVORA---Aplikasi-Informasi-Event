import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config.dart';
import '../../core/reminders.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../admin/participants_page.dart';

Future<void> openEvent(BuildContext c, Profile me, String id) =>
    Navigator.push(c, MaterialPageRoute(builder: (_) => EventDetailPage(eventId: id, me: me)));

class EventDetailPage extends StatefulWidget {
  final String eventId;
  final Profile me;
  const EventDetailPage({super.key, required this.eventId, required this.me});
  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  EventItem? _e;
  DonationDetail? _d;
  bool _bm = false, _loading = true;
  JMap? _part;
  int _count = 0;
  List<JMap> _comments = [];
  String? _err;
  final _cc = TextEditingController();

  bool get _isUser => widget.me.role == UserRole.user;
  bool get _isSuper => widget.me.role == UserRole.superAdmin;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final e = await Api.fetchEvent(widget.eventId);
      DonationDetail? d;
      if (e.type == 'donation') d = await Api.fetchDonation(e.id);
      var bm = false;
      JMap? part;
      if (_isUser) {
        bm = await Api.isBookmarked(e.id);
        part = await Api.myParticipation(e.id);
      }
      final cnt = e.type == 'registration' && e.approval == 'approved' ? await Api.participantCount(e.id) : 0;
      final cs = e.approval == 'approved' ? await Api.fetchComments(e.id) : <JMap>[];
      if (!mounted) return;
      setState(() {
        _e = e; _d = d; _bm = bm; _part = part; _count = cnt; _comments = cs; _loading = false; _err = null;
      });
    } catch (err) {
      if (mounted) setState(() { _err = errMsg(err); _loading = false; });
    }
  }

  Future<void> _guard(Future<void> Function() job) async {
    try {
      await job();
    } catch (err) {
      if (mounted) toast(context, errMsg(err));
    }
  }

  Future<void> _toggleBm() => _guard(() async {
        await Api.setBookmark(_e!.id, !_bm);
        setState(() => _bm = !_bm);
      });

  Future<void> _toggleJoin() => _guard(() async {
        final e = _e!;
        if (_part == null) {
          await Api.join(e.id, e.type == 'registration' ? 'registered' : 'interested');
        } else {
          await Api.leave(e.id);
          await Reminders.cancel(e.id);
        }
        await _load();
      });

  Future<void> _setReminder(bool v) => _guard(() async {
        await Api.setReminder(_e!.id, v);
        v ? await Reminders.schedule(_e!) : await Reminders.cancel(_e!.id);
        await _load();
      });

  Future<void> _sendComment() => _guard(() async {
        final t = _cc.text.trim();
        if (t.isEmpty) return;
        await Api.addComment(_e!.id, t);
        _cc.clear();
        _comments = await Api.fetchComments(_e!.id);
        if (mounted) setState(() {});
      });

  Future<void> _report({String? eventId, String? commentId}) async {
    final r = await askText(context, 'Laporkan', 'Alasan laporan', multiline: true);
    if (r == null) return;
    if (r.isEmpty) {
      if (mounted) toast(context, 'Alasan wajib diisi');
      return;
    }
    await _guard(() async {
      await Api.report(eventId: eventId, commentId: commentId, reason: r);
      if (mounted) toast(context, 'Laporan terkirim ke super admin');
    });
  }

  Future<void> _review(bool approve) async {
    String? reason;
    if (!approve) {
      reason = await askText(context, 'Tolak event', 'Alasan penolakan (opsional)', multiline: true, okText: 'Tolak');
      if (reason == null) return;
    } else if (!await confirm(context, 'Setujui event?', 'Event akan langsung tayang untuk semua pengguna.')) {
      return;
    }
    await _guard(() async {
      await Api.reviewEvent(_e!.id, approve, reason: reason == null || reason.isEmpty ? null : reason);
      await _load();
    });
  }

  Future<void> _takedown() async {
    if (!await confirm(context, 'Turunkan event?', 'Event akan disembunyikan dari pengguna.')) return;
    await _guard(() async {
      await Api.softDeleteEvent(_e!.id);
      if (mounted) Navigator.pop(context);
    });
  }

  Widget _row(IconData i, String t, {VoidCallback? onTap}) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(i, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(t, style: TextStyle(color: onTap != null ? Colors.blue.shade700 : null))),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final e = _e;
    return Scaffold(
      appBar: AppBar(title: const Text('Detail'), actions: [
        if (_isUser && e != null && e.approval == 'approved') ...[
          IconButton(
              tooltip: 'Simpan', icon: Icon(_bm ? Icons.bookmark : Icons.bookmark_border), onPressed: _toggleBm),
          PopupMenuButton<String>(
            onSelected: (_) => _report(eventId: e.id),
            itemBuilder: (_) => const [PopupMenuItem(value: 'r', child: Text('Laporkan event'))],
          ),
        ],
      ]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? Center(child: Text(_err!))
              : _body(e!),
    );
  }

  Widget _body(EventItem e) {
    final approved = e.approval == 'approved';
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        if (e.bannerUrl != null)
          AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(e.bannerUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink())),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 6, runSpacing: 4, children: [
              pill(typeLabel(e.type), typeColor(e.type)),
              if (approved) pill(timeLabel(e.timeStatus), timeColor(e.timeStatus)),
              if (!approved) pill(approvalLabel(e.approval), approvalColor(e.approval)),
            ]),
            const SizedBox(height: 8),
            Text(e.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('${e.orgName} - ${e.orgFaculty}', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            _row(Icons.schedule, '${fmtDate(e.startAt)}\ns.d. ${fmtDate(e.endAt)}'),
            if (e.locationType == 'online')
              _row(Icons.videocam, e.meetingUrl ?? 'Online', onTap: e.meetingUrl == null ? null : () => openUrl(e.meetingUrl!))
            else
              _row(Icons.place, e.location ?? 'Lokasi belum diisi'),
            _row(Icons.person, 'PJ: ${e.picName}'),
            _row(Icons.phone, e.picPhone, onTap: () => callPhone(e.picPhone)),
            _row(Icons.chat, 'Hubungi via WhatsApp', onTap: () => openWhatsapp(e.picPhone, text: 'Halo, saya ingin bertanya tentang "${e.title}" di Evora')),
            if (e.rejectReason != null && e.approval == 'rejected')
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.red.withOpacity(.08), borderRadius: BorderRadius.circular(8)),
                child: Text('Alasan penolakan: ${e.rejectReason}'),
              ),
            const Divider(height: 28),
            Text(e.description),
            if (e.type == 'registration') ...[
              const Divider(height: 28),
              _row(Icons.how_to_reg,
                  'Pendaftaran wajib. Ditutup: ${fmtDate(e.registrationDeadline ?? e.startAt)}'),
              if (e.quota != null) _row(Icons.event_seat, 'Kuota: $_count / ${e.quota} terisi'),
            ],
            if (e.type == 'donation' && _d != null) _donation(_d!),
            const SizedBox(height: 12),
            if (_isUser && approved) _userActions(e),
            if (!_isUser && !_isSuper && e.type != 'donation' && approved)
              OutlinedButton.icon(
                icon: const Icon(Icons.people),
                label: const Text('Lihat peserta'),
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => ParticipantsPage(eventId: e.id, title: e.title))),
              ),
            if (_isSuper) _superActions(e),
          ]),
        ),
        if (approved) _commentsSection(),
      ]),
    );
  }

  Widget _donation(DonationDetail d) => Card(
        margin: const EdgeInsets.only(top: 16),
        color: Colors.green.withOpacity(.07),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Informasi Donasi', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _row(Icons.volunteer_activism, 'Penerima: ${d.recipientName}'),
            if (d.purpose != null) _row(Icons.flag, 'Tujuan: ${d.purpose}'),
            if (d.targetAmount != null) _row(Icons.savings, 'Target: ${fmtRupiah(d.targetAmount!)}'),
            if (d.deadline != null) _row(Icons.event, 'Batas donasi: ${fmtDate(d.deadline!)}'),
            if (d.accountNumber != null) ...[
              const Divider(),
              Text('${d.bankName ?? 'Rekening'} - a.n. ${d.accountHolder ?? '-'}'),
              Row(children: [
                Expanded(child: SelectableText(d.accountNumber!, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
                IconButton(
                    icon: const Icon(Icons.copy),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: d.accountNumber!));
                      toast(context, 'Nomor rekening disalin');
                    }),
              ]),
            ],
            if (d.qrisUrl != null) ...[
              const SizedBox(height: 8),
              const Text('QRIS (ketuk untuk memperbesar)'),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => showDialog(
                    context: context,
                    builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(d.qrisUrl!)))),
                child: SizedBox(height: 180, child: Image.network(d.qrisUrl!, fit: BoxFit.contain)),
              ),
            ],
            if (d.transparencyNote != null) ...[const Divider(), Text('Transparansi: ${d.transparencyNote}')],
            const Divider(),
            const Text(
              'Evora hanya wadah informasi. Kebenaran data, penggunaan dana, dan laporan donasi '
              'sepenuhnya menjadi tanggung jawab penyelenggara. Pastikan Anda mengenal organisasinya sebelum berdonasi.',
              style: TextStyle(fontSize: 12),
            ),
          ]),
        ),
      );

  Widget _userActions(EventItem e) {
    if (e.type == 'donation') return const SizedBox.shrink();
    final isReg = e.type == 'registration';
    final joined = _part != null;
    final finished = e.timeStatus == 'finished';
    final full = isReg && e.quota != null && _count >= e.quota!;
    final canJoin = !finished && !(isReg && (e.registrationClosed || full));
    final label = isReg ? (joined ? 'Batalkan Pendaftaran' : 'Daftar Sekarang') : (joined ? 'Batal Ikut' : 'Saya Akan Ikut');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FilledButton(
        onPressed: (joined || canJoin) && !finished ? _toggleJoin : null,
        child: Text(!joined && !canJoin ? (finished ? 'Event sudah selesai' : full ? 'Kuota penuh' : 'Pendaftaran ditutup') : label),
      ),
      if (joined && !finished)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Ingatkan saya'),
          subtitle: const Text('Notifikasi H-1 dan 1 jam sebelum mulai'),
          value: _part!['reminder_enabled'] == true,
          onChanged: _setReminder,
        ),
    ]);
  }

  Widget _superActions(EventItem e) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (e.approval == 'pending')
          Row(children: [
            Expanded(child: FilledButton.icon(icon: const Icon(Icons.check), label: const Text('Setujui'), onPressed: () => _review(true))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(icon: const Icon(Icons.close), label: const Text('Tolak'), onPressed: () => _review(false))),
          ]),
        if (e.approval == 'approved')
          OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
              icon: const Icon(Icons.block),
              label: const Text('Turunkan event'),
              onPressed: _takedown),
      ]);

  Widget _commentsSection() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Divider(),
          Text('Komentar (${_comments.length})', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _cc,
                maxLength: 500,
                decoration: const InputDecoration(hintText: 'Tulis komentar...', border: OutlineInputBorder(), counterText: ''),
              ),
            ),
            IconButton(icon: const Icon(Icons.send), onPressed: _sendComment),
          ]),
          if (_comments.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Belum ada komentar')),
          for (final c in _comments)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(c['full_name'] ?? 'Pengguna'),
              subtitle: Text('${c['body']}\n${fmtDate(DateTime.parse(c['created_at']))}'),
              isThreeLine: true,
              trailing: PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'del') {
                    _guard(() async {
                      await Api.deleteComment(c['id']);
                      _comments = await Api.fetchComments(_e!.id);
                      if (mounted) setState(() {});
                    });
                  } else {
                    _report(commentId: c['id']);
                  }
                },
                itemBuilder: (_) => [
                  if (c['user_id'] == Api.uid || _isSuper) const PopupMenuItem(value: 'del', child: Text('Hapus')),
                  if (c['user_id'] != Api.uid) const PopupMenuItem(value: 'rep', child: Text('Laporkan')),
                ],
              ),
            ),
        ]),
      );
}
