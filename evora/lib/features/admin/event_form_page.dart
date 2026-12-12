import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../super_admin/super_admin_ui.dart';

class EventFormPage extends StatefulWidget {
  final Org org;
  final EventItem? existing;
  const EventFormPage({super.key, required this.org, this.existing});
  @override
  State<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends State<EventFormPage> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _picName = TextEditingController(text: widget.existing?.picName ?? widget.org.leaderName);
  late final _picPhone = TextEditingController(text: widget.existing?.picPhone ?? widget.org.contactPhone);
  late final _desc = TextEditingController(text: widget.existing?.description);
  late final _location = TextEditingController(text: widget.existing?.location);
  late final _meeting = TextEditingController(text: widget.existing?.meetingUrl);
  late final _quota = TextEditingController(text: widget.existing?.quota?.toString());
  final _recipient = TextEditingController(), _bank = TextEditingController(), _accNo = TextEditingController();
  final _accHolder = TextEditingController(), _target = TextEditingController();
  final _purpose = TextEditingController(), _transparency = TextEditingController();

  String _type = 'info', _locType = 'offline';
  DateTime? _start, _end, _regDeadline, _donDeadline; // semua dalam WIB
  String? _bannerUrl, _qrisUrl;
  XFile? _bannerFile, _qrisFile;
  bool _agreed = false, _saving = false, _loadingDonation = false;

  EventItem? get _ex => widget.existing;

