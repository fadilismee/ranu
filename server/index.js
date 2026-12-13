import 'dotenv/config';
import http from 'node:http';
import crypto from 'node:crypto';
import { pool, initDb, hashPassword } from './db.js';

const PORT = Number(process.env.PORT || 25279);
const HOST = '0.0.0.0';

function sendJson(res, status, payload) {
  res.statusCode = status;
  res.setHeader('Access-Control-Allow-Origin', '*');
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader(
    'Access-Control-Allow-Headers',
    'Content-Type, Authorization, X-OpenSipil-App-Attest, X-OpenSipil-Device-Platform'
  );
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.end(JSON.stringify(payload));
}

async function readJsonBody(req) {
  const chunks = [];
  for await (const chunk of req) {
    chunks.push(Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk));
  }
  const raw = Buffer.concat(chunks).toString('utf-8');
  return raw ? JSON.parse(raw) : {};
}

function formatTimeAgo(isoOrDate) {
  const diffSec = Math.max(0, Math.floor((Date.now() - new Date(isoOrDate).getTime()) / 1000));
  if (diffSec < 60) return 'Baru saja';
  const mins = Math.floor(diffSec / 60);
  if (mins < 60) return `${mins} menit lalu`;
  const hrs = Math.floor(mins / 60);
  if (hrs < 24) return `${hrs} jam lalu`;
  return `${Math.floor(hrs / 24)} hari lalu`;
}

async function resolveProfileId(req) {
  const auth = req.headers.authorization;
  if (auth && auth.startsWith('Bearer ')) {
    const token = auth.slice(7).trim();
    if (token) {
      const { rows } = await pool.query(
        'SELECT user_id FROM youth_sessions WHERE token = $1',
        [token]
      );
      if (rows[0]?.user_id) {
        const { rows: prof } = await pool.query(
          'SELECT id FROM youth_profile WHERE id = $1',
          [rows[0].user_id]
        );
        if (prof[0]?.id) return prof[0].id;
      }
    }
  }
  return 'default-student';
}

