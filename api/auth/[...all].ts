import { toNodeHandler } from "better-auth/node";
import { auth } from "../../lib/auth.js";

export default toNodeHandler(auth);

// Better Auth reads the raw request body to validate and parse auth payloads.
export const config = {
  api: {
    bodyParser: false,
  },
};
