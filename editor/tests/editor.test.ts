import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { deriveRoom, footprint, sanitizeSpec, sanitizeWorld, SpecError, toJson } from "../shared/schema.ts";
import { authConfig, makeSession, readSession } from "../server/src/auth.ts";
import { Store } from "../server/src/store.ts";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");
const ROOMS = ["hall", "office"];
const read = (p: string) => JSON.parse(fs.readFileSync(path.join(ROOT, p), "utf8"));

test("the real specs pass the checks unchanged", () => {
  for (const r of ROOMS) {
    const spec = read(`assets/rooms/${r}/spec.json`);
    assert.deepEqual(sanitizeSpec(spec), spec, r);
    assert.equal(JSON.stringify(Object.keys(sanitizeSpec(spec))), JSON.stringify(Object.keys(spec)), `${r} key order`);
  }
});

test("room.json derives exactly as build_room.py writes it", () => {
  for (const r of ROOMS) {
    const spec = read(`assets/rooms/${r}/spec.json`);
    assert.deepEqual(JSON.parse(toJson(deriveRoom(sanitizeSpec(spec)))), read(`assets/rooms/${r}/room.json`), r);
  }
});

test("bad specs are refused", () => {
  const spec = read("assets/rooms/office/spec.json");
  for (const bad of [
    { ...spec, id: "../x" },
    { ...spec, floor: [[0, 0], [1, 1]] },
    { ...spec, cameras: [] },
    { ...spec, props: [{ name: "x", pos: [0, 0, 0], size: [1, 1, 1], shape: "cone" }] },
    { ...spec, props: [{ name: "x", pos: [0, 0, 0], size: [1, 1, 1], model: "../../evil.glb" }] },
    { ...spec, lights: [{ pos: [0, "a", 0] }] },
  ]) assert.throws(() => sanitizeSpec(bad), SpecError);
  assert.throws(() => sanitizeWorld({ rooms: { "Bad Id": { pos: [0, 0] } } }), SpecError);
});

test("footprints: turned boxes and cylinders", () => {
  const box = footprint({ pos: [0, 0, 0], size: [2, 1, 1], rot: 90 });
  // Turned 90 degrees the 2 m side runs along z.
  const xs = box.map((p) => p[0]);
  const zs = box.map((p) => p[1]);
  assert.ok(Math.abs(Math.max(...xs) - 0.5) < 1e-9 && Math.abs(Math.max(...zs) - 1) < 1e-9);
  const cyl = footprint({ pos: [1, 0, 1], size: [1, 2, 1], shape: "cylinder" });
  assert.equal(cyl.length, 12);
  for (const [x, z] of cyl) assert.ok(Math.abs(Math.hypot(x - 1, z - 1) - 0.5) < 1e-9);
});

test("sessions: signed, expiring, allow-listed", () => {
  const cfg = authConfig({ SESSION_SECRET: "s3cret", EDITOR_ALLOWED_EMAILS: "Me@Example.com", GOOGLE_CLIENT_ID: "x" });
  const good = makeSession("me@example.com", "s3cret");
  assert.equal(readSession(good, cfg), "me@example.com");
  assert.equal(readSession(good.slice(0, -2) + "xx", cfg), null, "tampered");
  assert.equal(readSession(makeSession("other@example.com", "s3cret"), cfg), null, "not on the list");
  assert.equal(readSession(makeSession("me@example.com", "wrong"), cfg), null, "other secret");
  assert.equal(readSession(makeSession("me@example.com", "s3cret", Date.now() - 30 * 864e5), cfg), null, "expired");
  assert.equal(readSession(good, { ...cfg, secret: "" }), null, "no secret set: nobody");
});

test("the store writes spec and room.json, refuses bad files, keeps backups", () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "gr-editor-"));
  fs.cpSync(path.join(ROOT, "assets", "rooms", "office"), path.join(tmp, "assets", "rooms", "office"), {
    recursive: true, filter: (f) => !f.endsWith(".png") && !f.endsWith(".import"),
  });
  const store = new Store(tmp, path.join(tmp, "backup"));
  const spec = store.readSpec("office");
  spec.props!.push({ name: "drum", pos: [1, 0, 1], size: [0.6, 0.9, 0.6], shape: "cylinder", block: true, color: [0.5, 0.2, 0.1] });
  store.writeSpec("office", spec);
  const room = JSON.parse(fs.readFileSync(path.join(tmp, "assets/rooms/office/room.json"), "utf8"));
  assert.equal(room.obstacles.at(-1).length, 12, "the cylinder blocks as a 12-gon");
  assert.ok(fs.readdirSync(path.join(tmp, "backup")).length > 0, "the old files were kept");
  assert.throws(() => store.writeSpec("hall", spec), /match/);
  assert.throws(() => store.writePng("office", "evil.png", Buffer.from("x")), /allowed/);
  assert.throws(() => store.writePng("office", "cam_a.png", Buffer.from("notapng!")), /PNG/);
  assert.equal(store.assetPath("../secret"), null);
  assert.equal(store.assetPath("assets/../../x"), null);
  fs.rmSync(tmp, { recursive: true, force: true });
});