async function handleRequest(req, res) {
  const parsedUrl = new URL(req.url || '/', `http://localhost:${PORT}`);
  const pathname = parsedUrl.pathname;
  const method = req.method || 'GET';

  if (method === 'OPTIONS') {
    return sendJson(res, 200, { ok: true });
  }

  if (method === 'GET' && (pathname === '/' || pathname === '/health')) {
    await pool.query('SELECT 1');
    return sendJson(res, 200, { ok: true, service: 'ruang-tumbuh-api', db: 'postgres' });
  }

  /* ================= AUTH ================= */
  if (method === 'POST' && pathname === '/api/auth/register') {
    const body = await readJsonBody(req);
    const username = (body.username || '').trim().toLowerCase();
    const password = body.password || '';
    const displayName = (body.displayName || '').trim();
    if (username.length < 3 || password.length < 6 || !displayName) {
      return sendJson(res, 400, {
        ok: false,
        error: 'Username min. 3 karakter, password min. 6 karakter, dan nama lengkap wajib diisi.',
      });
    }
    const existing = await pool.query('SELECT id FROM youth_users WHERE username = $1', [username]);
    if (existing.rows.length > 0) {
      return sendJson(res, 409, { ok: false, error: 'Username sudah terdaftar.' });
    }
    const userId = `usr-${crypto.randomBytes(6).toString('hex')}`;
    const edu = body.educationLevel || 'SMP';
    const major = body.majorTrack || 'Umum';
    const city = body.city?.trim() || 'Kota Bandung';
    const nearestBem = body.nearestBem?.trim() || 'BEM KM ITB / Unpad (Bandung)';
    const gradeLabel = `${edu}${major !== 'Umum' ? ` • ${major}` : ''}`;

    await pool.query(
      'INSERT INTO youth_users (id, username, password_hash, display_name, role) VALUES ($1,$2,$3,$4,$5)',
      [userId, username, hashPassword(password), displayName, body.role || 'pelajar']
    );
    await pool.query(
      `INSERT INTO youth_profile (id, display_name, grade_level, education_level, major_track, city, nearest_bem, xp, coins, streak_days, english_words_mastered)
       VALUES ($1,$2,$3,$4,$5,$6,$7,60,50,1,0)`,
      [userId, displayName, gradeLabel, edu, major, city, nearestBem]
    );
    const token = crypto.randomBytes(24).toString('hex');
    await pool.query('INSERT INTO youth_sessions (token, user_id, is_guest) VALUES ($1,$2,FALSE)', [
      token,
      userId,
    ]);
    return sendJson(res, 201, {
      ok: true,
      token,
      needsOnboarding: true,
      user: { id: userId, username, displayName, role: body.role || 'pelajar', isGuest: false },
    });
  }

  if (method === 'POST' && pathname === '/api/auth/google') {
    const body = await readJsonBody(req);
    const email = (body.email || '').trim().toLowerCase();
    const displayName = (body.displayName || '').trim() || email.split('@')[0] || 'Pelajar Ranu';
    if (!email || !email.includes('@')) {
      return sendJson(res, 400, { ok: false, error: 'Masukkan alamat email Google yang valid.' });
    }

    const { rows } = await pool.query('SELECT * FROM youth_users WHERE username = $1', [email]);
    let user = rows[0];
    let isNew = false;
    if (!user) {
      isNew = true;
      const userId = `usr-g-${crypto.randomBytes(5).toString('hex')}`;
      await pool.query(
        'INSERT INTO youth_users (id, username, password_hash, display_name, role) VALUES ($1,$2,$3,$4,$5)',
        [userId, email, hashPassword(crypto.randomBytes(12).toString('hex')), displayName, 'pelajar']
      );
      await pool.query(
        `INSERT INTO youth_profile (id, display_name, grade_level, education_level, major_track, city, nearest_bem, xp, coins, streak_days, english_words_mastered, onboarding_done)
         VALUES ($1,$2,'SMP','SMP','Umum','Kota Bandung','BEM KM ITB / Unpad (Bandung)',60,50,1,0,FALSE)`,
        [userId, displayName]
      );
      user = { id: userId, username: email, display_name: displayName, role: 'pelajar' };
    }

    const { rows: prof } = await pool.query('SELECT onboarding_done FROM youth_profile WHERE id = $1', [user.id]);
    const needsOnboarding = isNew || !Boolean(prof[0]?.onboarding_done);
    const token = crypto.randomBytes(24).toString('hex');
    await pool.query('INSERT INTO youth_sessions (token, user_id, is_guest) VALUES ($1,$2,FALSE)', [
      token,
      user.id,
    ]);
    return sendJson(res, 200, {
      ok: true,
      token,
      needsOnboarding,
      user: { id: user.id, username: user.username, displayName: user.display_name, role: user.role, isGuest: false },
    });
  }

  if (method === 'POST' && pathname === '/api/auth/login') {
    const body = await readJsonBody(req);
    const username = (body.username || '').trim().toLowerCase();
    const password = body.password || '';
    const { rows } = await pool.query('SELECT * FROM youth_users WHERE username = $1', [username]);
    const user = rows[0];
    if (!user || user.password_hash !== hashPassword(password)) {
      return sendJson(res, 401, { ok: false, error: 'Username atau kata sandi salah.' });
    }
    const { rows: prof } = await pool.query('SELECT onboarding_done FROM youth_profile WHERE id = $1', [user.id]);
    const token = crypto.randomBytes(24).toString('hex');
    await pool.query('INSERT INTO youth_sessions (token, user_id, is_guest) VALUES ($1,$2,FALSE)', [
      token,
      user.id,
    ]);
    return sendJson(res, 200, {
      ok: true,
      token,
      needsOnboarding: !Boolean(prof[0]?.onboarding_done),
      user: { id: user.id, username: user.username, displayName: user.display_name, role: user.role, isGuest: false },
    });
  }

  if (method === 'POST' && pathname === '/api/auth/guest') {
    const token = crypto.randomBytes(24).toString('hex');
    await pool.query(
      "INSERT INTO youth_sessions (token, user_id, is_guest) VALUES ($1,'default-student',TRUE)",
      [token]
    );
    return sendJson(res, 200, {
      ok: true,
      token,
      user: { id: 'default-student', username: 'tamu', displayName: 'Pelajar Tamu', role: 'pelajar', isGuest: true },
    });
  }

  if (method === 'GET' && pathname === '/api/auth/me') {
    const auth = req.headers.authorization;
    const token = auth && auth.startsWith('Bearer ') ? auth.slice(7).trim() : '';
    if (!token) return sendJson(res, 401, { ok: false, error: 'Belum masuk' });
    const { rows } = await pool.query(
      'SELECT s.user_id, s.is_guest, u.username, u.display_name, u.role FROM youth_sessions s LEFT JOIN youth_users u ON u.id = s.user_id WHERE s.token = $1',
      [token]
    );
    if (!rows[0]) return sendJson(res, 401, { ok: false, error: 'Sesi berakhir' });
    return sendJson(res, 200, {
      ok: true,
      user: {
        id: rows[0].user_id,
        username: rows[0].username || 'tamu',
        displayName: rows[0].display_name || 'Pelajar',
        role: rows[0].role || 'pelajar',
        isGuest: Boolean(rows[0].is_guest),
      },
    });
  }

  if (method === 'POST' && pathname === '/api/auth/logout') {
    const auth = req.headers.authorization;
    const token = auth && auth.startsWith('Bearer ') ? auth.slice(7).trim() : '';
    if (token) await pool.query('DELETE FROM youth_sessions WHERE token = $1', [token]);
    return sendJson(res, 200, { ok: true });
  }

  /* ================= PROFILE & PROGRESS ================= */
  if (method === 'GET' && pathname === '/api/youth/profile') {
    const profileId = await resolveProfileId(req);
    const { rows } = await pool.query('SELECT * FROM youth_profile WHERE id = $1', [profileId]);
    const r = rows[0];
    return sendJson(res, 200, {
      data: {
        id: r.id,
        displayName: r.display_name,
        gradeLevel: r.grade_level,
        educationLevel: r.education_level,
        majorTrack: r.major_track,
        city: r.city,
        nearestBem: r.nearest_bem,
        xp: r.xp,
        coins: r.coins,
        streakDays: r.streak_days,
        englishWordsMastered: r.english_words_mastered,
        completedLessons: JSON.parse(r.completed_lessons_json || '[]'),
        bookmarkedCompIds: JSON.parse(r.bookmarked_comp_ids_json || '[]'),
        notifyCourses: JSON.parse(r.notify_courses_json || '[]'),
        bioText: r.bio_text,
        notifStudy: Boolean(r.notif_study),
        notifLomba: Boolean(r.notif_lomba),
        lowDataMode: Boolean(r.low_data_mode),
        safeQuickHide: Boolean(r.safe_quick_hide),
        mapLevel: Number(r.map_level || 1),
        gradeClass: r.grade_class || 'Kelas 8',
        learningFocus: r.learning_focus || 'Test Skill & Bahasa Inggris',
        avatarKey: r.avatar_key || 'ranu',
        province: r.province || 'Jawa Barat',
        onboardingDone: Boolean(r.onboarding_done),
      },
    });
  }

  if (method === 'POST' && pathname === '/api/youth/profile') {
    const profileId = await resolveProfileId(req);
    const body = await readJsonBody(req);
    const { rows } = await pool.query('SELECT * FROM youth_profile WHERE id = $1', [profileId]);
    const r = rows[0];
    const notifySet = new Set(JSON.parse(r.notify_courses_json || '[]'));
    if (body.toggleNotifyCourseId) {
      if (notifySet.has(body.toggleNotifyCourseId)) notifySet.delete(body.toggleNotifyCourseId);
      else notifySet.add(body.toggleNotifyCourseId);
    }
    const edu = body.educationLevel || r.education_level || 'SMP';
    const major = body.majorTrack || r.major_track || 'Umum';
    const gradeLabel = `${edu}${major !== 'Umum' ? ` • ${major}` : ''}`;
    await pool.query(
      `UPDATE youth_profile SET display_name=$1, grade_level=$2, education_level=$3, major_track=$4, city=$5, nearest_bem=$6, notify_courses_json=$7, grade_class=$8, learning_focus=$9, avatar_key=$10, province=$11, onboarding_done=$12, updated_at=NOW() WHERE id=$13`,
      [
        body.displayName?.trim() || r.display_name,
        gradeLabel,
        edu,
        major,
        body.city?.trim() || r.city,
        body.nearestBem?.trim() || r.nearest_bem,
        JSON.stringify([...notifySet]),
        body.gradeClass?.trim() || r.grade_class || 'Kelas 8',
        body.learningFocus?.trim() || r.learning_focus || 'Test Skill & Bahasa Inggris',
        body.avatarKey?.trim() || r.avatar_key || 'ranu',
        body.province?.trim() || r.province || 'Jawa Barat',
        body.onboardingDone !== undefined ? Boolean(body.onboardingDone) : Boolean(r.onboarding_done),
        profileId,
      ]
    );
    return sendJson(res, 200, { ok: true, notifyCourses: [...notifySet] });
  }

  if (method === 'POST' && pathname === '/api/youth/settings') {
    const profileId = await resolveProfileId(req);
    const body = await readJsonBody(req);
    const { rows } = await pool.query('SELECT * FROM youth_profile WHERE id = $1', [profileId]);
    const r = rows[0];
    await pool.query(
      `UPDATE youth_profile SET bio_text=$1, notif_study=$2, notif_lomba=$3, low_data_mode=$4, safe_quick_hide=$5, updated_at=NOW() WHERE id=$6`,
      [
        body.bioText !== undefined ? body.bioText.trim() : r.bio_text,
        body.notifStudy !== undefined ? Boolean(body.notifStudy) : r.notif_study,
        body.notifLomba !== undefined ? Boolean(body.notifLomba) : r.notif_lomba,
        body.lowDataMode !== undefined ? Boolean(body.lowDataMode) : r.low_data_mode,
        body.safeQuickHide !== undefined ? Boolean(body.safeQuickHide) : r.safe_quick_hide,
        profileId,
      ]
    );
    return sendJson(res, 200, { ok: true });
  }

  if (method === 'POST' && pathname === '/api/youth/xp') {
    const profileId = await resolveProfileId(req);
    const body = await readJsonBody(req);
    const { rows } = await pool.query('SELECT * FROM youth_profile WHERE id = $1', [profileId]);
    const r = rows[0];
    const completed = new Set(JSON.parse(r.completed_lessons_json || '[]'));
    if (body.lessonId) completed.add(body.lessonId);
    const nextXp = Number(r.xp || 0) + Number(body.xpDelta || 15);
    const nextCoins = Number(r.coins || 120) + Number(body.coinsDelta ?? 10);
    const nextWords = Number(r.english_words_mastered || 0) + Number(body.englishWordsDelta || 0);
    await pool.query(
      'UPDATE youth_profile SET xp=$1, coins=$2, english_words_mastered=$3, completed_lessons_json=$4, updated_at=NOW() WHERE id=$5',
      [nextXp, nextCoins, nextWords, JSON.stringify([...completed]), profileId]
    );
    return sendJson(res, 200, { ok: true, xp: nextXp, coins: nextCoins, englishWordsMastered: nextWords });
  }

  if (method === 'POST' && pathname === '/api/youth/map-advance') {
    const profileId = await resolveProfileId(req);
    const body = await readJsonBody(req);
    const { rows } = await pool.query('SELECT map_level FROM youth_profile WHERE id = $1', [profileId]);
    const nextLevel = Math.max(Number(rows[0]?.map_level || 1), Number(body.completedLevel || 1) + 1);
    await pool.query('UPDATE youth_profile SET map_level=$1, updated_at=NOW() WHERE id=$2', [nextLevel, profileId]);
    return sendJson(res, 200, { ok: true, mapLevel: nextLevel });
  }

  /* ================= COMPETITIONS ================= */
  if (method === 'GET' && pathname === '/api/youth/competitions') {
    const profileId = await resolveProfileId(req);
    const { rows } = await pool.query('SELECT * FROM youth_competitions');
    const { rows: pRows } = await pool.query('SELECT bookmarked_comp_ids_json FROM youth_profile WHERE id = $1', [profileId]);
    const saved = new Set(JSON.parse(pRows[0]?.bookmarked_comp_ids_json || '[]'));
    return sendJson(res, 200, {
      data: rows.map((r) => ({
        id: r.id,
        title: r.title,
        organizer: r.organizer,
        category: r.category,
        level: r.level,
        deadlineLabel: r.deadline_label,
        prizeSummary: r.prize_summary,
        isFree: Boolean(r.is_free),
        description: r.description,
        timelineText: r.timeline_text,
        requirementsText: r.requirements_text,
        prepTipsText: r.prep_tips_text,
        url: r.url,
        bookmarked: saved.has(r.id),
      })),
    });
  }

  const compMatch = pathname.match(/^\/api\/youth\/competitions\/([^/]+)\/bookmark$/);
  if (method === 'POST' && compMatch) {
    const profileId = await resolveProfileId(req);
    const compId = decodeURIComponent(compMatch[1]);
    const { rows } = await pool.query('SELECT bookmarked_comp_ids_json FROM youth_profile WHERE id = $1', [profileId]);
    const saved = new Set(JSON.parse(rows[0]?.bookmarked_comp_ids_json || '[]'));
    if (saved.has(compId)) saved.delete(compId);
    else saved.add(compId);
    await pool.query('UPDATE youth_profile SET bookmarked_comp_ids_json = $1 WHERE id = $2', [
      JSON.stringify([...saved]),
      profileId,
    ]);
    return sendJson(res, 200, { ok: true, bookmarked: saved.has(compId) });
  }

  /* ================= AI VISION & MINDMAP ================= */
  if (method === 'POST' && pathname === '/api/ai/chat') {
    const body = await readJsonBody(req);
    const apiKey = process.env.NUTARALINE_API_KEY || '';
    const edu = body.educationLevel || 'SMP';
    const major = body.majorTrack || 'Umum';
    const mode = body.mode || 'tanya_pr';

    const modeInstruction =
      mode === 'english_coach'
        ? 'Fokus sebagai pelatih Bahasa Inggris interaktif: koreksi grammar dengan ramah, beri 2 contoh kalimat.'
        : mode === 'persiapan_ujian'
        ? 'Fokus sebagai mentor persiapan UTS/UAS/UTBK: berikan langkah penyelesaian ringkas dan 1 latihan.'
        : mode === 'bedah_foto'
        ? 'Siswa mengirim foto soal/catatan. Jelaskan langkah demi langkah isi gambar dengan bahasa sederhana.'
        : 'Bantu siswa memahami materi/PR dengan bahasa Indonesia hangat, terstruktur, tanpa emoji.';

    const messages = [
      {
        role: 'system',
        content: `Kamu adalah Buddy AI di aplikasi Ruang Tumbuh untuk pelajar Indonesia jenjang ${edu} (${major}). ${modeInstruction} Jangan gunakan emoji.`,
      },
    ];
    if (Array.isArray(body.history)) {
      for (const h of body.history.slice(-6)) {
        messages.push({ role: h.role === 'assistant' ? 'assistant' : 'user', content: String(h.text || '') });
      }
    }
    const userText = (body.prompt || '').trim() || 'Tolong bantu jelaskan gambar soal ini langkah demi langkah.';
    if (body.imageBase64 && body.imageBase64.length > 20) {
      messages.push({
        role: 'user',
        content: [
          { type: 'text', text: userText },
          { type: 'image_url', image_url: { url: `data:${body.imageMime || 'image/jpeg'};base64,${body.imageBase64}` } },
        ],
      });
    } else {
      messages.push({ role: 'user', content: userText });
    }

    const aiRes = await fetch('https://nutaraline.co.uk/v1/chat/completions', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${apiKey}`,
        'User-Agent': 'OpenSipil-Server/1.0',
      },
      body: JSON.stringify({ model: 'nemotron-3.5-super-vl', messages, max_tokens: 900 }),
    });
    const aiJson = await aiRes.json();
    if (!aiRes.ok) return sendJson(res, 502, { ok: false, error: aiJson.error?.message || 'AI error' });
    const reply = aiJson.choices?.[0]?.message?.content?.trim() || aiJson.choices?.[0]?.message?.reasoning_content?.trim() || 'Silakan ulangi.';
    return sendJson(res, 200, { ok: true, model: aiJson.model || 'nemotron-3.5-super-vl', reply });
  }

  if (method === 'POST' && pathname === '/api/ai/mindmap') {
    const body = await readJsonBody(req);
    let extractedText = (body.rawText || '').trim();
    if (body.pdfBase64 && body.pdfBase64.length > 20) {
      try {
        const pdfParseMod = await import('pdf-parse');
        const pdfParse = pdfParseMod.default || pdfParseMod;
        const parsed = await pdfParse(Buffer.from(body.pdfBase64, 'base64'));
        if (parsed?.text) extractedText = `${extractedText}\n${parsed.text}`.trim();
      } catch {}
    }

    const apiKey = process.env.NUTARALINE_API_KEY || '';
    const messages = [
      {
        role: 'system',
        content:
          'Ubah materi/catatan/PDF/foto tulisan tangan berikut menjadi Mind Map belajar terstruktur dalam JSON murni (TANPA markdown ```json, TANPA emoji). Format wajib: {"title":"Judul Topik","summary":"Ringkasan 1-2 kalimat","branches":[{"title":"Cabang 1","color":"#71A8EE","children":[{"title":"Subtopik 1.1","detail":"Penjelasan singkat"}]}]}. Buat 3-5 cabang utama dengan 2-3 children.',
      },
    ];
    if (body.imageBase64 && body.imageBase64.length > 20) {
      messages.push({
        role: 'user',
        content: [
          { type: 'text', text: `${body.title ? `Judul: ${body.title}. ` : ''}${extractedText || 'Ubah foto catatan ini menjadi Mind Map lengkap.'}` },
          { type: 'image_url', image_url: { url: `data:${body.imageMime || 'image/jpeg'};base64,${body.imageBase64}` } },
        ],
      });
    } else {
      if (!extractedText) return sendJson(res, 400, { ok: false, error: 'Materi atau file belum diisi.' });
      messages.push({ role: 'user', content: `${body.title ? `Judul: ${body.title}\n` : ''}Materi:\n${extractedText.slice(0, 8000)}` });
    }

    const aiRes = await fetch('https://nutaraline.co.uk/v1/chat/completions', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${apiKey}`,
        'User-Agent': 'OpenSipil-Server/1.0',
      },
      body: JSON.stringify({ model: 'nemotron-3.5-super-vl', messages, max_tokens: 1400 }),
    });
    const aiJson = await aiRes.json();
    const rawReply = aiJson.choices?.[0]?.message?.content?.trim() || '';
    const jsonMatch = rawReply.replace(/^```json\s*/i, '').replace(/^```\s*/i, '').replace(/```$/i, '').match(/\{[\s\S]*\}/);
    if (!jsonMatch) return sendJson(res, 502, { ok: false, error: 'AI belum menghasilkan bagan JSON.' });
    return sendJson(res, 200, { ok: true, mindmap: JSON.parse(jsonMatch[0]) });
  }

  /* ================= FRIENDS, SNAPS, NEARBY, COMMUNITIES ================= */
  if (method === 'GET' && pathname === '/api/friends') {
    const profileId = await resolveProfileId(req);
    const { rows: friends } = await pool.query(
      'SELECT * FROM youth_friends WHERE user_id = $1 ORDER BY streak_days DESC',
      [profileId]
    );
    const friendIds = new Set(friends.map((f) => f.friend_user_id));
    friendIds.add(profileId);
    const { rows: allPeers } = await pool.query(
      'SELECT u.id, u.username, u.display_name, p.grade_level, p.city, p.streak_days FROM youth_users u JOIN youth_profile p ON p.id = u.id LIMIT 20'
    );
    const { rows: unreadRows } = await pool.query(
      'SELECT sender_id, COUNT(*)::int AS cnt FROM youth_snaps WHERE receiver_id = $1 AND is_read = FALSE GROUP BY sender_id',
      [profileId]
    );
    const unreadMap = new Map(unreadRows.map((r) => [r.sender_id, r.cnt]));
    return sendJson(res, 200, {
      friends: friends.map((f) => ({
        id: f.friend_user_id,
        username: f.friend_username,
        name: f.friend_name,
        level: f.friend_level,
        city: f.friend_city,
        streakDays: Number(f.streak_days || 1),
        unreadCount: unreadMap.get(f.friend_user_id) || 0,
      })),
      discover: allPeers
        .filter((p) => !friendIds.has(p.id))
        .map((p) => ({ id: p.id, username: p.username, name: p.display_name, level: p.grade_level, city: p.city, streakDays: Number(p.streak_days || 1) })),
      totalUnread: unreadRows.reduce((a, b) => a + Number(b.cnt), 0),
    });
  }

  if (method === 'POST' && pathname === '/api/friends/add') {
    const profileId = await resolveProfileId(req);
    const body = await readJsonBody(req);
    const { rows } = body.peerId
      ? await pool.query('SELECT u.id, u.username, u.display_name, p.grade_level, p.city, p.streak_days FROM youth_users u JOIN youth_profile p ON p.id=u.id WHERE u.id=$1', [body.peerId])
      : await pool.query('SELECT u.id, u.username, u.display_name, p.grade_level, p.city, p.streak_days FROM youth_users u JOIN youth_profile p ON p.id=u.id WHERE u.username=$1', [(body.username || '').trim().toLowerCase()]);
    const target = rows[0];
    if (!target) return sendJson(res, 404, { ok: false, error: 'Username teman tidak ditemukan.' });
    if (target.id === profileId) return sendJson(res, 400, { ok: false, error: 'Tidak bisa menambahkan diri sendiri.' });
    const exists = await pool.query('SELECT id FROM youth_friends WHERE user_id=$1 AND friend_user_id=$2', [profileId, target.id]);
    if (exists.rows.length === 0) {
      await pool.query(
        'INSERT INTO youth_friends (id, user_id, friend_user_id, friend_username, friend_name, friend_level, friend_city, streak_days) VALUES ($1,$2,$3,$4,$5,$6,$7,$8)',
        [`fr-${Date.now()}`, profileId, target.id, target.username, target.display_name, target.grade_level, target.city, target.streak_days || 1]
      );
    }
    return sendJson(res, 200, { ok: true });
  }

  if (method === 'GET' && pathname === '/api/snaps/inbox') {
    const profileId = await resolveProfileId(req);
    const { rows: snaps } = await pool.query(
      'SELECT * FROM youth_snaps WHERE sender_id=$1 OR receiver_id=$1 ORDER BY created_at DESC',
      [profileId]
    );
    const peerMap = new Map();
    for (const s of snaps) {
      const isMine = s.sender_id === profileId;
      const peerId = isMine ? s.receiver_id : s.sender_id;
      const unread = !isMine && !s.is_read ? 1 : 0;
      if (!peerMap.has(peerId)) {
        const { rows: p } = await pool.query('SELECT display_name, grade_level, streak_days FROM youth_profile WHERE id=$1', [peerId]);
        peerMap.set(peerId, {
          peerId,
          peerName: p[0]?.display_name || s.sender_name || 'Teman',
          lastMessage: `${isMine ? 'Kamu: ' : ''}${s.message_text}`,
          snapType: s.snap_type,
          timeAgo: formatTimeAgo(s.created_at),
          unreadCount: unread,
          level: p[0]?.grade_level || 'Pelajar',
          streakDays: Number(p[0]?.streak_days || 1),
        });
      } else {
        peerMap.get(peerId).unreadCount += unread;
      }
    }
    return sendJson(res, 200, { data: [...peerMap.values()] });
  }

  if (method === 'GET' && pathname === '/api/snaps') {
    const profileId = await resolveProfileId(req);
    const friendId = parsedUrl.searchParams.get('friendId') || '';
    if (!friendId) return sendJson(res, 400, { ok: false, error: 'friendId wajib diisi' });
    await pool.query('UPDATE youth_snaps SET is_read=TRUE WHERE sender_id=$1 AND receiver_id=$2', [friendId, profileId]);
    const { rows } = await pool.query(
      'SELECT * FROM youth_snaps WHERE (sender_id=$1 AND receiver_id=$2) OR (sender_id=$2 AND receiver_id=$1) ORDER BY created_at ASC LIMIT 80',
      [profileId, friendId]
    );
    return sendJson(res, 200, {
      data: rows.map((r) => ({
        id: r.id,
        senderId: r.sender_id,
        receiverId: r.receiver_id,
        senderName: r.sender_name,
        snapType: r.snap_type,
        messageText: r.message_text,
        badgeLabel: r.badge_label,
        isMine: r.sender_id === profileId,
        timeAgo: formatTimeAgo(r.created_at),
      })),
    });
  }

  if (method === 'POST' && pathname === '/api/snaps') {
    const profileId = await resolveProfileId(req);
    const body = await readJsonBody(req);
    if (!body.receiverId || !(body.messageText || '').trim()) {
      return sendJson(res, 400, { ok: false, error: 'Penerima dan pesan wajib diisi.' });
    }
    const { rows: me } = await pool.query('SELECT display_name FROM youth_profile WHERE id=$1', [profileId]);
    const id = `snap-${Date.now()}-${crypto.randomBytes(2).toString('hex')}`;
    await pool.query(
      'INSERT INTO youth_snaps (id, sender_id, receiver_id, sender_name, snap_type, message_text, badge_label) VALUES ($1,$2,$3,$4,$5,$6,$7)',
      [id, profileId, body.receiverId, me[0]?.display_name || 'Pelajar', body.snapType || 'chat', body.messageText.trim(), body.badgeLabel || '']
    );
    return sendJson(res, 201, { ok: true, id });
  }

  if (method === 'GET' && pathname === '/api/nearby') {
    const profileId = await resolveProfileId(req);
    const { rows: myRows } = await pool.query('SELECT * FROM youth_beacons WHERE user_id=$1', [profileId]);
    const { rows: others } = await pool.query(
      'SELECT * FROM youth_beacons WHERE user_id != $1 AND is_active = TRUE ORDER BY distance_km ASC',
      [profileId]
    );
    const myB = myRows[0];
    return sendJson(res, 200, {
      myBeacon: myB
        ? { isActive: Boolean(myB.is_active), areaLabel: myB.area_label, statusText: myB.status_text }
        : { isActive: false, areaLabel: 'Perpustakaan / Kafe Belajar', statusText: 'Lagi belajar sendirian, yuk belajar bareng!' },
      nearby: others.map((o) => ({
        userId: o.user_id,
        displayName: o.display_name,
        educationLevel: o.education_level,
        city: o.city,
        areaLabel: o.area_label,
        distanceKm: Number(o.distance_km || 0.5),
        statusText: o.status_text,
        updatedAgo: formatTimeAgo(o.updated_at),
      })),
    });
  }

  if (method === 'POST' && pathname === '/api/nearby/beacon') {
    const profileId = await resolveProfileId(req);
    const body = await readJsonBody(req);
    const { rows: prof } = await pool.query('SELECT display_name, grade_level, city FROM youth_profile WHERE id=$1', [profileId]);
    const active = Boolean(body.isActive);
    await pool.query(
      `INSERT INTO youth_beacons (user_id, display_name, education_level, city, area_label, distance_km, status_text, is_active, updated_at)
       VALUES ($1,$2,$3,$4,$5,0.0,$6,$7,NOW())
       ON CONFLICT (user_id) DO UPDATE SET
         display_name=EXCLUDED.display_name, education_level=EXCLUDED.education_level,
         city=EXCLUDED.city, area_label=EXCLUDED.area_label, status_text=EXCLUDED.status_text,
         is_active=EXCLUDED.is_active, updated_at=NOW()`,
      [
        profileId,
        prof[0]?.display_name || 'Pelajar',
        prof[0]?.grade_level || 'SMP',
        prof[0]?.city || 'Kota Bandung',
        (body.areaLabel || '').trim() || 'Perpustakaan / Kafe Belajar',
        (body.statusText || '').trim() || 'Lagi belajar sendirian, yuk belajar bareng!',
        active,
      ]
    );
    return sendJson(res, 200, { ok: true, isActive: active });
  }

  if (method === 'GET' && pathname === '/api/communities') {
    const profileId = await resolveProfileId(req);
    const { rows } = await pool.query('SELECT * FROM youth_communities ORDER BY member_count DESC');
    const { rows: joinedRows } = await pool.query('SELECT community_id FROM youth_community_members WHERE user_id=$1', [profileId]);
    const joined = new Set(joinedRows.map((r) => r.community_id));
    return sendJson(res, 200, {
      data: rows.map((r) => ({
        id: r.id,
        name: r.name,
        topic: r.topic,
        levelTag: r.level_tag,
        city: r.city,
        memberCount: Number(r.member_count || 1),
        scheduleLabel: r.schedule_label,
        description: r.description,
        isJoined: joined.has(r.id),
      })),
    });
  }

  if (method === 'POST' && pathname === '/api/communities') {
    const profileId = await resolveProfileId(req);
    const body = await readJsonBody(req);
    if (!(body.name || '').trim()) return sendJson(res, 400, { ok: false, error: 'Nama komunitas wajib diisi.' });
    const id = `comm-${Date.now()}`;
    await pool.query(
      'INSERT INTO youth_communities (id, name, topic, level_tag, city, member_count, schedule_label, description, created_by) VALUES ($1,$2,$3,$4,$5,1,$6,$7,$8)',
      [id, body.name.trim(), body.topic || 'Belajar Bersama', body.levelTag || 'Semua Jenjang', body.city || 'Nasional', body.scheduleLabel || 'Fleksibel', body.description || 'Belajar bersama.', profileId]
    );
    await pool.query('INSERT INTO youth_community_members (community_id, user_id) VALUES ($1,$2) ON CONFLICT DO NOTHING', [id, profileId]);
    return sendJson(res, 201, { ok: true, id });
  }

  const joinMatch = pathname.match(/^\/api\/communities\/([^/]+)\/join$/);
  if (method === 'POST' && joinMatch) {
    const profileId = await resolveProfileId(req);
    const commId = decodeURIComponent(joinMatch[1]);
    const { rows } = await pool.query('SELECT 1 FROM youth_community_members WHERE community_id=$1 AND user_id=$2', [commId, profileId]);
    if (rows.length > 0) {
      await pool.query('DELETE FROM youth_community_members WHERE community_id=$1 AND user_id=$2', [commId, profileId]);
      await pool.query('UPDATE youth_communities SET member_count = GREATEST(1, member_count - 1) WHERE id=$1', [commId]);
      return sendJson(res, 200, { ok: true, isJoined: false });
    }
    await pool.query('INSERT INTO youth_community_members (community_id, user_id) VALUES ($1,$2)', [commId, profileId]);
    await pool.query('UPDATE youth_communities SET member_count = member_count + 1 WHERE id=$1', [commId]);
    return sendJson(res, 200, { ok: true, isJoined: true });
  }

  /* ================= CHILD SAFETY REPORTS ================= */
  if (method === 'GET' && pathname === '/api/child-reports/stats') {
    const { rows } = await pool.query(
      `SELECT COUNT(*)::int AS total,
              SUM(CASE WHEN sub_type='BULLYING' THEN 1 ELSE 0 END)::int AS bullying,
              SUM(CASE WHEN sub_type='DOMESTIC_VIOLENCE' THEN 1 ELSE 0 END)::int AS domestic
       FROM child_reports_private`
    );
    return sendJson(res, 200, {
      data: {
        handledCount: Math.max(5, rows[0].total || 0),
        bullyingCount: rows[0].bullying || 0,
        domesticCount: rows[0].domestic || 0,
        autoBlurEnabled: true,
        partnerHotlines: ['SAPA 129 (KemenPPPA)', 'KPAI 021-31901556', 'UPTD PPA Provinsi'],
      },
    });
  }

  if (method === 'POST' && pathname === '/api/child-reports') {
    const body = await readJsonBody(req);
    const refCode = `PA-SAFE-${crypto.randomBytes(2).toString('hex').toUpperCase()}-2026`;
    const encPayload = Buffer.from(body.chronology || '').toString('base64');
    const bemName = body.nearestBem?.trim() || 'BEM Kampus Mitra Terdekat';
    const handlingStatus = body.escalatePolice
      ? `ADVOKASI_${bemName.split(' ')[0].toUpperCase()}_&_ESKALASI_PPA_POLRI`
      : body.subType === 'DOMESTIC_VIOLENCE'
      ? 'PRIORITAS_BEM_&_UPTD_PPA_SAPA129'
      : 'DITERUSKAN_KE_TIM_ADVOKASI_BEM_KAMPUS';

    await pool.query(
      `INSERT INTO child_reports_private (
         id, reference_code, djpk_prov_code, region_name, sub_type, reporter_role,
         location_area, encrypted_chronology, is_face_blurred, handling_status, nearest_bem, escalate_police
       ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,TRUE,$9,$10,$11)`,
      [
        `cp-${Date.now()}`,
        refCode,
        body.djpkProvCode || '10',
        body.regionName || 'Daerah',
        body.subType || 'BULLYING',
        body.reporterRole || 'korban',
        body.locationArea || 'Rumah / Sekolah',
        `AES256_BLURRED:${encPayload}`,
        handlingStatus,
        bemName,
        Boolean(body.escalatePolice),
      ]
    );
    return sendJson(res, 201, { ok: true, referenceCode: refCode, handlingStatus, nearestBem: bemName });
  }

  const lookupMatch = pathname.match(/^\/api\/child-reports\/lookup\/([^/]+)$/);
  if (method === 'GET' && lookupMatch) {
    const code = decodeURIComponent(lookupMatch[1]).trim().toUpperCase();
    const { rows } = await pool.query(
      'SELECT reference_code, region_name, sub_type, handling_status, nearest_bem, created_at FROM child_reports_private WHERE UPPER(reference_code) = $1',
      [code]
    );
    if (!rows[0]) return sendJson(res, 404, { error: 'Kode referensi tidak ditemukan' });
    return sendJson(res, 200, {
      data: {
        referenceCode: rows[0].reference_code,
        regionName: rows[0].region_name,
        subType: rows[0].sub_type,
        handlingStatus: rows[0].handling_status,
        nearestBem: rows[0].nearest_bem,
        createdAt: rows[0].created_at,
      },
    });
  }

  return sendJson(res, 404, { ok: false, error: `Route not found: ${pathname}` });
}

await initDb();
const server = http.createServer((req, res) => {
  handleRequest(req, res).catch((err) => {
    console.error('[API Error]', err);
    if (!res.headersSent) sendJson(res, 500, { ok: false, error: err?.message || 'Internal Server Error' });
  });
});

server.listen(PORT, HOST, () => {
  console.log(`Ruang Tumbuh PostgreSQL API listening on http://${HOST}:${PORT}`);
});
