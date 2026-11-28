class AppConfig {
  // flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const oauthRedirect = 'io.supabase.evora://login-callback/';

  // Domain kampus. Validasi UTAMA ada di trigger database (schema.sql);
  // ini hanya untuk pesan error yang ramah di sisi client.
  static const mahasiswaDomain = 'mhs.unsoed.ac.id';
  static const staffDomain = 'unsoed.ac.id';
  static const googleDomainHint = 'unsoed.ac.id';

  static bool isCampusEmail(String email) {
    final e = email.toLowerCase();
    return e.endsWith('@$mahasiswaDomain') || e.endsWith('@$staffDomain');
  }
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
