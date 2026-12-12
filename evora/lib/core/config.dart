class AppConfig {
  // flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://pcacdntiztajtwmkfqou.supabase.co',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_swHU84YBWc-FpaEI8efigQ__EPEcuif',
  );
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
