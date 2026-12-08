# 04 — User Flow & Blueprint UI/UX Penuh

Dokumen ini berisi panduan lengkap perancangan antarmuka (UI) dan pengalaman pengguna (UX) untuk seluruh fitur platform **Open Sipil** (tanpa pemangkasan MVP).

---

## 1. Arsitektur Informasi (Sitemap Lengkap)

```mermaid
flowchart TD
    Root["Open Sipil (Beranda)"]
    Root --> Jelajah["Jelajah Daerah (Peta & Direktori 38 Prov / 514 Kab-Kota)"]
    Root --> Lapor["Pusat Pelaporan (+ Buat Laporan)"]
    Root --> APBD["Pantau APBD & Rapor Daerah"]
    Root --> Anak["Kanal Perlindungan Anak (Privat)"]
    Root --> WB["Jalur Whistleblower (Tanpa Akun)"]
    Root --> Transparansi["Log Transparansi AI & Hak Jawab"]

    Jelajah --> DetailDaerah["Halaman Profil Daerah (Feed, Peta, APBD, Rapor, Statistik Anak)"]
    DetailDaerah --> DetailLaporan["Halaman Detail Laporan + Timeline + Hak Jawab"]

    Lapor --> FormPublik["Form Pengaduan Publik (Umum / Anggaran)"]
    Anak --> FormBullying["Form Aduan Perundungan + Hotline"]
    Anak --> FormRemaja["Form Ketertiban Remaja (Auto-Blur & Privat)"]
    WB --> FormWB["Form Enkripsi + Generator Kode Tracking"]
    WB --> CekWB["Cek Status Whistleblower via Kode"]
```

---

## 2. Diagram User Flow Utama

### A. Flow Pelaporan Publik & Validasi AI Berulang
```mermaid
flowchart LR
    A["Klik + Lapor"] --> B["Setuju Disclaimer Open Sipil"]
    B --> C["Pilih Wilayah, Kategori, Pin Peta & Bukti"]
    C --> D["Pilih Identitas: Publik / Anonim"]
    D --> E{"AI Pre-Screening"}
    E -- "Terdeteksi Anak/Asusila" --> F["Alihkan ke Kanal Privat Anak + Auto-Blur"]
    E -- "Terdeteksi Spam/Doxing" --> G["Tahan & Minta Revisi Bagian Sensitif"]
    E -- "Lolos Validasi" --> H["Tayang di Feed Daerah (Strip EXIF)"]
    H --> I["Warga Sekitar Klik 'Saya Juga Mengalami'"]
    I --> J{"AI Re-Validation Berkala"}
    J -- "Normal" --> K["Status: Terverifikasi Komunitas"]
    J -- "Indikasi Bot/Buzzer" --> L["Bekukan Upvote Bot & Catat di Log Transparansi"]
```

### B. Flow Perlindungan Anak (Anti-Bullying & Ketertiban Remaja)
```mermaid
flowchart LR
    A1["Menu Perlindungan Anak"] --> B1{"Pilih Jenis Laporan"}
    B1 -- "Perundungan" --> C1["Tampilkan Opsi Hotline Darurat + Form Ramah Anak"]
    B1 -- "Ketertiban Remaja" --> C2["Edukasi Anti-Viral + Form Lokasi & Sekolah"]
    C1 --> D1["Upload Bukti -> AI Auto-Blur Wajah & Seragam"]
    C2 --> D1
    D1 --> E1["Simpan sebagai PRIVATE REPORT (Tidak Tayang di Publik)"]
    E1 --> F1["Teruskan ke Dashboard Tertutup Moderator / UPTD PPA / Sekolah"]
    E1 --> G1["Update Angka Statistik Agregat di Rapor Daerah"]
```

### C. Flow Whistleblower Tanpa Akun
```mermaid
flowchart LR
    W1["Buka Menu Whistleblower"] --> W2["Isi Kronologi & Upload Dokumen"]
    W2 --> W3["Sistem Hapus Metadata EXIF/Author & Enkripsi"]
    W3 --> W4["Generate Kode Rahasia Unik (Misal: OS-WB-9921-X7)"]
    W4 --> W5["Pelapor Simpan Kode / Unduh Bukti Kode"]
    W5 --> W6["Pantau & Balas Pesan Verifikator Hanya dengan Kode"]
```

