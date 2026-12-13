# Arsitektur Teknis & Referensi API Ranu

Dokumen ini menjelaskan bagaimana data mengalir antara aplikasi pelajar (**Ranu Mobile**), **Web Dashboard**, **Vite API Gateway**, dan **Rust Axum Portal Backend**. Dashboard mengakses endpoint privat Rust melalui route server Next.js `/api/ranu/` yang memeriksa sesi Better Auth dan daftar email berizin, lalu meneruskan token API server. API Vite menggunakan Better Auth untuk akun pelajar dan bearer token aplikasi. Kedua layanan auth memiliki SQLite dan secret terpisah. `GET /api/portal/public-feed` tetap terbuka untuk aplikasi mobile.

---

## Diagram Alur Sistem

```
+-----------------------+          +---------------------------+
|   Ranu Mobile App     |          |  Web Dashboard (Admin &   |
|  Flutter (Port 5174)  |          |  Mahasiswa) (Port 5176)   |
+-----------+-----------+          +-------------+-------------+
            |                                    |
   Auth, AI | Chat,                     CRUD CMS | System Config,
   MindMap, | Profile                   via proxy| Donations, SSE
            v                                    v
+-----------+-----------+          +-------------+-------------+
|   Vite API Gateway    |          |   Rust Axum Portal API    |
|  Node/TS (Port 5173)  |          |    Rust (Port 5175)       |
+-----------+-----------+          +-------------+-------------+
            |                                    |
            +-----------------+------------------+
                              |
                              v
             +----------------+----------------+
             | SQLite Database (WAL Mode)      |
             | web/data/opensipil.sqlite       |
             +---------------------------------+
```

---

## Database SQLite (`web/data/opensipil.sqlite`)

Kedua backend (`portal-rust` dan `web/server`) berbagi database SQLite dengan mode `WAL` (`PRAGMA journal_mode = WAL; PRAGMA busy_timeout = 5000;`) agar pembacaan dan penulisan paralel berjalan aman.

### Tabel Utama
- `youth_profiles` — Data akun pelajar, jenjang (`SD`/`SMP`/`SMA`/`Kuliah`), jurusan, XP, koin, streak, avatar, dan kota.
- `child_reports_private` — Laporan Ruang Aman terenkripsi beserta `reference_code`, `region_name`, `sub_type`, dan `handling_status`.
- `app_system_config` — Konfigurasi global JSON (`maintenanceMode`, `xpMultiplier`, `dailyCoinBonus`, `announcement*`, `features.*`).
- `app_materials` — Materi belajar per jenjang & jurusan.
- `app_questions` — Bank soal (`test_skill`, `uts_uas`, `english`, `peta_level`) dengan opsi JSON & kunci jawaban.
- `app_ads` — Poster promo halaman depan (*Poster & Info Pilihan*).
- `app_bem_locations` — Direktori Posko BEM & kontak advokasi per provinsi/kota.
- `app_api_keys` — Konfigurasi provider, base URL, model Vision/Chat, dan secret key AI (aktif/nonaktif).
- `campus_programs` — Kelas & Seminar mahasiswa (gratis/berbayar, kuota, jadwal).
- `campus_donations` — Kampanye Open Donasi mahasiswa (target, terkumpul, jumlah donatur).
- `youth_competitions` — Katalog info lomba & poster resmi.
- `youth_communities` — Komunitas belajar resmi pelajar.
- `ai_moderation_logs` — Log aktivitas AI & moderasi.

---

## Referensi Endpoint Rust Axum (`http://localhost:5175`)

### Ringkasan & Realtime
- `GET /health` — Health check service.
- `GET /api/portal/overview` — KPI ringkasan, breakdown jenjang, status laporan, dan top pelajar.
- `GET /api/portal/public-feed` — Feed publik tersinkron untuk aplikasi mobile (config, materi, soal, ads, BEM, program).
- `GET /api/portal/events` — Stream **SSE (Server-Sent Events)** untuk pembaruan *real-time* ke dashboard.

### CMS & Kontrol Sistem
- `GET / PUT /api/portal/system-config` — Baca/ubah *feature flags*, *maintenance mode*, XP multiplier, dan *broadcast* pengumuman.
- `GET / POST /api/portal/materials` · `PATCH / DELETE /api/portal/materials/:id`
- `GET / POST /api/portal/questions` · `PATCH / DELETE /api/portal/questions/:id`
- `GET / POST /api/portal/bem-locations` · `PATCH / DELETE /api/portal/bem-locations/:id`
- `GET / POST /api/portal/api-keys` · `PATCH / DELETE /api/portal/api-keys/:id`
- `GET / POST /api/portal/ads` · `PATCH / DELETE /api/portal/ads/:id`

### Mahasiswa, Advokasi & Pelajar
- `GET / POST /api/portal/programs` · `POST /api/portal/programs/:id/enroll` · `DELETE /api/portal/programs/:id`
- `GET / POST /api/portal/donations` · `POST /api/portal/donations/:id/contribute` · `DELETE /api/portal/donations/:id`
- `GET / POST /api/portal/competitions` · `DELETE /api/portal/competitions/:id`
- `GET /api/portal/child-reports` · `PATCH /api/portal/child-reports/:ref_code`
- `GET /api/portal/users` · `PATCH /api/portal/users/:id`
- `GET / POST /api/portal/communities` · `DELETE /api/portal/communities/:id`
- `GET /api/portal/ai-logs`

---

## Referensi Endpoint Vite App Gateway (`http://localhost:5173`)

- `POST /api/auth/register` & `POST /api/auth/login` — Registrasi dan masuk akun pelajar.
- `GET / POST /api/youth/profile` — Ambil dan perbarui profil belajar & avatar.
- `POST /api/youth/xp` — Penambahan XP & koin pelajar (mengikuti `xpMultiplier` dari sistem config).
- `POST /api/ai/chat` — Proxy AI Buddy Vision (membaca `NUTARALINE_API_KEY` atau key aktif dari `app_api_keys`).
- `POST /api/ai/mindmap` — Generator struktur JSON peta pikiran AI.
- `GET / POST /api/friends` & `GET / POST /api/snaps` — Pertemanan satu jenjang & pesan Snap Study.
- `GET / POST /api/child-reports` — Pengajuan laporan Ruang Aman & statistik advokasi.
