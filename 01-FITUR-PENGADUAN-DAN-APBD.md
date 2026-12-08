# 01 — Spesifikasi Fitur Pengaduan Daerah & Pantau APBD

Dokumen ini merinci fitur inti untuk pelaporan masalah daerah di seluruh Indonesia dan integrasinya dengan transparansi anggaran (APBD).

---

## 1. Hierarki Wilayah Indonesia

Seluruh laporan dan data anggaran diikat ke struktur wilayah resmi (mengacu pada kode wilayah BPS / Kepmendagri):
- **Tingkat 1:** Nasional (Agregat seluruh Indonesia)
- **Tingkat 2:** Provinsi (38 Provinsi)
- **Tingkat 3:** Kabupaten / Kota (514 Kab/Kota)
- **Tingkat 4:** Kecamatan / Distrik
- **Tingkat 5:** Kelurahan / Desa

**Fitur Navigasi Wilayah:**
- Deteksi lokasi otomatis (opsional, dengan izin browser) untuk langsung menampilkan feed daerah pengguna.
- Pencarian cepat nama daerah/kode pos dan peta interaktif (*choropleth map* & *cluster pin*).

---

## 2. Modul Pengaduan Masalah Daerah (Public Civic Report)

### A. Kategori Masalah Utama
1. **Infrastruktur & Fasilitas Umum:** Jalan rusak, jembatan, lampu jalan mati, drainase/banjir, transportasi umum.
2. **Pelayanan Publik & Birokrasi:** Pungutan liar (pungli), pelayanan lambat/dipersulit, penyalahgunaan wewenang oknum pelayanan.
3. **Lingkungan & Tata Kota:** Penumpukan sampah, pencemaran sungai/udara, alih fungsi lahan ilegal.
4. **Kesehatan & Pendidikan:** Fasilitas Puskesmas/RSUD, penahanan ijazah, pungutan sekolah tidak resmi.
5. **Sosial & Ketertiban Umum:** Masalah ketertiban lingkungan dewasa (catatan: khusus anak di bawah umur otomatis diarahkan ke modul *Perlindungan Anak*).
6. **Kejanggalan Proyek / Anggaran Daerah:** Proyek mangkrak, kualitas bangunan di bawah standar papan proyek.

### B. Komponen Form Laporan
- **Judul Masalah** (singkat, jelas, maks. 120 karakter).
- **Lokasi Kejadian:** Pin koordinat peta + pemilihan Kecamatan/Kelurahan + patokan lokasi.
- **Objek / Instansi Terkait:** Nama dinas, fasilitas publik, atau jabatan terkait (misal: *Dinas PU Kab. X*, *Pelayanan Kelurahan Y*).
- **Kronologi & Penilaian Sipil:** Deskripsi kejadian, waktu kejadian, serta dampak yang dirasakan warga.
- **Lampiran Bukti:** Foto, video, atau PDF dokumen pendukung (wajib minimal 1 bukti visual/dokumen agar valid).
- **Pilihan Identitas Publik:**
  - `Tampilkan Username`
  - `Mode Anonim` (ditampilkan di publik sebagai *"Warga [Nama Kecamatan/Kota]"*).
- **Persetujuan Disclaimer Open Sipil:** Centang wajib sebelum kirim.

### C. Validasi Sosial ("Saya Juga Mengalami")
Berbeda dari tombol *Like* biasa, platform memiliki dua metrik dukungan warga:
1. **"Saya Juga Mengalami / Melihat Langsung" (Validasi Lokal):** Bobotnya lebih tinggi jika akun pelapor berada di wilayah/Kab-Kota yang sama. Menjadi indikator utama tingkat urgensi.
2. **"Pantau Kasus Ini" (Bookmark/Follow):** Warga dari daerah mana pun bisa mengikuti notifikasi perkembangan laporan tersebut.

