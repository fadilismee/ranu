import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
// @ts-expect-error Node 24 built-in sqlite module
import { DatabaseSync } from 'node:sqlite';

const DATA_DIR = path.resolve(process.cwd(), 'data');
if (!fs.existsSync(DATA_DIR)) {
  fs.mkdirSync(DATA_DIR, { recursive: true });
}

const DB_PATH = path.join(DATA_DIR, 'opensipil.sqlite');
export const db = new DatabaseSync(DB_PATH);

export function hashSecretCode(code: string): string {
  return crypto.createHash('sha256').update(code.trim().toUpperCase()).digest('hex');
}

export function initDb() {
  db.exec(`
    CREATE TABLE IF NOT EXISTS reports (
      id TEXT PRIMARY KEY,
      djpk_prov_code TEXT NOT NULL,
      djpk_pemda_code TEXT NOT NULL,
      wilayah_code TEXT NOT NULL,
      province_name TEXT NOT NULL,
      region_name TEXT NOT NULL,
      kecamatan TEXT NOT NULL,
      kelurahan TEXT NOT NULL,
      category TEXT NOT NULL,
      status TEXT NOT NULL,
      title TEXT NOT NULL,
      chronology TEXT NOT NULL,
      target_institution TEXT NOT NULL,
      author_display TEXT NOT NULL,
      is_anonymous INTEGER NOT NULL DEFAULT 1,
      confirm_count INTEGER NOT NULL DEFAULT 1,
      ai_pass_count INTEGER NOT NULL DEFAULT 1,
      ai_score INTEGER NOT NULL DEFAULT 97,
      exif_stripped INTEGER NOT NULL DEFAULT 1,
      location_label TEXT NOT NULL,
      linked_apbd_account TEXT,
      official_agency TEXT,
      official_domain TEXT,
      official_statement TEXT,
      official_responded_at TEXT,
      evidence_gradient TEXT NOT NULL,
      evidence_caption TEXT NOT NULL,
      evidence_tag TEXT NOT NULL,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS report_comments (
      id TEXT PRIMARY KEY,
      report_id TEXT NOT NULL,
      author TEXT NOT NULL,
      type TEXT NOT NULL,
      text TEXT NOT NULL,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS child_reports_private (
      id TEXT PRIMARY KEY,
      reference_code TEXT NOT NULL,
      djpk_prov_code TEXT NOT NULL,
      region_name TEXT NOT NULL,
      sub_type TEXT NOT NULL,
      reporter_role TEXT NOT NULL,
      location_area TEXT NOT NULL,
      encrypted_chronology TEXT NOT NULL,
      is_face_blurred INTEGER NOT NULL DEFAULT 1,
      handling_status TEXT NOT NULL DEFAULT 'DITERUSKAN_KE_UPTD_PPA',
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS whistleblower_cases (
      id TEXT PRIMARY KEY,
      code_hash TEXT NOT NULL UNIQUE,
      code_hint TEXT NOT NULL,
      region_name TEXT NOT NULL,
      title TEXT NOT NULL,
      encrypted_detail TEXT NOT NULL,
      status TEXT NOT NULL,
      messages_json TEXT NOT NULL,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS ai_logs (
      id TEXT PRIMARY KEY,
      region_name TEXT NOT NULL,
      action TEXT NOT NULL,
      summary TEXT NOT NULL,
      detail_reason TEXT NOT NULL,
      iteration INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL
    );
  `);

  const countRow = db.prepare('SELECT COUNT(*) as cnt FROM reports').get() as { cnt: number };
  if (countRow.cnt === 0) {
    seedInitialData();
  }
}

