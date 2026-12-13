import { betterAuth } from 'better-auth';
import { bearer } from 'better-auth/plugins';
import { getMigrations } from 'better-auth/db/migration';
import { DatabaseSync } from 'node:sqlite';
import path from 'node:path';

let instance: ReturnType<typeof betterAuth> | undefined;
let migration: Promise<void> | undefined;

export function getYouthAuth() {
  const secret = process.env.BETTER_AUTH_SECRET;
  if (!secret || secret.length < 32) throw new Error('BETTER_AUTH_SECRET minimal 32 karakter diperlukan.');
  instance ??= betterAuth({
    database: new DatabaseSync(path.resolve(process.cwd(), 'data', 'ranu-auth.sqlite')),
    baseURL: process.env.BETTER_AUTH_URL || 'http://localhost:5173',
    secret,
    trustedOrigins: ['http://localhost:5174', 'http://127.0.0.1:5174'],
    emailAndPassword: { enabled: true, minPasswordLength: 6 },
    socialProviders: {
      ...(process.env.GOOGLE_CLIENT_ID && process.env.GOOGLE_CLIENT_SECRET ? {
        google: { clientId: process.env.GOOGLE_CLIENT_ID, clientSecret: process.env.GOOGLE_CLIENT_SECRET }
      } : {}),
      ...(process.env.DISCORD_CLIENT_ID && process.env.DISCORD_CLIENT_SECRET ? {
        discord: { clientId: process.env.DISCORD_CLIENT_ID, clientSecret: process.env.DISCORD_CLIENT_SECRET }
      } : {}),
      ...(process.env.GITHUB_CLIENT_ID && process.env.GITHUB_CLIENT_SECRET ? {
        github: { clientId: process.env.GITHUB_CLIENT_ID, clientSecret: process.env.GITHUB_CLIENT_SECRET, scope: ['user:email'] }
      } : {})
    },
    plugins: [bearer()],
  });
  return instance;
}

export function ensureYouthAuthReady() {
  const auth = getYouthAuth();
  migration ??= getMigrations(auth.options).then(({ runMigrations }) => runMigrations());
  return migration;
}
