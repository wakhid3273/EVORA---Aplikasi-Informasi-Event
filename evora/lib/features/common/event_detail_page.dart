import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/config.dart';
import '../../core/reminders.dart';
import '../../core/theme.dart';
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

  @override
  void dispose() {
    _cc.dispose();
    super.dispose();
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
        _e = e;
        _d = d;
        _bm = bm;
        _part = part;
        _count = cnt;
        _comments = cs;
        _loading = false;
        _err = null;
      });
    } catch (err) {
      if (mounted) {
        setState(() {
          _err = errMsg(err);
          _loading = false;
        });
      }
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

  Widget _row(
    IconData i,
    String t, {
    VoidCallback? onTap,
    Color iconBg = EvoraColors.softBlue,
    Color iconColor = EvoraColors.primaryNavy,
  }) =>
      InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(i, size: 18, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                t,
                style: TextStyle(
                  fontSize: 14,
                  color: onTap != null ? EvoraColors.primaryBlue : EvoraColors.mainText,
                  fontWeight: onTap != null ? FontWeight.w500 : FontWeight.w400,
                  height: 1.35,
                ),
              ),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final e = _e;
    final showStickyUserBar = !_loading &&
        _err == null &&
        e != null &&
        _isUser &&
        e.approval == 'approved' &&
        e.type != 'donation';

    return Scaffold(
      appBar: AppBar(title: const Text('Detail'), actions: [
        if (_isUser && e != null && e.approval == 'approved') ...[
          IconButton(
            tooltip: 'Simpan',
            icon: Icon(
              _bm ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: _bm ? EvoraColors.primaryBlue : EvoraColors.mainText,
            ),
            onPressed: _toggleBm,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            padding: EdgeInsets.zero,
            menuPadding: const EdgeInsets.symmetric(vertical: 4),
            constraints: const BoxConstraints(minWidth: 164, maxWidth: 200),
            position: PopupMenuPosition.under,
            onSelected: (_) => _report(eventId: e.id),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'r',
                height: 38,
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.flag_outlined, size: 17, color: EvoraColors.danger),
                  SizedBox(width: 8),
                  Text('Laporkan event', style: TextStyle(fontSize: 13.5)),
                ]),
              ),
            ],
          ),
        ],
      ]),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: EvoraColors.primaryBlue))
          : _err != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: EvoraCard(
                      padding: const EdgeInsets.all(24),
                      child: Text(_err!, textAlign: TextAlign.center),
                    ),
                  ),
                )
              : _body(e!),
      bottomNavigationBar: showStickyUserBar ? _stickyBottomAction(e) : null,
    );
  }

  Widget _stickyBottomAction(EventItem e) {
    final isReg = e.type == 'registration';
    final joined = _part != null;
    final finished = e.timeStatus == 'finished';
    final full = isReg && e.quota != null && _count >= e.quota!;
    final canJoin = !finished && !(isReg && (e.registrationClosed || full));
    final label = isReg ? (joined ? 'Batalkan Pendaftaran' : 'Daftar Sekarang') : (joined ? 'Batal Ikut' : 'Saya Akan Ikut');

    return Container(
      decoration: const BoxDecoration(
        color: EvoraColors.white,
        border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A243B70),
            blurRadius: 12,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: joined
                      ? FilledButton.styleFrom(
                          backgroundColor: EvoraColors.softBlue,
                          foregroundColor: EvoraColors.primaryNavy,
                        )
                      : null,
                  onPressed: (joined || canJoin) && !finished ? _toggleJoin : null,
                  child: Text(
                    !joined && !canJoin ? (finished ? 'Event sudah selesai' : full ? 'Kuota penuh' : 'Pendaftaran ditutup') : label,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(EventItem e) {
    final approved = e.approval == 'approved';
    final joined = _part != null;
    final finished = e.timeStatus == 'finished';

    final unifiedCard = Container(
      decoration: BoxDecoration(
        color: EvoraColors.white,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(24),
          topRight: const Radius.circular(24),
          bottomLeft: Radius.circular(e.bannerUrl != null ? 16 : 24),
          bottomRight: Radius.circular(e.bannerUrl != null ? 16 : 24),
        ),
        border: Border.all(color: EvoraColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A243B70),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 6, runSpacing: 6, children: [
          pill(typeLabel(e.type), typeColor(e.type)),
          if (approved) pill(timeLabel(e.timeStatus), timeColor(e.timeStatus)),
          if (joined) pill('Terdaftar', EvoraColors.success),
          if (!approved) pill(approvalLabel(e.approval), approvalColor(e.approval)),
        ]),
        const SizedBox(height: 12),
        Text(e.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 6),
        Row(children: [
          const Icon(Icons.groups_outlined, size: 17, color: EvoraColors.primaryNavy),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${e.orgName} - ${e.orgFaculty}',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: EvoraColors.primaryNavy),
            ),
          ),
        ]),
        const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Divider()),
        _row(Icons.schedule_outlined, '${fmtDate(e.startAt)}\ns.d. ${fmtDate(e.endAt)}'),
        const SizedBox(height: 4),
        if (e.locationType == 'online')
          _row(
            Icons.videocam_outlined,
            e.meetingUrl ?? 'Online',
            iconColor: e.meetingUrl != null ? EvoraColors.primaryBlue : EvoraColors.primaryNavy,
            onTap: e.meetingUrl == null ? null : () => openUrl(e.meetingUrl!),
          )
        else
          _row(Icons.place_outlined, e.location ?? 'Lokasi belum diisi'),
        const SizedBox(height: 4),
        _row(Icons.person_outline_rounded, 'PJ: ${e.picName}'),
        const SizedBox(height: 4),
        _row(
          Icons.phone_outlined,
          e.picPhone,
          iconColor: EvoraColors.primaryBlue,
          onTap: () => callPhone(e.picPhone),
        ),
        const SizedBox(height: 4),
        _row(
          Icons.chat_outlined,
          'Hubungi via WhatsApp',
          iconBg: EvoraColors.successSoft,
          iconColor: EvoraColors.success,
          onTap: () => openWhatsapp(e.picPhone, text: 'Halo, saya ingin bertanya tentang "${e.title}" di Evora'),
        ),
        if (_isUser && approved && e.type != 'donation' && joined && !finished) ...[
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Divider()),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: EvoraColors.lightBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EvoraColors.border),
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Ingatkan saya', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: const Text(
                'Notifikasi H-1 dan 1 jam sebelum mulai',
                style: TextStyle(fontSize: 12.5, color: EvoraColors.secondaryText),
              ),
              value: _part!['reminder_enabled'] == true,
              onChanged: _setReminder,
            ),
          ),
        ],
        if (e.rejectReason != null && e.approval == 'rejected')
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: EvoraColors.dangerSoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: EvoraColors.danger.withValues(alpha: .2)),
            ),
            child: Text(
              'Alasan penolakan: ${e.rejectReason}',
              style: const TextStyle(color: EvoraColors.danger, fontSize: 13.5),
            ),
          ),
        const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Divider()),
        Text('Deskripsi Kegiatan', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Text(e.description, style: Theme.of(context).textTheme.bodyLarge),
        if (e.type == 'registration') ...[
          const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Divider()),
          Text('Pendaftaran & Kuota', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          _row(Icons.how_to_reg_outlined, 'Pendaftaran wajib. Ditutup: ${fmtDate(e.registrationDeadline ?? e.startAt)}'),
          if (e.quota != null) ...[
            const SizedBox(height: 4),
            _row(Icons.event_seat_outlined, 'Kuota: $_count / ${e.quota} terisi'),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: e.quota! > 0 ? (_count / e.quota!).clamp(0.0, 1.0) : 0.0,
                minHeight: 8,
                backgroundColor: EvoraColors.softBlue,
                color: _count >= e.quota! ? EvoraColors.danger : EvoraColors.primaryBlue,
              ),
            ),
          ],
        ],
        if (e.type == 'donation' && _d != null) ...[
          const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Divider()),
          _donationSection(_d!),
        ],
      ]),
    );

    return RefreshIndicator(
      color: EvoraColors.primaryBlue,
      onRefresh: _load,
      child: EvoraContainer(
        maxWidth: 880,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final posterHeight = math.min(constraints.maxWidth * 9 / 16, 420.0);
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                if (e.bannerUrl != null)
                  Stack(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: posterHeight,
                        child: Image.network(
                          e.bannerUrl!,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: EvoraColors.softBlue.withValues(alpha: .45),
                            child: const Center(
                              child: Icon(Icons.image_not_supported_outlined, size: 40, color: EvoraColors.primaryBlue),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(top: math.max(0, posterHeight - 20)),
                        child: unifiedCard,
                      ),
                    ],
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: unifiedCard,
                  ),
                if (!_isUser && !_isSuper && e.type != 'donation' && approved)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.people_outline_rounded, size: 20),
                        label: const Text('Lihat peserta'),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ParticipantsPage(eventId: e.id, title: e.title)),
                        ),
                      ),
                    ),
                  ),
                if (_isSuper && (e.approval == 'pending' || e.approval == 'approved'))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: _superActions(e),
                  ),
                if (approved)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: _commentsSection(),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _donationSection(DonationDetail d) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: EvoraColors.successSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.volunteer_activism_outlined, color: EvoraColors.success, size: 20),
            ),
            const SizedBox(width: 12),
            Text('Informasi Donasi', style: Theme.of(context).textTheme.titleMedium),
          ]),
          const SizedBox(height: 12),
          _row(
            Icons.volunteer_activism_outlined,
            'Penerima: ${d.recipientName}',
            iconBg: EvoraColors.successSoft,
            iconColor: EvoraColors.success,
          ),
          if (d.purpose != null) ...[
            const SizedBox(height: 4),
            _row(Icons.flag_outlined, 'Tujuan: ${d.purpose}'),
          ],
          if (d.targetAmount != null) ...[
            const SizedBox(height: 4),
            _row(
              Icons.savings_outlined,
              'Target: ${fmtRupiah(d.targetAmount!)}',
              iconBg: EvoraColors.successSoft,
              iconColor: EvoraColors.success,
            ),
          ],
          if (d.deadline != null) ...[
            const SizedBox(height: 4),
            _row(Icons.event_outlined, 'Batas donasi: ${fmtDate(d.deadline!)}'),
          ],
          if (d.accountNumber != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: EvoraColors.lightBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: EvoraColors.border),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  '${d.bankName ?? 'Rekening'} - a.n. ${d.accountHolder ?? '-'}',
                  style: const TextStyle(fontSize: 13, color: EvoraColors.secondaryText, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Row(children: [
                  Expanded(
                    child: SelectableText(
                      d.accountNumber!,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: EvoraColors.primaryNavy,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Salin rekening',
                    icon: const Icon(Icons.copy_rounded, size: 20, color: EvoraColors.primaryBlue),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: d.accountNumber!));
                      toast(context, 'Nomor rekening disalin');
                    },
                  ),
                ]),
              ]),
            ),
          ],
          if (d.qrisUrl != null) ...[
            const SizedBox(height: 14),
            const Text('QRIS (ketuk untuk memperbesar)', style: TextStyle(fontSize: 13, color: EvoraColors.secondaryText)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => showDialog(
                context: context,
                builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(d.qrisUrl!))),
              ),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: EvoraColors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: EvoraColors.border),
                ),
                child: SizedBox(height: 180, child: Image.network(d.qrisUrl!, fit: BoxFit.contain)),
              ),
            ),
          ],
          if (d.transparencyNote != null) ...[
            const SizedBox(height: 14),
            Text('Transparansi: ${d.transparencyNote}', style: const TextStyle(fontSize: 13.5, height: 1.45)),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: EvoraColors.lightBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: EvoraColors.border),
            ),
            child: const Text(
              'Evora hanya wadah informasi. Kebenaran data, penggunaan dana, dan laporan donasi '
              'sepenuhnya menjadi tanggung jawab penyelenggara. Pastikan Anda mengenal organisasinya sebelum berdonasi.',
              style: TextStyle(fontSize: 12, color: EvoraColors.secondaryText, height: 1.45),
            ),
          ),
        ],
      );

  Widget _superActions(EventItem e) => EvoraCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (e.approval == 'pending')
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Setujui'),
                  onPressed: () => _review(true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Tolak'),
                  onPressed: () => _review(false),
                ),
              ),
            ]),
          if (e.approval == 'approved')
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: EvoraColors.danger,
                side: BorderSide(color: EvoraColors.danger.withValues(alpha: .35)),
              ),
              icon: const Icon(Icons.block_rounded, size: 18),
              label: const Text('Turunkan event'),
              onPressed: _takedown,
            ),
        ]),
      );

  Widget _commentsSection() => EvoraCard(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Komentar (${_comments.length})', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _cc,
                maxLength: 500,
                decoration: const InputDecoration(hintText: 'Tulis komentar...', counterText: ''),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              width: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: _sendComment,
                child: const Icon(Icons.send_rounded, size: 20),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          if (_comments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text('Belum ada komentar', style: TextStyle(color: EvoraColors.secondaryText)),
              ),
            ),
          for (var i = 0; i < _comments.length; i++) ...[
            if (i > 0) const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: EvoraColors.softBlue,
                  child: Icon(Icons.person_outline_rounded, size: 18, color: EvoraColors.primaryNavy),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(
                        child: Text(
                          _comments[i]['full_name'] ?? 'Pengguna',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: EvoraColors.mainText),
                        ),
                      ),
                      Text(
                        fmtDate(DateTime.parse(_comments[i]['created_at'])),
                        style: const TextStyle(fontSize: 11.5, color: EvoraColors.secondaryText),
                      ),
                    ]),
                    const SizedBox(height: 4),
                    Text(_comments[i]['body'], style: const TextStyle(fontSize: 14, height: 1.4)),
                  ]),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert_rounded, size: 18, color: EvoraColors.secondaryText),
                  onSelected: (v) {
                    if (v == 'del') {
                      _guard(() async {
                        await Api.deleteComment(_comments[i]['id']);
                        _comments = await Api.fetchComments(_e!.id);
                        if (mounted) setState(() {});
                      });
                    } else {
                      _report(commentId: _comments[i]['id']);
                    }
                  },
                  itemBuilder: (_) => [
                    if (_comments[i]['user_id'] == Api.uid || _isSuper)
                      const PopupMenuItem(value: 'del', child: Text('Hapus')),
                    if (_comments[i]['user_id'] != Api.uid)
                      const PopupMenuItem(value: 'rep', child: Text('Laporkan')),
                  ],
                ),
              ]),
            ),
          ],
        ]),
      );
}
