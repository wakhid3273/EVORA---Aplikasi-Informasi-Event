import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config.dart';
import 'core/reminders.dart';
import 'core/theme.dart';
import 'data/auth_repository.dart';
import 'features/auth/account_page.dart';
import 'features/auth/login_page.dart';
import 'features/shells/shells.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await Supabase.initialize(url: AppConfig.supabaseUrl, anonKey: AppConfig.supabaseAnonKey);
  await Reminders.init();
  runApp(const ProviderScope(child: EvoraApp()));
}

class EvoraApp extends StatelessWidget {
  const EvoraApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Evora',
        debugShowCheckedModeBanner: false,
        theme: buildEvoraTheme(),
        home: const AuthGate(),
      );
}

/// Menentukan halaman dari session + role di tabel profiles.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(authStateProvider);
    if (Supabase.instance.client.auth.currentSession == null) return const LoginPage();

    return ref.watch(profileProvider).when(
          loading: () => const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: EvoraColors.primaryBlue),
            ),
          ),
          error: (e, _) => Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: EvoraColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: EvoraColors.border),
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(
                          color: EvoraColors.dangerSoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.error_outline_rounded, color: EvoraColors.danger, size: 28),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Gagal memuat profil',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: EvoraColors.mainText),
                      ),
                      const SizedBox(height: 16),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        OutlinedButton(
                          onPressed: () => ref.read(authRepoProvider).signOut(),
                          child: const Text('Keluar'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () => ref.invalidate(profileProvider),
                          child: const Text('Coba lagi'),
                        ),
                      ]),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          data: (p) {
            if (p == null) return const LoginPage();
            if (p.role == UserRole.admin && p.mustChangePassword) return AccountPage(me: p, forced: true);
            return switch (p.role) {
              UserRole.superAdmin => SuperAdminShell(me: p),
              UserRole.admin => AdminShell(me: p),
              UserRole.user => UserShell(me: p),
            };
          },
        );
  }
}
