import { toNodeHandler } from "better-auth/node";
import { auth } from "../../../lib/auth.js";

// Explicit nested route for Better Auth Infrastructure's /dash/* endpoints.
// This avoids relying on Vercel's parent catch-all for nested paths.
export default toNodeHandler(auth);

export const config = {
  api: {
    bodyParser: false,
  },
};
