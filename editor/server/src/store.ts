import { spawnSync } from "node:child_process";
import os from "node:os";
// The game's files the editor reads and writes (D-058), under DATA_ROOT (a
// GhostRelay checkout). Every write is checked, then written atomically;
// whatever it replaces or deletes is kept in editor-backup/ first.
import { tuning } from "../../shared/combat.ts";
import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { deriveRoom, ID_RE, sanitizeSpec, sanitizeWorld, toJson, type RoomSpec, type WorldMap } from "../../shared/schema.ts";
import { renameInEvents } from "../../shared/events.ts";
import { emptyLibrary, sanitizeLibrary, SCENE_RE, type Library } from "../../shared/library.ts";

export const PNG_RE = /^(cam_[a-z0-9]{1,16}(_depth|_art_depth|_glass|_behind|_paint(_[a-z0-9_]{1,32})?|_glassmask|_reflect(_[a-z][a-z0-9]{0,15})?)?|door_[a-z][a-z0-9_]{0,31}?(_frame)?)\.png$|^door_[a-z][a-z0-9_]{0,31}\.ogv$/;   // .ogv: a filmed door (D-300)
// Door paintings named by the door's place in the list (D-053), from before
// D-075: listed so the editor can show them, never written.
const OLD_DOOR_RE = /^[a-z][a-z0-9_]{0,31}_door_\d+(_frame)?\.png$/;
export const MODEL_RE = /^[a-z0-9_]{1,40}\.glb$/;
export const MODEL_FOLDERS = ["props", "items"];
const PNG_SIG = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);

// Godot import settings for room images: lossless, no mipmaps, never
// recompressed (as build_room.py and tools/paint_imports.gd write them).
const IMPORT = `[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="%s"

[params]

compress/mode=0
compress/high_quality=false
mipmaps/generate=false
detect_3d/compress_to=0
process/fix_alpha_border=false
`;

export class Store {
  constructor(readonly root: string, readonly backup: string) {}

