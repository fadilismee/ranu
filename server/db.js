import crypto from 'node:crypto';
import pg from 'pg';

const { Pool } = pg;

export const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: process.env.DATABASE_URL?.includes('localhost')
    ? false
    : { rejectUnauthorized: false },
  max: 10,
});

export function hashSecretCode(code) {
  return crypto.createHash('sha256').update(code.trim().toUpperCase()).digest('hex');
}

export function hashPassword(password) {
  const salt = 'ruang-tumbuh-2026-salt';
  return crypto.createHash('sha256').update(`${salt}:${password}`).digest('hex');
}

export async function initDb() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS youth_users (
      id TEXT PRIMARY KEY,
      username TEXT UNIQUE NOT NULL,
      password_hash TEXT NOT NULL,
      display_name TEXT NOT NULL,
      role TEXT NOT NULL DEFAULT 'pelajar',
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS youth_sessions (
      token TEXT PRIMARY KEY,
      user_id TEXT NOT NULL,
      is_guest BOOLEAN NOT NULL DEFAULT FALSE,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS youth_profile (
      id TEXT PRIMARY KEY,
      display_name TEXT NOT NULL,
      grade_level TEXT NOT NULL DEFAULT 'SMP',
      education_level TEXT NOT NULL DEFAULT 'SMP',
      major_track TEXT NOT NULL DEFAULT 'Umum',
      city TEXT NOT NULL DEFAULT 'Kota Bandung',
      nearest_bem TEXT NOT NULL DEFAULT 'BEM KM ITB / Unpad (Bandung)',
      xp INTEGER NOT NULL DEFAULT 240,
      coins INTEGER NOT NULL DEFAULT 120,
      streak_days INTEGER NOT NULL DEFAULT 5,
      english_words_mastered INTEGER NOT NULL DEFAULT 32,
      completed_lessons_json TEXT NOT NULL DEFAULT '[]',
      bookmarked_comp_ids_json TEXT NOT NULL DEFAULT '[]',
      notify_courses_json TEXT NOT NULL DEFAULT '[]',
      bio_text TEXT NOT NULL DEFAULT 'Semangat kejar target OSN dan latihan Bahasa Inggris tiap hari.',
      notif_study BOOLEAN NOT NULL DEFAULT TRUE,
      notif_lomba BOOLEAN NOT NULL DEFAULT TRUE,
      low_data_mode BOOLEAN NOT NULL DEFAULT FALSE,
      safe_quick_hide BOOLEAN NOT NULL DEFAULT TRUE,
      map_level INTEGER NOT NULL DEFAULT 1,
      grade_class TEXT NOT NULL DEFAULT 'Kelas 8',
      learning_focus TEXT NOT NULL DEFAULT 'Test Skill & Bahasa Inggris',
      avatar_key TEXT NOT NULL DEFAULT 'ranu',
      province TEXT NOT NULL DEFAULT 'Jawa Barat',
      onboarding_done BOOLEAN NOT NULL DEFAULT FALSE,
      updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS youth_competitions (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      organizer TEXT NOT NULL,
      category TEXT NOT NULL,
      level TEXT NOT NULL,
      deadline_label TEXT NOT NULL,
      prize_summary TEXT NOT NULL,
      is_free BOOLEAN NOT NULL DEFAULT TRUE,
      description TEXT NOT NULL,
      timeline_text TEXT NOT NULL,
      requirements_text TEXT NOT NULL,
      prep_tips_text TEXT NOT NULL,
      url TEXT NOT NULL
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
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS youth_snaps (
      id TEXT PRIMARY KEY,
      sender_id TEXT NOT NULL,
      receiver_id TEXT NOT NULL,
      sender_name TEXT NOT NULL,
      snap_type TEXT NOT NULL DEFAULT 'chat',
      message_text TEXT NOT NULL,
      badge_label TEXT NOT NULL DEFAULT '',
      is_read BOOLEAN NOT NULL DEFAULT FALSE,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS youth_beacons (
      user_id TEXT PRIMARY KEY,
      display_name TEXT NOT NULL,
      education_level TEXT NOT NULL,
      city TEXT NOT NULL,
      area_label TEXT NOT NULL,
      distance_km REAL NOT NULL DEFAULT 0.6,
      status_text TEXT NOT NULL,
      is_active BOOLEAN NOT NULL DEFAULT TRUE,
      updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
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
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS youth_community_members (
      community_id TEXT NOT NULL,
      user_id TEXT NOT NULL,
      joined_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      PRIMARY KEY (community_id, user_id)
    );

    CREATE TABLE IF NOT EXISTS child_reports_private (
      id TEXT PRIMARY KEY,
      reference_code TEXT UNIQUE NOT NULL,
      djpk_prov_code TEXT NOT NULL DEFAULT '10',
      region_name TEXT NOT NULL,
      sub_type TEXT NOT NULL,
      reporter_role TEXT NOT NULL,
      location_area TEXT NOT NULL,
      encrypted_chronology TEXT NOT NULL,
      is_face_blurred BOOLEAN NOT NULL DEFAULT TRUE,
      handling_status TEXT NOT NULL,
      nearest_bem TEXT NOT NULL DEFAULT 'BEM Kampus Mitra Terdekat',
      escalate_police BOOLEAN NOT NULL DEFAULT FALSE,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    ALTER TABLE youth_profile ADD COLUMN IF NOT EXISTS grade_class TEXT NOT NULL DEFAULT 'Kelas 8';
    ALTER TABLE youth_profile ADD COLUMN IF NOT EXISTS learning_focus TEXT NOT NULL DEFAULT 'Test Skill & Bahasa Inggris';
    ALTER TABLE youth_profile ADD COLUMN IF NOT EXISTS avatar_key TEXT NOT NULL DEFAULT 'ranu';
    ALTER TABLE youth_profile ADD COLUMN IF NOT EXISTS province TEXT NOT NULL DEFAULT 'Jawa Barat';
    ALTER TABLE youth_profile ADD COLUMN IF NOT EXISTS onboarding_done BOOLEAN NOT NULL DEFAULT FALSE;
  `);

  await seedDefaults();
}

async function seedDefaults() {
  // Default demo student
  await pool.query(
    `INSERT INTO youth_users (id, username, password_hash, display_name, role)
     VALUES ('default-student', 'nadia.smp', $1, 'Nadia', 'pelajar')
     ON CONFLICT (id) DO NOTHING`,
    [hashPassword('belajar123')]
  );

  await pool.query(
    `INSERT INTO youth_profile (id, display_name, grade_level, education_level, major_track, city, nearest_bem, xp, coins, streak_days, english_words_mastered)
     VALUES ('default-student', 'Nadia', 'SMA · IPA (Sains)', 'SMA', 'IPA (Sains)', 'Kota Bandung', 'BEM KM ITB / Unpad (Bandung)', 280, 120, 6, 36)
     ON CONFLICT (id) DO NOTHING`
  );

  // Competitions
  const comps = [
    [
      'comp-osn-2026',
      'Olimpiade Sains Nasional (OSN) 2026',
      'Puspresnas Kemendikdasmen RI',
      'Sains & Logika',
      'SD / SMP / SMA',
      'Pendaftaran Maret 2026',
      'Medali Nasional & Beasiswa Prestasi',
      true,
      'Ajang talenta sains resmi tingkat nasional untuk siswa SD, SMP, dan SMA di seluruh Indonesia.',
      'Mar 2026: Pendaftaran Sekolah → Mei: Seleksi Kota/Provinsi → Agu: Final Nasional',
      'Siswa aktif SD/SMP/SMA, terdaftar di sekolah, melampirkan Kartu Pelajar.',
      'Latih soal logika, konsep sains dasar, dan manajemen waktu di Test Skill.',
      'https://pusatprestasinasional.kemdikbud.go.id/',
    ],
    [
      'comp-fls2n-2026',
      'Festival & Lomba Seni Siswa Nasional (FLS2N)',
      'Puspresnas Kemendikdasmen RI',
      'Seni & Sastra',
      'SD / SMP / SMA',
      'Pendaftaran April 2026',
      'Piala Kementerian & Dana Pembinaan',
      true,
      'Kompetisi kreativitas seni tari, musik, desain poster, dan menulis cerita remaja.',
      'Apr 2026: Seleksi Wilayah → Jul 2026: Babak Nasional',
      'Siswa aktif SD/SMP/SMA dengan karya orisinal bebas plagiarisme.',
      'Gunakan Mind Map AI untuk merancang konsep karya dan presentasi lomba.',
      'https://pusatprestasinasional.kemdikbud.go.id/',
    ],
    [
      'comp-english-2026',
      'National Youth English Debate & Storytelling',
      'Komunitas Pendidik Nusantara',
      'Bahasa Inggris',
      'SMP / SMA',
      'Pendaftaran Mei 2026',
      'Sertifikat Nasional & Coaching Bahasa',
      true,
      'Kompetisi debat dan storytelling Bahasa Inggris daring untuk melatih percaya diri pelajar.',
      'Mei 2026: Video Audisi → Jun 2026: Semifinal & Final Daring',
      'Pelajar SMP/SMA aktif, mengirimkan video singkat 3 menit.',
      'Latihan rutin mode English Coach di Buddy AI Vision setiap hari.',
      'https://pusatprestasinasional.kemdikbud.go.id/',
    ],
    [
      'comp-gemastik-2026',
      'GEMASTIK & PKM Riset Mahasiswa Nasional',
      'Belmawa Kemendiktisaintek RI',
      'Coding & Digital',
      'Kuliah',
      'Pendaftaran Juli 2026',
      'Pendanaan Riset & Medali Nasional',
      true,
      'Pagelaran Mahasiswa Nasional bidang TIK, Keamanan Siber, Desain UX, dan PKM.',
      'Mei 2026: Bentuk Tim → Jul: Submit Proposal → Okt: Final Nasional',
      'Mahasiswa aktif D3/D4/S1 perguruan tinggi di Indonesia, tim 3–5 orang.',
      'Asah logika pemrograman dan Bahasa Inggris akademik di Test Skill.',
      'https://pusatprestasinasional.kemdikbud.go.id/',
    ],
  ];

  for (const c of comps) {
    await pool.query(
      `INSERT INTO youth_competitions (
         id, title, organizer, category, level, deadline_label, prize_summary, is_free,
         description, timeline_text, requirements_text, prep_tips_text, url
       ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13)
       ON CONFLICT (id) DO NOTHING`,
      c
    );
  }

  // Peers, Friends, Snaps, Beacons, Communities
  const peers = [
    ['peer-raka', 'raka.bandung', 'Raka Pratama', 'SMP · Umum', 'SMP', 'Kota Bandung', 9],
    ['peer-aisyah', 'aisyah.ipa', 'Siti Aisyah', 'SMA · IPA (Sains)', 'SMA', 'DI Yogyakarta', 14],
    ['peer-dimas', 'dimas.its', 'Dimas Aditya', 'Kuliah · Informatika & AI', 'Kuliah', 'Kota Surabaya', 7],
    ['peer-farah', 'farah.ui', 'Farah Nabila', 'SMA · Bahasa & Sastra', 'SMA', 'Jakarta / Depok', 11],
  ];

  for (const p of peers) {
    await pool.query(
      `INSERT INTO youth_users (id, username, password_hash, display_name, role)
       VALUES ($1,$2,$3,$4,'pelajar') ON CONFLICT (id) DO NOTHING`,
      [p[0], p[1], hashPassword('belajar123'), p[2]]
    );
    await pool.query(
      `INSERT INTO youth_profile (id, display_name, grade_level, education_level, major_track, city, xp, coins, streak_days, english_words_mastered)
       VALUES ($1,$2,$3,$4,'Umum',$5,310,140,$6,48) ON CONFLICT (id) DO NOTHING`,
      [p[0], p[2], p[3], p[4], p[5], p[6]]
    );
  }

  const { rows: frCnt } = await pool.query(
    `SELECT COUNT(*)::int AS cnt FROM youth_friends WHERE user_id = 'default-student'`
  );
  if (frCnt[0].cnt === 0) {
    for (const p of peers.slice(0, 3)) {
      await pool.query(
        `INSERT INTO youth_friends (id, user_id, friend_user_id, friend_username, friend_name, friend_level, friend_city, streak_days)
         VALUES ($1,'default-student',$2,$3,$4,$5,$6,$7) ON CONFLICT (id) DO NOTHING`,
        [`fr-${p[0]}`, p[0], p[1], p[2], p[3], p[5], p[6]]
      );
    }
    await pool.query(
      `INSERT INTO youth_snaps (id, sender_id, receiver_id, sender_name, snap_type, message_text, badge_label)
       VALUES
       ('snap-seed-1', 'peer-raka', 'default-student', 'Raka Pratama', 'study_snap', 'Aku baru selesai Test Skill English! Ayo kejar skor 90 bareng.', 'Study Snap · +25 XP'),
       ('snap-seed-2', 'peer-aisyah', 'default-student', 'Siti Aisyah', 'duel_invite', 'Gas ikut Battle Royale sore ini? Sekalian bahas soal UTS!', 'Tantangan Arena')
       ON CONFLICT (id) DO NOTHING`
    );
  }

  const beacons = [
    ['peer-raka', 'Raka Pratama', 'SMP · Umum', 'Kota Bandung', 'Perpustakaan Daerah Bandung', 0.4, 'Lagi latihan Matematika & English, butuh teman bahas soal!'],
    ['peer-farah', 'Farah Nabila', 'SMA · Bahasa & Sastra', 'Jakarta / Depok', 'Taman Bacaan Menteng', 1.1, 'Sedang persiapan debat Bahasa Inggris, yuk gabung!'],
    ['peer-aisyah', 'Siti Aisyah', 'SMA · IPA (Sains)', 'DI Yogyakarta', 'Kafe Belajar UGM', 1.7, 'Ngerjain latihan soal Fisika UTS, ayo belajar bareng.'],
    ['peer-dimas', 'Dimas Aditya', 'Kuliah · Informatika & AI', 'Kota Surabaya', 'Coworking Kampus ITS', 2.3, 'Review materi algoritma & struktur data buat kuis.'],
  ];
  for (const b of beacons) {
    await pool.query(
      `INSERT INTO youth_beacons (user_id, display_name, education_level, city, area_label, distance_km, status_text, is_active)
       VALUES ($1,$2,$3,$4,$5,$6,$7,TRUE) ON CONFLICT (user_id) DO NOTHING`,
      b
    );
  }

  const comms = [
    ['comm-utbk', 'Pejuang UTBK & Olimpiade Sains', 'Sains & Matematika', 'SMA / SMP', 'Nasional', 128, 'Rabu & Sabtu 16:00', 'Bahas soal HOTS, tryout bareng, dan saling koreksi jawaban.', 'peer-aisyah'],
    ['comm-english', 'English Speaking Club Nusantara', 'Bahasa Inggris', 'Semua Jenjang', 'Nasional', 94, 'Setiap Hari 19:00', 'Latihan speaking, vocabulary harian, dan koreksi grammar santai.', 'peer-farah'],
    ['comm-bandung', 'Komunitas Belajar Bandung Raya', 'Belajar Bersama', 'SMP / SMA', 'Kota Bandung', 47, 'Sabtu 10:00', 'Cari teman belajar tatap muka di perpustakaan atau ruang publik aman.', 'peer-raka'],
    ['comm-coding', 'Informatika & AI Study Group', 'Coding & AI', 'SMA / Kuliah', 'Kota Surabaya', 63, 'Jumat 19:30', 'Diskusi logika pemrograman, Python, dan persiapan GEMASTIK.', 'peer-dimas'],
  ];
  for (const c of comms) {
    await pool.query(
      `INSERT INTO youth_communities (id, name, topic, level_tag, city, member_count, schedule_label, description, created_by)
       VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9) ON CONFLICT (id) DO NOTHING`,
      c
    );
  }
}
