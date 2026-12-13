import crypto from 'node:crypto';
import type { IncomingMessage } from 'node:http';
import { fromNodeHeaders } from 'better-auth/node';
import { db, hashPassword } from './db';
import { ensureYouthAuthReady, getYouthAuth } from './auth';

type AuthResult = { status: number; body: Record<string, unknown> };
type YouthUser = { id: string; username: string; display_name: string; role: string; password_hash: string; better_auth_user_id: string | null };
const requestYouthId = new WeakMap<IncomingMessage, string>();

export function migrateYouthAuthLink() {
  const columns = db.prepare('PRAGMA table_info(youth_users)').all() as Array<{ name: string }>;
  if (!columns.some((column) => column.name === 'better_auth_user_id')) {
    db.exec('ALTER TABLE youth_users ADD COLUMN better_auth_user_id TEXT');
  }
}

export function authEmail(username: string) {
  const normalized = username.trim().toLowerCase();
  if (normalized.includes('@')) return normalized;
  return `${crypto.createHash('sha256').update(normalized).digest('hex').slice(0,32)}@ranu.test`;
}

async function authRequest(path: string, body: Record<string, unknown>, authorization?: string) {
  await ensureYouthAuthReady();
  const headers = new Headers({ 'content-type': 'application/json', origin: 'http://localhost:5173' });
  if (authorization) headers.set('authorization', authorization);
  const response = await getYouthAuth().handler(new Request(`http://localhost:5173/api/auth/${path}`, {
    method: 'POST', headers, body: JSON.stringify(body)
  }));
  const data = await response.json().catch(() => ({})) as Record<string, unknown>;
  return { response, data };
}

async function signIn(username: string, password: string) {
  const { response, data } = await authRequest('sign-in/email', { email: authEmail(username), password });
  return { status: response.status, token: response.headers.get('set-auth-token'), data };
}

export function userPayload(user: YouthUser) {
  return { id: user.id, username: user.username, displayName: user.display_name, role: user.role, isGuest: false };
}

export function ensureSocialYouthUser(authUser: { id: string; email: string; name: string; emailVerified: boolean }) {
  const email = authUser.email.trim().toLowerCase();
  if (!email || !authUser.emailVerified) throw new Error('Penyedia akun harus memverifikasi alamat email.');
  const linked = db.prepare('SELECT * FROM youth_users WHERE better_auth_user_id = ?').get(authUser.id) as YouthUser | undefined;
  if (linked) return { user: linked, isNew: false };
  const previous = db.prepare('SELECT * FROM youth_users WHERE username = ?').get(email) as YouthUser | undefined;
  if (previous) {
    if (!previous.better_auth_user_id) throw new Error('Masuk dengan kata sandi lama terlebih dahulu untuk memindahkan akun ini.');
    throw new Error('Email sudah terhubung ke akun lain.');
  }
  const id = `usr-${crypto.randomBytes(6).toString('hex')}`;
  const name = authUser.name.trim() || email.split('@')[0];
  const now = new Date().toISOString();
  db.prepare('INSERT INTO youth_users (id, username, password_hash, display_name, role, created_at, better_auth_user_id) VALUES (?, ?, ?, ?, ?, ?, ?)')
    .run(id, email, 'social-only', name, 'pelajar', now, authUser.id);
  db.prepare(`INSERT INTO youth_profile (id, display_name, grade_level, education_level, major_track, city, nearest_bem,
    xp, coins, streak_days, english_words_mastered, completed_lessons_json, bookmarked_comp_ids_json, notify_courses_json, updated_at)
    VALUES (?, ?, 'SMP', 'SMP', 'Umum', 'Kota Bandung', 'BEM setempat', 60, 50, 1, 0, '[]', '[]', '[]', ?)`)
    .run(id, name, now);
  return { user: { id, username: email, display_name: name, role: 'pelajar', password_hash: 'social-only', better_auth_user_id: authUser.id }, isNew: true };
}

