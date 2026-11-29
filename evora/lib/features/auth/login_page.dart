import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils.dart';
import '../../data/auth_repository.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _register = false, _loading = false, _hide = true;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final repo = ref.read(authRepoProvider);
    try {
      if (_register) {
        final needsConfirm = await repo.signUp(_email.text, _pass.text, _name.text);
        if (needsConfirm && mounted) {
          toast(context, 'Akun dibuat. Cek email untuk verifikasi, lalu masuk.');
          setState(() => _register = false);
        }
      } else {
        await repo.signInWithPassword(_email.text, _pass.text);
      }
    } catch (e) {
      var m = errMsg(e);
      if (m.contains('Invalid login credentials')) m = 'Email atau password salah';
      if (m.contains('already registered')) m = 'Email sudah terdaftar, silakan masuk';
      if (mounted) toast(context, m);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _form,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('Evora', style: Theme.of(context).textTheme.displaySmall),
                    const SizedBox(height: 4),
                    const Text('Info kegiatan & donasi kampus'),
                    const SizedBox(height: 28),
                    if (_register) ...[
                      TextFormField(
                        controller: _name,
                        decoration: const InputDecoration(labelText: 'Nama', border: OutlineInputBorder()),
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                      validator: (v) => (v == null || !v.contains('@')) ? 'Email tidak valid' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _pass,
                      obscureText: _hide,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                            icon: Icon(_hide ? Icons.visibility : Icons.visibility_off),
                            onPressed: () => setState(() => _hide = !_hide)),
                      ),
                      validator: (v) => (v == null || v.length < (_register ? 8 : 1))
                          ? (_register ? 'Minimal 8 karakter' : 'Wajib diisi')
                          : null,
                    ),
                    if (_register) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _pass2,
                        obscureText: _hide,
                        decoration: const InputDecoration(labelText: 'Ulangi password', border: OutlineInputBorder()),
                        validator: (v) => v != _pass.text ? 'Password tidak sama' : null,
                      ),
                    ],
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(_register ? 'Daftar' : 'Masuk'),
                      ),
                    ),
                    TextButton(
                      onPressed: _loading ? null : () => setState(() => _register = !_register),
                      child: Text(_register ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar'),
                    ),
                    const SizedBox(height: 4),
                    const Text('Akun penyelenggara & super admin juga masuk lewat form ini.',
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}
