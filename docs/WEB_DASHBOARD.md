# Panduan Web Dashboard Ranu Portal (`portal-web/`)

**Ranu Portal** (`D:\open-sipil\portal-web`) adalah dashboard berbasis **Next.js 16**, **Tailwind CSS**, **Shadcn / Base UI**, dan **Recharts** yang berjalan di `http://localhost:5176` dengan desain terang bergaya *Huddly* (`#F4F5F8` canvas, `#FFFFFF` kartu membulat, `#17181C` tombol utama, dan `#C8FF32` aksen lime).

---

## Akun & Hak Akses (*Role-Based Access*)

Pengguna masuk dengan Better Auth. Role ditentukan di server dari `RANU_ADMIN_EMAILS` dan `RANU_BEM_EMAILS`:
- **Admin:** Akses penuh ke seluruh halaman termasuk CMS Konten, Data Pelajar, Lokasi BEM, API Key AI, dan Kontrol Sistem.
- **BEM:** Mengelola program mahasiswa, *Open Donasi*, dan pendampingan *Ruang Aman*.
- **Tamu:** Melihat dan mengusulkan Kelas & Seminar, serta melihat Lomba & Kompetisi. Perubahan konten lama dan lomba resmi memerlukan BEM/Admin.

API dashboard melalui `/api/ranu/` memeriksa sesi dan role Better Auth sebelum meneruskan permintaan ke backend Rust. Akun di luar daftar admin/BEM mendapat role tamu. Backend privat juga memerlukan `RANU_PORTAL_API_TOKEN` yang hanya disimpan di server.

Angka dan daftar pada lingkungan lokal berasal dari data SQLite pengembangan. Form donasi hanya mencatat kontribusi yang sudah diverifikasi di luar dashboard; form tersebut tidak memproses pembayaran. Perubahan status Ruang Aman juga hanya tercatat di sistem dan tidak menghubungi BEM, UPTD PPA, atau polisi secara otomatis.

---

## Daftar Halaman Mandiri & Sub-Halaman

Navigasi sidebar kiri (`src/config/nav-config.ts`) menggunakan grup *collapsible* (`>`) agar setiap modul tetap terpisah dan rapi:

1. **Overview (`/dashboard/overview`)**
   - Hero banner status *realtime* SSE, kartu KPI, grafik Recharts sebaran jenjang & program, daftar program aktif, *Highlights*, antrean *Ruang Aman*, dan pelajar paling aktif.
2. **Konten Aplikasi (Admin CMS — Edit Field & Live Preview)**
   - **Materi Belajar (`/dashboard/cms/materials`)** — CRUD + *Live Preview* kartu belajar mobile.
   - **Bank Soal & Test (`/dashboard/cms/questions`)** — CRUD + **Simulasi Interaktif** klik opsi A/B/C/D & pembahasan.
   - **Poster & Ads Depan (`/dashboard/cms/ads`)** — CRUD + **Live Preview poster `3:4`** mobile.
3. **Mahasiswa & Lomba**
   - **Kelas & Seminar (`/dashboard/programs`)** + sub-halaman detail & editor **`/dashboard/programs/[id]`**.
   - **Open Donasi (`/dashboard/donations`)** + sub-halaman detail & editor **`/dashboard/donations/[id]`**.
   - **Lomba & Kompetisi (`/dashboard/competitions`)** — Tambah/hapus lomba resmi & poster.
4. **Advokasi & Pelajar**
   - **Ruang Aman BEM (`/dashboard/advocacy`)** — Tinjau laporan masuk dan ubah status pendampingan (*Dampingi BEM*, *Eskalasi UPTD PPA*, *Selesai*).
   - **Lokasi BEM (`/dashboard/cms/bem`)** — CRUD titik posko BEM + *Live Preview* kartu Ruang Aman.
   - **Data Pelajar (`/dashboard/students`)** — Pencarian, inspeksi XP/jenjang, dan edit data pelajar.
5. **Kontrol Sistem (Admin)**
   - **Fitur & Maintenance (`/dashboard/system-control`)** — Sakelar *Feature Flags* 9 modul Ranu, *Maintenance Mode*, XP multiplier, dan bonus koin.
   - **Broadcast Pengumuman (`/dashboard/system-control/broadcast`)** — Kirim banner pengumuman + *Live Preview* banner Home Ranu.
   - **Komunitas Belajar (`/dashboard/system-control/communities`)** — Kelola komunitas belajar resmi.
   - **Log AI & Moderasi (`/dashboard/system-control/ai-logs`)** — Pantau riwayat filter/moderasi AI.
   - **API Key AI (`/dashboard/cms/api-keys`)** — Kelola provider & model AI Vision/Chat (dengan *secret masking*).
6. **Pengaturan Akun (`/dashboard/settings/profile`)**
   - Lihat profil dan hak akses akun Better Auth.