  combat(raw?: unknown) {
    const file = path.join(this.root, "assets", "training", "combat.json");
    if (raw === undefined) return tuning(fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, "utf8")) : {});
    const data = tuning(raw);
    fs.mkdirSync(path.dirname(file), { recursive: true });
    this.atomic(file, toJson(data));
    return data;
  }

  roomsDir(): string {
    return path.join(this.root, "assets", "rooms");
  }

  roomDir(id: string): string {
    if (!ID_RE.test(id)) throw new Error("bad room id");
    return path.join(this.roomsDir(), id);
  }

  listRooms(): string[] {
    return fs.readdirSync(this.roomsDir(), { withFileTypes: true })
      .filter((d) => d.isDirectory() && ID_RE.test(d.name) && fs.existsSync(path.join(this.roomsDir(), d.name, "spec.json")))
      .map((d) => d.name)
      .sort();
  }

  readSpec(id: string): RoomSpec {
    return JSON.parse(fs.readFileSync(path.join(this.roomDir(id), "spec.json"), "utf8"));
  }

  /** The room's images and when each changed (the client refetches on change). */
  roomFiles(id: string): Record<string, number> {
    const out: Record<string, number> = {};
    const dir = this.roomDir(id);
    if (!fs.existsSync(dir)) return out;
    for (const f of fs.readdirSync(dir)) if (PNG_RE.test(f) || OLD_DOOR_RE.test(f)) out[f] = fs.statSync(path.join(dir, f)).mtimeMs;
    return out;
  }

  /** Saves a room: spec.json as sent (checked), room.json derived from it. */
  writeSpec(id: string, raw: unknown): RoomSpec {
    const spec = sanitizeSpec(raw);
    if (spec.id !== id) throw new Error("the spec's id must match the room");
    const dir = this.roomDir(id);
    fs.mkdirSync(dir, { recursive: true });
    this.atomic(path.join(dir, "spec.json"), toJson(spec));
    this.atomic(path.join(dir, "room.json"), toJson(deriveRoom(spec)));
    return spec;
  }

  deleteRoom(id: string): void {
    const dir = this.roomDir(id);
    if (!fs.existsSync(dir)) return;
    const to = path.join(this.backup, `${id}-${Date.now()}`);
    fs.mkdirSync(this.backup, { recursive: true });
    fs.cpSync(dir, to, { recursive: true });
    fs.rmSync(dir, { recursive: true, force: true });
  }

  /** Renames a room (D-198): its folder and its PSD sources move, its images'
   *  Godot import files follow (Godot imports them again on its next run), and
   *  every door, event and world-map entry that names it is changed. The old
   *  files go to the backup folder first. */
  renameRoom(from: string, to: string): void {
    const src = this.roomDir(from), dst = this.roomDir(to);
    if (!fs.existsSync(path.join(src, "spec.json"))) throw new Error("no such room");
    if (fs.existsSync(dst)) throw new Error(`there is already a room called ${to}`);
    fs.cpSync(src, path.join(this.backup, `${from}-${Date.now()}`), { recursive: true });
    fs.renameSync(src, dst);
    const sources = path.join(this.root, "assets", "source", "rooms");
    if (fs.existsSync(path.join(sources, from)) && !fs.existsSync(path.join(sources, to))) fs.renameSync(path.join(sources, from), path.join(sources, to));
    // Each image's .import names its file and where Godot keeps the import (file-md5 of its path).
    const oldRes = `res://assets/rooms/${from}/`, newRes = `res://assets/rooms/${to}/`;
    for (const f of fs.readdirSync(dst)) {
      if (!f.endsWith(".import")) continue;
      const file = path.join(dst, f);
      const name = f.slice(0, -".import".length);
      const hash = (r: string) => crypto.createHash("md5").update(r).digest("hex");
      const t = fs.readFileSync(file, "utf8")
        .split(`${name}-${hash(oldRes + name)}`).join(`${name}-${hash(newRes + name)}`)
        .split(oldRes).join(newRes);
      fs.writeFileSync(file, t);
    }
    // The room itself, then every room and the Library's events that name it.
    const spec = this.readSpec(to);
    spec.id = to;
    if (spec.events) spec.events = renameInEvents(spec.events, "room", from, to);
    this.writeSpec(to, spec);
    for (const id of this.listRooms()) {
      if (id === to) continue;
      const s = this.readSpec(id);
      const before = JSON.stringify(s);
      for (const d of s.doors ?? []) if (d.to === from) d.to = to;
      if (s.events) s.events = renameInEvents(s.events, "room", from, to);
      if (JSON.stringify(s) !== before) this.writeSpec(id, s);
    }
    const lib = this.readLibrary();
    if (lib.events.length) {
      const ev = renameInEvents(lib.events, "room", from, to);
      if (JSON.stringify(ev) !== JSON.stringify(lib.events)) this.writeLibrary({ ...lib, events: ev });
    }
    const w = this.readWorld();
    if (w.rooms[from]) {
      w.rooms = Object.fromEntries(Object.entries(w.rooms).map(([k, v]) => [k === from ? to : k, v]));
      this.writeWorld(w);
    }
  }

  readWorld(): WorldMap {
    const p = path.join(this.roomsDir(), "world.json");
    return fs.existsSync(p) ? JSON.parse(fs.readFileSync(p, "utf8")) : { rooms: {} };
  }

  writeWorld(raw: unknown): WorldMap {
    const w = sanitizeWorld(raw);
    this.atomic(path.join(this.roomsDir(), "world.json"), toJson(w));
    return w;
  }

  /** A room image (an export or a painting), with its Godot import settings. */
  writePng(id: string, name: string, data: Buffer): number | undefined {   // or a door video (D-300): returns its seconds
    if (!PNG_RE.test(name)) throw new Error("not an allowed image name");
    const video = name.endsWith(".ogv");
    if (video && data.toString("latin1", 0, 4) !== "OggS") data = toOgv(data);   // an MP4, MOV, WebM... (D-300)
    if (video ? data.length < 4 || data.toString("latin1", 0, 4) !== "OggS" : data.length < 8 || !data.subarray(0, 8).equals(PNG_SIG))
      throw new Error(video ? "not an Ogg Theora video (.ogv)" : "not a PNG");
    const dir = this.roomDir(id);
    if (!fs.existsSync(path.join(dir, "spec.json"))) throw new Error("no such room");
    const file = path.join(dir, name);
    this.atomic(file, data);
    const res = "res://" + path.relative(this.root, file).split(path.sep).join("/");
    if (!video && !fs.existsSync(file + ".import")) fs.writeFileSync(file + ".import", IMPORT.replace("%s", res));
    return video ? videoSeconds(file) : undefined;
  }

  deletePng(id: string, name: string): void {
    if (!PNG_RE.test(name)) throw new Error("not an allowed image name");
    const file = path.join(this.roomDir(id), name);
    if (!fs.existsSync(file)) return;
    this.keep(file);
    fs.rmSync(file);
    fs.rmSync(file + ".import", { force: true });
  }

  /** The Library (D-152): the game's item, mesh and enemy types, cinematics, panels and global events. */
  readLibrary(): Library {
    const p = path.join(this.root, "assets", "library.json");
    return fs.existsSync(p) ? sanitizeLibrary(JSON.parse(fs.readFileSync(p, "utf8"))) : emptyLibrary();
  }

  writeLibrary(raw: unknown): Library {
    const lib = sanitizeLibrary(raw);
    this.atomic(path.join(this.root, "assets", "library.json"), toJson(lib));
    return lib;
  }

  /** The files under a folder of assets/ with one of the endings, as paths inside it. */
  private listUnder(folder: string, endings: string[]): string[] {
    const base = path.join(this.root, "assets", folder);
    const out: string[] = [];
    const walk = (d: string) => {
      if (!fs.existsSync(d)) return;
      for (const e of fs.readdirSync(d, { withFileTypes: true })) {
        const p = path.join(d, e.name);
        if (e.isDirectory()) walk(p);
        else if (endings.some((x) => e.name.endsWith(x))) out.push(path.relative(base, p).split(path.sep).join("/"));
      }
    };
    walk(base);
    return out.sort();
  }

  /** What events and cinematics can name: pictures and videos, sounds, music. */
  listMedia(): { scenes: string[]; sounds: string[]; music: string[] } {
    const audio = [".wav", ".ogg", ".mp3"];
    return { scenes: this.listUnder("scenes", [".png", ".jpg", ".jpeg", ".ogv"]).filter((f) => SCENE_RE.test(f)), sounds: this.listUnder("sfx", audio), music: this.listUnder("music", audio) };
  }

  /** A cinematic's picture or video, into assets/scenes. */
  writeScene(name: string, data: Buffer): string {
    if (!SCENE_RE.test(name)) throw new Error("names: lower case, digits and _, ending .png, .jpg or .ogv");
    const ok = name.endsWith(".png") ? data.length > 8 && data.subarray(0, 8).equals(PNG_SIG)
      : name.endsWith(".ogv") ? data.length > 4 && data.toString("latin1", 0, 4) === "OggS"
        : data.length > 3 && data[0] === 0xff && data[1] === 0xd8;
    if (!ok) throw new Error("not a PNG, a JPEG or an Ogg video");
    const dir = path.join(this.root, "assets", "scenes");
    fs.mkdirSync(dir, { recursive: true });
    this.atomic(path.join(dir, name), data);
    return name;
  }

  /** The .glb models the editor can place: props, items, characters. */
  listModels(): string[] {
    const base = path.join(this.root, "assets", "models");
    const out: string[] = [];
    const walk = (d: string) => {
      if (!fs.existsSync(d)) return;
      for (const e of fs.readdirSync(d, { withFileTypes: true })) {
        const p = path.join(d, e.name);
        if (e.isDirectory()) walk(p);
        else if (e.name.endsWith(".glb")) out.push(path.relative(this.root, p).split(path.sep).join("/"));
      }
    };
    walk(base);
    return out.sort();
  }

  /** Writes an uploaded .glb into assets/models/props, or items (D-194). */
  writeModel(name: string, data: Buffer, folder = "props"): string {
    if (!MODEL_RE.test(name)) throw new Error("model names: lower case, digits, _ and .glb");
    if (!MODEL_FOLDERS.includes(folder)) throw new Error(`models go in ${MODEL_FOLDERS.join(" or ")}`);
    if (data.length < 12 || data.toString("latin1", 0, 4) !== "glTF") throw new Error("not a .glb");
    const dir = path.join(this.root, "assets", "models", folder);
    fs.mkdirSync(dir, { recursive: true });
    this.atomic(path.join(dir, name), data);
    return `assets/models/${folder}/${name}`;
  }

  /** A file under assets/ for the client to show (backdrops, models). */
  assetPath(rel: string): string | null {
    const norm = path.posix.normalize(rel);
    if (!norm.startsWith("assets/") || norm.includes("..")) return null;
    const p = path.join(this.root, ...norm.split("/"));
    return fs.existsSync(p) && fs.statSync(p).isFile() ? p : null;
  }

  private keep(file: string): void {
    const rel = path.relative(this.root, file);
    const to = path.join(this.backup, `${Date.now()}`, rel);
    fs.mkdirSync(path.dirname(to), { recursive: true });
    fs.copyFileSync(file, to);
  }

  private atomic(file: string, data: string | Buffer): void {
    if (fs.existsSync(file)) {
      const old = fs.readFileSync(file);
      if (Buffer.isBuffer(data) ? old.equals(data) : old.toString("utf8") === data) return;   // unchanged
      this.keep(file);
    }
    const tmp = `${file}.tmp-${process.pid}`;
    fs.writeFileSync(tmp, data);
    fs.renameSync(tmp, file);
  }
}


/** Any video ffmpeg reads, as Ogg Theora with Vorbis sound for Godot (D-300). Needs ffmpeg on the PATH. */
export function toOgv(data: Buffer): Buffer {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "gr-ogv-"));
  try {
    const src = path.join(dir, "in"), out = path.join(dir, "out.ogv");
    fs.writeFileSync(src, data);
    const r = spawnSync("ffmpeg", ["-y", "-v", "error", "-i", src, "-c:v", "libtheora", "-q:v", "8", "-c:a", "libvorbis", "-q:a", "5", out], { encoding: "utf8" });
    if (r.error) throw new Error("converting the video needs ffmpeg on the PATH");
    if (r.status !== 0 || !fs.existsSync(out)) throw new Error(`could not convert the video: ${(r.stderr || "").trim().split("\n").pop()}`);
    return fs.readFileSync(out);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

/** A video's length in seconds, from ffprobe (D-300); undefined without it. */
export function videoSeconds(file: string): number | undefined {
  const r = spawnSync("ffprobe", ["-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", file], { encoding: "utf8" });
  const s = parseFloat(r.stdout ?? "");
  return Number.isFinite(s) && s > 0 ? Math.round(s * 100) / 100 : undefined;
}
