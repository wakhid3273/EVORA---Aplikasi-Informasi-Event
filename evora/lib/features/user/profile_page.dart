import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../widgets/common.dart';
import '../super_admin/super_admin_ui.dart';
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

  InputDecoration _deco(String label, IconData icon) => InputDecoration(
        labelText: label,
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
      );

  @override
  Widget build(BuildContext context) {
    final displayName = (widget.me.fullName ?? '').trim().isNotEmpty ? widget.me.fullName!.trim() : 'Pengguna Evora';
    final initial = displayName[0].toUpperCase();

    return RefreshIndicator(
      color: SaColors.navyAnchor,
      onRefresh: () async {
        ref.invalidate(profileProvider);
      },
      child: EvoraContainer(
        maxWidth: 640,
        child: ListView(
          physics: saScrollPhysics,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 108),
          children: [
            SaBentoCard(
              radius: 24,
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: SaColors.softBlue,
                    child: Text(
                      initial,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: SaColors.navyAnchor),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: SaColors.ink,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.me.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: SaColors.muted),
                        ),
                        const SizedBox(height: 7),
                        saStatusPill('Mahasiswa / Umum', SaColors.navyAnchor, SaColors.softBlue),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SaBentoCard(
              radius: 24,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Informasi Profil',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: SaColors.ink, letterSpacing: -0.2),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _name,
                    decoration: _deco('Nama lengkap', Icons.badge_outlined),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: _deco('Nomor HP (opsional)', Icons.phone_outlined),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: SaColors.navyAnchor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: SaColors.surface),
                            )
                          : const Icon(Icons.save_outlined, size: 18),
                      label: Text(
                        _saving ? 'Menyimpan...' : 'Simpan Profil',
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SaBentoCard(
              radius: 22,
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrgRequestPage())),
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: SaColors.softBlue,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.groups_rounded, color: SaColors.navyAnchor, size: 22),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ajukan Akun Organisasi',
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: SaColors.ink),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Ingin mempublikasikan event atau donasi atas nama organisasi?',
                          style: TextStyle(fontSize: 12.5, color: SaColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: SaColors.navyAnchor),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: SaColors.crimson,
                  side: BorderSide(color: SaColors.crimson.withValues(alpha: .35)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                ),
                onPressed: () => ref.read(authRepoProvider).signOut(),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Keluar dari Akun', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
