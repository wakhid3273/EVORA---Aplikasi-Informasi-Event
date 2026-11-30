import 'package:flutter/material.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

class OrgRequestPage extends StatefulWidget {
  const OrgRequestPage({super.key});
  @override
  State<OrgRequestPage> createState() => _OrgRequestPageState();
}

class _OrgRequestPageState extends State<OrgRequestPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _faculty = TextEditingController();
  final _leader = TextEditingController(), _phone = TextEditingController();
  late Future<List<OrgRequest>> _f = Api.myRequests();
  bool _saving = false;

  Future<void> _submit(bool hasPending) async {
    if (hasPending) {
      toast(context, 'Masih ada pengajuan yang menunggu verifikasi');
      return;
    }
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await Api.submitOrgRequest(
          orgName: _name.text.trim(), faculty: _faculty.text.trim(), leader: _leader.text.trim(), phone: _phone.text.trim());
      _name.clear(); _faculty.clear(); _leader.clear(); _phone.clear();
      if (mounted) toast(context, 'Pengajuan terkirim. Hasilnya akan masuk ke notifikasi Anda.');
      setState(() { _f = Api.myRequests(); });
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(TextEditingController c, String l, {TextInputType? type}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          keyboardType: type,
          decoration: InputDecoration(labelText: l, border: const OutlineInputBorder()),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Ajukan Akun Organisasi')),
        body: AsyncView<List<OrgRequest>>(
          future: _f,
          onRetry: () => setState(() { _f = Api.myRequests(); }),
          builder: (c, list) {
            final hasPending = list.any((r) => r.status == 'pending');
            return ListView(padding: const EdgeInsets.all(16), children: [
              const Text('Isi data organisasi Anda. Super admin akan memverifikasi, lalu akun penyelenggara '
                  '(email & password) dikirim lewat notifikasi di aplikasi ini.'),
              const SizedBox(height: 16),
              Form(
                key: _form,
                child: Column(children: [
                  _field(_name, 'Nama organisasi'),
                  _field(_faculty, 'Fakultas (atau "Universitas")'),
                  _field(_leader, 'Nama ketua organisasi'),
                  _field(_phone, 'Nomor yang bisa dihubungi', type: TextInputType.phone),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saving ? null : () => _submit(hasPending),
                      child: Text(hasPending ? 'Menunggu verifikasi...' : 'Kirim Pengajuan'),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 24),
              Text('Riwayat pengajuan', style: Theme.of(context).textTheme.titleMedium),
              if (list.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Belum ada pengajuan')),
              for (final r in list)
                Card(
                  child: ListTile(
                    title: Text('${r.orgName} - ${r.faculty}'),
                    subtitle: Text([
                      'Diajukan ${fmtDate(r.createdAt)}',
                      if (r.rejectReason != null) 'Alasan: ${r.rejectReason}',
                    ].join('\n')),
                    isThreeLine: r.rejectReason != null,
                    trailing: pill(
                        switch (r.status) { 'approved' => 'Disetujui', 'rejected' => 'Ditolak', _ => 'Menunggu' },
                        switch (r.status) { 'approved' => Colors.green, 'rejected' => Colors.red, _ => Colors.amber.shade900 }),
                  ),
                ),
            ]);
          },
        ),
      );
}
