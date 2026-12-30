import { createAuthClient } from "better-auth/client";

/**
 * Framework-agnostic Better Auth client for TypeScript consumers.
 * The Flutter application uses lib/services/better_auth_service.dart,
 * because Better Auth does not publish an official Dart client.
 */
export const authClient = createAuthClient({
  baseURL:
    typeof process !== "undefined" && process.env.BETTER_AUTH_URL
      ? process.env.BETTER_AUTH_URL
      : "https://fitcheck-one-theta.vercel.app",
});
