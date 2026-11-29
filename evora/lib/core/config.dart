class AppConfig {
  // flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
}

enum UserRole {
  user,
  admin,
  superAdmin;

  static UserRole parse(String s) => switch (s) {
        'super_admin' => UserRole.superAdmin,
        'admin' => UserRole.admin,
        _ => UserRole.user,
      };
}
