import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/auth_repository.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _showOrgLogin = false, _loading = false;

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _loading = true);
    try {
      await job();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal masuk: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(authRepoProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Evora', style: Theme.of(context).textTheme.displaySmall),
                const SizedBox(height: 4),
                const Text('Info kegiatan & donasi kampus Unsoed'),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: _loading ? null : () => _run(repo.signInWithGoogle),
                  icon: const Icon(Icons.login),
                  label: const Text('Masuk dengan email Unsoed'),
                ),
                const SizedBox(height: 8),
                const Text('Hanya @mhs.unsoed.ac.id dan @unsoed.ac.id',
                    style: TextStyle(fontSize: 12)),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () => setState(() => _showOrgLogin = !_showOrgLogin),
                  child: const Text('Masuk sebagai penyelenggara / super admin'),
                ),
                if (_showOrgLogin) ...[
                  TextField(controller: _email, keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email akun')),
                  TextField(controller: _pass, obscureText: true,
                      decoration: const InputDecoration(labelText: 'Password')),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _loading
                        ? null
                        : () => _run(() => repo.signInWithPassword(_email.text, _pass.text)),
                    child: _loading
                        ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Masuk'),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
