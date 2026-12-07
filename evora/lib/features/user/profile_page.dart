import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../widgets/common.dart';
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

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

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
  Widget build(BuildContext context) => EvoraContainer(
        maxWidth: 640,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            EvoraCard(
              padding: const EdgeInsets.all(20),
              child: Row(children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: EvoraColors.softBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_outline_rounded, size: 28, color: EvoraColors.primaryNavy),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      widget.me.fullName ?? 'Pengguna',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.me.email,
                      style: const TextStyle(fontSize: 13, color: EvoraColors.secondaryText),
                    ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            EvoraCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Informasi Profil', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'Nama',
                      prefixIcon: Icon(Icons.badge_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor HP (opsional)',
                      prefixIcon: Icon(Icons.phone_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: EvoraColors.white),
                          )
                        : const Text('Simpan profil'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            EvoraCard(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrgRequestPage())),
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: EvoraColors.softBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.groups_outlined, color: EvoraColors.primaryNavy, size: 22),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      'Ajukan Akun Organisasi',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: EvoraColors.mainText),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Punya organisasi yang ingin mengadakan event atau donasi?',
                      style: TextStyle(fontSize: 13, color: EvoraColors.secondaryText),
                    ),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: EvoraColors.secondaryText),
              ]),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: EvoraColors.danger,
                side: BorderSide(color: EvoraColors.danger.withValues(alpha: .3)),
              ),
              onPressed: () => ref.read(authRepoProvider).signOut(),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Keluar'),
            ),
          ],
        ),
      );
}