---

## 3. Blueprint Wireframe per Halaman

### 1. Halaman Beranda (Home)
- **Top Warning / Identity Strip:** *"Platform Independen Open Sipil — Suara & Pengawasan Pembayar Pajak Indonesia. Bebas Afiliasi Partai."*
- **Navbar Utama:**
  - Kiri: Logo **OPEN SIPIL** + Pemilih Lokasi Cepat (`📍 Pilih Daerah Anda`).
  - Tengah: Global Search (`Cari masalah, jalan, dinas, atau pos APBD...`).
  - Kanan: Menu `Pantau APBD`, `Perlindungan Anak`, `Whistleblower`, dan Tombol Utama **`+ Buat Laporan`**.
- **Section Atas (2 Kolom):**
  - *Kiri (65%):* **Peta Interaktif Indonesia** dengan titik panas (*heatmap*) laporan aktif per provinsi/kota. Klik provinsi langsung memperbarui ringkasan di kanan.
  - *Kanan (35%):* **AI Ringkasan Isu Nasional & Daerah Terpilih** + statistik cepat (`Total Laporan`, `% Selesai`, `Pos APBD Dipantau`).
- **Section Utama (Feed & Filter):**
  - Filter Pill: `Semua Kategori`, `Infrastruktur`, `Pungli & Layanan`, `Proyek & APBD`, `Lingkungan`.
  - Sort Tab: `Terbaru`, `Terverifikasi Warga`, `Menunggu Respons`, `Sudah Dijawab`.
  - **Komponen Kartu Laporan (Report Card):**
    - Header kartu: `Anonim • Kec. Coblong, Kota Bandung • 2 jam lalu` + Badge `Lolos Cek AI`.
    - Isi: Judul tebal, cuplikan kronologi, galeri foto *before/evidence* dengan tanda pin peta.
    - Konteks Anggaran (jika relevan): Strip kecil `"Terkait Pos APBD: Pemeliharaan Jalan Kota - Rp 18,4 M"`.
    - Footer kartu: Tombol **`✋ Saya Juga Mengalami (84)`**, `💬 19 Bukti/Diskusi`, dan badge `🏛️ Ada Hak Jawab` (jika sudah direspons).

### 2. Halaman Profil Daerah (Contoh: `/daerah/jawa-barat/kota-bandung`)
- **Header Daerah:** Nama Daerah, Skor Respons Sipil (misal `64/100`), jumlah penduduk & total APBD tahun berjalan.
- **Sub-Navigasi 5 Tab:**
  1. `Feed Aduan Daerah` (dilengkapi filter per Kecamatan & Kelurahan).
  2. `Peta Masalah` (tampilan peta layar penuh dengan filter titik masalah & titik proyek APBD).
  3. `Pantau APBD` (grafik proporsi Pendapatan vs Belanja Pegawai vs Belanja Publik + daftar proyek yang banyak dikeluhkan warga).
  4. `Statistik Perlindungan Anak` (hanya grafik angka agregat kasus bullying & ketertiban remaja per kecamatan + kontak layanan bantuan daerah).
  5. `Rapor & Hak Jawab` (daftar instansi paling responsif vs paling lambat merespons).

### 3. Modal / Halaman "+ Buat Laporan" (Multi-Step Wizard 3 Langkah)
- **Pilih Jalur di Awal (3 Kartu Besar yang Jelas):**
  1. **Pengaduan Umum & Layanan/APBD** *(Tayang Publik — Bisa Anonim)*
  2. **Perlindungan Anak & Remaja** *(100% Privat & Auto-Blur — Anti-Viral)*
  3. **Whistleblower Kasus Berat** *(Terenkripsi Tanpa Login — Pakai Kode Rahasia)*
- **Langkah 1 (Lokasi & Kategori):** Pilih daerah otomatis/manual, geser pin di peta, pilih kategori & instansi terkait.
- **Langkah 2 (Kronologi & Bukti):** Input teks, unggah foto/video/dokumen (indikator visual berjalan: *"✓ Metadata lokasi HP Anda telah dihapus otomatis"*).
- **Langkah 3 (Privasi & Disclaimer):** Pilih `Publik` / `Anonim`, centang persetujuan *Open Sipil*, lalu tekan **Kirim & Validasi AI**.