  @override
  void initState() {
    super.initState();
    final e = _ex;
    if (e != null) {
      _type = e.type;
      _locType = e.locationType;
      _start = toWib(e.startAt);
      _end = toWib(e.endAt);
      _regDeadline = e.registrationDeadline == null ? null : toWib(e.registrationDeadline!);
      _bannerUrl = e.bannerUrl;
      _agreed = true;
      if (e.type == 'donation') _loadDonation(e.id);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _picName.dispose();
    _picPhone.dispose();
    _desc.dispose();
    _location.dispose();
    _meeting.dispose();
    _quota.dispose();
    _recipient.dispose();
    _bank.dispose();
    _accNo.dispose();
    _accHolder.dispose();
    _target.dispose();
    _purpose.dispose();
    _transparency.dispose();
    super.dispose();
  }

  Future<void> _loadDonation(String id) async {
    setState(() => _loadingDonation = true);
    try {
      final d = await Api.fetchDonation(id);
      if (d != null && mounted) {
        _recipient.text = d.recipientName;
        _bank.text = d.bankName ?? '';
        _accNo.text = d.accountNumber ?? '';
        _accHolder.text = d.accountHolder ?? '';
        _target.text = d.targetAmount?.toString() ?? '';
        _purpose.text = d.purpose ?? '';
        _transparency.text = d.transparencyNote ?? '';
        _qrisUrl = d.qrisUrl;
        _donDeadline = d.deadline == null ? null : toWib(d.deadline!);
      }
    } finally {
      if (mounted) setState(() => _loadingDonation = false);
    }
  }

  Future<DateTime?> _pickDateTime(DateTime? init) async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: init ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      builder: (ctx, child) => SafeArea(child: child ?? const SizedBox.shrink()),
    );
    if (d == null || !mounted) return null;
    final t = await showDialog<TimeOfDay>(
      context: context,
      builder: (_) => _TimeInputDialog(initial: TimeOfDay.fromDateTime(init ?? now)),
    );
    if (t == null) return null;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  Future<XFile?> _pickImage() => ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80);

  String _fmtWib(DateTime d) => '${fmtDay(wibToUtc(d))}, ${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')} WIB';

  InputDecoration _softDeco(String label, {Widget? prefixIcon, Widget? suffixIcon}) => InputDecoration(
        labelText: label,
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: SaColors.canvas,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SaColors.navyAnchor, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SaColors.crimson, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: SaColors.crimson, width: 1.5),
        ),
      );

  Widget _dateField(String label, DateTime? v, void Function(DateTime?) set, {bool optional = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () async {
            final r = await _pickDateTime(v);
            if (r != null) setState(() => set(r));
          },
          child: InputDecorator(
            decoration: _softDeco(
              label + (optional ? ' (opsional)' : ''),
              prefixIcon: const Icon(Icons.calendar_month_outlined, size: 19, color: SaColors.muted),
              suffixIcon: v != null && optional
                  ? IconButton(icon: const Icon(Icons.clear_rounded, size: 18), onPressed: () => setState(() => set(null)))
                  : const Icon(Icons.edit_calendar_outlined, size: 18, color: SaColors.muted),
            ),
            child: Text(
              v == null ? 'Pilih tanggal & jam' : _fmtWib(v),
              style: TextStyle(
                color: v == null ? SaColors.muted : SaColors.ink,
                fontWeight: v == null ? FontWeight.w500 : FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ),
      );

  Widget _text(TextEditingController c, String l,
          {bool required = true, int lines = 1, TextInputType? type, String? Function(String?)? validator}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          maxLines: lines,
          keyboardType: type,
          decoration: _softDeco(l + (required ? '' : ' (opsional)')),
          validator: validator ?? (required ? (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null : null),
        ),
      );

  Widget _imageField(String label, String? url, XFile? file, VoidCallback pick, VoidCallback clear) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: EvoraColors.lightBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: EvoraColors.border),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: EvoraColors.mainText)),
            const SizedBox(height: 8),
            if (file != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  const Icon(Icons.image_outlined, size: 18, color: EvoraColors.primaryBlue),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Dipilih: ${file.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: EvoraColors.primaryNavy),
                    ),
                  ),
                ]),
              )
            else if (url != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(height: 130, child: Image.network(url, fit: BoxFit.cover)),
                ),
              ),
            Row(children: [
              OutlinedButton.icon(
                onPressed: pick,
                icon: const Icon(Icons.image_outlined, size: 18),
                label: Text(file != null || url != null ? 'Ganti' : 'Pilih gambar'),
              ),
              if (file != null || url != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: EvoraColors.danger),
                  onPressed: clear,
                  child: const Text('Hapus'),
                ),
              ],
            ]),
          ]),
        ),
      );

  Future<void> _save(bool submit) async {
    if (!_form.currentState!.validate()) return;
    if (_start == null || _end == null) return toast(context, 'Waktu mulai dan selesai wajib diisi');
    if (!_end!.isAfter(_start!)) return toast(context, 'Waktu selesai harus setelah waktu mulai');
    if (!_agreed) return toast(context, 'Centang pernyataan tanggung jawab terlebih dahulu');
    if (_type == 'registration' && _regDeadline != null && _regDeadline!.isAfter(_start!)) {
      return toast(context, 'Batas pendaftaran harus sebelum event dimulai');
    }
    if (_type == 'donation' && _accNo.text.trim().isEmpty && _qrisFile == null && _qrisUrl == null) {
      return toast(context, 'Isi nomor rekening atau unggah QRIS');
    }
    setState(() => _saving = true);
    try {
      var banner = _bannerUrl, qris = _qrisUrl;
      if (_bannerFile != null) banner = await Api.uploadImage('banners', _bannerFile!);
      if (_qrisFile != null) qris = await Api.uploadImage('qris', _qrisFile!);

      final data = <String, dynamic>{
        'organization_id': widget.org.id,
        'title': _title.text.trim(),
        'pic_name': _picName.text.trim(),
        'pic_phone': _picPhone.text.trim(),
        'description': _desc.text.trim(),
        'start_at': wibToUtc(_start!).toIso8601String(),
        'end_at': wibToUtc(_end!).toIso8601String(),
        'event_type': _type,
        'location_type': _locType,
        'location': _locType == 'offline' ? nz(_location.text) : null,
        'meeting_url': _locType == 'online' ? nz(_meeting.text) : null,
        'banner_url': banner,
        'quota': _type == 'registration' ? int.tryParse(_quota.text.trim()) : null,
        'registration_deadline': _type == 'registration' && _regDeadline != null ? wibToUtc(_regDeadline!).toIso8601String() : null,
        'agreed_terms': true,
      };
      final id = await Api.saveEvent(data, id: _ex?.id);

      if (_type == 'donation') {
        await Api.saveDonation({
          'event_id': id,
          'recipient_name': _recipient.text.trim(),
          'bank_name': nz(_bank.text),
          'account_number': nz(_accNo.text),
          'account_holder': nz(_accHolder.text),
          'qris_url': qris,
          'target_amount': int.tryParse(_target.text.replaceAll('.', '').trim()),
          'deadline': _donDeadline == null ? null : wibToUtc(_donDeadline!).toIso8601String(),
          'purpose': nz(_purpose.text),
          'transparency_note': nz(_transparency.text),
        });
      } else if (_ex?.type == 'donation') {
        await Api.deleteDonation(id);
      }

      final a = _ex?.approval;
      if (submit && (_ex == null || a == 'draft' || a == 'rejected')) {
        await Api.setEventApproval(id, 'pending');
      }
      if (!mounted) return;
      toast(context, submit ? 'Disimpan & diajukan ke super admin' : 'Tersimpan');
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _sectionTitle(IconData icon, String title, String subtitle) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: EvoraColors.softBlue,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: EvoraColors.primaryNavy),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: EvoraColors.primaryNavy),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 12, color: EvoraColors.secondaryText),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final a = _ex?.approval;
    final cancelled = a == 'cancelled';
    final canResubmit = _ex == null || a == 'draft' || a == 'rejected';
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
                    child: Text(
                      _ex == null ? 'Buat Event' : 'Edit Event',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: SaColors.ink,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: cancelled
                ? const EmptyState(icon: Icons.block_rounded, text: 'Event yang dibatalkan tidak bisa diedit.')
                : EvoraContainer(
                    maxWidth: 740,
                    child: Form(
                      key: _form,
                      child: ListView(
                        physics: saScrollPhysics,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          if (a == 'approved') ...[
                            SaBentoCard(
                              radius: 20,
                              color: SaColors.softBlue,
                              padding: const EdgeInsets.all(14),
                              child: const Row(children: [
                                Icon(Icons.info_outline_rounded, color: SaColors.navyAnchor, size: 20),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Event ini sudah disetujui. Perubahan langsung tayang tanpa ACC ulang.',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: SaColors.navyAnchor),
                                  ),
                                ),
                              ]),
                            ),
                            const SizedBox(height: 14),
                          ],
                          SaBentoCard(
                            radius: 24,
                            padding: const EdgeInsets.all(18),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              _sectionTitle(Icons.article_outlined, 'Informasi Dasar', 'Jenis, judul, penanggung jawab & deskripsi'),
                              DropdownButtonFormField<String>(
                                initialValue: _type,
                                isExpanded: true,
                                decoration: _softDeco('Jenis kegiatan'),
                                items: const [
                                  DropdownMenuItem(value: 'info', child: Text('Event Umum (boleh ikut / tidak)')),
                                  DropdownMenuItem(value: 'registration', child: Text('Event Wajib Daftar')),
                                  DropdownMenuItem(value: 'donation', child: Text('Donasi')),
                                ],
                                onChanged: (v) => setState(() => _type = v!),
                              ),
                              const SizedBox(height: 12),
                              _text(_title, 'Nama kegiatan'),
                              _text(_picName, 'Penanggung jawab'),
                              _text(_picPhone, 'Nomor telepon penanggung jawab', type: TextInputType.phone),
                              _text(_desc, 'Deskripsi kegiatan', lines: 5),
                            ]),
                          ),
                          const SizedBox(height: 14),
                          SaBentoCard(
                            radius: 24,
                            padding: const EdgeInsets.all(18),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              _sectionTitle(Icons.schedule_rounded, 'Waktu, Lokasi & Media', 'Jadwal pelaksanaan (WIB) dan poster acara'),
                              _dateField('Waktu mulai (WIB)', _start, (v) => _start = v),
                              _dateField('Waktu selesai (WIB)', _end, (v) => _end = v),
                              SaSegmentedTabs(
                                index: _locType == 'offline' ? 0 : 1,
                                onChanged: (idx) => setState(() => _locType = idx == 0 ? 'offline' : 'online'),
                                tabs: const [
                                  (label: 'Offline', count: null),
                                  (label: 'Online', count: null),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (_locType == 'offline')
                                _text(_location, 'Lokasi')
                              else
                                _text(_meeting, 'Link meeting / streaming', type: TextInputType.url),
                              _imageField('Poster / banner', _bannerUrl, _bannerFile, () async {
                                final f = await _pickImage();
                                if (f != null) setState(() => _bannerFile = f);
                              }, () => setState(() {
                                    _bannerFile = null;
                                    _bannerUrl = null;
                                  })),
                            ]),
                          ),
                          if (_type == 'registration') ...[
                            const SizedBox(height: 14),
                            SaBentoCard(
                              radius: 24,
                              padding: const EdgeInsets.all(18),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                _sectionTitle(Icons.how_to_reg_rounded, 'Pengaturan Pendaftaran', 'Kuota peserta & batas waktu daftar'),
                                _text(_quota, 'Kuota peserta',
                                    required: false,
                                    type: TextInputType.number,
                                    validator: (v) => (v != null && v.isNotEmpty && (int.tryParse(v) ?? 0) <= 0) ? 'Harus angka > 0' : null),
                                _dateField('Batas pendaftaran (WIB)', _regDeadline, (v) => _regDeadline = v, optional: true),
                                const Text(
                                  'Jika batas pendaftaran kosong, pendaftaran ditutup saat event dimulai.',
                                  style: TextStyle(fontSize: 12, color: SaColors.muted),
                                ),
                              ]),
                            ),
                          ],
                          if (_type == 'donation') ...[
                            const SizedBox(height: 14),
                            SaBentoCard(
                              radius: 24,
                              padding: const EdgeInsets.all(18),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                _sectionTitle(Icons.volunteer_activism_outlined, 'Data Donasi', 'Rekening, QRIS & catatan transparansi'),
                                if (_loadingDonation)
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 12),
                                    child: LinearProgressIndicator(color: SaColors.navyAnchor),
                                  ),
                                _text(_recipient, 'Nama penerima donasi'),
                                _text(_purpose, 'Tujuan donasi', required: false, lines: 2),
                                _text(_target, 'Target dana (Rp)', required: false, type: TextInputType.number),
                                _dateField('Batas waktu donasi (WIB)', _donDeadline, (v) => _donDeadline = v, optional: true),
                                _text(_bank, 'Nama bank / e-wallet', required: false),
                                _text(_accNo, 'Nomor rekening', required: false, type: TextInputType.number),
                                _text(_accHolder, 'Atas nama', required: false),
                                _imageField('QRIS', _qrisUrl, _qrisFile, () async {
                                  final f = await _pickImage();
                                  if (f != null) setState(() => _qrisFile = f);
                                }, () => setState(() {
                                      _qrisFile = null;
                                      _qrisUrl = null;
                                    })),
                                _text(_transparency, 'Keterangan transparansi (laporan dana, konfirmasi transfer, dll)', required: false, lines: 3),
                                const Text(
                                  'Isi minimal nomor rekening atau QRIS. Transparansi dana adalah tanggung jawab penyelenggara.',
                                  style: TextStyle(fontSize: 12, color: SaColors.muted),
                                ),
                              ]),
                            ),
                          ],
                          const SizedBox(height: 14),
                          SaBentoCard(
                            radius: 24,
                            padding: const EdgeInsets.all(18),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              _sectionTitle(Icons.verified_outlined, 'Konfirmasi & Publikasi', 'Pastikan seluruh informasi sudah benar'),
                              CheckboxListTile(
                                contentPadding: EdgeInsets.zero,
                                value: _agreed,
                                activeColor: SaColors.navyAnchor,
                                onChanged: (v) => setState(() => _agreed = v ?? false),
                                controlAffinity: ListTileControlAffinity.leading,
                                title: const Text(
                                  'Saya menyatakan data di atas benar dan bertanggung jawab penuh atas kegiatan ini. '
                                  'Evora hanya wadah informasi.',
                                  style: TextStyle(fontSize: 13, height: 1.45, color: SaColors.ink),
                                ),
                              ),
                              const SizedBox(height: 14),
                              if (canResubmit) ...[
                                SizedBox(
                                  height: 50,
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: SaColors.navyAnchor,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                    ),
                                    onPressed: _saving ? null : () => _save(true),
                                    icon: const Icon(Icons.send_rounded, size: 18),
                                    label: Text(
                                      a == 'rejected' ? 'Simpan & Ajukan Ulang' : 'Simpan & Ajukan ke Super Admin',
                                      style: const TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 46,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: SaColors.navyAnchor,
                                      side: const BorderSide(color: SaColors.border),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                    ),
                                    onPressed: _saving ? null : () => _save(false),
                                    child: const Text('Simpan sebagai Draft', style: TextStyle(fontWeight: FontWeight.w600)),
                                  ),
                                ),
                              ] else
                                SizedBox(
                                  height: 50,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: SaColors.navyAnchor,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                    ),
                                    onPressed: _saving ? null : () => _save(false),
                                    child: const Text('Simpan Perubahan', style: TextStyle(fontWeight: FontWeight.w700)),
                                  ),
                                ),
                              if (_saving)
                                const Padding(
                                  padding: EdgeInsets.only(top: 14),
                                  child: Center(child: CircularProgressIndicator(color: SaColors.navyAnchor)),
                                ),
                            ]),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _TimeInputDialog extends StatefulWidget {
  final TimeOfDay initial;
  const _TimeInputDialog({required this.initial});

  @override
  State<_TimeInputDialog> createState() => _TimeInputDialogState();
}

