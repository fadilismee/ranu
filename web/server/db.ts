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

export function hashPassword(password: string): string {
  const salt = 'ruang-tumbuh-2026-salt';
  return crypto.createHash('sha256').update(`${salt}:${password}`).digest('hex');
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

    CREATE TABLE IF NOT EXISTS youth_profile (
      id TEXT PRIMARY KEY,
      display_name TEXT NOT NULL,
      grade_level TEXT NOT NULL,
      xp INTEGER NOT NULL DEFAULT 240,
      streak_days INTEGER NOT NULL DEFAULT 5,
      english_words_mastered INTEGER NOT NULL DEFAULT 32,
      completed_lessons_json TEXT NOT NULL,
      bookmarked_comp_ids_json TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS youth_competitions (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      organizer TEXT NOT NULL,
      category TEXT NOT NULL,
      level TEXT NOT NULL,
      deadline_label TEXT NOT NULL,
      prize_summary TEXT NOT NULL,
      is_free INTEGER NOT NULL DEFAULT 1,
      description TEXT NOT NULL,
      url TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS youth_users (
      id TEXT PRIMARY KEY,
      username TEXT UNIQUE NOT NULL,
      password_hash TEXT NOT NULL,
      display_name TEXT NOT NULL,
      role TEXT NOT NULL DEFAULT 'pelajar',
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS youth_sessions (
      token TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      is_guest INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS youth_friends (
      id TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      friend_user_id TEXT NOT NULL,
      friend_username TEXT NOT NULL,
      friend_name TEXT NOT NULL,
      friend_level TEXT NOT NULL,
      friend_city TEXT NOT NULL,
      streak_days INTEGER NOT NULL DEFAULT 3,
      status TEXT NOT NULL DEFAULT 'accepted',
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS youth_snaps (
      id TEXT PRIMARY KEY,
      sender_id TEXT NOT NULL,
      receiver_id TEXT NOT NULL,
      sender_name TEXT NOT NULL,
      snap_type TEXT NOT NULL DEFAULT 'chat',
      message_text TEXT NOT NULL,
      badge_label TEXT NOT NULL DEFAULT '',
      is_read INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS youth_beacons (
      user_id TEXT PRIMARY KEY,
      display_name TEXT NOT NULL,
      education_level TEXT NOT NULL,
      city TEXT NOT NULL,
      area_label TEXT NOT NULL,
      distance_km REAL NOT NULL DEFAULT 0.6,
      status_text TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1,
      updated_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS youth_communities (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      topic TEXT NOT NULL,
      level_tag TEXT NOT NULL,
      city TEXT NOT NULL,
      member_count INTEGER NOT NULL DEFAULT 1,
      schedule_label TEXT NOT NULL,
      description TEXT NOT NULL,
      created_by TEXT NOT NULL,
      created_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS youth_community_members (
      community_id TEXT NOT NULL,
      user_id TEXT NOT NULL,
      joined_at TEXT NOT NULL,
      PRIMARY KEY (community_id, user_id)
    );
  `);

  const countRow = db.prepare('SELECT COUNT(*) as cnt FROM reports').get() as { cnt: number };
  if (countRow.cnt === 0) {
    seedInitialData();
  }

  const youthRow = db.prepare('SELECT COUNT(*) as cnt FROM youth_profile').get() as { cnt: number };
  if (youthRow.cnt === 0) {
    seedYouthData();
  }

  // Safe schema extensions for Personalization (SD/SMP/SMA/Kuliah), Coins, & BEM Kampus Coordination
  const safeAlter = (sql: string) => {
    try {
      db.exec(sql);
    } catch {
      // column already exists
    }
  };
  safeAlter("ALTER TABLE youth_profile ADD COLUMN education_level TEXT NOT NULL DEFAULT 'SMP'");
  safeAlter("ALTER TABLE youth_profile ADD COLUMN major_track TEXT NOT NULL DEFAULT 'Umum'");
  safeAlter("ALTER TABLE youth_profile ADD COLUMN city TEXT NOT NULL DEFAULT 'Kota Bandung'");
  safeAlter("ALTER TABLE youth_profile ADD COLUMN nearest_bem TEXT NOT NULL DEFAULT 'BEM KM ITB / Unpad (Bandung)'");
  safeAlter("ALTER TABLE youth_profile ADD COLUMN coins INTEGER NOT NULL DEFAULT 120");
  safeAlter("ALTER TABLE youth_profile ADD COLUMN notify_courses_json TEXT NOT NULL DEFAULT '[]'");
  safeAlter("ALTER TABLE youth_profile ADD COLUMN notif_study INTEGER NOT NULL DEFAULT 1");
  safeAlter("ALTER TABLE youth_profile ADD COLUMN notif_lomba INTEGER NOT NULL DEFAULT 1");
  safeAlter("ALTER TABLE youth_profile ADD COLUMN low_data_mode INTEGER NOT NULL DEFAULT 0");
  safeAlter("ALTER TABLE youth_profile ADD COLUMN safe_quick_hide INTEGER NOT NULL DEFAULT 1");
  safeAlter("ALTER TABLE youth_profile ADD COLUMN bio_text TEXT NOT NULL DEFAULT 'Semangat kejar target OSN dan latihan Bahasa Inggris tiap hari.'");
  safeAlter("ALTER TABLE youth_profile ADD COLUMN map_level INTEGER NOT NULL DEFAULT 1");

  safeAlter("ALTER TABLE child_reports_private ADD COLUMN nearest_bem TEXT NOT NULL DEFAULT 'BEM Kampus Mitra Terdekat'");
  safeAlter("ALTER TABLE child_reports_private ADD COLUMN escalate_police INTEGER NOT NULL DEFAULT 0");

  safeAlter("ALTER TABLE youth_competitions ADD COLUMN timeline_text TEXT NOT NULL DEFAULT 'Pendaftaran → Seleksi Wilayah → Final Nasional'");
  safeAlter("ALTER TABLE youth_competitions ADD COLUMN requirements_text TEXT NOT NULL DEFAULT 'Pelajar/Mahasiswa aktif, kartu pelajar/KTM, bebas biaya pendaftaran.'");
  safeAlter("ALTER TABLE youth_competitions ADD COLUMN prep_tips_text TEXT NOT NULL DEFAULT 'Gunakan fitur Test Skill & Persiapan Ujian di Ruang Tumbuh minimal 15 menit/hari.'");

  // Ensure a Kuliah-level competition exists too
  const pkmExists = db.prepare("SELECT id FROM youth_competitions WHERE id = 'comp-gemastik-2026'").get();
  if (!pkmExists) {
    db.prepare(`
      INSERT INTO youth_competitions (
        id, title, organizer, category, level, deadline_label, prize_summary, is_free, description, url,
        timeline_text, requirements_text, prep_tips_text
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    `).run(
      'comp-gemastik-2026',
      'GEMASTIK & PKM Riset Mahasiswa Nasional',
      'Belmawa Kemendiktisaintek RI',
      'Coding & Digital',
      'Kuliah',
      'Pendaftaran Juli 2026',
      'Pendanaan Riset & Medali Nasional',
      1,
      'Pagelaran Mahasiswa Nasional bidang TIK, Keamanan Siber, Desain UX, dan Program Kreativitas Mahasiswa.',
      'https://pusatprestasinasional.kemdikbud.go.id/',
      'Mei: Bentuk Tim → Juli: Submit Proposal → Sep: Penyisihan → Okt: Final Nasional',
      'Mahasiswa aktif D3/D4/S1 perguruan tinggi di Indonesia, tim 3–5 orang.',
      'Asah logika pemrograman, studi kasus sosial, dan Bahasa Inggris akademik di menu Test Skill.'
    );
  }

  // Seed demo student account for iOS / Android QA testing
  const demoUser = db.prepare("SELECT id FROM youth_users WHERE username = 'nadia.smp'").get();
  if (!demoUser) {
    db.prepare(`
      INSERT INTO youth_users (id, username, password_hash, display_name, role, created_at)
      VALUES (?, ?, ?, ?, ?, ?)
    `).run(
      'default-student',
      'nadia.smp',
      hashPassword('belajar123'),
      'Nadia',
      'pelajar',
      new Date().toISOString()
    );
  }
  db.prepare("UPDATE youth_profile SET display_name = 'Nadia' WHERE id = 'default-student' AND display_name = 'Pelajar'").run();

  // Seed peer students & initial Snap Chat friends
  const peerSeeds = [
    { id: 'peer-raka', username: 'raka.bandung', name: 'Raka Pratama', level: 'SMP • Umum', city: 'Kota Bandung', streak: 9 },
    { id: 'peer-aisyah', username: 'aisyah.ipa', name: 'Siti Aisyah', level: 'SMA • IPA (Sains)', city: 'DI Yogyakarta', streak: 14 },
    { id: 'peer-dimas', username: 'dimas.its', name: 'Dimas Aditya', level: 'Kuliah • Informatika & AI', city: 'Kota Surabaya', streak: 7 },
    { id: 'peer-farah', username: 'farah.ui', name: 'Farah Nabila', level: 'SMA • Bahasa & Sastra', city: 'Jakarta / Depok', streak: 11 },
  ];
  const nowIso = new Date().toISOString();
  for (const p of peerSeeds) {
    const exists = db.prepare('SELECT id FROM youth_users WHERE id = ?').get(p.id);
    if (!exists) {
      db.prepare(`
        INSERT INTO youth_users (id, username, password_hash, display_name, role, created_at)
        VALUES (?, ?, ?, ?, 'pelajar', ?)
      `).run(p.id, p.username, hashPassword('belajar123'), p.name, nowIso);
      db.prepare(`
        INSERT INTO youth_profile (
          id, display_name, grade_level, education_level, major_track, city, nearest_bem,
          xp, coins, streak_days, english_words_mastered,
          completed_lessons_json, bookmarked_comp_ids_json, notify_courses_json, updated_at
        ) VALUES (?, ?, ?, ?, 'Umum', ?, 'BEM Kampus Mitra', 310, 140, ?, 48, '[]', '[]', '[]', ?)
      `).run(p.id, p.name, p.level, p.level.split(' ')[0], p.city, p.streak, nowIso);
    }
  }

  const friendCount = db.prepare("SELECT COUNT(*) as cnt FROM youth_friends WHERE user_id = 'default-student'").get() as { cnt: number };
  if (friendCount.cnt === 0) {
    for (const p of peerSeeds.slice(0, 3)) {
      db.prepare(`
        INSERT INTO youth_friends (id, user_id, friend_user_id, friend_username, friend_name, friend_level, friend_city, streak_days, status, created_at)
        VALUES (?, 'default-student', ?, ?, ?, ?, ?, ?, 'accepted', ?)
      `).run(`fr-${p.id}`, p.id, p.username, p.name, p.level, p.city, p.streak, nowIso);
    }
    db.prepare(`
      INSERT INTO youth_snaps (id, sender_id, receiver_id, sender_name, snap_type, message_text, badge_label, is_read, created_at)
      VALUES (?, ?, 'default-student', ?, ?, ?, ?, 0, ?)
    `).run(
      'snap-seed-1',
      'peer-raka',
      'Raka Pratama',
      'study_snap',
      'Aku baru selesai Test Skill English SMP! Ayo kejar skor 90 bareng.',
      'Study Snap · +25 XP',
      new Date(Date.now() - 18 * 60_000).toISOString()
    );
    db.prepare(`
      INSERT INTO youth_snaps (id, sender_id, receiver_id, sender_name, snap_type, message_text, badge_label, is_read, created_at)
      VALUES (?, ?, 'default-student', ?, ?, ?, ?, 0, ?)
    `).run(
      'snap-seed-2',
      'peer-aisyah',
      'Siti Aisyah',
      'duel_invite',
      'Gas ikut Battle Royale sore ini? Sekalian bahas soal UTS!',
      'Tantangan Arena',
      new Date(Date.now() - 7 * 60_000).toISOString()
    );
  }

  // Seed Nearby "Cari Teman Belajar" Beacons & Study Communities
  const beaconCnt = db.prepare('SELECT COUNT(*) as cnt FROM youth_beacons').get() as { cnt: number };
  if (beaconCnt.cnt === 0) {
    const beacons = [
      ['peer-raka', 'Raka Pratama', 'SMP · Umum', 'Kota Bandung', 'Perpustakaan Daerah Bandung', 0.4, 'Lagi latihan Matematika & English, butuh teman bahas soal!', 1],
      ['peer-farah', 'Farah Nabila', 'SMA · Bahasa & Sastra', 'Jakarta / Depok', 'Taman Bacaan Menteng', 1.1, 'Sedang persiapan debat Bahasa Inggris, yuk gabung!', 1],
      ['peer-aisyah', 'Siti Aisyah', 'SMA · IPA (Sains)', 'DI Yogyakarta', 'Kafe Belajar UGM', 1.7, 'Ngerjain latihan soal Fisika UTS, ayo belajar bareng.', 1],
      ['peer-dimas', 'Dimas Aditya', 'Kuliah · Informatika & AI', 'Kota Surabaya', 'Coworking Kampus ITS', 2.3, 'Review materi algoritma & struktur data buat kuis.', 1],
    ];
    for (const b of beacons) {
      db.prepare(`
        INSERT INTO youth_beacons (user_id, display_name, education_level, city, area_label, distance_km, status_text, is_active, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
      `).run(b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7], nowIso);
    }
  }

  const commCnt = db.prepare('SELECT COUNT(*) as cnt FROM youth_communities').get() as { cnt: number };
  if (commCnt.cnt === 0) {
    const comms = [
      ['comm-utbk', 'Pejuang UTBK & Olimpiade Sains', 'Sains & Matematika', 'SMA / SMP', 'Nasional', 128, 'Rabu & Sabtu 16:00', 'Bahas soal HOTS, tryout bareng, dan saling koreksi jawaban.', 'peer-aisyah'],
      ['comm-english', 'English Speaking Club Nusantara', 'Bahasa Inggris', 'Semua Jenjang', 'Nasional', 94, 'Setiap Hari 19:00', 'Latihan speaking, vocabulary harian, dan koreksi grammar santai.', 'peer-farah'],
      ['comm-bandung', 'Komunitas Belajar Bandung Raya', 'Belajar Bersama', 'SMP / SMA', 'Kota Bandung', 47, 'Sabtu 10:00 (Offline/Online)', 'Cari teman belajar tatap muka di perpustakaan atau ruang publik aman.', 'peer-raka'],
      ['comm-coding', 'Informatika & AI Study Group', 'Coding & AI', 'SMA / Kuliah', 'Kota Surabaya', 63, 'Jumat 19:30', 'Diskusi logika pemrograman, Python, dan persiapan GEMASTIK.', 'peer-dimas'],
    ];
    for (const c of comms) {
      db.prepare(`
        INSERT INTO youth_communities (id, name, topic, level_tag, city, member_count, schedule_label, description, created_by, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      `).run(c[0], c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], nowIso);
    }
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

function seedYouthData() {
  const nowIso = new Date().toISOString();
  db.prepare(`
    INSERT INTO youth_profile (
      id, display_name, grade_level, xp, streak_days, english_words_mastered,
      completed_lessons_json, bookmarked_comp_ids_json, updated_at
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
  `).run(
    'default-student',
    'Pelajar Nusantara',
    'SMP / Sederajat',
    280,
    6,
    36,
    JSON.stringify(['eng-greetings']),
    JSON.stringify(['comp-osn-2026']),
    nowIso
  );

  const insertComp = db.prepare(`
    INSERT INTO youth_competitions (
      id, title, organizer, category, level, deadline_label, prize_summary, is_free, description, url
    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `);

  insertComp.run(
    'comp-osn-2026',
    'Olimpiade Sains Nasional (OSN) — Matematika, IPA & IPS',
    'Puspresnas Kemendikdasmen RI',
    'Sains & Logika',
    'SD / SMP / SMA',
    'Pendaftaran s.d. Maret 2026',
    'Medali Resmi & Beasiswa Prestasi',
    1,
    'Ajang talenta sains resmi tingkat kabupaten, provinsi, hingga nasional. Gratis tanpa dipungut biaya melalui sekolah.',
    'https://pusatprestasinasional.kemdikbud.go.id/'
  );

  insertComp.run(
    'comp-nsdc-2026',
    'National Schools Debating Championship (NSDC) & Story Telling',
    'Puspresnas & Komunitas Debat Pelajar',
    'Bahasa Inggris',
    'SMP / SMA',
    'Seleksi Daerah April 2026',
    'Sertifikat Nasional & Delegasi WSDC',
    1,
    'Kompetisi debat & pidato Bahasa Inggris tingkat pelajar untuk melatih critical thinking dan public speaking.',
    'https://pusatprestasinasional.kemdikbud.go.id/'
  );

  insertComp.run(
    'comp-opsi-2026',
    'Olimpiade Penelitian Siswa Indonesia (OPSI)',
    'Kemendikdasmen RI',
    'Riset & Teknologi',
    'SMP / SMA',
    'Unggah Proposal Mei 2026',
    'Dana Pembinaan Riset & Piagam Nasional',
    1,
    'Lomba karya ilmiah remaja di bidang IPA, teknologi terapan, serta ilmu sosial & kemanusiaan.',
    'https://pusatprestasinasional.kemdikbud.go.id/'
  );

  insertComp.run(
    'comp-fls2n-2026',
    'Festival & Lomba Seni Siswa Nasional (FLS2N) Poster & Sastra',
    'Puspresnas RI',
    'Seni & Literasi',
    'SD / SMP / SMA',
    'Seleksi Kota Mei 2026',
    'Piala, Sertifikat & Beasiswa Seni',
    1,
    'Cabang desain poster digital, cipta cerpen, puisi, dan kreativitas musik tradisional/modern pelajar.',
    'https://pusatprestasinasional.kemdikbud.go.id/'
  );

  insertComp.run(
    'comp-hack-2026',
    'Garuda Youth Coding & Digital Safety Challenge',
    'Komunitas Edukasi Digital Sipil',
    'Coding & Digital',
    'SMP / SMA',
    'Buka s.d. 30 Juni 2026',
    'Laptop Belajar & Kelas Mentoring Gratis',
    1,
    'Tantangan membuat prototipe aplikasi/web sederhana yang membantu pelajar belajar aman dan anti-hoaks.',
    'https://digitalent.komdigi.go.id/'
  );
}
