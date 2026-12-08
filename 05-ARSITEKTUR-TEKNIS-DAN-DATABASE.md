# 05 — Arsitektur Teknis, Skema Database, & Roadmap Pembangunan

Dokumen ini merangkum rancangan teknis penuh untuk membangun **Open Sipil** agar sanggup menangani skala nasional (38 Provinsi, 514 Kab/Kota), pemrosesan AI berulang, penyimpanan bukti aman, dan perlindungan data whistleblower/anak.

---

## 1. Rekomendasi Tech Stack

- **Frontend & Web App:** **Next.js (App Router, TypeScript)** + **Tailwind CSS** + **shadcn/ui** (cepat, SEO kuat untuk laporan publik, mendukung PWA agar bisa di-install di HP seperti aplikasi native).
- **Peta & Geospasial:** **MapLibre GL JS** atau **Leaflet** dengan tile OpenStreetMap / Protomaps (bebas biaya mahal per-request seperti Google Maps).
- **Visualisasi Grafik APBD:** **Apache ECharts** atau **Recharts** (sangat baik untuk *treemap* anggaran, grafik batang perbandingan daerah, dan *sankey diagram* aliran dana).
- **Backend & API:** Next.js Server Actions / Route Handlers atau layanan terpisah dengan **Node.js (Fastify/NestJS)** atau **Go** untuk *high-throughput*.
- **Database Utama:** **PostgreSQL + ekstensi PostGIS** (wajib untuk query titik koordinat laporan di dalam poligon batas kecamatan/kabupaten).
- **Queue & Background Worker:** **Redis + BullMQ** (untuk menjalankan antrean *AI Pre-Screening*, *AI Re-Validation* berkala, *EXIF stripping*, dan *Auto-Blur* video/foto tanpa membuat pengguna menunggu lama).
- **Object Storage (Media Bukti):** **Cloudflare R2** atau **MinIO / S3** yang dibagi menjadi 2 *bucket* terpisah:
  1. `public-evidence-bucket` (file yang sudah bersih dari metadata EXIF).
  2. `restricted-vault-bucket` (terenkripsi penuh, khusus bukti *Perlindungan Anak* dan *Whistleblower*, tidak punya URL publik).
- **Lapisan AI:**
  - *LLM Multimodal (misal Gemini API):* Klasifikasi laporan, ekstraksi entitas instansi, pendeteksian doxing/narasi buzzer, dan perangkuman isu daerah mingguan.
  - *Computer Vision Lokal (OpenCV / YOLO / MediaPipe):* Deteksi wajah dan atribut untuk **Auto-Blur** instan sebelum file disimpan.

---

## 2. Rancangan Skema Database Inti (ERD)

```mermaid
erDiagram
    REGIONS ||--o{ REPORTS : "memiliki"
    REGIONS ||--o{ APBD_ITEMS : "memiliki"
    REGIONS ||--o{ CHILD_REPORTS_PRIVATE : "lokasi_statistik"
    USERS ||--o{ REPORTS : "mengirim (nullable bila anonim/WB)"
    REPORTS ||--o{ REPORT_MEDIA : "lampiran_bukti"
    REPORTS ||--o{ REPORT_CONFIRMATIONS : "saya_juga_mengalami"
    REPORTS ||--o{ AI_VALIDATION_LOGS : "validasi_berulang"
    REPORTS ||--o{ OFFICIAL_RESPONSES : "hak_jawab"
    APBD_ITEMS ||--o{ REPORT_APBD_LINKS : "terkait_dengan"
    REPORTS ||--o{ REPORT_APBD_LINKS : "mengacu_ke"

    REGIONS {
        string bps_code PK "Contoh: 32.73.08"
        string name "Nama Provinsi/Kab/Kec/Desa"
        int level "1=Prov, 2=KabKota, 3=Kec, 4=Desa"
        string parent_code FK
        geometry boundary_polygon "PostGIS Polygon"
    }

    REPORTS {
        uuid id PK
        string region_bps_code FK
        uuid author_id FK "Tetap terenkripsi bila mode anonim"
        boolean is_anonymous_public
        string category
        string target_institution "Dinas/Jabatan/Fasilitas"
        string title
        text chronology
        geometry location_point "PostGIS Point"
        string status "PENDING_AI | PUBLISHED | COMMUNITY_VERIFIED | RESPONDED | RESOLVED"
        int local_confirm_count
        float ai_authenticity_score
        timestamp created_at
    }

    WHISTLEBLOWER_CASES {
        uuid id PK
        string tracking_code_hash "SHA-256 / Argon2 hash dari kode rahasia"
        string region_bps_code FK
        bytea encrypted_payload "Kronologi terenkripsi AES-256-GCM"
        string status
        timestamp created_at
    }

    CHILD_REPORTS_PRIVATE {
        uuid id PK
        string region_bps_code FK
        string sub_type "BULLYING | YOUTH_PUBLIC_ORDER"
        bytea encrypted_chronology
        boolean is_face_blurred
        string handling_status "NEW | ROUTED_TO_AGENCY | IN_COUNSELING | CLOSED"
        timestamp created_at
    }

    APBD_ITEMS {
        uuid id PK
        string region_bps_code FK
        int fiscal_year
        string sector "Pendidikan | Infrastruktur | Kesehatan | Pegawai | dll"
        string program_name
        bigint budget_amount_idr
        bigint realized_amount_idr
        string source_document_url
    }

    AI_VALIDATION_LOGS {
        uuid id PK
        uuid report_id FK
        int check_iteration "1=Initial, 2+=Periodic Re-check"
        string verdict "PASSED | HELD_DOXING | REJECTED_SPAM | FLAGGED_BRIGADING"
        text public_reason "Ditampilkan di halaman Log Transparansi"
        timestamp checked_at
    }
```

