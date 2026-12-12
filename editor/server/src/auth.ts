// Who may use the editor (D-058). On this PC (a loopback request with no proxy
// in front) nobody signs in. Anywhere else: Google sign-in, an allow-listed
// email, then a signed session cookie.
import crypto from "node:crypto";
import type { IncomingMessage, ServerResponse } from "node:http";
import { OAuth2Client } from "google-auth-library";

export const COOKIE = "gr_editor";
const DAYS = 14;

export interface AuthConfig {
  clientId: string;          // GOOGLE_CLIENT_ID
  allowed: string[];         // EDITOR_ALLOWED_EMAILS, lower case
  secret: string;            // SESSION_SECRET
  secure: boolean;           // cookie only over https (behind the NAS proxy)
  path: string;              // cookie path (the editor's base)
}

export function authConfig(env = process.env, base = "/"): AuthConfig {
  return {
    clientId: env.GOOGLE_CLIENT_ID ?? "",
    allowed: (env.EDITOR_ALLOWED_EMAILS ?? "").split(",").map((s) => s.trim().toLowerCase()).filter(Boolean),
    secret: env.SESSION_SECRET ?? "",
    secure: env.COOKIE_SECURE === "1",
    path: base,
  };
}

/** A request straight from this machine, not relayed by a proxy. */
export function isLocal(req: IncomingMessage): boolean {
  const a = req.socket.remoteAddress ?? "";
  const loop = a === "127.0.0.1" || a === "::1" || a === "::ffff:127.0.0.1";
  return loop && req.headers["x-forwarded-for"] === undefined && req.headers["x-real-ip"] === undefined;
}

function sign(payload: string, secret: string): string {
  return crypto.createHmac("sha256", secret).update(payload).digest("base64url");
}

export function makeSession(email: string, secret: string, now = Date.now()): string {
  const payload = Buffer.from(JSON.stringify({ email, exp: now + DAYS * 864e5 })).toString("base64url");
  return `${payload}.${sign(payload, secret)}`;
}

/** The email in a valid, unexpired session cookie, else null. */
export function readSession(value: string | undefined, cfg: AuthConfig, now = Date.now()): string | null {
  if (!value || !cfg.secret) return null;
  const [payload, mac] = value.split(".");
  if (!payload || !mac) return null;
  const want = Buffer.from(sign(payload, cfg.secret));
  const got = Buffer.from(mac);
  if (want.length !== got.length || !crypto.timingSafeEqual(want, got)) return null;
  try {
    const { email, exp } = JSON.parse(Buffer.from(payload, "base64url").toString());
    if (typeof email !== "string" || typeof exp !== "number" || exp < now) return null;
    return cfg.allowed.includes(email.toLowerCase()) ? email : null;   // dropped from the list: out at once
  } catch {
    return null;
  }
}

export function cookies(req: IncomingMessage): Record<string, string> {
  const out: Record<string, string> = {};
  for (const part of (req.headers.cookie ?? "").split(";")) {
    const i = part.indexOf("=");
    if (i > 0) out[part.slice(0, i).trim()] = decodeURIComponent(part.slice(i + 1).trim());
  }
  return out;
}

/** The signed-in user: "local" on this PC, an email, or null. */
export function who(req: IncomingMessage, cfg: AuthConfig): string | null {
  if (isLocal(req)) return "local";
  return readSession(cookies(req)[COOKIE], cfg);
}

export function setCookie(res: ServerResponse, value: string, cfg: AuthConfig, maxAge = DAYS * 86400): void {
  const parts = [`${COOKIE}=${value}`, `Path=${cfg.path}`, "HttpOnly", "SameSite=Strict", `Max-Age=${maxAge}`];
  if (cfg.secure) parts.push("Secure");
  res.setHeader("Set-Cookie", parts.join("; "));
}

let client: OAuth2Client | null = null;

/** Checks a Google ID token (from Google Identity Services); the email if it
 *  is verified and allowed, else null. */
export async function verifyGoogle(credential: string, cfg: AuthConfig): Promise<string | null> {
  if (!cfg.clientId || !cfg.secret) return null;
  client ??= new OAuth2Client(cfg.clientId);
  try {
    const ticket = await client.verifyIdToken({ idToken: credential, audience: cfg.clientId });
    const p = ticket.getPayload();
    const email = p?.email?.toLowerCase();
    if (!email || !p?.email_verified || !cfg.allowed.includes(email)) return null;
    return email;
  } catch {
    return null;
  }
}
