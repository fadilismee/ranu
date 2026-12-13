# Panduan Aplikasi Mobile Ranu (`mobile/`)

Aplikasi **Ranu** dibangun dengan **Flutter** (`D:\open-sipil\mobile`) dan dapat dijalankan sebagai web preview (`http://localhost:5174`) maupun dikompilasi ke Android/iOS.

---

## Alur Pengguna (*User Flow*)

1. **Masuk / Daftar (`login_screen.dart`):**
   - Pengguna baru mendaftar dengan Nama Lengkap, Email, dan Kata Sandi (`POST /api/auth/register`), atau masuk dengan akun yang sudah ada. API lokal `5173` memakai Better Auth; akun lama dipindahkan saat login pertama dengan kata sandi lama. Tombol Google semu dihapus sampai OAuth resmi dikonfigurasi.
2. **Onboarding 3 Langkah (`onboarding_screen.dart`):**
   - **Langkah 1/3:** Memilih karakter pendamping (`Ranu`, `Naya`, `Buddy`).
   - **Langkah 2/3:** Memilih jenjang pendidikan (`SD`, `SMP`, `SMA`, `Kuliah`), kelas, jurusan (`IPA`, `IPS`, `Informatika & AI`, dll.), dan tujuan belajar.
   - **Langkah 3/3:** Memilih kota/wilayah untuk menghubungkan mitra BEM terdekat di Ruang Aman.
3. **Beranda Belajar (`learn_home_screen.dart`):**
   - **Poster & Info Pilihan:** Karusel poster grafis `3:4` (`poster_bootcamp.jpg`, `poster_olimpiade.jpg`, `poster_seminar.jpg`, atau gambar `posterUrl` dari CMS) dengan dialog pratinjau penuh dan tombol CTA langsung ke *Info Lomba & Course*.
   - **Kartu Utama:** *AI Buddy Vision*, *Mind Map Kilat*, *Test Skill* adaptif, *Peta Level*, dan *Kalender & Note*.
4. **Hub Navigasi Bawah 3 Tombol (`main.dart`):**
   - Kiri: **Belajar** (Beranda)
   - Tengah (`+`): Membuka **Jelajahi Fitur Ranu** berisi 4 menu utama:
     1. **Arena Game (`arena_screen.dart`)** — *Battle Royale* kuis cepat, *Mini Game Kata*, dan papan peringkat podium.
     2. **Info Lomba & Course (`competitions_screen.dart`)** — Tab *Info Lomba* berposter & *Course & Seminar* mahasiswa (bebas dari UI donasi).
     3. **Teman & Chat (`snap_friends_screen.dart`)** — *Radar Sekitar* satu jenjang, *Teman Belajar Aktif*, *Snap Study Chat*, dan *Komunitas Belajar*.
     4. **Ruang Aman (`safe_space_screen.dart`)** — Formulir pengaduan rahasia terhubung ke BEM kampus & SAPA 129, cek kode referensi laporan, serta tombol **Keluar Cepat**.
   - Kanan: **Profil (`profile_screen.dart`)** — Ganti foto profil/karakter, ubah jenjang/jurusan & mitra BEM, dan pengaturan aplikasi.

---

## Struktur Direktori Penting (`mobile/`)

```
mobile/
├── assets/images/
│   ├── poster_bootcamp.jpg
│   ├── poster_olimpiade.jpg
│   ├── poster_seminar.jpg
│   ├── ranu.png, ranu_study.png
│   ├── naya.png, naya_trophy.png
│   ├── buddy.png, buddy_idea.png
│   └── garda.png, safa.png
├── lib/
│   ├── main.dart                     # Shell navigasi, Hub 4 tombol & Maintenance gate
│   ├── data/curriculum_bank.dart     # Bank materi & soal fallback + sinkronisasi CMS
│   ├── services/api_service.dart     # Klien HTTP Vite (5173) & Rust Public Feed (5175)
│   └── screens/                      # Seluruh layar fitur Ranu
├── test/
│   ├── widget_test.dart              # Smoke test login & shell
│   └── audit_test.dart               # Uji aksesibilitas WCAG (48dp, label, 1.5x text scale) & child safety
└── preview_server.mjs                # Server lokal build/web pada port 5174
```
