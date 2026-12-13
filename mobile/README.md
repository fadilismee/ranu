# Aplikasi mobile Ranu

Aplikasi Flutter untuk belajar, berteman, dan mengakses Ruang Aman. Kode utama berada di [`lib/main.dart`](./lib/main.dart), layar di [`lib/screens/`](./lib/screens/), dan klien API di [`lib/services/api_service.dart`](./lib/services/api_service.dart).

## Menjalankan

Prasyarat: Flutter SDK. Dari direktori `mobile/`:

```powershell
flutter pub get
flutter run
```

Untuk preview web pada port `5174`:

```powershell
flutter build web --release
node preview_server.mjs
```

Preview web memerlukan API lokal di `http://localhost:5173` (`web/`) untuk **daftar, masuk, profil, dan laporan**, serta `http://localhost:5175` (`portal-rust/`) untuk feed portal. Salin `web/env.example.txt` ke `web/.env.local`, isi secret Better Auth, lalu jalankan `npm run dev` dari direktori `web/` sebelum mencoba mendaftar di `5174`. Pada Android/iOS, `api_service.dart` memakai URL API produksi bawaan kecuali URL API diubah lewat pengaturan aplikasi. `localhost` di emulator/perangkat tidak menunjuk ke komputer pengembang.

Pendaftaran baru dan migrasi akun pelajar lama memakai Better Auth di API `5173`. Akun lama dipindahkan saat pertama kali masuk dengan kata sandi lama; sesi lama tidak dipakai lagi. Tombol Google semu dihapus karena belum ada konfigurasi OAuth Google resmi.

Formulir Ruang Aman dapat dibuka tanpa masuk akun. Laporan disimpan dan dapat dicek memakai kode referensi. Pemilihan BEM atau penandaan eskalasi tidak mengirim panggilan/pemberitahuan otomatis ke BEM, PPA, atau polisi; untuk bantuan segera gunakan kontak darurat yang ditampilkan di aplikasi.

## Pemeriksaan

```powershell
flutter analyze
flutter test
flutter build web
# Untuk Android, siapkan Android SDK dan JAVA_HOME lalu jalankan:
flutter build apk --debug
```

Pada lingkungan Windows yang menjalankan Gradle dari proses aplikasi terisolasi, Java mungkin gagal dengan `Unable to establish loopback connection`. Untuk build lokal ini, `JAVA_TOOL_OPTIONS=-Djdk.net.unixdomain.tmpdir=<folder-sementara-tanpa-spasi>` dengan folder yang dapat ditulis di `mobile/build/` memungkinkan Gradle berjalan. Setel variabel hanya untuk proses build; tidak perlu mengubah instalasi JDK secara permanen.

Lihat [panduan layar dan alur pengguna](../docs/MOBILE_APP.md), [arsitektur API](../docs/ARCHITECTURE.md), serta [README repositori](../README.md). Fitur Ruang Aman dan data anak dalam repo ini masih perlu audit keamanan sebelum digunakan dengan data nyata.

Login sosial Google, Discord, dan GitHub memakai Better Auth pada API 5173. Lihat [panduan OAuth](../docs/OAUTH-RANU.md) untuk callback web, Android, iOS, dan variabel lingkungan. Tanpa Client ID/Secret provider, tombol login sosial nonaktif.
