import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils.dart';
import '../../data/api.dart';
import '../../data/auth_repository.dart';

/// Ganti email & password akun penyelenggara / super admin.
/// forced = true: muncul otomatis saat login pertama (wajib ganti password).
class AccountPage extends ConsumerStatefulWidget {
  final Profile me;
  final bool forced;
  const AccountPage({super.key, required this.me, this.forced = false});
  @override
  ConsumerState<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends ConsumerState<AccountPage> {
  late final _email = TextEditingController(text: widget.me.email);
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _saving = false;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final emailChanged = _email.text.trim().toLowerCase() != widget.me.email.toLowerCase();
    final passFilled = _pass.text.isNotEmpty;
    if (!emailChanged && !passFilled) {
      toast(context, 'Tidak ada perubahan');
      return;
    }
    setState(() => _saving = true);
    try {
      await Api.updateAccount(email: emailChanged ? _email.text.trim() : null, password: passFilled ? _pass.text : null);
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

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.forced ? 'Ganti Password Awal' : 'Akun Login'),
          automaticallyImplyLeading: !widget.forced,
          actions: [
            if (widget.forced)
              TextButton(onPressed: () => ref.read(authRepoProvider).signOut(), child: const Text('Keluar')),
          ],
        ),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            if (widget.forced)
              const Card(
                  child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Demi keamanan, ganti password bawaan sebelum memakai akun penyelenggara. '
                          'Email login juga boleh diganti.'))),
            const SizedBox(height: 8),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email login', border: OutlineInputBorder()),
              validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pass,
              obscureText: true,
              decoration: InputDecoration(
                  labelText: widget.forced ? 'Password baru' : 'Password baru (kosongkan jika tidak diganti)',
                  border: const OutlineInputBorder()),
              validator: (v) {
                if (widget.forced && (v == null || v.isEmpty)) return 'Wajib diisi';
                if (v != null && v.isNotEmpty && v.length < 8) return 'Minimal 8 karakter';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _pass2,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Ulangi password baru', border: OutlineInputBorder()),
              validator: (v) => v != _pass.text ? 'Password tidak sama' : null,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Simpan'),
            ),
            const SizedBox(height: 8),
            const Text('Satu akun organisasi dipakai bersama. Bagikan kredensial hanya ke pengurus yang berwenang.',
                style: TextStyle(fontSize: 12, color: Colors.grey)),
          ]),
        ),
      );
}
