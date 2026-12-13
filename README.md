<div align="center">

<img src="./docs/images/ranu-hero-banner.jpg" alt="Ranu — Ruang Tumbuh Hero Banner" width="100%" />

# Ranu — Ruang Tumbuh (Open Sipil)

**Belajar · Berteman · Aman Bersama**

Platform open-source untuk pelajar dan mahasiswa Indonesia: menggabungkan **aplikasi belajar adaptif**, **arena game & peta level**, **mind map AI**, **info lomba & kelas mahasiswa**, serta **Ruang Aman (advokasi anti-perundungan & perlindungan anak)** yang terhubung ke **Dashboard Admin & BEM Kampus**.

[![Flutter](https://img.shields.io/badge/Mobile-Flutter-5B3BFF?style=flat-square&logo=flutter&logoColor=white)](./mobile/)
[![Next.js](https://img.shields.io/badge/Dashboard-Next.js%2016-17181C?style=flat-square&logo=nextdotjs&logoColor=white)](./portal-web/)
[![Rust Axum](https://img.shields.io/badge/API-Rust%20Axum-C8FF32?style=flat-square&logo=rust&logoColor=17181C)](./portal-rust/)
[![Better Auth](https://img.shields.io/badge/Auth-Better%20Auth-5B3BFF?style=flat-square)](./portal-web/src/lib/auth.ts)
[![License: MIT](https://img.shields.io/badge/License-MIT-17181C?style=flat-square)](./LICENSE)

</div>

---

## Preview Aplikasi & Web Dashboard

### Aplikasi Pelajar (`mobile/` — Flutter)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="./docs/images/app-login.png" alt="Ranu App Login & OAuth" width="280" />
      <br />
      <sub><b>Masuk, Daftar & OAuth</b> — Google, Discord, GitHub, serta akses cepat Ruang Aman</sub>
    </td>
    <td align="center" width="50%">
      <img src="./docs/images/app-safe-space.png" alt="Ranu App Ruang Aman" width="280" />
      <br />
      <sub><b>Ruang Aman (Mode Tamu & Pelajar)</b> — pelaporan aman, kode referensi, & Keluar Cepat</sub>
    </td>
  </tr>
</table>

### Web Dashboard (`portal-web/` — Next.js + Huddly UI)

<table>
  <tr>
    <td align="center" width="50%">
      <img src="./docs/images/web-overview.png" alt="Ranu Portal Overview" width="100%" />
      <br />
      <sub><b>Overview Ekosistem</b> — KPI realtime, grafik kelas/donasi, & antrean Ruang Aman</sub>
    </td>
    <td align="center" width="50%">
      <img src="./docs/images/web-questions.png" alt="Bank Soal Multi-Sesi & Import" width="100%" />
      <br />
      <sub><b>Bank Soal Multi-Sesi & Import</b> — buat paket soal atau import CSV/Excel, Word, & PDF</sub>
    </td>
  </tr>
  <tr>
    <td align="center" colspan="2">
      <img src="./docs/images/web-advocacy.png" alt="Advokasi & Kasus BEM Kampus" width="75%" />
      <br />
      <sub><b>Advokasi & Kasus BEM Kampus</b> — pelacakan status penanganan & filter laporan Ruang Aman</sub>
    </td>
  </tr>
</table>

---

## Brand & Design Guideline

<div align="center">
  <img src="./docs/images/ranu-brand-guideline.jpg" alt="Ranu Brand Identity & Design Guideline" width="100%" />
</div>

| Token | Hex | Peran |
| --- | --- | --- |
| **Utama** | `#5B3BFF` | Edukasi & Kepercayaan |
| **Aksen** | `#8A6BFF` | Kreatif & Kolaboratif |
| **Pertumbuhan** | `#C8FF4D` | Energi & Progres |
| **Latar** | `#FFF7E8` | Ramah & Hangat |
| **Pendukung** | `#EDE6FF` | Tenang & Aman |

- **Tipografi**: **Plus Jakarta Sans** (`Regular`, `Medium`, `SemiBold`, `Bold`)
- **Logo Ranu (`8×8` Modular Grid)**: kombinasi inisial **R**, siluet **buku** (belajar), **perisai** (perlindungan/Ruang Aman), **bintang 4-arah** (potensi), dan **aksen kebersamaan** (`#C8FF4D`).

---

## Fitur Utama

### 1. Aplikasi Pelajar (`mobile/`)
- **Belajar Adaptif & Bank Soal**: materi, Test Skill, persiapan UTS/UAS, dan Battle Royale sesuai jenjang (**SD, SMP, SMA, Kuliah**) serta jurusan.
- **Peta Level & Mind Map AI**: progres belajar berlevel ala Duolingo serta generator mind map dari catatan atau dokumen.
- **Kelas, Seminar & Info Lomba**: akses kelas/seminar mahasiswa (gratis & berbayar) serta poster 3:4 lomba resmi.
- **Teman & Komunitas**: penemuan teman sebaya berbasis jenjang dan komunitas belajar.
- **Ruang Aman**: kanal pengaduan perundungan/kekerasan dengan mode tamu, persetujuan eskalasi *opt-in*, kode referensi `PA-SAFE-...`, dan tombol **Keluar Cepat**.

### 2. Web Dashboard (`portal-web/`) & Sistem 3 Role
- **`admin`** (`RANU_ADMIN_EMAILS`): kendali penuh **Overview**, **CMS** (*Materi Belajar*, *Bank Soal Multi-Sesi & Import*, *Poster & Ads 3:4*, *Lokasi BEM*, *API Key AI*), **Mahasiswa & Lomba**, **Advokasi Ruang Aman**, **Data Pelajar**, dan **Kontrol Sistem** (feature flags + SSE realtime).
- **`bem`** (`RANU_BEM_EMAILS` / `RANU_MEMBER_EMAILS`): akses **Overview**, **Kelas & Seminar**, **Open Donasi**, **Lomba & Kompetisi**, serta **Advokasi Ruang Aman (BEM)**.
- **`tamu`** *(otomatis untuk pengguna baru)*: langsung diarahkan ke **Kelas & Seminar** (`/dashboard/programs`) untuk membuka kelas/seminar gratis maupun berbayar; akses ke data sensitif dan CMS diblokir (`HTTP 403`).

---

## Struktur Proyek

| Direktori | Stack | Fungsi | Port Lokal |
| --- | --- | --- | --- |
| [`mobile/`](./mobile/) | Flutter (Android, iOS, Web) | Aplikasi pelajar Ranu & preview web | `http://localhost:5174` |
| [`portal-web/`](./portal-web/) | Next.js 16, Tailwind, Better Auth | Dashboard Admin, BEM & Tamu | `http://localhost:5176` |
| [`portal-rust/`](./portal-rust/) | Rust Axum + SQLite + SSE | API CMS, program, donasi, Ruang Aman | `http://localhost:5175` |
| [`web/`](./web/) | Vite, React, Node + Better Auth | API akun pelajar, OAuth mobile, AI, & arsip Open Sipil | `http://localhost:5173` |
| [`server/`](./server/) | Node.js + PostgreSQL | API terpisah untuk deployment produksi | `PORT` (`25279`) |

`web/` dan `portal-rust/` berbagi database lokal `web/data/opensipil.sqlite`, sedangkan `server/` memakai PostgreSQL melalui `DATABASE_URL`.

---

## Quick Start (Lokal)

**Prasyarat:** Node.js 20+, npm, Rust/Cargo, dan Flutter SDK.

```bash
git clone https://github.com/fadilismee/ranu.git
cd ranu
```

### 1. API Aplikasi (`web/` — Port `5173`)
```powershell
cd web
npm install
# Salin/isi .env.local (BETTER_AUTH_SECRET, opsional GOOGLE/DISCORD/GITHUB_CLIENT_*)
npm run dev
```

### 2. API Portal Rust (`portal-rust/` — Port `5175`)
```powershell
cd portal-rust
$env:RANU_PORTAL_API_TOKEN = "<token-acak-min-32-karakter-sama-dengan-portal-web>"
cargo run
```
> Jika lokasi checkout bukan `D:\open-sipil`, setel `RANU_SQLITE_PATH` ke path absolut `web/data/opensipil.sqlite`.

### 3. Web Dashboard (`portal-web/` — Port `5176`)
```powershell
cd portal-web
npm install
# Isi .env.local: BETTER_AUTH_SECRET, RANU_PORTAL_API_TOKEN, RANU_ADMIN_EMAILS, RANU_BEM_EMAILS
npm run dev -- -p 5176
```

### 4. Aplikasi Flutter (`mobile/` — Port `5174` / APK)
```powershell
cd mobile
flutter pub get
flutter build web --release
node preview_server.mjs
```

---

## Pemeriksaan & Pengujian

```powershell
# Web Dashboard
cd portal-web ; npm run typecheck ; npm run lint ; npm run build

# API Rust
cd portal-rust ; cargo check

# Aplikasi Flutter
cd mobile ; flutter analyze ; flutter test
```

---

## Peta Dokumentasi

### Ranu & Implementasi Saat Ini
- [User Flow Ruang Tumbuh](./06-USER-FLOW-DAN-DESIGN-FLOW-RUANG-TUMBUH.md)
- [Arsitektur Layanan & Endpoint](./docs/ARCHITECTURE.md)
- [Panduan Aplikasi Mobile](./docs/MOBILE_APP.md) · [README Mobile](./mobile/README.md)
- [Panduan Web Dashboard](./docs/WEB_DASHBOARD.md) · [OAuth Ranu](./docs/OAUTH-RANU.md) · [README Dashboard](./portal-web/README.md)
- [README API Rust](./portal-rust/README.md) · [Rencana Perbaikan Ranu](./RENCANA-PERBAIKAN-RANU.md)

### Rancangan Awal Open Sipil
- [00. Ikhtisar dan Prinsip](./00-README-OVERVIEW.md)
- [01. Pengaduan dan APBD](./01-FITUR-PENGADUAN-DAN-APBD.md)
- [02. Perlindungan Anak dan Remaja](./02-PERLINDUNGAN-ANAK-DAN-REMAJA.md)
- [03. Keamanan, AI, Whistleblower & Hukum](./03-KEAMANAN-AI-ANTIBUZZER-WHISTLEBLOWER-HUKUM.md)
- [04. User Flow dan UI/UX](./04-USER-FLOW-DAN-UI-UX.md)
- [05. Arsitektur Teknis dan Database](./05-ARSITEKTUR-TEKNIS-DAN-DATABASE.md)

---

## Status & Catatan Keamanan

Repositori ini masih dalam pengembangan aktif dan ditujukan sebagai proyek open-source. Sebelum digunakan pada data nyata/produksi:
- Pada jalur lokal, `encrypted_chronology` masih disimpan sebagai teks Base64 (bukan enkripsi penuh) dan kunci AI disimpan di SQLite.
- Jangan pernah mengunggah `.env.local` atau database `*.sqlite` ke repositori publik (sudah dikecualikan di [`.gitignore`](./.gitignore)).
- Verifikasi operasional dengan mitra BEM, UPTD PPA, dan layanan darurat diperlukan sebelum peluncuran publik.

---

## Kontribusi & Lisensi

Kontribusi sangat terbuka melalui *Issue* dan *Pull Request* di [`fadilismee/ranu`](https://github.com/fadilismee/ranu).  
Proyek ini dirilis di bawah lisensi [MIT](./LICENSE).