export async function registerYouth(body: Record<string, unknown>): Promise<AuthResult> {
  const username = String(body.username || '').trim().toLowerCase();
  const password = String(body.password || '');
  const displayName = String(body.displayName || '').trim();
  if (username.length < 3 || password.length < 6 || !displayName) {
    return { status: 400, body: { ok: false, error: 'Email/username min. 3 karakter, kata sandi min. 6 karakter, dan nama lengkap wajib diisi.' } };
  }
  if (db.prepare('SELECT id FROM youth_users WHERE username = ?').get(username)) {
    return { status: 409, body: { ok: false, error: 'Akun sudah terdaftar. Silakan masuk.' } };
  }
  const { response, data } = await authRequest('sign-up/email', {
    name: displayName, email: authEmail(username), password
  });
  if (!response.ok) return { status: response.status, body: { ok: false, error: String(data.message || 'Gagal membuat akun.') } };
  const authUser = data.user as { id?: string } | undefined;
  if (!authUser?.id) return { status: 502, body: { ok: false, error: 'Respons autentikasi tidak lengkap.' } };
  const id = `usr-${crypto.randomBytes(6).toString('hex')}`;
  const now = new Date().toISOString();
  const level = String(body.educationLevel || 'SMP');
  const major = String(body.majorTrack || 'Umum');
  db.prepare('INSERT INTO youth_users (id, username, password_hash, display_name, role, created_at, better_auth_user_id) VALUES (?, ?, ?, ?, ?, ?, ?)')
    .run(id, username, 'better-auth-managed', displayName, 'pelajar', now, authUser.id);
  db.prepare(`INSERT INTO youth_profile (id, display_name, grade_level, education_level, major_track, city, nearest_bem,
    xp, coins, streak_days, english_words_mastered, completed_lessons_json, bookmarked_comp_ids_json, notify_courses_json, updated_at)
    VALUES (?, ?, ?, ?, ?, ?, ?, 60, 50, 1, 0, '[]', '[]', '[]', ?)`).run(
    id, displayName, `${level}${major !== 'Umum' ? ` • ${major}` : ''}`, level, major,
    String(body.city || 'Kota Bandung'), String(body.nearestBem || 'BEM setempat'), now
  );
  const signed = await signIn(username, password);
  if (!signed.token) return { status: 502, body: { ok: false, error: 'Akun dibuat, tetapi sesi belum tersedia. Silakan masuk.' } };
  return { status: 201, body: { ok: true, token: signed.token, user: userPayload({ id, username, display_name: displayName, role: 'pelajar', password_hash: '', better_auth_user_id: authUser.id }) } };
}

export async function loginYouth(body: Record<string, unknown>): Promise<AuthResult> {
  const username = String(body.username || '').trim().toLowerCase();
  const password = String(body.password || '');
  const user = db.prepare('SELECT * FROM youth_users WHERE username = ?').get(username) as YouthUser | undefined;
  if (!user) return { status: 401, body: { ok: false, error: 'Username atau kata sandi salah.' } };
  if (!user.better_auth_user_id) {
    if (user.password_hash !== hashPassword(password)) {
      return { status: 401, body: { ok: false, error: 'Username atau kata sandi salah.' } };
    }
    const { response, data } = await authRequest('sign-up/email', {
      name: user.display_name, email: authEmail(username), password
    });
    if (!response.ok) return { status: 409, body: { ok: false, error: 'Migrasi akun belum berhasil. Hubungi pengelola.' } };
    const authId = (data.user as { id?: string } | undefined)?.id;
    if (!authId) return { status: 502, body: { ok: false, error: 'Migrasi akun belum lengkap.' } };
    db.prepare('UPDATE youth_users SET better_auth_user_id = ?, password_hash = ? WHERE id = ?')
      .run(authId, 'better-auth-managed', user.id);
  }
  const signed = await signIn(username, password);
  if (!signed.token) return { status: 401, body: { ok: false, error: 'Username atau kata sandi salah.' } };
  return { status: 200, body: { ok: true, token: signed.token, user: userPayload(user) } };
}

export async function currentYouth(req: IncomingMessage) {
  await ensureYouthAuthReady();
  const session = await getYouthAuth().api.getSession({ headers: fromNodeHeaders(req.headers) });
  if (!session) return null;
  const user = db.prepare('SELECT * FROM youth_users WHERE better_auth_user_id = ?').get(session.user.id) as YouthUser | undefined;
  if (!user) return null;
  requestYouthId.set(req, user.id);
  return user;
}

export function youthIdForRequest(req: IncomingMessage) {
  return requestYouthId.get(req);
}

export async function logoutYouth(req: IncomingMessage) {
  await authRequest('sign-out', {}, req.headers.authorization);
}
