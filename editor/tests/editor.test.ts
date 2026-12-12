import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { constrainDoorZone, deriveRoom, doorZoneOk, footprint, inside, sanitizeSpec, sanitizeWorld, SpecError, toJson, type Poly } from "../shared/schema.ts";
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

test("doors stay on the floor or halfway through a wall", () => {
  for (const r of ROOMS) {
    const spec = read(`assets/rooms/${r}/spec.json`);
    for (const d of spec.doors) assert.ok(doorZoneOk(spec.floor, d.zone), `${r}'s own doors are valid`);
  }
  const floor: Poly = [[-4, 3], [4, 3], [4, -3], [-4, -3]];
  const door: Poly = [[-0.6, 3], [0.6, 3], [0.6, 2.45], [-0.6, 2.45]];
  // Dragged 2 m out through the wall: stops 0.1 m past it, shape kept.
  const out = constrainDoorZone(floor, door, door.map(([x, z]) => [x, z + 2]));
  assert.ok(doorZoneOk(floor, out));
  assert.ok(Math.abs(out[0][1] - 3.1) < 0.01, `stopped at ${out[0][1]}`);
  assert.ok(Math.abs(out[0][0] - out[1][0] + 1.2) < 1e-9, "same shape");
  // One point dragged far out: pulled back to the wall.
  const one = constrainDoorZone(floor, door, [[-0.6, 9], ...door.slice(1)]);
  assert.ok(doorZoneOk(floor, one) && one[0][1] <= 3.1 + 1e-9);
  // Inside the room it moves freely.
  const inside = door.map(([x, z]) => [x, z - 1] as [number, number]);
  assert.deepEqual(constrainDoorZone(floor, door, inside), inside);
});

test("floor shapes: simple, big enough; doors follow a smaller floor", async () => {
  const { floorOk, withFloor } = await import("../shared/schema.ts");
  assert.ok(floorOk([[-4, 3], [4, 3], [4, -3], [-4, -3]]));
  assert.ok(!floorOk([[-4, 3], [4, -3], [4, 3], [-4, -3]]), "a bow tie crosses itself");
  assert.ok(!floorOk([[0, 0], [0.5, 0], [0.5, 0.5]]), "too small");
  assert.ok(!floorOk([[0, 0], [4, 0], [4, 0], [0, 4]]), "two corners in one place");
  const spec = read("assets/rooms/office/spec.json");
  const s = withFloor(spec, [[-4, 2], [4, 2], [4, -3], [-4, -3]]);   // the door wall moves in 1 m
  assert.ok(doorZoneOk(s.floor, s.doors[0].zone), "the door was pulled in with its wall");
});

test("new things start as squares wholly inside the room, even an L-shaped one", async () => {
  const { fitSquare, squareAt, doorZoneOk } = await import("../shared/schema.ts");
  const hall = read("assets/rooms/hall/spec.json");
  for (const floor of [hall.floor, [[-4, 3], [4, 3], [4, -3], [-4, -3]]] as Poly[]) {
    const f = fitSquare(floor, 0.5);
    const z = squareAt(f.x, f.z, f.half);
    assert.equal(f.half, 0.5);
    assert.ok(z.every(([x, y]) => inside(floor, x, y)), `inside: ${JSON.stringify(z)}`);
    assert.ok(doorZoneOk(floor, z));
    assert.equal(Math.abs(z[1][0] - z[0][0]), Math.abs(z[2][1] - z[1][1]), "square");
  }
});
