import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config.dart';
import 'core/reminders.dart';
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
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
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
          loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (e, _) => Scaffold(
            body: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Gagal memuat profil'),
                TextButton(onPressed: () => ref.invalidate(profileProvider), child: const Text('Coba lagi')),
                TextButton(onPressed: () => ref.read(authRepoProvider).signOut(), child: const Text('Keluar')),
              ]),
            ),
          ),
          data: (p) {
            if (p == null) return const LoginPage();
            if (p.role == UserRole.user && !AppConfig.isCampusEmail(p.email)) {
              Future.microtask(() => ref.read(authRepoProvider).signOut());
              return const LoginPage();
            }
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
