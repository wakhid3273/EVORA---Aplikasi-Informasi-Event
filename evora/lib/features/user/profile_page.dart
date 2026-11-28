import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import 'org_request_page.dart';

class ProfilePage extends ConsumerStatefulWidget {
  final Profile me;
  const ProfilePage({super.key, required this.me});
  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  late final _name = TextEditingController(text: widget.me.fullName);
  late final _phone = TextEditingController(text: widget.me.phone);
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await Api.updateMyProfile(name: nz(_name.text), phone: nz(_phone.text));
      ref.invalidate(profileProvider);
      if (mounted) toast(context, 'Profil disimpan');
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(radius: 28, child: Icon(Icons.person, size: 30)),
          title: Text(widget.me.fullName ?? 'Pengguna Unsoed'),
          subtitle: Text(widget.me.email),
        ),
        const SizedBox(height: 8),
        TextField(controller: _name, decoration: const InputDecoration(labelText: 'Nama', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Nomor HP (opsional)', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        FilledButton(onPressed: _saving ? null : _save, child: const Text('Simpan profil')),
        const Divider(height: 36),
        Card(
          child: ListTile(
            leading: const Icon(Icons.groups),
            title: const Text('Ajukan Akun Organisasi'),
            subtitle: const Text('Punya organisasi yang ingin mengadakan event atau donasi?'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrgRequestPage())),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
            onPressed: () => ref.read(authRepoProvider).signOut(), icon: const Icon(Icons.logout), label: const Text('Keluar')),
      ]);
}
