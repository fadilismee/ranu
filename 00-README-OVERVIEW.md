# Open Sipil — Dokumentasi Master Platform Pengaduan & Pantau Daerah

Dokumen ini adalah blueprint lengkap untuk platform **Open Sipil**: website/aplikasi pengaduan publik, pemantauan APBD daerah, whistleblower, dan perlindungan anak di seluruh wilayah Indonesia yang dibangun **oleh sipil dan untuk sipil** (independen, bebas dari afiliasi partai politik atau portal berita partisan).

---

## Daftar Dokumen di Folder Ini

1. **[00-README-OVERVIEW.md](./00-README-OVERVIEW.md)**  
   Visi, misi, positioning produk, prinsip independensi, dan peta ekosistem pengguna.
2. **[01-FITUR-PENGADUAN-DAN-APBD.md](./01-FITUR-PENGADUAN-DAN-APBD.md)**  
   Spesifikasi modul Pengaduan Warga berbasis wilayah (Provinsi s.d. Desa), validasi komunitas, Hak Jawab Instansi, serta modul Pantau APBD & Rapor Daerah.
3. **[02-PERLINDUNGAN-ANAK-DAN-REMAJA.md](./02-PERLINDUNGAN-ANAK-DAN-REMAJA.md)**  
   Spesifikasi modul khusus Perundungan (*Anti-Bullying*) & Ketertiban Remaja di ruang publik dengan mekanisme laporan tertutup (*private report*), AI Auto-Blur, dan pencegahan eksploitasi/viralisasi anak di bawah umur.
4. **[03-KEAMANAN-AI-ANTIBUZZER-WHISTLEBLOWER-HUKUM.md](./03-KEAMANAN-AI-ANTIBUZZER-WHISTLEBLOWER-HUKUM.md)**  
   Spesifikasi mesin AI Anti-Buzzer & Validasi Konten, jalur Whistleblower terenkripsi tanpa akun, penghapusan metadata EXIF, disclaimer hukum *Open Sipil*, dan log transparansi moderasi.
5. **[04-USER-FLOW-DAN-UI-UX.md](./04-USER-FLOW-DAN-UI-UX.md)**  
   Arsitektur informasi (*Sitemap*), diagram *User Flow* lengkap untuk semua jalur pelaporan, blueprint *wireframe* tiap halaman utama, dan panduan *Design System*.
6. **[05-ARSITEKTUR-TEKNIS-DAN-DATABASE.md](./05-ARSITEKTUR-TEKNIS-DAN-DATABASE.md)**  
   Rekomendasi Tech Stack skala nasional, rancangan skema database (ERD), pipeline AI & pemrosesan media, serta tahapan pembangunan sistem secara penuh.

---

## 1. Latar Belakang Masalah

1. **Hak Pembayar Pajak yang Tercecer:** Warga sebagai pembayar pajak berhak mengkritisi layanan publik dan penggunaan anggaran daerah, namun keluhan di media sosial sering tenggelam, tidak terstruktur per wilayah, atau hilang tanpa tindak lanjut.
2. **Bias Portal Berita & Tunggangan Politik:** Banyak kanal informasi daerah dimiliki atau disusupi kepentingan kader partai/kelompok politik tertentu, sehingga isu warga sering digoreng atau justru ditutupi.
3. **Minimnya Literasi & Keterbukaan APBD:** Dokumen APBD pemda umumnya berbentuk PDF ratusan halaman yang sulit dipahami warga awam dan tidak terhubung langsung dengan kondisi nyata di lapangan.
4. **Serangan Buzzer & Hoaks:** Ruang diskusi publik di Indonesia rawan dibajak oleh akun bot/buzzer terkoordinasi, terutama menjelang momentum politik daerah.
5. **Darurat Perundungan & Konten Remaja di Ruang Publik:** Kasus *bullying* anak sering terlambat ditangani karena korban takut melapor, sementara perilaku tidak pantas remaja (misal anak SMP di tempat umum) malah direkam warga dan disebar sembarangan di media sosial sehingga menghancurkan masa depan anak dan berisiko melanggar hukum perlindungan anak.

---

## 2. Prinsip Inti Platform ("Open Sipil")

| Prinsip | Implementasi Nyata di Platform |
| :--- | :--- |
| **100% Independen (Sipil untuk Sipil)** | Tidak menerima pendanaan partai politik/pemda; laporan pendanaan dan log moderasi dibuka ke publik. |
| **Fokus Objek, Jabatan & Bukti** | Mengkritisi kinerja jabatan, instansi, kebijakan, dan fasilitas publik berbasis bukti lapangan—bukan serangan privasi pribadi (*doxing*). |
| **Terverifikasi Berlapis (AI + Warga)** | Setiap unggahan melewati penyaringan AI berulang (anti-buzzer/anti-spam) ditambah konfirmasi warga sekitar (*"Saya Juga Mengalami"*). |
| **Aman bagi Pelapor (Whistleblower)** | Mendukung mode anonim, penghapusan otomatis metadata GPS/EXIF file, serta jalur kode rahasia tanpa registrasi akun. |
| **Perlindungan Anak Tanpa Viralisasi** | Laporan terkait anak/remaja bersifat tertutup (*private*), disensor otomatis oleh AI, dan hanya menghasilkan statistik agregat di publik serta rujukan penanganan resmi. |

---

## 3. Aktor / Peran Pengguna (User Roles)

1. **Warga Publik (Tanpa Login / Tamu):** Membaca laporan, menjelajah peta daerah, melihat data APBD, atau melapor lewat jalur *Whistleblower* tanpa akun.
2. **Warga Terdaftar (Sipil):** Membuat laporan publik (bisa tampil nama atau mode Anonim), menekan *"Saya Juga Mengalami"*, dan berdiskusi berbasis bukti.
3. **Pelapor/Saksi Kasus Anak:** Mengirim laporan perundungan atau ketertiban remaja melalui kanal tertutup yang aman.
4. **Moderator Sipil & Sistem AI:** AI memvalidasi setiap unggahan dan pembaruan secara otomatis; moderator manusia menangani *appeal* (banding) dan eskalasi kasus sensitif.
5. **Akun Hak Jawab (Instansi / Sekolah / Dinas Terverifikasi):** Memberikan tanggapan resmi dan bukti penyelesaian tanpa memiliki akses untuk menghapus atau menyunting laporan warga.
