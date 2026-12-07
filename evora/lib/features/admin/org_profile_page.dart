import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';
import '../auth/account_page.dart';

class OrgProfilePage extends StatefulWidget {
  final Profile me;
  const OrgProfilePage({super.key, required this.me});
  @override
  State<OrgProfilePage> createState() => _OrgProfilePageState();
}

class _OrgProfilePageState extends State<OrgProfilePage> {
  late Future<Org?> _f = Api.myOrg();

  @override
  Widget build(BuildContext context) => AsyncView<Org?>(
        future: _f,
        onRetry: () => setState(() {
          _f = Api.myOrg();
        }),
        builder: (c, org) => org == null
            ? const EmptyState(icon: Icons.link_off_rounded, text: 'Akun belum terhubung ke organisasi')
            : _OrgForm(org: org, me: widget.me),
      );
}

class _OrgForm extends StatefulWidget {
  final Org org;
  final Profile me;
  const _OrgForm({required this.org, required this.me});
  @override
  State<_OrgForm> createState() => _OrgFormState();
}

class _OrgFormState extends State<_OrgForm> {
  late final _name = TextEditingController(text: widget.org.name);
  late final _faculty = TextEditingController(text: widget.org.faculty);
  late final _leader = TextEditingController(text: widget.org.leaderName);
  late final _phone = TextEditingController(text: widget.org.contactPhone);
  late final _desc = TextEditingController(text: widget.org.description);
  late String? _logo = widget.org.logoUrl;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _faculty.dispose();
    _leader.dispose();
    _phone.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickLogo() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 600, imageQuality: 80);
    if (f == null) return;
    try {
      final url = await Api.uploadImage('logos', f);
      setState(() => _logo = url);
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty || _leader.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      return toast(context, 'Nama, ketua, dan nomor kontak wajib diisi');
    }
    setState(() => _saving = true);
    try {
      await Api.updateOrg(widget.org.id, {
        'name': _name.text.trim(),
        'faculty': _faculty.text.trim(),
        'leader_name': _leader.text.trim(),
        'contact_phone': _phone.text.trim(),
        'description': nz(_desc.text),
        'logo_url': _logo,
      });
      if (mounted) toast(context, 'Profil organisasi disimpan');
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _tf(TextEditingController c, String l, IconData icon, {int lines = 1, TextInputType? t}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          controller: c,
          maxLines: lines,
          keyboardType: t,
          decoration: InputDecoration(
            labelText: l,
            prefixIcon: lines == 1 ? Icon(icon, size: 20) : null,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => EvoraContainer(
        maxWidth: 680,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            EvoraCard(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                GestureDetector(
                  onTap: _pickLogo,
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundColor: EvoraColors.softBlue,
                        backgroundImage: _logo == null ? null : NetworkImage(_logo!),
                        child: _logo == null
                            ? const Icon(Icons.groups_outlined, size: 36, color: EvoraColors.primaryNavy)
                            : null,
                      ),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: EvoraColors.primaryNavy,
                          shape: BoxShape.circle,
                          border: Border.all(color: EvoraColors.white, width: 2),
                        ),
                        child: const Icon(Icons.photo_camera_outlined, size: 15, color: EvoraColors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Ketuk untuk ganti logo',
                  style: TextStyle(fontSize: 12.5, color: EvoraColors.secondaryText),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            EvoraCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Profil Organisasi', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 16),
                  _tf(_name, 'Nama organisasi', Icons.groups_outlined),
                  _tf(_faculty, 'Fakultas', Icons.account_balance_outlined),
                  _tf(_leader, 'Ketua organisasi', Icons.person_outline_rounded),
                  _tf(_phone, 'Nomor kontak', Icons.phone_outlined, t: TextInputType.phone),
                  _tf(_desc, 'Deskripsi organisasi', Icons.notes_rounded, lines: 3),
                  const SizedBox(height: 4),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: EvoraColors.white),
                          )
                        : const Text('Simpan'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            EvoraCard(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AccountPage(me: widget.me))),
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: EvoraColors.softBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.key_outlined, color: EvoraColors.primaryNavy, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text(
                      'Email & password login',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: EvoraColors.mainText),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.me.email,
                      style: const TextStyle(fontSize: 13, color: EvoraColors.secondaryText),
                    ),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: EvoraColors.secondaryText),
              ]),
            ),
            const SizedBox(height: 24),
          ],
        ),
      );
}
