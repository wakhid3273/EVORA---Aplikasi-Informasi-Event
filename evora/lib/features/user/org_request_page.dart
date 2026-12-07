import 'package:flutter/material.dart';
import '../../core/theme.dart';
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

  @override
  void dispose() {
    _name.dispose();
    _faculty.dispose();
    _leader.dispose();
    _phone.dispose();
    super.dispose();
  }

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
      _name.clear();
      _faculty.clear();
      _leader.clear();
      _phone.clear();
      if (mounted) toast(context, 'Pengajuan terkirim. Hasilnya akan masuk ke notifikasi Anda.');
      setState(() {
        _f = Api.myRequests();
      });
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(TextEditingController c, String l, IconData icon, {TextInputType? type}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: c,
          keyboardType: type,
          decoration: InputDecoration(
            labelText: l,
            prefixIcon: Icon(icon, size: 20),
          ),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Ajukan Akun Organisasi')),
        body: EvoraContainer(
          maxWidth: 680,
          child: AsyncView<List<OrgRequest>>(
            future: _f,
            onRetry: () => setState(() {
              _f = Api.myRequests();
            }),
            builder: (c, list) {
              final hasPending = list.any((r) => r.status == 'pending');
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  EvoraCard(
                    color: EvoraColors.softBlue.withValues(alpha: .45),
                    borderColor: EvoraColors.primaryBlue.withValues(alpha: .25),
                    padding: const EdgeInsets.all(16),
                    child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.info_outline_rounded, color: EvoraColors.primaryNavy, size: 20),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Isi data organisasi Anda. Super admin akan memverifikasi, lalu akun penyelenggara '
                          '(email & password) dikirim lewat notifikasi di aplikasi ini.',
                          style: TextStyle(fontSize: 13.5, color: EvoraColors.primaryNavy, height: 1.45),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  EvoraCard(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Data Organisasi', style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 16),
                          _field(_name, 'Nama organisasi', Icons.groups_outlined),
                          _field(_faculty, 'Fakultas (atau "Universitas")', Icons.account_balance_outlined),
                          _field(_leader, 'Nama ketua organisasi', Icons.person_outline_rounded),
                          _field(_phone, 'Nomor yang bisa dihubungi', Icons.phone_outlined, type: TextInputType.phone),
                          const SizedBox(height: 4),
                          FilledButton(
                            onPressed: _saving ? null : () => _submit(hasPending),
                            child: Text(hasPending ? 'Menunggu verifikasi...' : 'Kirim Pengajuan'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text('Riwayat pengajuan', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  if (list.isEmpty)
                    const EvoraCard(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text('Belum ada pengajuan', style: TextStyle(color: EvoraColors.secondaryText)),
                      ),
                    ),
                  for (final r in list)
                    EvoraCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(
                            child: Text(
                              '${r.orgName} - ${r.faculty}',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: EvoraColors.mainText),
                            ),
                          ),
                          const SizedBox(width: 8),
                          pill(
                            switch (r.status) { 'approved' => 'Disetujui', 'rejected' => 'Ditolak', _ => 'Menunggu' },
                            switch (r.status) {
                              'approved' => EvoraColors.success,
                              'rejected' => EvoraColors.danger,
                              _ => EvoraColors.warning
                            },
                          ),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                          'Diajukan ${fmtDate(r.createdAt)}',
                          style: const TextStyle(fontSize: 13, color: EvoraColors.secondaryText),
                        ),
                        if (r.rejectReason != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: EvoraColors.dangerSoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Alasan: ${r.rejectReason}',
                              style: const TextStyle(fontSize: 13, color: EvoraColors.danger),
                            ),
                          ),
                        ],
                      ]),
                    ),
                ],
              );
            },
          ),
        ),
      );
}