---

## 3. Pipeline Keamanan Upload Media

Setiap file yang diunggah pengguna **tidak pernah** langsung masuk ke folder publik:
1. **Upload ke Quarantine Buffer (RAM / Temp Disk Terisolasi).**
2. **Langkah 1 — Strip Metadata:** Hapus seluruh EXIF, GPS, XMP, IPTC, dan metadata pembuat dokumen.
3. **Langkah 2 — Pemindaian Visual AI:**
   - Cek apakah jalur adalah `Perlindungan Anak` ATAU gambar mengandung anak berseragam/adegan sensitif remaja → jalankan modul **Auto-Blur Wajah & Seragam**, alihkan ke `restricted-vault-bucket`.
4. **Langkah 3 — Perceptual Hashing (pHash):** Simpan sidik jari gambar untuk mendeteksi jika gambar yang sama persis dipakai berulang kali oleh akun buzzer di daerah berbeda.
5. **Langkah 4 — Publikasi Aman:** Simpan versi WebP/MP4 bersih ke storage sesuai tingkat aksesnya.

---

## 4. Urutan Eksekusi Pembangunan Sistem (Full Build)

Karena proyek dikerjakan dengan cakupan penuh (tanpa pemangkasan fitur):

1. **Tahap Fondasi & Design System**
   - Setup monorepo / proyek Next.js + PostgreSQL (PostGIS) + sistem komponen UI *Open Sipil*.
   - Impor master data wilayah Indonesia lengkap (38 Provinsi sampai ~83.000 Desa/Kelurahan) beserta koordinat peta.
2. **Tahap Core Pengaduan Publik & Peta Interaktif**
   - Bangun Wizard Pelaporan, pembersih metadata EXIF, halaman profil daerah, feed laporan, tombol *"Saya Juga Mengalami"*, dan halaman Detail Laporan.
3. **Tahap Modul Khusus (Whistleblower & Perlindungan Anak)**
   - Bangun sistem enkripsi & generator kode tracking *Whistleblower*.
   - Bangun kanal tertutup *Anti-Bullying* & *Ketertiban Remaja* lengkap dengan pipeline *Auto-Blur*, direktori hotline darurat, dan agregator statistik publik.
4. **Tahap Modul Pantau APBD & Hak Jawab**
   - Bangun skema & dashboard visualisasi APBD daerah, fitur tautan *Laporan vs Pos Anggaran*, rapor skor daerah, serta portal verifikasi akun *Hak Jawab* instansi.
5. **Tahap Integrasi Mesin AI Berlapis & Log Transparansi**
   - Pasang worker *AI Pre-Screening* (anti-doxing, cek relevansi bukti), worker *Re-Validation* berkala (anti-buzzer/anti-brigading), perangkum isu daerah otomatis, dan halaman publik *Log Transparansi Moderasi*.


---

## 5. Pemisahan Web Read-Only vs Mobile App Flutter (Arsitektur Anti-Bot)

Untuk mencegah serbuan bot web otomatis, scraping bukti sensitif, dan peternakan akun buzzer:
1. **Website Publik (`D:\open-sipil\web` — Port `5173`):**
   - Berfungsi murni sebagai **Etalase Transparansi Publik (Read-Only)**: menampilkan peta wilayah 38 Provinsi/514 Kab-Kota, ringkasan daftar laporan warga, dashboard live **APBD & APBN SIKD Kemenkeu / World Bank**, serta **Log Transparansi AI & Anti-Bot**.
   - Tombol pengiriman laporan, detail bukti penuh, Ruang Anak, dan Whistleblower diarahkan ke aplikasi mobile melalui *Deep-Link / QR Handoff*.
2. **Aplikasi Mobile Resmi (`D:\open-sipil\mobile` — Flutter Android & iOS, Simulator Port `5174`):**
   - Dibangun menggunakan **Flutter** dengan sistem desain **Apple Dark Liquid Glass** (`BackdropFilter` + `_SpecularRimPainter` + kapsul mengambang).
   - Menangani interaksi terverifikasi: bukti foto kamera *in-app*, tombol *"Saya Juga Mengalami"*, diskusi bukti, **Ruang Anak (On-Device AI Auto-Blur)**, dan **Whistleblower SHA-256**.
   - Setiap request tulis (`POST`) ke server menyertakan header tanda tangan perangkat **`X-OpenSipil-App-Attest`** (Google Play Integrity di Android / Apple App Attest di iOS); request tanpa header valid ditolak otomatis (`403 BOT_SHIELD_APP_REQUIRED`) dan dicatat ke Log Anti-Bot.