class _TimeInputDialogState extends State<_TimeInputDialog> {
  late final TextEditingController _hour = TextEditingController(
    text: widget.initial.hour.toString().padLeft(2, '0'),
  );
  late final TextEditingController _minute = TextEditingController(
    text: widget.initial.minute.toString().padLeft(2, '0'),
  );
  String? _error;

  @override
  void dispose() {
    _hour.dispose();
    _minute.dispose();
    super.dispose();
  }

  void _confirm() {
    final hText = _hour.text.trim();
    final mText = _minute.text.trim();
    if (hText.isEmpty || mText.isEmpty) {
      setState(() => _error = 'Jam dan menit wajib diisi');
      return;
    }
    final h = int.tryParse(hText);
    final m = int.tryParse(mText);
    if (h == null || h < 0 || h > 23) {
      setState(() => _error = 'Jam harus antara 00 sampai 23');
      return;
    }
    if (m == null || m < 0 || m > 59) {
      setState(() => _error = 'Menit harus antara 00 sampai 59');
      return;
    }
    Navigator.pop(context, TimeOfDay(hour: h, minute: m));
  }

  Widget _timeBox(TextEditingController ctrl, String caption, {TextInputAction action = TextInputAction.next, VoidCallback? onSubmit}) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 88,
            child: TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              textInputAction: action,
              onSubmitted: onSubmit == null ? null : (_) => onSubmit(),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(2),
              ],
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: EvoraColors.primaryNavy,
                letterSpacing: 1,
              ),
              decoration: const InputDecoration(
                contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 14),
                counterText: '',
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(caption, style: const TextStyle(fontSize: 12, color: EvoraColors.secondaryText)),
        ],
      );

  @override
  Widget build(BuildContext context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: SafeArea(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Pilih Waktu (WIB)',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: EvoraColors.mainText),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Masukkan jam dan menit dalam format 24 jam',
                    style: TextStyle(fontSize: 12.5, color: EvoraColors.secondaryText),
                  ),
                  const SizedBox(height: 20),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _timeBox(_hour, 'Jam (00–23)'),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          child: Text(
                            ':',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: EvoraColors.primaryNavy,
                            ),
                          ),
                        ),
                        _timeBox(_minute, 'Menit (00–59)', action: TextInputAction.done, onSubmit: _confirm),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: EvoraColors.danger),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: _confirm,
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
