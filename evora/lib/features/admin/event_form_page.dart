import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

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
        lastDate: DateTime(now.year + 3));
    if (d == null || !mounted) return null;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(init ?? now),
      initialEntryMode: TimePickerEntryMode.inputOnly,
    );
    if (t == null) return null;
    return DateTime(d.year, d.month, d.day, t.hour, t.minute);
  }

  Future<XFile?> _pickImage() => ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80);

  String _fmtWib(DateTime d) => '${fmtDay(wibToUtc(d))}, ${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')} WIB';

  Widget _dateField(String label, DateTime? v, void Function(DateTime?) set, {bool optional = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () async {
            final r = await _pickDateTime(v);
            if (r != null) setState(() => set(r));
          },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label + (optional ? ' (opsional)' : ''),
              border: const OutlineInputBorder(),
              suffixIcon: v != null && optional
                  ? IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => set(null)))
                  : const Icon(Icons.calendar_month),
            ),
            child: Text(v == null ? 'Pilih tanggal & jam' : _fmtWib(v)),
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
          decoration: InputDecoration(labelText: l + (required ? '' : ' (opsional)'), border: const OutlineInputBorder()),
          validator: validator ?? (required ? (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null : null),
        ),
      );

  Widget _imageField(String label, String? url, XFile? file, VoidCallback pick, VoidCallback clear) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label),
          const SizedBox(height: 6),
          if (file != null) Text('Dipilih: ${file.name}') else if (url != null) SizedBox(height: 120, child: Image.network(url)),
          Row(children: [
            OutlinedButton.icon(onPressed: pick, icon: const Icon(Icons.image), label: Text(file != null || url != null ? 'Ganti' : 'Pilih gambar')),
            if (file != null || url != null) TextButton(onPressed: clear, child: const Text('Hapus')),
          ]),
        ]),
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

  @override
  Widget build(BuildContext context) {
    final a = _ex?.approval;
    final cancelled = a == 'cancelled';
    final canResubmit = _ex == null || a == 'draft' || a == 'rejected';
    return Scaffold(
      appBar: AppBar(title: Text(_ex == null ? 'Buat Event' : 'Edit Event')),
      body: cancelled
          ? const EmptyState(icon: Icons.block, text: 'Event yang dibatalkan tidak bisa diedit.')
          : Form(
              key: _form,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                if (a == 'approved')
                  const Card(
                      child: Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Event ini sudah disetujui. Perubahan langsung tayang tanpa ACC ulang.'))),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _type,
                  decoration: const InputDecoration(labelText: 'Jenis kegiatan', border: OutlineInputBorder()),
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
                _dateField('Waktu mulai (WIB)', _start, (v) => _start = v),
                _dateField('Waktu selesai (WIB)', _end, (v) => _end = v),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'offline', label: Text('Offline'), icon: Icon(Icons.place)),
                    ButtonSegment(value: 'online', label: Text('Online'), icon: Icon(Icons.videocam)),
                  ],
                  selected: {_locType},
                  onSelectionChanged: (s) => setState(() => _locType = s.first),
                ),
                const SizedBox(height: 12),
                if (_locType == 'offline') _text(_location, 'Lokasi') else _text(_meeting, 'Link meeting / streaming', type: TextInputType.url),
                _imageField('Poster / banner', _bannerUrl, _bannerFile, () async {
                  final f = await _pickImage();
                  if (f != null) setState(() => _bannerFile = f);
                }, () => setState(() { _bannerFile = null; _bannerUrl = null; })),
                if (_type == 'registration') ...[
                  _text(_quota, 'Kuota peserta', required: false, type: TextInputType.number,
                      validator: (v) => (v != null && v.isNotEmpty && (int.tryParse(v) ?? 0) <= 0) ? 'Harus angka > 0' : null),
                  _dateField('Batas pendaftaran (WIB)', _regDeadline, (v) => _regDeadline = v, optional: true),
                  const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text('Jika batas pendaftaran kosong, pendaftaran ditutup saat event dimulai.', style: TextStyle(fontSize: 12))),
                ],
                if (_type == 'donation') ...[
                  const Divider(),
                  Text('Data Donasi', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  if (_loadingDonation) const LinearProgressIndicator(),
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
                  }, () => setState(() { _qrisFile = null; _qrisUrl = null; })),
                  _text(_transparency, 'Keterangan transparansi (laporan dana, konfirmasi transfer, dll)', required: false, lines: 3),
                  const Text('Isi minimal nomor rekening atau QRIS. Transparansi dana adalah tanggung jawab penyelenggara.',
                      style: TextStyle(fontSize: 12)),
                ],
                const Divider(height: 32),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _agreed,
                  onChanged: (v) => setState(() => _agreed = v ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Saya menyatakan data di atas benar dan bertanggung jawab penuh atas kegiatan ini. '
                      'Evora hanya wadah informasi.'),
                ),
                const SizedBox(height: 12),
                if (canResubmit) ...[
                  FilledButton.icon(
                      onPressed: _saving ? null : () => _save(true),
                      icon: const Icon(Icons.send),
                      label: Text(a == 'rejected' ? 'Simpan & Ajukan Ulang' : 'Simpan & Ajukan ke Super Admin')),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: _saving ? null : () => _save(false), child: const Text('Simpan saja')),
                ] else
                  FilledButton(onPressed: _saving ? null : () => _save(false), child: const Text('Simpan Perubahan')),
                if (_saving) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
              ]),
            ),
    );
  }
}
