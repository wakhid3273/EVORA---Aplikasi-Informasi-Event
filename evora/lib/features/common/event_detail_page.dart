import 'dart:math' as math;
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
import '../super_admin/super_admin_ui.dart';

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
        HapticFeedback.selectionClick();
        await Api.setBookmark(_e!.id, !_bm);
        setState(() => _bm = !_bm);
      });

  Future<void> _toggleJoin() => _guard(() async {
        HapticFeedback.selectionClick();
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

  Future<void> _copyShareInfo(EventItem e) async {
    final loc = e.locationType == 'online' ? (e.meetingUrl ?? 'Online') : (e.location ?? '-');
    final text = StringBuffer()
      ..writeln('*${e.title}*')
      ..writeln('Penyelenggara: ${e.orgName} (${e.orgFaculty})')
      ..writeln('Waktu: ${fmtDate(e.startAt)} s.d. ${fmtDate(e.endAt)}')
      ..writeln('Lokasi: $loc')
      ..writeln('Narahubung: ${e.picName} (${e.picPhone})')
      ..writeln('\nInfo lengkap tersedia di aplikasi Evora.');
    await Clipboard.setData(ClipboardData(text: text.toString().trim()));
    if (mounted) toast(context, 'Info event disalin — siap dibagikan ke WhatsApp!');
  }

  Widget _circleBtn({required IconData icon, required VoidCallback onTap, Color? iconColor, String? tooltip}) => Container(
        decoration: const BoxDecoration(
          color: SaColors.surface,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Color(0x14161E2E), blurRadius: 10, offset: Offset(0, 3)),
          ],
        ),
        child: IconButton(
          tooltip: tooltip,
          visualDensity: VisualDensity.compact,
          icon: Icon(icon, size: 20, color: iconColor ?? SaColors.ink),
          onPressed: onTap,
        ),
      );

  Widget _infoRow(
    IconData icon,
    String label,
    String value, {
    VoidCallback? onTap,
    Color iconBg = SaColors.softBlue,
    Color iconColor = SaColors.navyAnchor,
  }) =>
      InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: SaColors.muted),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: onTap != null ? SaColors.navyAnchor : SaColors.ink,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              if (onTap != null) Icon(Icons.chevron_right_rounded, size: 18, color: SaColors.muted.withValues(alpha: .7)),
            ],
          ),
        ),
      );

  (Color, Color) _typeColors(String type) => switch (type) {
        'registration' => (SaColors.amber, SaColors.amberBg),
        'donation' => (SaColors.emerald, SaColors.emeraldBg),
        _ => (SaColors.navyAnchor, SaColors.softBlue),
      };

  (Color, Color) _timeColors(String status) => switch (status) {
        'ongoing' => (SaColors.emerald, SaColors.emeraldBg),
        'upcoming' => (SaColors.navyAnchor, SaColors.softBlue),
        _ => (SaColors.muted, SaColors.canvas),
      };

  (Color, Color) _approvalColors(String a) => switch (a) {
        'approved' => (SaColors.emerald, SaColors.emeraldBg),
        'rejected' => (SaColors.crimson, SaColors.crimsonBg),
        'pending' => (SaColors.amber, SaColors.amberBg),
        _ => (SaColors.muted, SaColors.canvas),
      };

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
      backgroundColor: SaColors.canvas,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              child: Row(
                children: [
                  _circleBtn(
                    icon: Icons.arrow_back_ios_new_rounded,
                    tooltip: 'Kembali',
                    onTap: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Detail Event',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: SaColors.ink,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  if (e != null && e.approval == 'approved') ...[
                    _circleBtn(
                      icon: Icons.share_outlined,
                      tooltip: 'Bagikan info event',
                      iconColor: SaColors.navyAnchor,
                      onTap: () => _copyShareInfo(e),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (_isUser && e != null && e.approval == 'approved') ...[
                    _circleBtn(
                      icon: _bm ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                      tooltip: 'Simpan',
                      iconColor: _bm ? SaColors.navyAnchor : SaColors.ink,
                      onTap: _toggleBm,
                    ),
                    const SizedBox(width: 8),
                    Container(
                      decoration: const BoxDecoration(
                        color: SaColors.surface,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: Color(0x14161E2E), blurRadius: 10, offset: Offset(0, 3)),
                        ],
                      ),
                      child: PopupMenuButton<String>(
                        icon: const Icon(Icons.more_horiz_rounded, size: 20, color: SaColors.ink),
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        onSelected: (_) => _report(eventId: e.id),
                        itemBuilder: (_) => const [
                          PopupMenuItem(
                            value: 'r',
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.flag_outlined, size: 17, color: SaColors.crimson),
                              SizedBox(width: 8),
                              Text('Laporkan event', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                            ]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: SaColors.navyAnchor))
                : _err != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: SaBentoCard(
                            padding: const EdgeInsets.all(24),
                            child: Text(_err!, textAlign: TextAlign.center),
                          ),
                        ),
                      )
                    : _body(e!),
          ),
        ],
      ),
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
      decoration: BoxDecoration(
        color: SaColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: const [
          BoxShadow(color: Color(0x14161E2E), blurRadius: 20, offset: Offset(0, -6)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: joined ? SaColors.crimson : SaColors.emerald,
                    foregroundColor: SaColors.surface,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: (joined || canJoin) && !finished ? _toggleJoin : null,
                  child: Text(
                    !joined && !canJoin ? (finished ? 'Event sudah selesai' : full ? 'Kuota penuh' : 'Pendaftaran ditutup') : label,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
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
    final (typeFg, typeBg) = _typeColors(e.type);
    final (timeFg, timeBg) = _timeColors(e.timeStatus);
    final (appFg, appBg) = _approvalColors(e.approval);

    return RefreshIndicator(
      color: SaColors.navyAnchor,
      onRefresh: _load,
      child: EvoraContainer(
        maxWidth: 880,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final posterHeight = math.min((constraints.maxWidth - 32) * 9 / 16, 360.0);
            return ListView(
              physics: saScrollPhysics,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
              children: [
                if (e.bannerUrl != null) ...[
                  Container(
                    height: posterHeight,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: const [
                        BoxShadow(color: Color(0x16161E2E), blurRadius: 20, offset: Offset(0, 8)),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.network(
                      e.bannerUrl!,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: SaColors.softBlue,
                        child: const Center(
                          child: Icon(Icons.image_not_supported_outlined, size: 40, color: SaColors.navyAnchor),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                // Kartu 1: Judul, Penyelenggara & Info Utama
                SaBentoCard(
                  radius: 24,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          saStatusPill(typeLabel(e.type), typeFg, typeBg),
                          if (approved) saStatusPill(timeLabel(e.timeStatus), timeFg, timeBg),
                          if (joined) saStatusPill('Terdaftar', SaColors.emerald, SaColors.emeraldBg),
                          if (!approved) saStatusPill(approvalLabel(e.approval), appFg, appBg),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        e.title,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          color: SaColors.ink,
                          letterSpacing: -0.4,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.groups_rounded, size: 16, color: SaColors.navyAnchor),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              '${e.orgName} · ${e.orgFaculty}',
                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: SaColors.navyAnchor),
                            ),
                          ),
                        ],
                      ),
                      if (e.rejectReason != null && e.approval == 'rejected') ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: SaColors.crimsonBg,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'Alasan penolakan: ${e.rejectReason}',
                            style: const TextStyle(color: SaColors.crimson, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                      const Padding(padding: EdgeInsets.symmetric(vertical: 14), child: Divider(height: 1, color: SaColors.border)),
                      _infoRow(Icons.schedule_rounded, 'Waktu Pelaksanaan', '${fmtDate(e.startAt)}\ns.d. ${fmtDate(e.endAt)}'),
                      const Divider(height: 1, indent: 54, color: SaColors.border),
                      if (e.locationType == 'online')
                        _infoRow(
                          Icons.videocam_rounded,
                          'Lokasi Online',
                          e.meetingUrl ?? 'Online',
                          onTap: e.meetingUrl == null ? null : () => openUrl(e.meetingUrl!),
                        )
                      else
                        _infoRow(Icons.place_rounded, 'Lokasi', e.location ?? 'Lokasi belum diisi'),
                      const Divider(height: 1, indent: 54, color: SaColors.border),
                      _infoRow(Icons.person_rounded, 'Penanggung Jawab', e.picName),
                      const Divider(height: 1, indent: 54, color: SaColors.border),
                      _infoRow(
                        Icons.phone_rounded,
                        'Telepon',
                        e.picPhone,
                        onTap: () => callPhone(e.picPhone),
                      ),
                      const Divider(height: 1, indent: 54, color: SaColors.border),
                      _infoRow(
                        Icons.chat_rounded,
                        'WhatsApp',
                        'Hubungi panitia via WhatsApp',
                        iconBg: SaColors.emeraldBg,
                        iconColor: SaColors.emerald,
                        onTap: () => openWhatsapp(e.picPhone, text: 'Halo, saya ingin bertanya tentang "${e.title}" di Evora'),
                      ),
                      if (_isUser && approved && e.type != 'donation' && joined && !finished) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                          decoration: BoxDecoration(
                            color: SaColors.canvas,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Ingatkan saya', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: SaColors.ink)),
                            subtitle: const Text(
                              'Notifikasi H-1 & 1 jam sebelum mulai',
                              style: TextStyle(fontSize: 12, color: SaColors.muted),
                            ),
                            activeThumbColor: SaColors.surface,
                            activeTrackColor: SaColors.navyAnchor,
                            value: _part!['reminder_enabled'] == true,
                            onChanged: _setReminder,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Kartu 2: Deskripsi Kegiatan
                SaBentoCard(
                  radius: 24,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Deskripsi Kegiatan',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: SaColors.ink, letterSpacing: -0.2),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        e.description,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: SaColors.ink, height: 1.55),
                      ),
                    ],
                  ),
                ),
                // Kartu 3: Pendaftaran & Kuota (jika wajib daftar)
                if (e.type == 'registration') ...[
                  const SizedBox(height: 14),
                  SaBentoCard(
                    radius: 24,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pendaftaran & Kuota',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: SaColors.ink, letterSpacing: -0.2),
                        ),
                        const SizedBox(height: 10),
                        _infoRow(
                          Icons.how_to_reg_rounded,
                          'Batas Pendaftaran',
                          fmtDate(e.registrationDeadline ?? e.startAt),
                          iconBg: SaColors.amberBg,
                          iconColor: SaColors.amber,
                        ),
                        if (e.quota != null) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Text('Kuota terisi', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: SaColors.muted)),
                              const Spacer(),
                              Text(
                                '$_count / ${e.quota}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: _count >= e.quota! ? SaColors.crimson : SaColors.navyAnchor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: e.quota! > 0 ? (_count / e.quota!).clamp(0.0, 1.0) : 0.0,
                              minHeight: 9,
                              backgroundColor: SaColors.canvas,
                              color: _count >= e.quota! ? SaColors.crimson : SaColors.navyAnchor,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                // Kartu Donasi
                if (e.type == 'donation' && _d != null) ...[
                  const SizedBox(height: 14),
                  SaBentoCard(
                    radius: 24,
                    padding: const EdgeInsets.all(20),
                    child: _donationSection(_d!),
                  ),
                ],
                // Tombol peserta untuk penyelenggara
                if (!_isUser && !_isSuper && e.type != 'donation' && approved) ...[
                  const SizedBox(height: 14),
                  SaBentoCard(
                    radius: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ParticipantsPage(eventId: e.id, title: e.title)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.people_alt_rounded, color: SaColors.navyAnchor, size: 21),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Lihat Daftar Peserta',
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: SaColors.ink),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: SaColors.muted),
                      ],
                    ),
                  ),
                ],
                // Aksi Super Admin
                if (_isSuper && (e.approval == 'pending' || e.approval == 'approved')) ...[
                  const SizedBox(height: 14),
                  _superActions(e),
                ],
                // Komentar
                if (approved) ...[
                  const SizedBox(height: 14),
                  _commentsSection(),
                ],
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: SaColors.emeraldBg, borderRadius: BorderRadius.circular(12)),
                child: const Icon(Icons.volunteer_activism_rounded, color: SaColors.emerald, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Informasi Donasi',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: SaColors.ink),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _infoRow(Icons.volunteer_activism_outlined, 'Penerima', d.recipientName, iconBg: SaColors.emeraldBg, iconColor: SaColors.emerald),
          if (d.purpose != null) _infoRow(Icons.flag_outlined, 'Tujuan', d.purpose!),
          if (d.targetAmount != null)
            _infoRow(Icons.savings_outlined, 'Target Dana', fmtRupiah(d.targetAmount!), iconBg: SaColors.emeraldBg, iconColor: SaColors.emerald),
          if (d.deadline != null) _infoRow(Icons.event_outlined, 'Batas Donasi', fmtDate(d.deadline!)),
          if (d.accountNumber != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SaColors.canvas,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${d.bankName ?? 'Rekening'} · a.n. ${d.accountHolder ?? '-'}',
                    style: const TextStyle(fontSize: 12.5, color: SaColors.muted, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: SelectableText(
                          d.accountNumber!,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: SaColors.navyAnchor,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Salin rekening',
                        icon: const Icon(Icons.copy_rounded, size: 20, color: SaColors.navyAnchor),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: d.accountNumber!));
                          toast(context, 'Nomor rekening disalin');
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (d.qrisUrl != null) ...[
            const SizedBox(height: 14),
            const Text('QRIS (ketuk untuk memperbesar)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: SaColors.muted)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => showDialog(
                context: context,
                builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(d.qrisUrl!))),
              ),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SaColors.canvas,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SizedBox(height: 180, child: Image.network(d.qrisUrl!, fit: BoxFit.contain)),
              ),
            ),
          ],
          if (d.transparencyNote != null) ...[
            const SizedBox(height: 12),
            Text('Transparansi: ${d.transparencyNote}', style: const TextStyle(fontSize: 13.5, height: 1.45, color: SaColors.ink)),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: SaColors.canvas,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Evora hanya wadah informasi. Kebenaran data, penggunaan dana, dan laporan donasi '
              'sepenuhnya menjadi tanggung jawab penyelenggara.',
              style: TextStyle(fontSize: 12, color: SaColors.muted, height: 1.45),
            ),
          ),
        ],
      );

  Widget _superActions(EventItem e) => SaBentoCard(
        radius: 22,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (e.approval == 'pending')
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: SaColors.navyAnchor,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Setujui', style: TextStyle(fontWeight: FontWeight.w700)),
                      onPressed: () => _review(true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: SaColors.crimson,
                        side: BorderSide(color: SaColors.crimson.withValues(alpha: .35)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Tolak', style: TextStyle(fontWeight: FontWeight.w700)),
                      onPressed: () => _review(false),
                    ),
                  ),
                ],
              ),
            if (e.approval == 'approved')
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: SaColors.crimson,
                  side: BorderSide(color: SaColors.crimson.withValues(alpha: .35)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.block_rounded, size: 18),
                label: const Text('Turunkan Event', style: TextStyle(fontWeight: FontWeight.w700)),
                onPressed: _takedown,
              ),
          ],
        ),
      );

  Widget _commentsSection() => SaBentoCard(
        radius: 24,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Komentar (${_comments.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: SaColors.ink, letterSpacing: -0.2),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cc,
                    maxLength: 500,
                    decoration: InputDecoration(
                      hintText: 'Tulis komentar...',
                      counterText: '',
                      filled: true,
                      fillColor: SaColors.canvas,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: SaColors.navyAnchor, width: 1.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 46,
                  width: 46,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: SaColors.navyAnchor,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: _sendComment,
                    child: const Icon(Icons.send_rounded, size: 19),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_comments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text('Belum ada komentar', style: TextStyle(color: SaColors.muted, fontSize: 13)),
                ),
              ),
            for (var i = 0; i < _comments.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 48, color: SaColors.border),
              _commentRow(_comments[i]),
            ],
          ],
        ),
      );

  Widget _commentRow(JMap cm) {
    final name = (cm['full_name'] ?? 'Pengguna') as String;
    final initial = (name.trim().isNotEmpty ? name.trim()[0] : 'P').toUpperCase();
    final canDel = _isSuper || cm['user_id'] == widget.me.id;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: SaColors.softBlue,
            child: Text(initial, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: SaColors.navyAnchor)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: SaColors.ink),
                      ),
                    ),
                    Text(
                      fmtDate(DateTime.parse(cm['created_at'] as String)),
                      style: const TextStyle(fontSize: 11, color: SaColors.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  cm['body'] as String,
                  style: const TextStyle(fontSize: 13.5, color: SaColors.ink, height: 1.4),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded, size: 18, color: SaColors.muted),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: (v) {
              if (v == 'del') {
                _guard(() async {
                  await Api.deleteComment(cm['id'] as String);
                  _comments = await Api.fetchComments(_e!.id);
                  if (mounted) setState(() {});
                });
              } else {
                _report(commentId: cm['id'] as String);
              }
            },
            itemBuilder: (_) => [
              if (canDel)
                const PopupMenuItem(
                  value: 'del',
                  child: Row(children: [
                    Icon(Icons.delete_outline_rounded, size: 17, color: SaColors.crimson),
                    SizedBox(width: 8),
                    Text('Hapus', style: TextStyle(color: SaColors.crimson, fontWeight: FontWeight.w600)),
                  ]),
                ),
              if (cm['user_id'] != widget.me.id)
                const PopupMenuItem(
                  value: 'rep',
                  child: Row(children: [
                    Icon(Icons.flag_outlined, size: 17, color: SaColors.amber),
                    SizedBox(width: 8),
                    Text('Laporkan'),
                  ]),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
