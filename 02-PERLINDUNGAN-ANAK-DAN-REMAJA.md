# 02 — Spesifikasi Modul Perlindungan Anak & Ketertiban Remaja

Modul ini dirancang khusus untuk menangani dua isu darurat di kalangan anak dan remaja:
1. **Perundungan (*Bullying*)** di sekolah maupun lingkungan tempat tinggal.
2. **Perilaku Tidak Pantas Remaja di Tempat Umum** (seperti tindakan asusila/ciuman anak usia sekolah di ruang publik) agar **ditangani secara pembinaan**, bukan direkam lalu disebar sembarangan di media sosial.

---

## 1. Mengapa Harus Dipisah dari Feed Pengaduan Umum?

Dalam konteks hukum Indonesia (**UU Perlindungan Anak**, **UU SPPA**, **UU TPKS**, dan **UU ITE**) serta etika perlindungan anak:
- Menyebarkan foto/video wajah anak di bawah umur—apalagi dalam konteks perundungan atau tindakan asusila/mesum—ke ruang publik dapat berbalik menjerat pengunggah dan platform, serta menghancurkan masa depan psikologis anak tersebut.
- Oleh karena itu, prinsip utama modul ini adalah: **"Lapor untuk Ditangani, Bukan untuk Diviralkan."**

---

## 2. Sub-Modul A: Aduan Perundungan (Anti-Bullying)

### A. Siapa yang Bisa Melapor?
- **Korban Langsung** (anak/pelajar) dengan antarmuka bahasa yang ramah, menenangkan, dan mudah dipahami.
- **Teman / Saksi Mata** (bisa 100% anonim agar tidak takut diincar pelaku).
- **Orang Tua / Wali / Warga Sekitar**.

### B. Kategori Perundungan
1. **Fisik:** Pemukulan, pemalakan, perusakan barang, kekerasan fisik.
2. **Verbal & Psikis:** Penghinaan berulang, ancaman, intimidasi, pengucilan sistematis.
3. **Cyberbullying:** Perundungan di grup chat/media sosial, penyebaran foto memalukan.
4. **Pelecehan di Lingkungan Sekolah/Anak.**

### C. Fitur Khusus Anti-Bullying
- **Mode Darurat & Hotline Instan:** Tombol cepat ke **SAPA 129 (KemenPPPA)**, **KPAI**, **UPTD PPA Daerah**, atau kontak konselor/psikolog mitra sebelum atau sesudah mengisi laporan.
- **Perlindungan Identitas Pelapor Anak:** Data kontak pelapor (jika bersedia dihubungi konselor) dienkripsi penuh dan tidak pernah dibuka ke pihak sekolah tanpa persetujuan eksplisit pelapor/wali.
- **Penerusan Terarah (Routing):** Laporan diteruskan ke kanal tertutup UPTD PPA / Dinas Pendidikan Daerah / Satgas Anti-kekerasan Sekolah terkait (TPPK), bukan dipajang di beranda publik.

---

## 3. Sub-Modul B: Laporan Ketertiban & Perilaku Remaja di Ruang Publik

Sub-modul ini menjadi **alternatif sehat bagi warga** yang melihat perilaku menyimpang pelajar/anak di bawah umur di ruang publik (misal: tindakan tidak senonoh/ciuman anak SMP berseragam di taman/tempat umum, bolos massal, tawuran, miras/rokok anak di bawah umur).

### A. Cara Kerja ("Safe Civic Reporting")
1. **Peringatan Edukatif Saat Upload:**  
   *"Terima kasih tidak menyebarkan foto/video ini ke media sosial. Laporan Anda akan dikunci secara privat untuk pembinaan dan perlindungan masa depan anak."*
2. **Input Lokasi & Indikasi Sekolah/Wilayah:**  
   Warga menandai titik lokasi (taman, halte, area publik), waktu kejadian, dan ciri umum (misal nama sekolah jika terlihat dari atribut, untuk keperluan pembinaan oleh pihak sekolah/dinas).
3. **Kunci Privasi Otomatis (`PRIVATE_CHILD_REPORT`):**  
   Laporan **tidak pernah** masuk ke feed publik dan tidak bisa diindeks mesin pencari (Google).

---

## 4. Sistem Keamanan Teknis Khusus Konten Anak

### A. AI Auto-Blur & Deteksi Anak di Seluruh Platform
Bukan hanya di menu Perlindungan Anak, AI juga berjaga di **form pengaduan umum**:
1. **Deteksi Seragam & Wajah Anak:** Jika ada warga yang salah kamar mengunggah foto/video anak sekolah atau tindakan asusila remaja di menu *Pengaduan Umum*, AI otomatis:
   - Menahan publikasi laporan ke feed umum.
   - Memindahkan laporan ke jalur tertutup **Perlindungan Anak**.
   - Melakukan **Auto-Blur** pada wajah, badge nama di seragam, dan identitas pribadi.
2. **Larangan Download Media:** Di dashboard moderator sekalipun, file bukti yang melibatkan anak diberi *watermark* audit dan dibatasi hak unduhnya agar tidak bocor ke media sosial.

### B. Transparansi Publik Tanpa Mengorbankan Privasi (Data Agregat)
Meskipun detail kasusnya tertutup, masyarakat tetap bisa mengawasi kinerja daerah melalui **Statistik Agregat Publik** di halaman Rapor Daerah:
- *"Kecamatan X bulan ini: 14 laporan perundungan pelajar (9 dalam penanganan, 5 selesai), 6 laporan ketertiban remaja di ruang publik."*
- *"Daftar area publik rawan pengawasan remaja (Heatmap titik taman/area tanpa menyebut individu)."*
- Dengan cara ini, Pemda, Satpol PP (fungsi pembinaan), Dinas Pendidikan, dan orang tua tetap mendapat sinyal peringatan yang kuat tanpa mempermalukan anak di internet.
