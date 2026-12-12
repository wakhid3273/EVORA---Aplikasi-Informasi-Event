import 'package:flutter/material.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../super_admin/super_admin_ui.dart';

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

  void _reload() => setState(() {
        _f = Api.myRequests();
      });

  Future<void> _submit(bool hasPending) async {
    if (hasPending) {
      toast(context, 'Masih ada pengajuan yang menunggu verifikasi');
      return;
    }
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await Api.submitOrgRequest(
        orgName: _name.text.trim(),
        faculty: _faculty.text.trim(),
        leader: _leader.text.trim(),
        phone: _phone.text.trim(),
      );
      _name.clear();
      _faculty.clear();
      _leader.clear();
      _phone.clear();
      if (mounted) toast(context, 'Pengajuan terkirim. Hasilnya akan masuk ke notifikasi Anda.');
      _reload();
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(TextEditingController c, String l, IconData icon, {TextInputType? type}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: c,
          keyboardType: type,
          decoration: InputDecoration(
            labelText: l,
            prefixIcon: Icon(icon, size: 19, color: SaColors.muted),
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
          ),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: SaColors.canvas,
        resizeToAvoidBottomInset: true,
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
                    const Expanded(
                      child: Text(
                        'Ajukan Organisasi',
                        style: TextStyle(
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
              child: RefreshIndicator(
                color: SaColors.navyAnchor,
                onRefresh: () async {
                  _reload();
                  await _f;
                },
                child: EvoraContainer(
                  maxWidth: 680,
                  child: AsyncView<List<OrgRequest>>(
                    future: _f,
                    onRetry: _reload,
                    builder: (c, list) {
                      final hasPending = list.any((r) => r.status == 'pending');
                      return ListView(
                        physics: saScrollPhysics,
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          SaBentoCard(
                            radius: 20,
                            color: SaColors.softBlue,
                            padding: const EdgeInsets.all(15),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.info_outline_rounded, color: SaColors.navyAnchor, size: 20),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Isi data organisasi Anda. Super admin akan memverifikasi, lalu akun penyelenggara '
                                    '(email & password) dikirim lewat notifikasi di aplikasi ini.',
                                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: SaColors.navyAnchor, height: 1.45),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          SaBentoCard(
                            radius: 24,
                            padding: const EdgeInsets.all(20),
                            child: Form(
                              key: _form,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Text(
                                    'Data Organisasi',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: SaColors.ink, letterSpacing: -0.2),
                                  ),
                                  const SizedBox(height: 16),
                                  _field(_name, 'Nama organisasi', Icons.groups_outlined),
                                  _field(_faculty, 'Fakultas (atau "Universitas")', Icons.account_balance_outlined),
                                  _field(_leader, 'Nama ketua organisasi', Icons.person_outline_rounded),
                                  _field(_phone, 'Nomor yang bisa dihubungi (WA)', Icons.phone_outlined, type: TextInputType.phone),
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    height: 50,
                                    child: FilledButton.icon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: SaColors.navyAnchor,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                                      ),
                                      onPressed: _saving ? null : () => _submit(hasPending),
                                      icon: Icon(hasPending ? Icons.hourglass_top_rounded : Icons.send_rounded, size: 18),
                                      label: Text(
                                        hasPending ? 'Menunggu Verifikasi...' : 'Kirim Pengajuan',
                                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Padding(
                            padding: EdgeInsets.only(left: 4, bottom: 10),
                            child: Text(
                              'Riwayat Pengajuan',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: SaColors.ink),
                            ),
                          ),
                          if (list.isEmpty)
                            const SaBentoCard(
                              radius: 20,
                              padding: EdgeInsets.all(20),
                              child: Center(
                                child: Text('Belum ada pengajuan', style: TextStyle(color: SaColors.muted)),
                              ),
                            ),
                          for (final r in list) _buildHistoryCard(r),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildHistoryCard(OrgRequest r) {
    final initial = (r.orgName.trim().isNotEmpty ? r.orgName.trim()[0] : 'O').toUpperCase();
    final (stLabel, fg, bg) = switch (r.status) {
      'approved' => ('Disetujui', SaColors.emerald, SaColors.emeraldBg),
      'rejected' => ('Ditolak', SaColors.crimson, SaColors.crimsonBg),
      _ => ('Menunggu', SaColors.amber, SaColors.amberBg),
    };

    return SaBentoCard(
      radius: 22,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: SaColors.softBlue,
                child: Text(
                  initial,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: SaColors.navyAnchor),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.orgName,
                      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: SaColors.ink),
                    ),
                    Text(
                      '${r.faculty} · ${fmtDate(r.createdAt)}',
                      style: const TextStyle(fontSize: 12, color: SaColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              saStatusPill(stLabel, fg, bg),
            ],
          ),
          if (r.rejectReason != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: SaColors.crimsonBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Alasan penolakan: ${r.rejectReason}',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: SaColors.crimson),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
