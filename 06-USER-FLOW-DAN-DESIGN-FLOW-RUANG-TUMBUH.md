# User Flow & Design Flow — Ruang Tumbuh

Dokumen ini merangkum **User Flow** (alur pengguna langkah demi langkah) dan **Design Flow** (struktur layar, hirarki visual, serta pola interaksi) untuk aplikasi **Ruang Tumbuh**, menggabungkan pendekatan *Talkie*, *PupilsLearn*, *Brainy-Pop*, *English Learning App*, dan *SmartLearn*:

- **Bersih & Terarah:** Satu fokus utama per layar, tanpa emoji, menggunakan aset karakter 3D transparan dan ikon vektor.
- **Personalisasi Nyata:** Materi, soal kuis, info lomba, dan mitra BEM Kampus otomatis menyesuaikan **Jenjang** (`SD`, `SMP`, `SMA`, `Kuliah`), **Jurusan**, dan **Kota** pengguna di tab **Profil**.
- **Anti-Buntu (Clear Navigation):** Bilah bawah 3 tombol simetris (**Belajar** | **Hub Tengah** | **Profil**), disertai tombol kembali konsisten di setiap sub-halaman.

---

## 1. End-to-End User Flow

```mermaid
flowchart TD
    A["Buka Aplikasi"] --> B{"Sudah Masuk?"}
    B -- "Belum" --> C["Layar Login / Daftar"]
    C --> C1["Masuk Akun / Demo Pelajar"]
    C --> C2["Daftar Baru + Pilih Jenjang & BEM"]
    C --> C3["Akses Darurat Tanpa Login"]
    C3 --> H8["Ruang Aman (BEM & SAPA 129)"]

    C1 --> D["Beranda Belajar"]
    C2 --> D

    B -- "Sudah" --> D
    D --> D1["Misi Hari Ini -> Peta Level (Duolingo)"]
    D --> D2["Test Skill & Ujian -> Sesi Full-Screen"]
    D --> D3["Buddy AI Vision -> Tanya PR & Scan Foto"]
    D --> M["Klik Tombol Hub Tengah"]
    D --> P["Tab Profil & Settings"]

    M --> H1["Peta Level"]
    M --> H2["Mind Map AI (PDF / Catatan)"]
    M --> H3["Buddy AI Vision"]
    M --> H4["Teman & Komunitas"]
    M --> H5["Arena Game (Battle Royale)"]
    M --> H6["Info Lomba"]
    M --> H7["Progres & Analitik"]
    M --> H8

    H4 --> S1["Chat Inbox (WA/IG) -> Ruang Chat"]
    H4 --> S2["Sekitar (Radar Snapchat + Cari Teman)"]
    H4 --> S3["Komunitas Belajar Bersama"]
```

---

## 2. Design Flow per Tahap

### Tahap 1 — Onboarding & Autentikasi (`LoginScreen`)
- **Tujuan:** Pengguna bisa langsung masuk (Demo 1-tap / Akun), mendaftar sambil menentukan jenjang, atau langsung masuk ke **Ruang Aman** bila dalam kondisi darurat.
- **Elemen Visual:** Kartu hero `study_kid.png` transparan, toggle `Masuk Akun` / `Daftar Baru`, form lembut (`SLInput.soft`), tombol minimal tinggi `46px`, dan banner darurat `shield_buddy.png` di bagian bawah.

### Tahap 2 — Beranda Belajar (`LearnHomeScreen`)
- **Hierarki 4 Lapisan yang Jelas:**
  1. **Header & Status:** Sapaan personal (`Hai, Nadia`), XP, Koin, dan Streak Hari (tanpa pill pengatur jenjang di atas—pengaturan jenjang dipusatkan di **Profil**).
  2. **AI Buddy Hero & Test Skill:** Kartu utama untuk memanggil **Buddy AI Vision** atau memulai **Test Skill** sesuai jenjang/jurusan.
  3. **Jalur Terarah (Misi Level & Kuis):** Kartu cepat ke **Peta Level** (Duolingo-style) + carousel horizontal **Test Skill & Persiapan Ujian (UTS, UAS, UTBK)** yang membuka sesi **Full-Screen** dengan *progress bar* dan timer.
  4. **Pilar Lanjutan:** Akses ke **Arena Game**, daftar **Course & Materi (Coming Soon)** dengan pengingat, dan banner **Ruang Aman**.

