import crypto from 'node:crypto';
import type { IncomingMessage } from 'node:http';
import { fromNodeHeaders } from 'better-auth/node';
import { getYouthAuth } from './auth';
import { ensureSocialYouthUser, userPayload } from './youthAuthBridge';

type Provider = 'google' | 'discord' | 'github';
type Flow = { challenge: string; platform: 'web' | 'native'; expires: number };
type Ticket = Flow & { authUser: { id: string; email: string; name: string; emailVerified: boolean }; token: string };
const flows = new Map<string, Flow>();
const tickets = new Map<string, Ticket>();

export function mobileOAuthProviders(): Record<Provider, boolean> {
  return {
    google: Boolean(process.env.GOOGLE_CLIENT_ID && process.env.GOOGLE_CLIENT_SECRET),
    discord: Boolean(process.env.DISCORD_CLIENT_ID && process.env.DISCORD_CLIENT_SECRET),
    github: Boolean(process.env.GITHUB_CLIENT_ID && process.env.GITHUB_CLIENT_SECRET),
  };
}

function callbackLocation(platform: Flow['platform'], query: string) {
  const web = process.env.RANU_MOBILE_WEB_CALLBACK_URL || 'http://localhost:5174/auth.html';
  const base = platform === 'web' ? web : 'ranu://auth';
  return `${base}${base.includes('?') ? '&' : '?'}${query}`;
}

export function beginMobileOAuth(url: URL) {
  const provider = url.searchParams.get('provider') as Provider | null;
  const challenge = url.searchParams.get('challenge') || '';
  const platform = url.searchParams.get('platform');
  if (!provider || !Object.prototype.hasOwnProperty.call(mobileOAuthProviders(), provider)) {
    return { status: 400, html: 'Penyedia login tidak dikenal.' };
  }
  if (!mobileOAuthProviders()[provider]) return { status: 503, html: `${provider} belum dikonfigurasi di server.` };
  if (!/^[A-Za-z0-9_-]{43}$/.test(challenge) || (platform !== 'web' && platform !== 'native')) {
    return { status: 400, html: 'Permintaan login tidak valid.' };
  }
  const flowId = crypto.randomBytes(24).toString('base64url');
  flows.set(flowId, { challenge, platform, expires: Date.now() + 5 * 60_000 });
  const callbackURL = `${process.env.BETTER_AUTH_URL || 'http://localhost:5173'}/api/mobile-oauth/complete?flow=${flowId}`;
  const payload = JSON.stringify({ provider, callbackURL });
  return { status: 200, html: `<!doctype html><html lang="id"><meta charset="utf-8"><title>Masuk Ranu</title><body><p id="status">Menghubungkan akun ${provider}…</p><script>
    (async () => { try {
      const result = await fetch('/api/auth/sign-in/social', { method: 'POST', credentials: 'same-origin', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ ...${payload}, disableRedirect: true }) });
      const data = await result.json();
      if (!result.ok || !data.url) throw new Error(data.message || 'Login gagal dimulai.');
      window.location.assign(data.url);
    } catch (error) { document.getElementById('status').textContent = error.message || 'Login gagal dimulai.'; } })();
    </script></body></html>` };
}

export async function completeMobileOAuth(req: IncomingMessage, url: URL) {
  const flowId = url.searchParams.get('flow') || '';
  const flow = flows.get(flowId);
  flows.delete(flowId);
  if (!flow || flow.expires < Date.now()) return { status: 400, message: 'Sesi login kedaluwarsa.' };
  const session = await getYouthAuth().api.getSession({ headers: fromNodeHeaders(req.headers) });
  if (!session) return { status: 302, location: callbackLocation(flow.platform, 'error=login_gagal') };
  const ticketId = crypto.randomBytes(32).toString('base64url');
  tickets.set(ticketId, {
    ...flow,
    authUser: {
      id: session.user.id,
      email: session.user.email,
      name: session.user.name,
      emailVerified: session.user.emailVerified,
    },
    token: session.session.token,
    expires: Date.now() + 90_000,
  });
  return { status: 302, location: callbackLocation(flow.platform, `ticket=${ticketId}`) };
}

export function exchangeMobileOAuth(body: Record<string, unknown>) {
  const ticketId = String(body.ticket || '');
  const verifier = String(body.verifier || '');
  const ticket = tickets.get(ticketId);
  tickets.delete(ticketId);
  if (!ticket || ticket.expires < Date.now()) {
    return { status: 401, body: { ok: false, error: 'Tautan login sudah kedaluwarsa. Coba lagi.' } };
  }
  const received = crypto.createHash('sha256').update(verifier).digest('base64url');
  const expected = Buffer.from(ticket.challenge);
  const actual = Buffer.from(received);
  if (expected.length !== actual.length || !crypto.timingSafeEqual(expected, actual)) {
    return { status: 401, body: { ok: false, error: 'Verifikasi login gagal.' } };
  }
  try {
    const { user, isNew } = ensureSocialYouthUser(ticket.authUser);
    return { status: 200, body: { ok: true, token: ticket.token, user: userPayload(user), needsOnboarding: isNew } };
  } catch (error) {
    return { status: 409, body: { ok: false, error: error instanceof Error ? error.message : 'Akun belum dapat ditautkan.' } };
  }
}
