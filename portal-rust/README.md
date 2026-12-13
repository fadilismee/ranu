# API Rust Ranu

Layanan Axum pada `http://localhost:5175` untuk dashboard Ranu dan public feed aplikasi. Layanan ini memakai SQLite yang sama dengan `../web/`.

## Menjalankan lokal

Siapkan Rust/Cargo. Dari direktori `portal-rust/`:

```powershell
$env:RANU_SQLITE_PATH = 'D:\open-sipil\web\data\opensipil.sqlite'
$env:RANU_PORTAL_API_TOKEN = '<token-acak-minimal-32-karakter>'
cargo run
```

Gunakan nilai token yang sama di `portal-web/.env.local`; jangan masukkan token ke Git. Endpoint `/api/portal/*` memerlukan token Bearer, kecuali `/api/portal/public-feed`. Dashboard mengakses endpoint privat melalui proxy Next.js yang memeriksa sesi dan organisasi Clerk. `/health` dapat dipakai untuk cek layanan. Untuk pengujian terisolasi, setel `RANU_PORT` ke port lain dan `RANU_SQLITE_PATH` ke salinan database. Port bawaan tetap `5175`.

## Pemeriksaan

```powershell
cargo check
cargo build
```

Rincian endpoint dan hubungan database ada di [arsitektur layanan](../docs/ARCHITECTURE.md). Data laporan dan kunci API pada SQLite lokal masih memerlukan audit perlindungan data sebelum dipakai dengan data nyata.
