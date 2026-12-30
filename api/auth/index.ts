import { toNodeHandler } from "better-auth/node";
import { auth } from "../../lib/auth.js";

const authHandler = toNodeHandler(auth);

/**
 * Vercel's [...all] route matches subpaths but not the /api/auth root.
 * Better Auth Infrastructure checks the configured base URL itself,
 * so expose a lightweight health response at that exact path.
 */
export default function handler(req: any, res: any) {
  const requestUrl = new URL(
    req.url ?? "/",
    `https://${req.headers.host ?? "localhost"}`,
  );

  if (
    req.method === "GET" &&
    (requestUrl.pathname === "/api/auth" ||
      requestUrl.pathname === "/api/auth/")
  ) {
    res.setHeader("Cache-Control", "no-store");
    return res.status(200).json({
      ok: true,
      service: "FitCheck Better Auth",
    });
  }

  return authHandler(req, res);
}

export const config = {
  api: {
    bodyParser: false,
  },
};
