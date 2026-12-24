// GHOST RELAY design editor server (D-058). Serves the editor's page and a
// small JSON API over the game's room files. Run locally with `npm run dev`
// (no sign-in on this PC) or on the NAS behind Google sign-in.
//
// Env: DATA_ROOT (the GhostRelay checkout, default ../..), PORT (8090),
// BASE ("/" or e.g. "/gr-editor/"), GOOGLE_CLIENT_ID, EDITOR_ALLOWED_EMAILS
// (comma separated), SESSION_SECRET, COOKIE_SECURE=1 behind https.
import fs from "node:fs";
import http from "node:http";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { authConfig, setCookie, makeSession, verifyGoogle, who, isLocal } from "./auth.ts";
import { Store } from "./store.ts";
import { RoomArt } from "./roomArt.ts";
import { Renders } from "./renders.ts";
import * as Git from "./git.ts";
import { SpecError } from "../../shared/schema.ts";

const here = path.dirname(fileURLToPath(import.meta.url));
const EDITOR = path.resolve(here, "..", "..");
const ROOT = path.resolve(process.env.DATA_ROOT ?? path.join(EDITOR, ".."));
const PORT = Number(process.env.PORT ?? 8090);
const BASE = (process.env.BASE ?? "/").replace(/\/?$/, "/");
const DIST = path.join(EDITOR, "client", "dist");
const MAX_BODY = 64 << 20;

const cfg = authConfig(process.env, BASE);
const store = new Store(ROOT, path.join(EDITOR, "editor-backup"));
const art = new RoomArt(ROOT, path.resolve(EDITOR, "../scripts/room_art"));
const renders = new Renders(ROOT, (id) => store.roomDir(id));   // re-rendering unpainted cameras on save (D-310)

const TYPES: Record<string, string> = {
  ".html": "text/html; charset=utf-8", ".js": "text/javascript", ".css": "text/css", ".png": "image/png",
  ".glb": "model/gltf-binary", ".gltf": "model/gltf+json", ".bin": "application/octet-stream", ".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".ogv": "video/ogg", ".wav": "audio/wav", ".ogg": "audio/ogg", ".mp3": "audio/mpeg", ".json": "application/json", ".svg": "image/svg+xml", ".ico": "image/x-icon",
};

function send(res: http.ServerResponse, code: number, body: unknown): void {
  const data = typeof body === "string" ? body : JSON.stringify(body);
  res.writeHead(code, { "Content-Type": "application/json", "Cache-Control": "no-store" });
  res.end(data);
}

function readBody(req: http.IncomingMessage): Promise<Buffer> {
  return new Promise((ok, bad) => {
    const parts: Buffer[] = [];
    let n = 0;
    req.on("data", (c: Buffer) => {
      n += c.length;
      if (n > MAX_BODY) {
        bad(new Error("too large"));
        req.destroy();
      } else parts.push(c);
    });
    req.on("end", () => ok(Buffer.concat(parts)));
    req.on("error", bad);
  });
}

async function json(req: http.IncomingMessage): Promise<unknown> {
  return JSON.parse((await readBody(req)).toString("utf8") || "null");
}

function serveFile(res: http.ServerResponse, file: string, cache = "no-cache"): void {
  res.writeHead(200, { "Content-Type": TYPES[path.extname(file)] ?? "application/octet-stream", "Cache-Control": cache });
  fs.createReadStream(file).pipe(res);
}

