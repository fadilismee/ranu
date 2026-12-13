# Rencana perbaikan Ranu

Dokumen kerja untuk dashboard `http://localhost:5176/`, API Rust `http://localhost:5175/`, dan aplikasi Flutter Ranu. Status diperbarui setiap kali pemeriksaan atau perbaikan selesai. API Vite `5173` ikut dimigrasikan karena autentikasi Flutter `5174` bergantung padanya.

Bagian 1–5 mencatat tahap perbaikan sebelumnya. Bagian 6 adalah status autentikasi saat ini dan menggantikan keputusan penyedia auth lama pada tahap sebelumnya.

## 7. Alur CMS dan akun (11 Desember 2026)

- [x] Pastikan akun pelajar dan akun dashboard admin, BEM, serta tamu dapat masuk dan menerima role yang sesuai melalui API lokal.
- [x] Ubah Bank Soal agar membuka daftar tersimpan dahulu, dengan aksi Buat, Impor, Edit, dan Kembali ke daftar.
- [x] Ubah Poster agar membuka daftar tersimpan dahulu, dengan aksi Tambah, Edit, dan Kembali ke daftar.
- [x] Tampilkan keadaan kosong yang mengarahkan pengguna ke tindakan pertama.
- [x] Perjelas impor soal: unggah CSV/TXT atau tempel teks dari Word/PDF; file Word/PDF belum diparsing otomatis.
- [x] Uji alur daftar dan editor di browser, lalu jalankan typecheck, lint, dan build dashboard.
- [x] Samakan alur Materi Belajar: daftar lebih dulu, baru editor satu materi, banyak bab, atau impor.
- [x] Batasi tamu pada API: dapat membuat kelas/seminar, tetapi tidak dapat mengubah/menghapus program atau memublikasikan/menghapus lomba resmi. Sembunyikan aksi yang tidak tersedia di UI.
- [ ] Uji perubahan data nyata pada salinan database, termasuk status gagal simpan parsial.

## 1. Inventaris dan dasar kerja

- [x] Baca dokumentasi Markdown proyek dan perbaiki README utama, dashboard, serta aplikasi.
- [x] Catat perubahan yang sudah ada agar tidak tertimpa.
- [x] Petakan hubungan dashboard, Rust, database, dan klien Flutter.
- [x] Cocokkan README dan panduan dashboard dengan perilaku login, organisasi, donasi manual, dan status Ruang Aman.

## 2. Dashboard 5176

- [x] Uji login, halaman awal, dan tampilan sempit sebelum perubahan.
- [x] Ganti akun dan role simulasi dengan Clerk development sungguhan.
- [x] Lindungi API dashboard dengan sesi Clerk, role organisasi, dan proxy server.
- [x] Batasi akses database bersama ke satu ID organisasi Clerk yang dikonfigurasi.
- [x] Perbaiki keadaan gagal muat pada ringkasan dan laporan advokasi.
- [x] Perbaiki teks tindakan advokasi agar tidak mengklaim pengiriman otomatis.
- [x] Jalankan typecheck dan build Next.js.
- [x] Selesaikan lint dashboard: asosiasi label formulir, efek React, kelas warna bertoken, dan API dependensi yang usang.
- [x] Uji sesi admin setelah login: organisasi, ringkasan, laporan, CMS, program, donasi, lomba, dan kontrol sistem.
- [x] Perbaiki sidebar yang memicu error runtime, pesan role admin sebelum Clerk siap, label formulir, dan klaim status advokasi/donasi yang menyesatkan.
- [x] Uji lebar 390 px pada ringkasan, materi, program, donasi, lomba, dan Ruang Aman; tidak ada scroll horizontal halaman.
- [ ] Uji sesi anggota terpisah dan formulir mutasi UI end-to-end. Belum ada akun anggota uji; penghapusan melalui dashboard aktif bersifat permanen.

## 3. API Rust 5175

