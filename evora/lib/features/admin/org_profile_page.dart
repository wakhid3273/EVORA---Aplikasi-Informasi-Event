import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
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
        onRetry: () => setState(() { _f = Api.myOrg(); }),
        builder: (c, org) => org == null
            ? const EmptyState(icon: Icons.link_off, text: 'Akun belum terhubung ke organisasi')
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
        'name': _name.text.trim(), 'faculty': _faculty.text.trim(), 'leader_name': _leader.text.trim(),
        'contact_phone': _phone.text.trim(), 'description': nz(_desc.text), 'logo_url': _logo,
      });
      if (mounted) toast(context, 'Profil organisasi disimpan');
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _tf(TextEditingController c, String l, {int lines = 1, TextInputType? t}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(controller: c, maxLines: lines, keyboardType: t, decoration: InputDecoration(labelText: l, border: const OutlineInputBorder())),
      );

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        Center(
          child: GestureDetector(
            onTap: _pickLogo,
            child: CircleAvatar(radius: 44, backgroundImage: _logo == null ? null : NetworkImage(_logo!), child: _logo == null ? const Icon(Icons.add_a_photo) : null),
          ),
        ),
        const SizedBox(height: 4),
        const Center(child: Text('Ketuk untuk ganti logo', style: TextStyle(fontSize: 12))),
        const SizedBox(height: 16),
        _tf(_name, 'Nama organisasi'),
        _tf(_faculty, 'Fakultas'),
        _tf(_leader, 'Ketua organisasi'),
        _tf(_phone, 'Nomor kontak', t: TextInputType.phone),
        _tf(_desc, 'Deskripsi organisasi', lines: 3),
        FilledButton(onPressed: _saving ? null : _save, child: const Text('Simpan')),
        const Divider(height: 32),
        Card(
          child: ListTile(
            leading: const Icon(Icons.key),
            title: const Text('Email & password login'),
            subtitle: Text(widget.me.email),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AccountPage(me: widget.me))),
          ),
        ),
      ]);
}