### Tahap 3 — Navigasi 3 Tombol & Hub Launcher (`main.dart`)
- **Navbar Bawah Simetris:**
  - **Kiri (`Belajar`):** Kembali ke Beranda utama.
  - **Tengah (`Hub`):** Tombol lingkaran utama yang memunculkan grid **Jelajahi Fitur** dengan animasi halus.
  - **Kanan (`Profil`):** Membuka profil, ubah jenjang/jurusan/BEM, bio, dan seluruh **Pengaturan Aplikasi**.
- **Transisi Halaman:** Menggunakan `SlideTransition` berbasis arah indeks (`_tab >= _prevTab`) + `FadeTransition` (`Curves.easeOutCubic`) agar perpindahan terasa alami tanpa efek lompat berlebihan.

### Tahap 4 — Alur Belajar Aktif (Peta Level, Kuis Full-Screen, Mind Map & AI Vision)
1. **Peta Level (`LearningMapScreen`):**
   - Jalur kurva-S Bab 1 & Bab 2 (Level 1–8). Node terkunci menampilkan pesan syarat level; node aktif memunculkan sesi **Full-Screen Quiz** dan membuka level berikutnya di SQLite saat selesai.
2. **Sesi Tes & Ujian Full-Screen (`InteractiveQuizSheet`):**
   - Tampil satu layar penuh dengan header penutup (`44x44`), *mode switcher*, `LinearProgressIndicator` soal, timer `90s` untuk mode ujian, dan layar hadiah XP + Koin.
3. **Buddy AI Vision (`AiVisionScreen`):**
   - Ditenagai `nemotron-3.5-super-vl` via backend `/api/ai/chat`. Mendukung 4 mode dinamis (**Tanya PR**, **Scan Foto**, **English**, **Ujian**) dengan *quick prompt* adaptif dan unggah foto soal/catatan.
4. **Mind Map AI (`MindMapScreen`):**
   - Input fleksibel: **Upload PDF/TXT/MD** (diekstrak `pdf-parse`), **Foto Catatan Tangan** (dibaca AI Vision), atau **Teks Materi** -> menghasilkan bagan pohon interaktif (*pan & zoom*) berisi **Topik Utama**, **Cabang**, dan **Subtopik**.

### Tahap 5 — Alur Sosial (`SnapFriendsScreen`: Chat, Radar Sekitar & Komunitas)
1. **Tab Chat (Gaya WA/IG Inbox):** Menampilkan daftar percakapan terakhir lengkap dengan badge unread & streak. Mengetuk kontak membuka **Ruang Chat** khusus lengkap dengan tombol kembali, *Study Snap*, dan *Ajak Battle Royale*.
2. **Tab Sekitar (Gaya Snapchat Radar):** Toggle **Sedang Cari Teman Belajar** untuk menyiarkan lokasi & pesan ajakan ke pelajar sekitar, dilengkapi peta radar dan tombol **Ajak Belajar Bareng (Chat)**.
3. **Tab Komunitas:** Daftar komunitas belajar bersama dengan jadwal rutin, jumlah anggota, tombol **Gabung/Tergabung**, serta dialog **Buat Komunitas Baru**.

### Tahap 6 — Perlindungan & Advokasi (`SafeSpaceScreen`)
- Mendukung laporan privat **Kekerasan di Rumah**, **Bullying Sekolah**, **Oknum / Cover-up Sekolah**, dan **Ketertiban Remaja** yang diarahkan ke **BEM Kampus Terdekat** dengan opsi eskalasi ke **UPTD PPA / Polisi (Unit PPA)**, dilengkapi tombol **Keluar Cepat**, dialog kontak darurat **SAPA 129 / 110**, dan cek status kode referensi.