function seedInitialData() {
  const now = Date.now();
  const isoAgo = (minsAgo: number) => new Date(now - minsAgo * 60_000).toISOString();

  const insertReport = db.prepare(`
    INSERT INTO reports (
      id, djpk_prov_code, djpk_pemda_code, wilayah_code, province_name, region_name,
      kecamatan, kelurahan, category, status, title, chronology, target_institution,
      author_display, is_anonymous, confirm_count, ai_pass_count, ai_score, exif_stripped,
      location_label, linked_apbd_account, official_agency, official_domain, official_statement,
      official_responded_at, evidence_gradient, evidence_caption, evidence_tag, created_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `);

  insertReport.run(
    'OS-2026-8841',
    '10',
    '17',
    '32.73',
    'Provinsi Jawa Barat',
    'Kota Bandung',
    'Gedebage',
    'Rancabolang',
    'Proyek & APBD',
    'Terverifikasi Warga',
    'Drainase Baru Selesai 3 Bulan Sudah Ambrol & Banjir Saat Hujan Deras',
    'Proyek perbaikan saluran drainase di ruas penghubung Rancabolang baru rampung akhir kuartal lalu, namun dinding beton penahan sudah retak dan ambrol ±18 meter. Berdasarkan data SIKD Kemenkeu, serapan Belanja Modal Kota Bandung baru 41,04% dibanding Belanja Pegawai 85,73%—warga meminta audit mutu konstruksi di lapangan.',
    'Dinas Sumber Daya Air & Bina Marga Kota Bandung',
    'Warga Kec. Gedebage (Anonim)',
    1,
    164,
    4,
    97,
    1,
    'Koridor Jalan Rancabolang, Kec. Gedebage, Kota Bandung',
    'Belanja Modal',
    null,
    null,
    null,
    null,
    'from-blue-600/35 via-cyan-500/20 to-slate-900/80',
    'Foto Bukti Lapangan: Dinding drainase retak & papan proyek terverifikasi pHash asli',
    'EXIF GPS Dihapus • Tertaut SIKD Belanja Modal',
    isoAgo(115)
  );

  insertReport.run(
    'OS-2026-8836',
    '09',
    '00',
    '31.74',
    'Provinsi DKI Jakarta',
    'Jakarta Selatan',
    'Tebet',
    'Tebet Timur',
    'Infrastruktur',
    'Ada Hak Jawab',
    'Bekas Galian Utilitas Kabel Dibiarkan Bergelombang & Membahayakan Pemotor',
    'Lebih dari 3 minggu penutupan bekas galian utilitas di ruas Tebet Timur hanya ditambal aspal tipis seadanya dan ambles 7-10 cm hingga menyebabkan pemotor tergelincir saat hujan malam.',
    'Dinas Bina Marga DKI Jakarta / Sudin Jakarta Selatan',
    'Dimas Wahyudi',
    0,
    231,
    5,
    99,
    1,
    'Jl. Tebet Timur Dalam Raya, Kec. Tebet, Jakarta Selatan',
    'Belanja Modal',
    'Suku Dinas Bina Marga Jakarta Selatan',
    'jakarta.go.id',
    'Terima kasih atas laporan warga. Teguran resmi telah dilayangkan kepada vendor utilitas untuk pengaspalan ulang (reinstatement) sesuai standar kemiringan jalan minggu ini. Laporan tetap terbuka hingga warga memvalidasi hasil perbaikan.',
    isoAgo(55),
    'from-amber-500/30 via-orange-600/20 to-slate-900/80',
    'Foto Bukti Lapangan: Tambalan aspal ambles 9 cm di lajur kiri jalan',
    'EXIF GPS Dihapus • Terverifikasi Lokasi OSM',
    isoAgo(290)
  );

  insertReport.run(
    'OS-2026-8820',
    '02',
    '15',
    '12.71',
    'Provinsi Sumatera Utara',
    'Kota Medan',
    'Medan Johor',
    'Pangkalan Masyhur',
    'Pungli & Layanan',
    'Terverifikasi Warga',
    'Dugaan Permintaan "Biaya Percepatan" Pengurusan Surat Keterangan di Loket',
    'Oknum pelayanan menyampaikan berkas baru selesai 2 minggu kecuali dibantu biaya percepatan Rp 150.000 tanpa tanda terima resmi, padahal sesuai maklumat pelayanan biaya administrasinya Rp 0 (gratis) dan Belanja Pegawai daerah sudah dibiayai penuh dari pajak warga.',
    'Unit Pelayanan Administrasi Kewilayahan Kec. Medan Johor',
    'Warga Kec. Medan Johor (Anonim)',
    1,
    198,
    6,
    95,
    1,
    'Area Pelayanan Publik Kec. Medan Johor, Kota Medan',
    'Belanja Pegawai',
    null,
    null,
    null,
    null,
    'from-rose-600/35 via-purple-600/20 to-slate-900/80',
    'Dokumen Bukti: Foto papan maklumat layanan gratis Rp 0 vs nomor antrean',
    'Identitas Pelapor Dienkripsi • Anti-Doxing Aktif',
    isoAgo(510)
  );

  insertReport.run(
    'OS-2026-8809',
    '13',
    '37',
    '35.78',
    'Provinsi Jawa Timur',
    'Kota Surabaya',
    'Gubeng',
    'Airlangga',
    'Lingkungan',
    'Selesai Terverifikasi',
    'Lampu Penerangan Taman & Jalur Pejalan Kaki Padam Sepanjang 400 Meter',
    'Sebanyak 9 titik PJU dan lampu jalur pedestrian padam total selama 6 hari sehingga gelap gulita dan rawan tindakan tidak tertib pada malam hari.',
    'Dinas Perhubungan / Unit PJU Kota Surabaya',
    'Hendrik Kusuma',
    0,
    89,
    3,
    98,
    1,
    'Koridor Pedestrian Airlangga, Kec. Gubeng, Kota Surabaya',
    'Belanja Barang dan Jasa',
    'Unit PJU Dinas Perhubungan Kota Surabaya',
    'surabaya.go.id',
    'Jaringan kabel panel yang putus akibat korosi telah diganti dan seluruh 9 titik lampu sudah kembali menyala normal.',
    isoAgo(1440),
    'from-emerald-500/35 via-teal-600/20 to-slate-900/80',
    'Bukti Before-After: 14 warga sekitar memvalidasi lampu kembali menyala normal',
    'Ditutup Berdasarkan Verifikasi Warga',
    isoAgo(2600)
  );

  const insertComment = db.prepare(`
    INSERT INTO report_comments (id, report_id, author, type, text, created_at)
    VALUES (?, ?, ?, ?, ?, ?)
  `);
  insertComment.run(
    'c-101',
    'OS-2026-8841',
    'Warga Rancabolang #12',
    'Tambahan Bukti',
    'Hujan deras 40 menit sore tadi langsung menggenang setinggi betis karena pecahan dinding drainase menyumbat aliran air.',
    isoAgo(65)
  );
  insertComment.run(
    'c-102',
    'OS-2026-8841',
    'Raka Pratama',
    'Konteks APBD',
    'Cek tab Pantau APBD (Live SIKD Kemenkeu): Belanja Modal Kota Bandung tahun berjalan baru terealisasi 41,04%, kualitas pengawasan kontraktor harus diperketat.',
    isoAgo(38)
  );

  // Seed Child Protection private records (only aggregated counts are exposed publicly)
  const insertChild = db.prepare(`
    INSERT INTO child_reports_private (
      id, reference_code, djpk_prov_code, region_name, sub_type, reporter_role,
      location_area, encrypted_chronology, is_face_blurred, handling_status, created_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `);
  const sampleChildSeeds = [
    ['cp-1', 'PA-SAFE-91A2-2026', '10', 'Kota Bandung', 'BULLYING', 'saksi', 'Zona Sekolah Menengah Kec. Coblong', 'AES256:REDACTED', 1, 'DALAM_PENDAMPINGAN_UPTD_PPA'],
    ['cp-2', 'PA-SAFE-74K9-2026', '10', 'Kota Bandung', 'YOUTH_PUBLIC_ORDER', 'warga', 'Taman Terbuka Sore Hari', 'AES256:REDACTED', 1, 'DITERUSKAN_PEMBINAAN_SEKOLAH'],
    ['cp-3', 'PA-SAFE-33M8-2026', '09', 'Jakarta Selatan', 'BULLYING', 'korban', 'Lingkungan SMP', 'AES256:REDACTED', 1, 'SELESAI_DITANGANI'],
    ['cp-4', 'PA-SAFE-58P1-2026', '02', 'Kota Medan', 'YOUTH_PUBLIC_ORDER', 'warga', 'Area Halte Pelajar', 'AES256:REDACTED', 1, 'DITERUSKAN_PEMBINAAN_SEKOLAH'],
    ['cp-5', 'PA-SAFE-19Z4-2026', '13', 'Kota Surabaya', 'BULLYING', 'warga', 'Grup Chat & Lingkungan Sekolah', 'AES256:REDACTED', 1, 'DALAM_PENDAMPINGAN_UPTD_PPA'],
  ];
  for (const s of sampleChildSeeds) {
    insertChild.run(...s, isoAgo(300));
  }

  // Seed Default Whistleblower Case (OS-WB-7K9P-44MX) so user can test lookup immediately
  const demoCode = 'OS-WB-7K9P-44MX';
  db.prepare(`
    INSERT INTO whistleblower_cases (
      id, code_hash, code_hint, region_name, title, encrypted_detail, status, messages_json, created_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
  `).run(
    'wb-demo-1',
    hashSecretCode(demoCode),
    'OS-WB-7K9P-****',
    'Kota Medan',
    'Dugaan Pemotongan Dana Operasional Lapangan & Pengurangan Ketebalan Aspal Proyek',
    Buffer.from('Dokumen RAB & bukti lapangan terenkripsi').toString('base64'),
    'Sedang Diinvestigasi Tim Verifikator Independen (Bukti Valid)',
    JSON.stringify([
      {
        sender: 'Verifikator',
        text: 'Dokumen RAB dan foto ketebalan inti aspal (core drill) telah diterima bersih tanpa metadata EXIF perangkat Anda. Apakah ada foto papan nomor kontrak?',
        time: isoAgo(360),
      },
    ]),
    isoAgo(1200)
  );

  // Seed AI Transparency Logs
  const insertLog = db.prepare(`
    INSERT INTO ai_logs (id, region_name, action, summary, detail_reason, iteration, created_at)
    VALUES (?, ?, ?, ?, ?, ?, ?)
  `);
  insertLog.run(
    'AI-LOG-9942',
    'Kota Medan',
    'DIBLOKIR_BUZZER',
    'Menolak 23 unggahan identik berantai dalam 90 detik',
    'Mesin AI mendeteksi kesamaan semantik 98,4% dari 23 akun baru dengan fingerprint jaringan identik tanpa bukti foto lapangan (indikasi serangan buzzer politik terkoordinasi).',
    2,
    isoAgo(8)
  );
  insertLog.run(
    'AI-LOG-9938',
    'Kota Bandung',
    'DIALIHKAN_PRIVAT_ANAK',
    'Mengunci & mem-blur otomatis unggahan foto/video pelajar SMP di taman umum',
    'Deteksi atribut seragam SMP dan anak di bawah umur. Konten otomatis di-blur, dibatalkan dari feed publik, dan dipindahkan ke Brankas Privat Ruang Anak untuk pembinaan sekolah/UPTD PPA.',
    1,
    isoAgo(22)
  );
  insertLog.run(
    'AI-LOG-9931',
    'Jakarta Selatan',
    'DITAHAN_DOXING',
    'Menahan sementara laporan yang mencantumkan NIK 16 digit & nomor HP pribadi',
    'Sistem menemukan data pribadi sensitif (PII). Pelapor diminta menyensor bagian NIK/HP pribadi agar aman dari risiko hukum UU PDP/ITE.',
    1,
    isoAgo(45)
  );
}
