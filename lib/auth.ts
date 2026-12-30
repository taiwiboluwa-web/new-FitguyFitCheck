import { betterAuth } from "better-auth";
import { dash } from "@better-auth/infra";
import { Pool } from "pg";

const databaseUrl = process.env.DATABASE_URL;
const authSecret = process.env.BETTER_AUTH_SECRET;

if (!databaseUrl) {
  throw new Error("DATABASE_URL is required to start FitCheck authentication.");
}
if (!authSecret || authSecret.length < 32) {
  throw new Error("BETTER_AUTH_SECRET must contain at least 32 characters.");
}

type AuthGlobal = typeof globalThis & { fitCheckAuthPool?: Pool };
const globalForAuth = globalThis as AuthGlobal;

const pool =
  globalForAuth.fitCheckAuthPool ??
  new Pool({
    connectionString: databaseUrl,
    max: 5,
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 10_000,
  });

globalForAuth.fitCheckAuthPool = pool;

const google =
  process.env.GOOGLE_CLIENT_ID && process.env.GOOGLE_CLIENT_SECRET
    ? {
        google: {
          clientId: process.env.GOOGLE_CLIENT_ID,
          clientSecret: process.env.GOOGLE_CLIENT_SECRET,
        },
      }
    : {};

const github =
  process.env.GITHUB_CLIENT_ID && process.env.GITHUB_CLIENT_SECRET
    ? {
        github: {
          clientId: process.env.GITHUB_CLIENT_ID,
          clientSecret: process.env.GITHUB_CLIENT_SECRET,
        },
      }
    : {};

export const auth = betterAuth({
  appName: "FitCheck",
  database: pool,
  secret: authSecret,
  baseURL: process.env.BETTER_AUTH_URL ?? "https://fitcheck-one-theta.vercel.app",
  trustedOrigins: [
    "https://fitcheck-one-theta.vercel.app",
    "https://fitcheck-git-main-taiwiboluwa-3003s-projects.vercel.app",
    "https://*.vercel.app",
    "http://localhost:3000",
    "http://localhost:5000",
  ],
  user: {
    deleteUser: { enabled: true },
  },
  emailAndPassword: {
    enabled: true,
    minPasswordLength: 8,
    maxPasswordLength: 128,
    autoSignIn: true,
  },
  socialProviders: {
    ...google,
    ...github,
  },
  plugins: [
    // Better Auth Infrastructure: user/session analytics, activity monitoring,
    // and audit events. The API key is read only on the server.
    dash({ apiKey: process.env.BETTER_AUTH_API_KEY }),
  ],
  advanced: {
    useSecureCookies: true,
  },
});
