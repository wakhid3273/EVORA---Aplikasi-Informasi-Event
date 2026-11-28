# Evora - Info Event & Donasi Kampus Unsoed

Flutter + Dart + Supabase. 3 role: super_admin, admin (penyelenggara), user.

## 1. Supabase
1. Buat project di supabase.com.
2. SQL Editor -> jalankan seluruh `supabase/schema.sql`.
3. Authentication -> Providers -> aktifkan **Google** (Client ID/Secret dari Google Cloud Console).
   Authentication -> URL Configuration -> Redirect URLs: `io.supabase.evora://login-callback/`
4. Deploy Edge Functions:
   ```
   supabase functions deploy approve-organization
   supabase functions deploy update-account
   ```
5. Seed super admin + 1 organisasi demo (sekali, dari laptop): lihat komentar di `scripts/seed.mjs`.
   **Service role key jangan pernah masuk ke app / GitHub.**

## 2. Flutter
```
flutter create . --project-name evora --org id.ac.unsoed
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://xxx.supabase.co --dart-define=SUPABASE_ANON_KEY=xxx
```

### Android (`android/app/src/main/AndroidManifest.xml`)
Di dalam `<manifest>`:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```
Di dalam `<activity>` (deep link login Google):
```xml
<intent-filter>
  <action android:name="android.intent.action.VIEW"/>
  <category android:name="android.intent.category.DEFAULT"/>
  <category android:name="android.intent.category.BROWSABLE"/>
  <data android:scheme="io.supabase.evora" android:host="login-callback"/>
</intent-filter>
```
Di dalam `<application>` (agar pengingat tetap jalan):
```xml
<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
  <intent-filter><action android:name="android.intent.action.BOOT_COMPLETED"/></intent-filter>
</receiver>
```
`android/app/build.gradle`: `compileOptions { coreLibraryDesugaringEnabled true }` dan
`dependencies { coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.0.4' }`
(wajib untuk flutter_local_notifications).

### iOS (`ios/Runner/Info.plist`)
Tambahkan URL scheme `io.supabase.evora`.

## 3. Alur utama
- **User**: login Google (@mhs.unsoed.ac.id / @unsoed.ac.id; dicek juga oleh trigger DB) -> cari/filter event, simpan, komentar, "Saya akan ikut" / "Daftar", pengingat, laporkan.
- **Ajukan organisasi**: user -> Profil -> Ajukan Akun Organisasi -> super admin verifikasi (tombol WA) -> setujui -> email & password masuk ke **Notifikasi** pemohon (tampil sekali).
- **Penyelenggara**: login email+password (wajib ganti password pertama) -> buat event umum / wajib daftar / donasi -> ajukan -> super admin ACC. Edit setelah ACC tidak perlu ACC ulang.
- **Super admin**: dashboard statistik, daftar event (berlangsung/akan datang/selesai), persetujuan organisasi & event, moderasi laporan, kelola organisasi (aktif/nonaktif, reset password).

| Role | Dibuat oleh | Login |
|---|---|---|
| user | otomatis saat login Google | Google |
| admin | Edge Function approve-organization | email+password |
| super_admin | scripts/seed.mjs | email+password |
