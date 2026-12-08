# 03 — Sistem AI Anti-Buzzer, Whistleblower, & Perlindungan Hukum

Dokumen ini menjabarkan lapisan pertahanan platform agar tetap murni menjadi suara sipil, kebal dari pembajakan buzzer politik, aman bagi pelapor kasus berat (*whistleblower*), dan terlindungi dari risiko hukum.

---

## 1. Mesin AI Validasi Berlapis & Anti-Buzzer

Setiap unggahan (laporan baru, foto/video tambahan, maupun komentar diskusi) wajib melewati **siklus validasi berulang** antara sistem aturan (*rule engine*) dan AI.

### A. Tahap 1 — Validasi Instan Saat Submit (Pre-Screening)
1. **Deteksi Konten Anak & Asusila:** Mendeteksi wajah anak/seragam sekolah atau konten sensitif → otomatis alihkan ke jalur privat & auto-blur.
2. **Deteksi Doxing (Data Pribadi Sensitif):** Memindai teks dan gambar (OCR) dari NIK KTP, nomor HP pribadi, nomor rekening pribadi, atau alamat rumah tinggal pribadi → memberi peringatan agar disensor sebelum tayang.
3. **Cek Keaslian Bukti Visual:**
   - Memeriksa apakah gambar hasil comot dari internet/berita lama (*perceptual hash / reverse check*).
   - Memeriksa kecocokan visual dengan kategori laporan (misal: memilih kategori "Jalan Rusak" tapi mengunggah meme/poster kampanye → otomatis ditolak).

### B. Tahap 2 — Validasi Ulang Berkala (Re-Validation & Anti-Brigading)
AI tidak hanya memeriksa sekali di awal, tetapi melakukan **evaluasi ulang berkala** pada laporan dan interaksi:
1. **Deteksi Pola Buzzer Terkoordinasi (*Coordinated Inauthentic Behavior*):**
   - Kemiripan teks/narasi (*semantic similarity*) yang diposting banyak akun berbeda dalam waktu berdekatan.
   - Lonjakan abnormal tombol *"Saya Juga Mengalami"* atau komentar seragam dari akun-akun yang baru dibuat atau berada di luar daerah tersebut.
   - *Device fingerprinting* & *IP/ASN anomaly detection* (mendeteksi peternakan akun / *bot farm*).
2. **Penanganan Otomatis:**
   - Membekukan sementara penghitungan *upvote* yang terindikasi bot.
   - Memberi label peringatan transparan pada laporan bila sedang terjadi serangan komentar terkoordinasi.

---

## 2. Sistem Whistleblower (Tanpa Akun & Tanpa Jejak)

Diperuntukkan bagi warga atau bahkan ASN/pegawai internal daerah yang ingin melaporkan penyelewengan anggaran, pungli terstruktur, atau penyalahgunaan kekuasaan dengan risiko intimidasi tinggi.

### A. Arsitektur Privasi Whistleblower
1. **Tanpa Login / Tanpa Email / Tanpa Nomor HP:** Pelapor tidak perlu mendaftar akun sama sekali.
2. **Pembersihan Metadata Otomatis (Zero-Trace Upload):**
   - Foto/Video: Menghapus seluruh tag EXIF, koordinat GPS kamera, seri perangkat, dan *timestamp* file asli, lalu mengonversi ulang (*re-encode*) file sebelum disimpan.
   - Dokumen PDF/Office: Membersihkan properti *Author*, *Company*, dan riwayat revisi tersembunyi.
3. **Kode Rahasia Satu Arah (*Anonymous Tracking Token*):**
   - Saat laporan dikirim, sistem menghasilkan kode acak kriptografis (contoh: `OS-WB-7K9P-44MX-Q2L8`).
   - Platform **hanya** menyimpan *hash* dari kode tersebut di database.
   - Pelapor menggunakan kode ini untuk membuka kotak pesan terenkripsi guna membaca pertanyaan/tindak lanjut dari tim verifikator tanpa pernah membocorkan identitas.

---

## 3. Kerangka Hukum & Disclaimer "Open Sipil"

Agar platform aman secara operasional dan menegaskan posisinya sebagai wadah partisipasi masyarakat pembayar pajak:

### A. Peringatan & Persetujuan Berlapis (Disclaimer Open Sipil)
1. **Banner Global & Halaman Tentang:** Menegaskan bahwa platform adalah **Ruang Aspirasi & Pengawasan Sipil Terbuka**, di mana warga pembayar pajak berhak menyampaikan fakta lapangan, penilaian pelayanan publik, dan asumsi/kritik atas penggunaan uang rakyat berdasarkan Undang-Undang Keterbukaan Informasi Publik & hak konstitusional warga negara.
2. **Modal Persetujuan Sebelum Posting:** Pelapor menyetujui bahwa:
   - Laporan ditujukan untuk kepentingan umum & perbaikan daerah.
   - Bukti yang dilampirkan bukan rekayasa palsu.
   - Tanggung jawab materiil atas klaim berada pada pengunggah, sementara platform bertindak sebagai penyelenggara sistem elektronik partisipatif yang menyediakan **Hak Jawab** setara.

### B. Mekanisme Pengaman Tambahan (Safe Harbor)
- **Ketersediaan Hak Jawab Instan:** Secara hukum pers/publikasi publik, penyediaan ruang klarifikasi (*Hak Jawab*) yang proporsional sangat memperkuat posisi itikad baik platform.
- **Fokus Jabatan & Instansi:** Antarmuka form mengarahkan pengguna mengisi *"Jabatan / Unit Layanan / Lokasi"* ketimbang menyerang urusan domestik/pribadi individu yang tidak berkaitan dengan pajak dan jabatan publik.

---

## 4. Log Transparansi Moderasi (Anti-Tuduhan Tebang Pilih)

Agar warga yakin platform ini tidak disusupi kepentingan politik mana pun:
- Setiap laporan yang ditolak atau diturunkan oleh AI/Moderator dicatat di halaman publik **Log Transparansi** (tanpa menampilkan konten berbahaya/doxing-nya).
- Contoh entri log:
  - `ID #88219 — Kab. X — Ditahan Otomatis oleh AI — Alasan: Terdeteksi mencantumkan nomor NIK/HP pribadi (Doxing). Pelapor diberi opsi edit.`
  - `ID #88240 — Kota Y — Ditolak Sistem — Alasan: Pola spam duplikat identik dari 18 akun dalam 2 menit (Anti-Buzzer).`