async function api(req: http.IncomingMessage, res: http.ServerResponse, route: string, user: string | null): Promise<void> {
  const m = req.method ?? "GET";
  // Signing in is open; everything else needs a user.
  if (route === "me" && m === "GET") {
    return send(res, 200, { user, local: isLocal(req), clientId: cfg.clientId, root: user ? ROOT : undefined });
  }
  if (route === "login" && m === "POST") {
    const body = (await json(req)) as { credential?: string };
    const email = typeof body?.credential === "string" ? await verifyGoogle(body.credential, cfg) : null;
    if (!email) return send(res, 403, { error: "This Google account may not use the editor." });
    setCookie(res, makeSession(email, cfg.secret), cfg);
    return send(res, 200, { user: email });
  }
  if (route === "logout" && m === "POST") {
    setCookie(res, "", cfg, 0);
    return send(res, 200, { ok: true });
  }
  if (!user) return send(res, 401, { error: "sign in first" });

  const parts = route.split("/");
  if (parts[0] === "room-art") {
    if (!isLocal(req) || cfg.clientId) return send(res, 403, { error: "Local editor only" });
    if (parts.length === 1 && m === "GET") {
      const file = path.resolve(EDITOR, "../scripts/room_art/profiles.json");
      return send(res, 200, JSON.parse(fs.readFileSync(file, "utf8")));
    }
    const [, id, key, name] = parts;
    if (parts.length === 2 && m === "GET") return send(res, 200, art.status(id));
    if ((parts.length === 2 || (parts.length === 4 && name === "install")) && m === "POST") {
      if (req.headers["content-type"]?.split(";")[0] !== "application/json" ||
          (req.headers.origin && new URL(req.headers.origin).host !== req.headers.host))
        return send(res, 403, { error: "Use the local editor" });
      if (name === "install") return send(res, 200, art.install(store,id,key));
      return send(res, 202, art.start(id, await json(req)));
    }
    const file = parts.length === 4 && m === "GET" && art.file(id, key, name);
    if (!file) return send(res, 404, { error: "No such build output" });
    return serveFile(res, file, "no-store");
  }
  if (route === "rooms" && m === "GET") return send(res, 200, store.listRooms());
  if (parts[0] === "rooms" && parts.length === 2) {
    const id = parts[1];
    if (m === "GET") return send(res, 200, { spec: store.readSpec(id), files: store.roomFiles(id), renders: renders.record(id) });
    if (m === "PUT") {
      const raw = await json(req);
      let prev = null;
      try { prev = store.readSpec(id); } catch { /* a new room */ }
      const spec = store.writeSpec(id, raw);
      return send(res, 200, { spec, ...renders.saved(id, prev, spec), renders: renders.record(id) });
    }
    if (m === "DELETE") {
      store.deleteRoom(id);
      return send(res, 200, { ok: true });
    }
  }
  if (parts[0] === "rooms" && parts[2] === "renders" && parts.length === 3 && m === "GET") {   // D-310
    return send(res, 200, { ...renders.status(parts[1]), renders: renders.record(parts[1]), files: store.roomFiles(parts[1]) });
  }
  if (parts[0] === "rooms" && parts[2] === "rename" && parts.length === 3 && m === "POST") {
    const { to } = (await json(req)) as { to?: unknown };
    if (typeof to !== "string") return send(res, 400, { error: "expected the new name" });
    store.renameRoom(parts[1], to);
    return send(res, 200, { ok: true });
  }
  if (parts[0] === "rooms" && parts[2] === "files" && parts.length === 4) {
    if (m === "PUT") {
      const length = store.writePng(parts[1], parts[3], await readBody(req));
      const cam = /^cam_([a-z0-9]+)\.png$/.exec(parts[3]);   // an exported render shows the room as saved (D-310)
      if (cam) renders.uploaded(parts[1], cam[1]);
      return send(res, 200, { files: store.roomFiles(parts[1]), ...(length !== undefined ? { length } : {}) });
    }
    if (m === "DELETE") {
      store.deletePng(parts[1], parts[3]);
      return send(res, 200, { files: store.roomFiles(parts[1]) });
    }
  }
  if (route === "combat") {
    if (m === "GET") return send(res, 200, store.combat());
    if (m === "PUT") return send(res, 200, store.combat(await json(req)));
  }
  if (route === "world") {
    if (m === "GET") return send(res, 200, store.readWorld());
    if (m === "PUT") return send(res, 200, store.writeWorld(await json(req)));
  }
  if (route === "library") {
    if (m === "GET") return send(res, 200, store.readLibrary());
    if (m === "PUT") return send(res, 200, store.writeLibrary(await json(req)));
  }
  if (route === "media" && m === "GET") return send(res, 200, store.listMedia());
  if (parts[0] === "scenes" && parts.length === 2 && m === "PUT") {
    return send(res, 200, { file: store.writeScene(parts[1], await readBody(req)) });
  }
  if (route === "models" && m === "GET") return send(res, 200, store.listModels());
  if (parts[0] === "models" && parts.length === 2 && m === "PUT") {
    return send(res, 200, { path: store.writeModel(parts[1], await readBody(req)) });
  }
  if (parts[0] === "models" && parts.length === 3 && m === "PUT") {   // into a folder (D-194): props or items
    return send(res, 200, { path: store.writeModel(parts[2], await readBody(req), parts[1]) });
  }
  if (route === "asset" && m === "GET") {
    const url = new URL(req.url ?? "", "http://x");
    const file = store.assetPath(url.searchParams.get("path") ?? "");
    if (!file) return send(res, 404, { error: "no such asset" });
    return serveFile(res, file);
  }
  // The same, by path (D-067): a .gltf finds its .bin and textures beside it.
  if (parts[0] === "files" && parts.length > 1 && m === "GET") {
    const file = store.assetPath(parts.slice(1).map(decodeURIComponent).join("/"));
    if (!file) return send(res, 404, { error: "no such asset" });
    return serveFile(res, file);
  }
  if (route === "git/status" && m === "GET") return send(res, 200, await Git.status(ROOT, true));
  if (route === "git/pull" && m === "POST") return send(res, 200, { out: await Git.pull(ROOT) });
  if (route === "git/push" && m === "POST") {
    const body = (await json(req)) as { message?: string };
    const msg = typeof body?.message === "string" && body.message.trim() ? body.message.trim().slice(0, 500) : "Editor changes";
    return send(res, 200, { out: await Git.commitAndPush(ROOT, msg, user) });
  }
  send(res, 404, { error: "no such route" });
}

const server = http.createServer(async (req, res) => {
  try {
    const url = new URL(req.url ?? "/", "http://x");
    let p = decodeURIComponent(url.pathname);
    if (!p.startsWith(BASE)) {
      if (p === BASE.slice(0, -1)) {
        res.writeHead(302, { Location: BASE });
        return void res.end();
      }
      return send(res, 404, { error: "not here" });
    }
    p = p.slice(BASE.length);
    const user = who(req, cfg);
    if (p.startsWith("api/")) return await api(req, res, p.slice(4).replace(/\/$/, ""), user);
    // The page: built files, else index.html (one-page app).
    const file = path.join(DIST, ...p.split("/").filter((s) => s && s !== ".."));
    if (p && fs.existsSync(file) && fs.statSync(file).isFile()) return serveFile(res, file, "public, max-age=31536000, immutable");
    const index = path.join(DIST, "index.html");
    if (!fs.existsSync(index)) return send(res, 503, { error: "client not built: npm run build (or use npm run dev)" });
    serveFile(res, index);
  } catch (e) {
    const msg = e instanceof Error ? e.message : String(e);
    send(res, e instanceof SpecError || /bad|allowed|not a|must|no such|names|expected/.test(msg) ? 400 : 500, { error: msg });
  }
});

server.listen(PORT, () => {
  console.log(`GhostRelay editor on http://localhost:${PORT}${BASE}  (data: ${ROOT})`);
});