### D. Siklus Status Laporan
1. `Menunggu Cek AI` — Sedang dipindai mesin anti-buzzer & anti-doxing (hitungan detik).
2. `Tayang (Tervalidasi AI)` — Laporan tampil di feed daerah.
3. `Terverifikasi Komunitas` — Mencapai ambang batas konfirmasi warga sekitar (misal >= 10 konfirmasi lokal atau tambahan bukti foto dari warga lain di kolom kontribusi bukti).
4. `Ditanggapi Instansi` — Ada klarifikasi atau janji tindak lanjut di kotak Hak Jawab.
5. `Menunggu Konfirmasi Selesai` — Instansi mengklaim sudah diperbaiki; warga pelapor & warga sekitar diberi waktu 7 hari untuk memvalidasi apakah benar sudah beres di lapangan.
6. `Selesai` / `Belum Tuntas (Dibuka Kembali)` — Ditentukan oleh verifikasi bukti lapangan warga, bukan klaim sepihak instansi.

---

## 3. Modul Pantau APBD & Rapor Daerah

### A. Dashboard Visualisasi APBD
Mengubah struktur APBD daerah per tahun anggaran menjadi visual yang mudah dicerna warga:
- **Pendapatan Daerah:** PAD (Pajak & Retribusi Daerah), Dana Transfer Pusat (DAU/DAK), Lain-lain.
- **Belanja Daerah (Perbandingan Proporsi):**
  - Belanja Operasi & Pegawai (gaji, tunjangan, perjalanan dinas, rapat)
  - Belanja Modal / Infrastruktur Publik (jalan, gedung sekolah, puskesmas, irigasi)
  - Belanja Bantuan Sosial & Tak Terduga
- **Indikator Kesehatan Anggaran:** Rasio belanja publik langsung vs belanja birokrasi internal.

### B. Fitur "Sandingkan Laporan vs Anggaran"
Setiap pos anggaran atau paket proyek publik (misal dari data APBD / ringkasan LPSE) dapat dikaitkan langsung dengan laporan warga:
- **Contoh Kasus:** Pemda menganggarkan *Rp 12 Miliar untuk Pemeliharaan Jalan Kecamatan A*, tetapi di Kecamatan A terdapat *45 laporan jalan rusak berat yang belum tersentuh*.
- Warga juga bisa memotret **Papan Proyek** di lapangan, lalu sistem/komunitas mencocokkan nilai anggaran di papan proyek dengan kondisi fisik pengerjaan.

### C. Rapor Daerah (Civic Scorecard)
Halaman profil setiap Kabupaten/Kota menampilkan:
- **Total Laporan Masuk** vs **Persentase Masalah Selesai**.
- **Rata-rata Waktu Respons** (seberapa cepat masalah warga ditindaklanjuti).
- **Top 5 Masalah Utama Daerah** (dirangkum otomatis oleh AI setiap minggu/bulan).
- **Sentimen & Penilaian Publik** terhadap sektor layanan utama (Infrastruktur, Kesehatan, Pendidikan, Administrasi).

---

## 4. Fitur Hak Jawab & Diskusi Berbasis Bukti

### A. Kotak Hak Jawab Resmi
- Instansi pemerintah/sekolah/pihak terkait dapat mendaftarkan **Akun Resmi Terverifikasi** (menggunakan email domain resmi `.go.id` / `.sch.id` atau surat tugas).
- Tanggapan resmi muncul di **Kotak Khusus Hak Jawab** tepat di samping/bawah laporan utama agar adil dan berimbang (*cover both sides*).
- Instansi **tidak bisa** menghapus, menyembunyikan, atau mengedit laporan warga.

### B. Kolom Diskusi Berbasis Fakta
- Komentar dibagi menjadi 3 label yang harus dipilih pengguna sebelum mengirim:
  1. `Tambahan Bukti / Update Lapangan` (bisa lampirkan foto kondisi terbaru)
  2. `Konteks Data / Aturan / Anggaran`
  3. `Opini / Kritik Sipil`
- Setiap komentar juga melewati filter AI Anti-Buzzer agar kolom diskusi tidak berubah menjadi arena serang partisan.
