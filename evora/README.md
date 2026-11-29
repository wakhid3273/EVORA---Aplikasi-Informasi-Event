# Evora

Aplikasi mobile **info kegiatan & donasi kampus**, dibuat dengan **Flutter + Dart + Supabase** untuk tugas kelompok mata kuliah Pemrograman Mobile.

Penyelenggara (organisasi kampus) memasang informasi kegiatan atau donasi, super admin memverifikasinya, lalu mahasiswa melihat, mencari, menyimpan, mengomentari, dan mendaftar/mengikuti kegiatan.

**Tim:** Wakhid, Zahra, Rajendra, Haydar

---

## Daftar Isi
1. [Fitur](#1-fitur)
2. [Akun demo](#2-akun-demo)
3. [Teknologi & struktur proyek](#3-teknologi--struktur-proyek)
4. [Menjalankan dari nol](#4-menjalankan-dari-nol)
5. [Skenario uji coba](#5-skenario-uji-coba)
6. [Aturan bisnis](#6-aturan-bisnis)
7. [Keamanan](#7-keamanan)
8. [Pemecahan masalah](#8-pemecahan-masalah)
9. [Keterbatasan & pengembangan lanjut](#9-keterbatasan--pengembangan-lanjut)

---

## 1. Fitur

Ada 3 peran (role):

### User (mahasiswa / umum)
- Daftar dan masuk dengan email + password (email apa pun).
- Daftar event dengan **pencarian** dan filter: jenis, status waktu, organisasi.
- Detail event: banner, waktu (WIB), lokasi atau link online, penanggung jawab (telepon/WhatsApp).
- **Simpan (bookmark)**, **komentar**, dan **laporkan** event atau komentar.
- Tombol **"Saya akan ikut"** (event umum) atau **"Daftar"** (event wajib daftar, dengan kuota dan batas pendaftaran).
- **Pengingat** H-1 dan 1 jam sebelum acara (notifikasi lokal, bisa dihidupkan/dimatikan per event; hanya di HP).
- Info donasi: nomor rekening (bisa disalin), QRIS, target dana, catatan transparansi.
- **Ajukan akun organisasi** (menu Profil) dan lihat statusnya.
- Kotak notifikasi (hasil pengajuan organisasi, dll).

### Penyelenggara (admin organisasi)
- Satu akun per organisasi, bisa dipakai bersama pengurus.
- Wajib ganti password saat login pertama; bisa mengganti email dan password.
- Buat dan edit event dengan 3 jenis: **Event Umum**, **Wajib Daftar**, **Donasi**.
- Upload banner dan QRIS, atur kuota, batas pendaftaran, lokasi offline/online.
- Ajukan ke super admin, ajukan ulang jika ditolak, batalkan, hapus.
- Lihat daftar peserta. Edit setelah disetujui **tidak perlu ACC ulang**.
- Profil organisasi (nama, fakultas, ketua, kontak, logo).

### Super admin (tim pengembang)
- **Dashboard** statistik: event berlangsung / akan datang / selesai, menunggu ACC, pengguna, organisasi, grafik per jenis dan per bulan.
- Daftar semua event per status waktu.
- **Persetujuan**: pengajuan organisasi (ada tombol verifikasi via WhatsApp) dan event (alasan penolakan opsional).
- **Moderasi**: tindak lanjut laporan (hapus komentar / turunkan event).
- **Organisasi**: aktifkan/nonaktifkan, reset password penyelenggara.

---

## 2. Akun demo

> Semua akun demo dibuat oleh `scripts/seed.mjs` dan memakai **satu password yang sama**, yaitu nilai `SUPER_PASSWORD` saat seed dijalankan.
> Isi sendiri password yang kalian pakai di baris ini: **`________________`**
> (contoh di panduan: `GantiPasswordKuat123`)

| Peran | Email | Password | Catatan |
|---|---|---|---|
| Super admin | `wakhid@super.admin` | sesuai `SUPER_PASSWORD` | Langsung ke dashboard |
| Super admin | `zahra@super.admin` | sesuai `SUPER_PASSWORD` | |
| Super admin | `rajendra@super.admin` | sesuai `SUPER_PASSWORD` | |
| Super admin | `haydar@super.admin` | sesuai `SUPER_PASSWORD` | |
| Penyelenggara | `hmif.ft@evora.demo` | sesuai `SUPER_PASSWORD` | HMIF Fakultas Teknik. **Wajib ganti password** saat login pertama; catat password barunya |
| User | (daftar sendiri) | (bebas, min. 8 karakter) | Menu **Belum punya akun? Daftar** |

Domain `@super.admin` dan `@evora.demo` bukan email sungguhan (tidak bisa menerima email). Akun tersebut hanya dibuat lewat seed, tidak bisa didaftarkan dari aplikasi.

**Akun penyelenggara tambahan** tidak dibuat lewat seed:
1. User mengajukan di **Profil → Ajukan Akun Organisasi**.
2. Super admin menyetujui di tab **Persetujuan** (email akun dibuatkan, mis. `hmif.fakultas.teknik@evora.id`).
3. Email dan password awal muncul di **Notifikasi** user pemohon (**tampil sekali**, lalu dihapus dari sistem).

---

## 3. Teknologi & struktur proyek

| Bagian | Teknologi |
|---|---|
| Aplikasi | Flutter (Dart), Material 3, Riverpod (state sesi/profil) |
| Backend | Supabase: Auth, Postgres (RLS), Storage, Edge Functions |
| Notifikasi | flutter_local_notifications + timezone (lokal, tanpa Firebase) |
| Lainnya | image_picker, url_launcher, intl |

```
evora/
├── lib/
│   ├── main.dart                  # inisialisasi + AuthGate (pilih halaman sesuai role)
│   ├── core/                      # config, utils (format WIB, dialog), reminders
│   ├── data/                      # models, api (semua query Supabase), auth_repository
│   ├── widgets/common.dart        # EventCard, chip, AsyncView, EmptyState
│   └── features/
│       ├── auth/                  # login/daftar, ganti email & password
│       ├── common/                # detail event, notifikasi
│       ├── user/                  # beranda, tersimpan, profil, ajukan organisasi
│       ├── admin/                 # event saya, form event, peserta, profil organisasi
│       ├── super_admin/           # dashboard, semua event, persetujuan, moderasi, organisasi
│       └── shells/shells.dart     # navigasi bawah per role
├── supabase/
│   ├── schema.sql                 # tabel, RLS, trigger, fungsi, storage (JALANKAN INI)
│   ├── fix_provisioning.sql       # arsip perbaikan (sudah termasuk di schema.sql)
│   ├── fix_open_signup.sql        # arsip perbaikan (sudah termasuk di schema.sql)
│   └── functions/
│       ├── approve-organization/  # super admin menyetujui pengajuan -> buat akun penyelenggara
│       └── update-account/        # ganti email/password penyelenggara & reset oleh super admin
└── scripts/seed.mjs               # membuat 4 super admin + 1 organisasi demo
```

---

## 4. Menjalankan dari nol

### 4.1 Prasyarat
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (cek: `flutter doctor`)
- [Node.js LTS](https://nodejs.org) (untuk seed dan Supabase CLI)
- Akun [Supabase](https://supabase.com) (paket Free cukup)
- Untuk HP/emulator Android: Android Studio atau Android SDK. Untuk uji cepat cukup **Google Chrome**.

### 4.2 Supabase

**a. Buat project** di supabase.com (**New project**), pilih region Singapore, simpan password database.

**b. Jalankan schema.** Buka **SQL Editor → New query**, tempel seluruh isi `supabase/schema.sql`, klik **Run**. Hasil yang benar: *Success. No rows returned*. Jalankan hanya **sekali**.

**c. Matikan verifikasi email.** Di **Authentication → Sign In / Providers**, bagian atas halaman: biarkan **Allow new users to sign up** aktif dan **matikan Confirm email**. (Tanpa server email sendiri, Supabase tidak bisa mengirim email verifikasi ke pengguna umum.)

**d. Ambil kunci.** Di **Project Settings → API Keys** catat:
- **Project URL**
- **Publishable key** (`sb_publishable_...`), aman dipakai di aplikasi
- **Secret key** (`sb_secret_...`), **RAHASIA**. Hanya untuk seed, jangan dimasukkan ke aplikasi atau GitHub.

**e. Seed akun demo.** Di PowerShell, folder proyek (yang berisi `pubspec.yaml`):
```powershell
npm i @supabase/supabase-js
$env:SUPABASE_URL="https://<project-ref>.supabase.co"
$env:SERVICE_ROLE_KEY="sb_secret_ISI_PUNYAMU"
$env:SUPER_PASSWORD="PasswordUntukSemuaAkunDemo"
node scripts/seed.mjs
```
Harus muncul `OK` untuk 5 akun. Jika muncul *"already been registered"*, berarti akun sudah ada (aman).

**f. Deploy Edge Functions.**
```powershell
npx supabase login
npx supabase link --project-ref <project-ref>
npx supabase functions deploy approve-organization
npx supabase functions deploy update-account
```
Saat ditanya konfirmasi pilih **Yes**. Peringatan *"Docker is not running"* boleh diabaikan. Jika `link` meminta password database, isi password dari langkah (a).

### 4.3 Flutter

```powershell
flutter create . --project-name evora --platforms=android
flutter pub get
```
(Tambahkan `--platforms=web` bila ingin menjalankan di Chrome. Jangan menjalankan `flutter create` berulang tanpa perlu; jika `pub get` macet, batalkan dan pakai `flutter pub get --offline`.)

**Android saja** (lewati bila hanya memakai Chrome):

1. `android/app/build.gradle.kts` (atau `build.gradle`), aktifkan *desugaring*, wajib untuk fitur pengingat:
```kotlin
android {
    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```
2. `android/app/src/main/AndroidManifest.xml`, di bawah tag `<manifest>`:
```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
```
3. Agar pengingat tetap jalan setelah HP dinyalakan ulang, di dalam `<application>`:
```xml
<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"/>
<receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
  <intent-filter><action android:name="android.intent.action.BOOT_COMPLETED"/></intent-filter>
</receiver>
```

### 4.4 Menjalankan aplikasi

Ganti `<URL>` dan `<PUBLISHABLE_KEY>` dengan nilai dari langkah 4.2d (satu baris penuh):

**Chrome:**
```powershell
flutter run -d chrome --dart-define=SUPABASE_URL=<URL> --dart-define=SUPABASE_ANON_KEY=<PUBLISHABLE_KEY>
```

**HP Android (kabel USB):** aktifkan *Developer options → USB debugging*, sambungkan, cek `flutter devices`, lalu:
```powershell
flutter run -d <id-perangkat> --dart-define=SUPABASE_URL=<URL> --dart-define=SUPABASE_ANON_KEY=<PUBLISHABLE_KEY>
```

**Build APK** untuk dibagikan:
```powershell
flutter build apk --release --dart-define=SUPABASE_URL=<URL> --dart-define=SUPABASE_ANON_KEY=<PUBLISHABLE_KEY>
```
Hasil: `build/app/outputs/flutter-apk/app-release.apk`.

Catatan Chrome: fitur pengingat tidak aktif di web (hanya di HP). Jika menyetujui organisasi atau mengganti email gagal di Chrome, deploy ulang kedua Edge Function dari versi terbaru repo ini (sudah memuat header CORS yang lengkap).

---

## 5. Skenario uji coba

1. **Super admin.** Masuk `wakhid@super.admin` → cek Dashboard, Event, Persetujuan, Moderasi, Organisasi.
2. **Penyelenggara.** Keluar → masuk `hmif.ft@evora.demo` → ganti password awal → **Buat Event** (coba 3 jenis, termasuk donasi dengan rekening/QRIS) → **Simpan & Ajukan**.
3. **Persetujuan.** Masuk lagi sebagai super admin → **Persetujuan → Event Menunggu ACC** → buka event → **Setujui** (atau **Tolak** dengan alasan).
4. **User.** Daftar akun baru → lihat event yang sudah tayang → cari, filter, simpan, komentar, **Saya akan ikut** / **Daftar** → hidupkan **Ingatkan saya** (HP).
5. **Pengajuan organisasi.** Sebagai user: **Profil → Ajukan Akun Organisasi**. Sebagai super admin: **Persetujuan → Pengajuan Organisasi → Setujui** (isi email akun, password boleh dikosongkan agar dibuat otomatis). Kembali ke user: buka **Notifikasi** (ikon lonceng) untuk melihat email & password (tampil sekali).
6. **Moderasi.** User melaporkan komentar/event → super admin menindaklanjuti di tab **Moderasi**.

---

## 6. Aturan bisnis

- **Jenis kegiatan:** Event Umum (boleh ikut/tidak), Wajib Daftar (kuota dan batas pendaftaran dicek di database), Donasi (hanya informasi, tanpa pendaftaran).
- **Semua event dan donasi wajib di-ACC super admin** sebelum tampil. Status: `draft → pending → approved / rejected`, dan `cancelled`.
- Penolakan boleh tanpa alasan; penyelenggara bisa **mengajukan ulang** dan super admin bisa menolak/menyetujui lagi.
- **Edit setelah disetujui tidak perlu ACC ulang** (tanggal, deskripsi, rekening, dll).
- **Transparansi donasi** (rekening, bukti transfer, laporan dana) adalah tanggung jawab penyelenggara. Evora hanya wadah informasi dan tidak memproses uang.
- **Satu organisasi = satu akun penyelenggara**, dipakai bersama.
- **Status "berlangsung / akan datang / selesai"** dihitung otomatis dari waktu mulai dan selesai. Waktu ditampilkan dalam **WIB**.
- Setiap penyelenggara hanya bisa mengubah event miliknya sendiri.

---

## 7. Keamanan

- **Row Level Security (RLS)** aktif di semua tabel. Hak akses ditegakkan di database, bukan hanya di aplikasi.
- **Role** disimpan di tabel `profiles`. User tidak bisa mengubah role sendiri. Role `admin` dan `super_admin` hanya bisa dibuat server lewat tabel `provisioned_accounts` (seed atau Edge Function).
- Transisi status event dijaga trigger database: penyelenggara tidak bisa menyetujui eventnya sendiri.
- **Secret key tidak ada di aplikasi.** Hanya *publishable key* yang dipakai di aplikasi. Jangan meng-commit secret key.
- Password sementara penyelenggara dihapus dari database setelah notifikasi dibuka.
- Upload gambar dibatasi 3 MB dan hanya ke folder milik user sendiri di Storage.

---

## 8. Pemecahan masalah

| Masalah | Penyebab / solusi |
|---|---|
| Seed: `Database error creating new user` | Schema belum lengkap/terbaru. Pastikan `schema.sql` (termasuk bagian *provisioned_accounts*) sudah dijalankan. Lihat pesan asli di **Logs → Postgres/Auth** |
| Seed: `already been registered` | Akun sudah ada. Aman diabaikan |
| `flutter create` / `pub get` macet lama | Batalkan (Ctrl+C), lalu `flutter pub get --offline` |
| `flutter doctor`: Visual Studio ✗ | Diabaikan (hanya untuk aplikasi desktop Windows) |
| `flutter doctor`: path Android SDK mengandung spasi | Hanya jika build Android gagal soal NDK: pindahkan SDK ke path tanpa spasi (mis. `C:\Android\sdk`) |
| `Docker is not running` saat deploy fungsi | Abaikan, fungsi tetap ter-deploy (atau tambahkan `--use-api`) |
| Daftar user macet / tidak bisa masuk setelah daftar | Pastikan **Confirm email** dimatikan dan **Allow new users to sign up** aktif |
| Setujui organisasi / ganti email gagal di Chrome | Deploy ulang kedua Edge Function dari repo (header CORS) |
| `Invalid login credentials` | Email/password salah. Penyelenggara: pakai password **baru** setelah ganti |
| Project Supabase tidak merespons | Paket Free di-pause setelah tidak aktif sekitar seminggu. Buka dashboard dan klik **Restore** |
| Pengingat tidak muncul | Hanya jalan di HP; izinkan notifikasi aplikasi |

---

## 9. Keterbatasan & pengembangan lanjut

- Email **tidak diverifikasi** dan **reset password lewat email tidak tersedia** (tidak ada SMTP). Untuk rilis sungguhan: aktifkan verifikasi dengan SMTP khusus.
- Pengingat adalah notifikasi lokal per perangkat (tanpa push notification/Firebase).
- Donasi hanya menampilkan informasi rekening/QRIS; tidak ada verifikasi bukti transfer atau payment gateway.
- Satu akun bersama per organisasi berarti tidak ada jejak siapa yang mengubah data.
- Ide lanjutan: login Google khusus email kampus, follow organisasi, push notification, laporan penggunaan dana, ekspor peserta (CSV).