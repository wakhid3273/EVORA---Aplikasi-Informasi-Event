import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';
import '../../widgets/common.dart';
import '../super_admin/super_admin_ui.dart';

/// Ganti email & password akun penyelenggara / super admin.
/// forced = true: muncul otomatis saat login pertama (wajib ganti password).
class AccountPage extends ConsumerStatefulWidget {
  final Profile me;
  final bool forced;
  final String? avatarUrl;
  const AccountPage({super.key, required this.me, this.forced = false, this.avatarUrl});

  @override
  ConsumerState<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends ConsumerState<AccountPage> {
  late final _email = TextEditingController(text: widget.me.email);
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _saving = false;
  bool _hidePass = true;
  late String? _avatarUrl = widget.avatarUrl;

  @override
  void initState() {
    super.initState();
    if (_avatarUrl == null && widget.me.role == UserRole.admin) {
      _loadOrgAvatar();
    }
  }

  Future<void> _loadOrgAvatar() async {
    try {
      final org = await Api.myOrg();
      if (mounted && org?.logoUrl != null) {
        setState(() => _avatarUrl = org!.logoUrl);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final canEditEmail = widget.me.role == UserRole.superAdmin;
    final emailChanged = canEditEmail && _email.text.trim().toLowerCase() != widget.me.email.toLowerCase();
    final passFilled = _pass.text.isNotEmpty;
    if (!emailChanged && !passFilled) {
      toast(context, 'Tidak ada perubahan');
      return;
    }
    setState(() => _saving = true);
    try {
      await Api.updateAccount(
        email: emailChanged ? _email.text.trim() : null,
        password: passFilled ? _pass.text : null,
      );
      ref.invalidate(profileProvider);
      if (!mounted) return;
      toast(context, 'Akun berhasil diperbarui');
      if (!widget.forced) Navigator.pop(context);
    } catch (e) {
      if (mounted) toast(context, errMsg(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _deco(String label, IconData icon, {Widget? suffix}) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 19, color: SaColors.muted),
        suffixIcon: suffix,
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

  @override
  Widget build(BuildContext context) {
    final isSuper = widget.me.role == UserRole.superAdmin;
    final displayName = (widget.me.fullName ?? '').trim().isNotEmpty
        ? widget.me.fullName!.trim()
        : (isSuper ? 'Super Admin' : 'Penyelenggara');
    final initial = displayName[0].toUpperCase();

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
                  if (!widget.forced) ...[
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
                  ],
                  Expanded(
                    child: Text(
                      widget.forced ? 'Ganti Password Awal' : 'Akun Login',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: SaColors.ink,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  if (widget.forced)
                    TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: SaColors.crimson),
                      onPressed: () => ref.read(authRepoProvider).signOut(),
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('Keluar', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: EvoraContainer(
              maxWidth: 560,
              child: Form(
                key: _form,
                child: ListView(
                  physics: saScrollPhysics,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  children: [
                    SaBentoCard(
                      radius: 22,
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: SaColors.softBlue,
                            backgroundImage: _avatarUrl == null ? null : NetworkImage(_avatarUrl!),
                            child: _avatarUrl != null
                                ? null
                                : Text(
                                    initial,
                                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: SaColors.navyAnchor),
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
                                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: SaColors.ink),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.me.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5, color: SaColors.muted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          saStatusPill(
                            isSuper ? 'Super Admin' : 'Penyelenggara',
                            SaColors.navyAnchor,
                            SaColors.softBlue,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (widget.forced) ...[
                      SaBentoCard(
                        radius: 20,
                        color: SaColors.softBlue,
                        padding: const EdgeInsets.all(15),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.shield_outlined, color: SaColors.navyAnchor, size: 21),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Demi keamanan, ganti password bawaan sebelum memakai akun penyelenggara.',
                                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: SaColors.navyAnchor, height: 1.45),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    SaBentoCard(
                      radius: 24,
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Kredensial Akun',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: SaColors.ink, letterSpacing: -0.2),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _email,
                            enabled: isSuper,
                            keyboardType: TextInputType.emailAddress,
                            decoration: _deco(
                              isSuper ? 'Email login' : 'Email login (dikelola Super Admin)',
                              Icons.mail_outline_rounded,
                            ),
                            validator: isSuper
                                ? (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null
                                : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _pass,
                            obscureText: _hidePass,
                            decoration: _deco(
                              widget.forced ? 'Password baru' : 'Password baru (opsional)',
                              Icons.lock_outline_rounded,
                              suffix: IconButton(
                                icon: Icon(
                                  _hidePass ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                  size: 19,
                                  color: SaColors.muted,
                                ),
                                onPressed: () => setState(() => _hidePass = !_hidePass),
                              ),
                            ),
                            validator: (v) {
                              if (widget.forced && (v == null || v.isEmpty)) return 'Wajib diisi';
                              if (v != null && v.isNotEmpty && v.length < 8) return 'Minimal 8 karakter';
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _pass2,
                            obscureText: _hidePass,
                            decoration: _deco('Ulangi password baru', Icons.lock_outline_rounded),
                            validator: (v) => v != _pass.text ? 'Password tidak sama' : null,
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 50,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: SaColors.navyAnchor,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                              ),
                              onPressed: _saving ? null : _save,
                              child: _saving
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: SaColors.surface),
                                    )
                                  : const Text('Simpan Perubahan', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        isSuper
                            ? 'Jaga kerahasiaan email dan password akun Super Admin Anda.'
                            : 'Satu akun organisasi dipakai bersama. Bagikan kredensial hanya ke pengurus yang berwenang.',
                        style: const TextStyle(fontSize: 12, color: SaColors.muted),
                      ),
                    ),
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