### 4. Halaman Detail Laporan
- **Layout Desktop (8 Kolom Kiri : 4 Kolom Kanan):**
  - **Kiri:** Judul, badge status, foto bukti + peta titik kejadian, teks laporan lengkap, **Kotak Hak Jawab Resmi** (berbingkai khusus warna biru/hijau jika instansi sudah menjawab), serta **Tab Diskusi** (`Semua`, `Tambahan Bukti Foto`, `Kaitan Aturan/APBD`).
  - **Kanan (Sticky Sidebar):**
    - **Timeline Progres Laporan** (`Dilaporkan` → `Validasi AI` → `Konfirmasi Warga` → `Hak Jawab` → `Verifikasi Selesai`).
    - Tombol besar **`✋ Saya Juga Mengalami`**.
    - **Kartu Keterkaitan APBD** (menampilkan anggaran dinas terkait di daerah tersebut).
    - **Panel Status Keamanan AI** (*"Laporan ini telah melewati 3x pemeriksaan anti-buzzer. Skor keaslian komunitas: Tinggi"*).

---

## 4. Design System & Identitas Visual (Apple Dark Liquid Glass)

### A. Prinsip Visual (iOS 26 Dark Liquid Glass — Netral & Modern)
Mengadopsi estetika **Apple Dark Liquid Glass**: permukaan kaca gelap berlapis (*smoked frosted glass*) dengan *specular rim light* (`1px` pantulan tepi cahaya diagonal), kapsul mengambang (*floating capsule dock*), kontrol segmen cekung (*recessed segmented control*), dan tombol pil bercahaya (*luminous tactile pills*). Bebas dari kombinasi warna partai politik mana pun.

### B. Palet Warna & Material (Liquid Glass Tokens)
| Peran Material | Nama Token | Nilai / CSS | Penggunaan |
| :--- | :--- | :--- | :--- |
| **Ambient Stage** | Obsidian Charcoal | `#12141A` + Ambient Glow | Latar utama gelap dengan bias cahaya halus di balik kaca |
| **Liquid Surface** | Smoked Frosted Glass | `rgba(28,31,39,0.62)` + `blur(34px)` | Kartu laporan, panel peta, grafik APBD, modal |
| **Specular Rim** | Prismatic Edge Light | `1px` diagonal white-to-blue mask | Efek pantulan kaca khas Apple Liquid Glass |
| **Primary Pill CTA** | Luminous System Blue | `#338BFF` → `#1368F6` | Tombol `+ Lapor Masalah`, konfirmasi aktif, tab terpilih |
| **Highlight Anggaran** | Liquid Amber | `#F59E0B` | Sorotan pagu APBD & peringatan anomali serapan |
| **Urgent / Hotline** | Luminous Crimson | `#FF4D4A` → `#E1252B` | Tombol Hotline SAPA 129, blokir buzzer |
| **Safe / Verified** | Luminous Emerald | `#34D964` → `#16A34A` | Toggle aktif, enkripsi Whistleblower, selesai valid |
| **Child Protection** | Soft Rose / Indigo | `#FF4F79` / `#6366F1` | Kanal privat Ruang Anak & AI Auto-Blur |

### C. Tipografi
- **Heading & UI:** `Plus Jakarta Sans` (modern, karakter Indonesia kuat, tegas).
- **Body & Data Tabel/Angka APBD:** `Inter` dengan fitur `tabular-nums` aktif agar angka Rupiah di tabel APBD sejajar rapi.
- **Kode Whistleblower & Log AI:** `JetBrains Mono` (monospace agar kode rahasia tidak salah baca antara huruf `O` dan angka `0`).

### D. Prinsip UX Mobile-First
- Lebih dari 80% warga akan memotret jalan rusak/kejadian langsung dari HP:
  - Gunakan **Bottom Navigation Bar** di layar HP: `Beranda`, `Daerah`, `+ Lapor` (tengah menonjol), `APBD`, `Menu/Cek Kode`.
  - Kompresi gambar otomatis di sisi browser (*client-side compression*) sebelum diunggah agar tetap lancar meski sinyal warga di daerah hanya 3G/4G lemah.
