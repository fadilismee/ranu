# OAuth Google, Discord, dan GitHub

Ranu memakai Better Auth pada dua layanan lokal yang memiliki database dan URL callback berbeda:

| Layanan | URL dasar | Callback Google | Callback Discord | Callback GitHub |
| --- | --- | --- | --- | --- |
| Dashboard admin/BEM | `http://localhost:5176` | `http://localhost:5176/api/auth/callback/google` | `http://localhost:5176/api/auth/callback/discord` | `http://localhost:5176/api/auth/callback/github` |
| API pelajar/Flutter | `http://localhost:5173` | `http://localhost:5173/api/auth/callback/google` | `http://localhost:5173/api/auth/callback/discord` | `http://localhost:5173/api/auth/callback/github` |

## Konfigurasi

1. Buat OAuth client **Web application** untuk Google Cloud dan daftarkan kedua callback Google di atas.
2. Buat aplikasi Discord pada Discord Developer Portal dan daftarkan kedua callback Discord di atas.
3. Buat GitHub OAuth App untuk setiap callback GitHub (OAuth App GitHub hanya memiliki satu callback URL), atau gunakan GitHub App yang mengizinkan beberapa callback. Jika memakai GitHub App, beri izin baca email pengguna. Email harus tersedia dan terverifikasi.
4. Isi `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `DISCORD_CLIENT_ID`, `DISCORD_CLIENT_SECRET`, `GITHUB_CLIENT_ID`, dan `GITHUB_CLIENT_SECRET` dalam `portal-web/.env.local` serta `web/.env.local`. ID/secret kedua layanan boleh berbeda. Jangan meletakkan secret di variabel `NEXT_PUBLIC_*` atau mengirimnya lewat chat.
5. Jalankan ulang proses `5173` dan `5176` setelah mengisi env. Tombol yang belum dikonfigurasi tetap terlihat namun nonaktif.

Dashboard menetapkan role `admin` dari `RANU_ADMIN_EMAILS`, `bem` dari `RANU_BEM_EMAILS`, dan `tamu` bagi akun lain. Untuk aplikasi pelajar, Better Auth menyelesaikan OAuth di browser, lalu callback Ranu mengirim kode sekali pakai ke Flutter; kode tersebut ditukar dengan sesi lewat `/api/mobile-oauth/exchange`. Callback Flutter web adalah `http://localhost:5174/auth.html`. Pada Android/iOS, callback aplikasi adalah `ranu://auth`. Kode berlaku 90 detik, sekali pakai, dan terikat ke verifier yang dibuat aplikasi.

Akun pelajar lama dengan email yang belum pernah masuk melalui Better Auth harus masuk dengan kata sandi sekali dahulu agar profilnya dimigrasikan sebelum mencoba OAuth. Untuk Android/iOS di luar komputer lokal, deploy API `web/` dengan `BETTER_AUTH_URL` publik dan HTTPS, lalu arahkan URL API aplikasi ke sana. Pratinjau lokal tidak otomatis mengubah server produksi bawaan.

Hotmail/Outlook dapat dipakai sebagai alamat email akun lokal dengan kata sandi Ranu. OAuth Microsoft belum diterapkan pada kode aktif.

Rujukan: [Google](https://better-auth.com/docs/authentication/google), [Discord](https://better-auth.com/docs/authentication/discord), [GitHub](https://better-auth.com/docs/authentication/github), [Flutter Web Auth 2](https://pub.dev/packages/flutter_web_auth_2).
