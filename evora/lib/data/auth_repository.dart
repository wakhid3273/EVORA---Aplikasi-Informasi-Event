import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config.dart';

class Profile {
  final String id, email;
  final String? fullName, phone;
  final UserRole role;
  final bool mustChangePassword;
  Profile({required this.id, required this.email, this.fullName, this.phone,
      required this.role, required this.mustChangePassword});

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'], email: m['email'], fullName: m['full_name'], phone: m['phone'],
        role: UserRole.parse(m['role']), mustChangePassword: m['must_change_password'] ?? false);
}

class AuthRepository {
  final SupabaseClient _c = Supabase.instance.client;

  /// Daftar user baru (email apa pun). Mengembalikan true jika masih perlu verifikasi email
  /// (terjadi hanya kalau "Confirm email" di Supabase dalam keadaan aktif).
  Future<bool> signUp(String email, String password, String name) async {
    final res = await _c.auth.signUp(
        email: email.trim(), password: password, data: {'full_name': name.trim()});
    return res.session == null;
  }

  /// Semua role (user, penyelenggara, super admin) masuk dengan email + password.
  Future<void> signInWithPassword(String email, String password) =>
      _c.auth.signInWithPassword(email: email.trim(), password: password);

  Future<void> signOut() => _c.auth.signOut();

  Future<Profile?> fetchProfile() async {
    final u = _c.auth.currentUser;
    if (u == null) return null;
    final row = await _c.from('profiles').select().eq('id', u.id).single();
    return Profile.fromMap(row);
  }

  Future<void> changePassword(String newPassword) async {
    await _c.auth.updateUser(UserAttributes(password: newPassword));
    await _c.from('profiles').update({'must_change_password': false}).eq('id', _c.auth.currentUser!.id);
  }
}

final authRepoProvider = Provider((_) => AuthRepository());

final authStateProvider =
    StreamProvider<AuthState>((_) => Supabase.instance.client.auth.onAuthStateChange);

final profileProvider = FutureProvider<Profile?>((ref) async {
  ref.watch(authStateProvider); // refresh saat login/logout
  return ref.read(authRepoProvider).fetchProfile();
});