- [x] Lindungi endpoint portal privat dengan token antarserver; biarkan public feed dapat diakses.
- [x] Tolak status laporan yang tidak dikenal dan tampilkan isi laporan lama secara aman.
- [x] Bangun ulang Rust; uji health, public feed, seluruh 14 endpoint GET privat, akses tanpa/dengan token, dan status tidak valid.
- [x] Uji endpoint GET yang dipakai dashboard melalui proxy dengan sesi Clerk yang telah memilih organisasi Ranu.
- [x] Tinjau status laporan tidak valid serta pemuatan dan kesalahan donasi, ringkasan, dan Ruang Aman.
- [x] Uji tambah/baca/ubah/hapus lomba, program, dan donasi pada salinan SQLite lewat API Rust di port terpisah; kontribusi negatif ditolak HTTP 400. Data layanan aktif tidak diubah.

## 4. Aplikasi Flutter

- [x] Uji pratinjau login dan Ruang Aman secara langsung.
- [x] Perbaiki akses Ruang Aman tamu, Keluar Cepat, dan persetujuan eskalasi bawaan.
- [x] Hilangkan klaim blur/eskalasi otomatis yang tidak didukung alur saat ini.
- [x] Tangani respons gagal ketika mengirim atau mengecek laporan.
- [x] Tambahkan test alur tamu; jalankan `flutter analyze`, `flutter test`, dan build web.
- [x] Uji validasi kronologi kosong, kode referensi tidak ditemukan, dan tampilan kecil pada pratinjau web tanpa mengirim laporan sensitif nyata.
- [x] Perbaiki kasus pendaftaran pada pratinjau: hidupkan API `5173`, pastikan endpoint `/api/auth/register` merespons dan CORS aktif, tampilkan pesan koneksi yang mudah dipahami, lalu build ulang `5174`.
- [x] Bangun APK Android debug. Koneksi loopback Java diperbaiki untuk proses build ini dengan direktori socket sementara di `mobile/build/java-sockets`.

## 5. Penutupan

- [x] Jalankan `npm run typecheck`, `npm run lint`, `npm run build`, `git diff --check`, `flutter analyze`, `flutter test`, build web Flutter, build APK debug, dan build Rust.
- [x] Perbarui README utama, mobile, dashboard, Rust, dan dokumen ini dengan batasan dan langkah menjalankan layanan.
- [ ] Audit lanjutan sebelum data nyata: penyimpanan laporan anak, kunci API dalam SQLite, dan verifikasi keuangan/eskalasi di luar aplikasi.
- [ ] Rapikan format lama `portal-rust/src/main.rs` jika `cargo fmt --check` dijadikan gate CI; pemeriksaan saat ini melaporkan banyak perubahan gaya lama di file tersebut, sementara build Rust lulus.
- [x] Ringkas perubahan, bukti pengujian, serta pekerjaan yang tersisa pada respons akhir pekerjaan ini.

## 6. Perubahan autentikasi ke Better Auth (permintaan lanjutan)

- [x] Inventarisasi alur Clerk dashboard, auth pelajar Flutter/API, dan dependensi sesi/role.
- [x] Hapus navigasi pil duplikat di header dashboard; sidebar tetap menjadi navigasi utama.
- [x] Tutup portal role simulasi dan endpoint admin lama pada Vite `5173`; arahkan petugas ke login Better Auth dashboard `5176`.
- [x] Pasang Better Auth untuk dashboard dan API aplikasi dengan penyimpanan SQLite lokal.
- [x] Migrasikan masuk/daftar, sesi, keluar, dan pemeriksaan role admin/anggota tanpa membuka akses data lintas akun.
- [x] Hubungkan aplikasi Flutter ke sesi Better Auth dan migrasi akun pelajar lama saat login pertama.
- [x] Hapus penggunaan Clerk di kode aktif, konfigurasi runtime, panduan aktif, dan lockfile. Skrip cleanup starter lama masih memuat opsi historis yang tidak dipakai aplikasi.
- [x] Uji daftar/masuk/keluar Better Auth, pembatasan API, migrasi akun pelajar lama, build dashboard, test Flutter, dan pratinjau formulir app di browser.

