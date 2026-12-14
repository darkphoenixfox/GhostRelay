import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { harshCuts, zoneGap, reflectFile, reflectSurfaces, REFLECT_FIELDS, constrainDoorZone, deriveRoom, doorZoneOk, footprint, inside, sanitizeSpec, sanitizeWorld, SpecError, toJson, type Poly } from "../shared/schema.ts";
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

test("snap to objects: sides catch on props and walls, things sit on props", async () => {
  const { snapToObjects } = await import("../shared/snapping.ts");
  const spec = {
    id: "t", floor: [[-4, 3], [4, 3], [4, -3], [-4, -3]], cameras: [],
    props: [{ name: "desk", pos: [0, 0, 0], size: [2, 0.8, 1] }, { name: "box", pos: [2.1, 0.05, 0], size: [1, 1, 1] }],
  } as unknown as Parameters<typeof snapToObjects>[0];
  // The desk spans x -1..1. The 1 m box moved to x 1.58 has its left side at 1.08: it catches on 1.0.
  const a = snapToObjects(spec, { k: "prop", i: 1 }, [1.58, 0.05, 0]);
  assert.equal(a.pos[0], 1.5, "its left side meets the desk's right side");
  assert.equal(a.pos[1], 0, "and it sits on the floor");
  const b = snapToObjects(spec, { k: "prop", i: 1 }, [0.3, 0.85, 0.1]);
  assert.equal(b.pos[1], 0.8, "over the desk it sits on the desk's top");
  const c = snapToObjects(spec, { k: "prop", i: 1 }, [3.4, 0, -2.4]);
  assert.deepEqual([c.pos[0], c.pos[2]], [3.5, -2.5], "it goes flush into the corner");
  const item = snapToObjects(spec, { k: "point", ground: true }, [0.2, 0.7, 0.2]);
  assert.equal(item.pos[1], 0.8, "an item lands on the desk");
  const far = snapToObjects(spec, { k: "prop", i: 1 }, [-2, 0.5, 1.4]);
  assert.deepEqual(far.pos, [-2, 0.5, 1.4], "nothing near: it stays where it is");
});

test("duplicate works for every kind, with free names", async () => {
  const { duplicate } = await import("../client/src/room/model.ts");
  const spec = read("assets/rooms/office/spec.json");
  const [s1, n1] = duplicate(spec, { k: "camera", i: 0, part: "pos" });
  assert.equal(s1.cameras.length, spec.cameras.length + 1);
  assert.ok(!spec.cameras.some((c: { id: string }) => c.id === s1.cameras.at(-1).id), "a new camera id");
  assert.deepEqual(n1, { k: "camera", i: s1.cameras.length - 1, part: "pos" });
  const key = Object.keys(spec.spawns)[0];
  const [s2, n2] = duplicate(spec, { k: "spawn", key });
  assert.equal(Object.keys(s2.spawns).length, Object.keys(spec.spawns).length + 1);
  assert.ok(n2 && n2.k === "spawn" && n2.key !== key);
  const [s3] = duplicate(spec, { k: "prop", i: 0 });
  const [s4] = duplicate(s3, { k: "prop", i: 0 });
  const names = s4.props.map((p: { name: string }) => p.name);
  assert.equal(new Set(names).size, names.length, "prop names stay unique");
  for (const k of ["light", "door", "item"] as const) {
    const [s] = duplicate(spec, { k, i: 0 });
    assert.ok(JSON.stringify(s) !== JSON.stringify(spec), `${k} duplicates`);
  }
});

test("a camera aimed at its zone looks at the zone's middle, on save too", async () => {
  const { polyCentroid, aimCameras } = await import("../shared/schema.ts");
  const L: Poly = [[0, 0], [4, 0], [4, 1], [1, 1], [1, 4], [0, 4]];
  const [cx, cz] = polyCentroid(L);
  assert.ok(Math.abs(cx - 9.5 / 7) < 1e-9 && Math.abs(cz - 9.5 / 7) < 1e-9, `L centroid ${cx},${cz}`);
  const spec = read("assets/rooms/office/spec.json");
  spec.cameras[0].aim_zone = true;
  const s = sanitizeSpec(spec);
  const [zx, zz] = polyCentroid(s.cameras[0].zone);
  assert.ok(Math.abs(s.cameras[0].look[0] - zx) < 1e-3 && Math.abs(s.cameras[0].look[2] - zz) < 1e-3, "the server aims it");
  assert.equal(s.cameras[0].look[1], spec.cameras[0].look[1], "at the look's own height");
  assert.ok(!("aim_zone" in deriveRoom(s).cameras[0]), "room.json doesn't carry the flag");
  assert.equal(aimCameras(read("assets/rooms/office/spec.json")).cameras[0].look.join(), read("assets/rooms/office/spec.json").cameras[0].look.join(), "cameras without the flag are left alone");
});

test("a door's look is checked and carried into room.json (D-075)", () => {
  const spec = read("assets/rooms/office/spec.json");
  spec.doors[0].look = { type: "slide_up", offset: [12, -4] };
  const s = sanitizeSpec(spec);
  assert.deepEqual(deriveRoom(s).doors[0].look, { type: "slide_up", offset: [12, -4] });
  spec.doors[0].look = { type: "revolving" };
  assert.throws(() => sanitizeSpec(spec), /look.type/);
});

test("locked cameras keep their aim; locks never reach room.json (D-077)", async () => {
  const { aimCameras } = await import("../shared/schema.ts");
  const spec = read("assets/rooms/office/spec.json");
  const look = [...spec.cameras[0].look];
  spec.cameras[0].aim_zone = true;
  spec.cameras[0].locked = true;
  spec.lights[0].locked = true;
  const s = sanitizeSpec(spec);
  assert.deepEqual(s.cameras[0].look, look, "the server leaves a locked camera's aim");
  assert.deepEqual(aimCameras(s).cameras[0].look, look, "and so does the editor");
  assert.ok(s.cameras[0].locked && s.lights![0].locked, "spec.json keeps the locks");
  const room = deriveRoom(s);
  assert.ok(!("locked" in room.cameras[0]) && !("locked" in room.lights[0]), "room.json doesn't");
});

test("commit & push works without a props folder, and reports git's own error (D-083)", async () => {
  const os = await import("node:os");
  const { execFileSync } = await import("node:child_process");
  const Git = await import("../server/src/git.ts");
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "gr-git-"));
  const g = (cwd: string, ...a: string[]) => execFileSync("git", a, { cwd, stdio: "pipe" }).toString();
  g(tmp, "init", "--bare", "-b", "main", "remote.git");
  g(tmp, "clone", "remote.git", "work");
  const work = path.join(tmp, "work");
  fs.mkdirSync(path.join(work, "assets/rooms/x"), { recursive: true });
  fs.writeFileSync(path.join(work, "assets/rooms/x/spec.json"), "{}");
  fs.writeFileSync(path.join(work, "README"), "hi");
  g(work, "add", "README");
  g(work, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-m", "start");
  g(work, "push", "-u", "origin", "main");
  fs.writeFileSync(path.join(work, "README"), "an unrelated local change");
  await Git.commitAndPush(work, "Room edits", "local");
  assert.match(g(path.join(tmp, "remote.git"), "log", "--oneline", "-1"), /Room edits/, "the room edit reached the remote");
  assert.equal(fs.readFileSync(path.join(work, "README"), "utf8"), "an unrelated local change", "other local changes stay");
  fs.writeFileSync(path.join(work, "assets/rooms/x/spec.json"), "{\"a\":1}");
  g(work, "remote", "set-url", "origin", path.join(tmp, "nowhere.git"));
  await assert.rejects(Git.commitAndPush(work, "more", "local"), (e: Error) => /git (pull|push).*(nowhere|does not appear|not found|repository)/is.test(e.message));
  fs.rmSync(tmp, { recursive: true, force: true });
});

test("door locks and readable items (D-085)", () => {
  const base = JSON.parse(fs.readFileSync(path.join(path.dirname(fileURLToPath(import.meta.url)), "../../assets/rooms/start/spec.json"), "utf8"));
  const ok = sanitizeSpec(base);
  // The lab's hall door has no lock since D-121: the case holds the PIN lock, and survives sanitising.
  assert.equal(ok.doors[0].lock, undefined);
  const box = ok.items!.find((it) => it.holds === "armor")!;
  assert.deepEqual(box.lock, { kind: "pin", code: "2142" });
  assert.equal(ok.doors[1].lock?.kind, "item");
  assert.match(ok.items![0].read!, /2142/);
  assert.equal(ok.items![0].mode, "interact");
  assert.equal((sanitizeSpec({ ...base, items: [{ ...base.items[0], mode: "collect" }] }).items![0] as any).mode, undefined);
  assert.throws(() => sanitizeSpec({ ...base, items: [{ ...base.items[0], mode: "eat" }] }), SpecError);
  const room = deriveRoom(ok) as any;
  assert.deepEqual(room.items.find((it: any) => it.holds === "armor").lock, { kind: "pin", code: "2142" });
  assert.equal(room.doors[1].lock.kind, "item");
  assert.equal(typeof room.items[0].read, "string");
  assert.equal(room.items[0].mode, "interact");
  const bad = (lock: unknown) => assert.throws(() => sanitizeSpec({ ...base, doors: [{ ...base.doors[0], lock }] }), SpecError);
  bad({ kind: "pin", code: "12" });
  bad({ kind: "pin", code: "12ab" });
  bad({ kind: "item", item: "Not An Id" });
  bad({ kind: "magic" });
});

test("room mechanics as data: conditions, effects, looks, game start (D-124)", () => {
  const base = JSON.parse(fs.readFileSync(path.join(path.dirname(fileURLToPath(import.meta.url)), "../../assets/rooms/start/spec.json"), "utf8"));
  const ok = sanitizeSpec(base);
  // The lab: both doors need her armor, with her line; the case goes dark once emptied.
  for (const d of ok.doors) assert.deepEqual(d.needs?.map((n) => n.kind), ["armor"]);
  assert.match(ok.doors[0].needs![0].say!, /armor/);
  assert.deepEqual(ok.items!.find((it) => it.holds === "armor")!.look, { emptied: "dark_glass" });
  assert.deepEqual(ok.items!.find((it) => it.holds === "armor")!.effects, [{ kind: "picture", image: "armor_on" }]);
  assert.throws(() => sanitizeSpec({ ...base, items: [{ kind: "blodex", pos: [0, 0, 0], effects: [{ kind: "picture", image: "../x" }] }] }), SpecError);
  // Every kind survives sanitising and reaches room.json; empty lists and "same" looks are dropped.
  const item = {
    kind: "glass_phone", pos: [0, 0, 0], lock: { kind: "item", item: "keycard" },
    needs: [{ kind: "flag", flag: "power", say: "No power." }, { kind: "item", item: "keycard", say: "" }, { kind: "armor" }],
    effects: [{ kind: "armor", on: false }, { kind: "flag", flag: "done" }, { kind: "unlock", door: "door1", room: "" }, { kind: "say", text: "Hm." }],
    look: { opened: "same", emptied: "hidden" },
  };
  const s = sanitizeSpec({ ...base, items: [item, { kind: "blodex", pos: [0, 0, 0], needs: [], effects: [], look: { opened: "same" } }] });
  assert.deepEqual(s.items![0].needs, [{ kind: "flag", flag: "power", say: "No power." }, { kind: "item", item: "keycard" }, { kind: "armor" }]);
  assert.deepEqual(s.items![0].effects, [{ kind: "armor", on: false }, { kind: "flag", flag: "done" }, { kind: "unlock", door: "door1" }, { kind: "say", text: "Hm." }]);
  assert.deepEqual(s.items![0].look, { emptied: "hidden" });
  assert.deepEqual(s.items![0].lock, { kind: "item", item: "keycard" });
  assert.deepEqual(Object.keys(s.items![1]), ["kind", "pos"]);
  assert.deepEqual((deriveRoom(s) as any).items[0].effects, s.items![0].effects);
  assert.deepEqual((deriveRoom(ok) as any).doors[0].needs, ok.doors[0].needs);
  assert.throws(() => sanitizeSpec({ ...base, items: [{ ...item, needs: [{ kind: "mood" }] }] }), SpecError);
  assert.throws(() => sanitizeSpec({ ...base, items: [{ ...item, effects: [{ kind: "flag", flag: "Bad Flag" }] }] }), SpecError);
  assert.throws(() => sanitizeSpec({ ...base, doors: [{ ...base.doors[0], needs: [{ kind: "armor", say: "x".repeat(301) }] }] }), SpecError);
  // The world file keeps how the game starts.
  assert.deepEqual(sanitizeWorld({ rooms: {}, start: { armored: false } }).start, { armored: false });
  assert.equal(sanitizeWorld({ rooms: {} }).start, undefined);
  const world = JSON.parse(fs.readFileSync(path.join(path.dirname(fileURLToPath(import.meta.url)), "../../assets/rooms/world.json"), "utf8"));
  assert.deepEqual(sanitizeWorld(world).start, { armored: false });
});

test("harsh cuts: adjoining cameras that face more than 120° apart (D-099)", () => {
  const sq = (x: number, z: number): Poly => [[x, z], [x + 2, z], [x + 2, z + 2], [x, z + 2]];
  const cam = (id: string, zone: Poly, look: [number, number, number]) => ({ id, pos: [0, 2, 0] as [number, number, number], look, zone });
  assert.equal(zoneGap(sq(0, 0), sq(2, 0)), 0, "zones sharing an edge adjoin");
  assert.equal(zoneGap(sq(0, 0), sq(1, 1)), 0, "overlapping zones adjoin");
  assert.ok(Math.abs(zoneGap(sq(0, 0), sq(3, 0)) - 1) < 1e-9, "a metre apart");
  // a faces +z, b faces -z (180°), c faces +x (90° from both), d faces -z but is far away
  const spec = { cameras: [cam("a", sq(0, 0), [0, 0, 5]), cam("b", sq(2, 0), [0, 0, -5]), cam("c", sq(0, 2), [5, 0, 0]), cam("d", sq(9, 9), [0, 0, -5])] };
  assert.deepEqual(harshCuts(spec as any), [{ a: 0, b: 1, deg: 180 }]);
  spec.cameras[1].look = [5, 0, -2];   // now 112° from a: under the limit
  assert.deepEqual(harshCuts(spec as any), []);
  assert.deepEqual(harshCuts({ cameras: [cam("a", sq(0, 0), [0, 0, 0]), cam("b", sq(2, 0), [0, 0, -5])] } as any), [], "a camera looking straight down has no heading");
});

test("reflective surfaces: names, values and mask files (D-104)", () => {
  const spec = read("assets/rooms/hall/spec.json");
  assert.deepEqual(reflectSurfaces(spec).map((r) => r.id), ["floor"], "every room has the floor");
  assert.deepEqual(reflectSurfaces(read("assets/rooms/office/spec.json")).map((r) => r.id), ["floor", "desk"], "the office also has its desk top (D-106)");
  const ok = sanitizeSpec({ ...spec, reflect: [{ id: "floor", strength: 0.5 }, { id: "puddle", blur: 0.5, fade: 3 }] });
  assert.deepEqual(ok.reflect, [{ id: "floor", strength: 0.5 }, { id: "puddle", blur: 0.5, fade: 3 }]);
  assert.equal(Object.keys(ok).at(-1), "reflect");
  assert.deepEqual(reflectSurfaces({ reflect: [{ id: "puddle" }] }).map((r) => r.id), ["floor", "puddle"]);
  assert.equal(reflectFile("a", "floor"), "cam_a_reflect.png");
  assert.equal(reflectFile("a", "puddle"), "cam_a_reflect_puddle.png");
  for (const bad of [[{ id: "Puddle" }], [{ id: "a" }, { id: "a" }], [{ id: "a", strength: 9 }], [{ id: "a" }, { id: "b" }, { id: "c" }, { id: "d" }, { id: "e" }]])
    assert.throws(() => sanitizeSpec({ ...spec, reflect: bad }), SpecError, JSON.stringify(bad));
  // The sliders' defaults are the game's (REFLECT_DEFAULTS in room_data.gd).
  const gd = fs.readFileSync(path.join(ROOT, "game/rooms/room_data.gd"), "utf8");
  const m = /const REFLECT_DEFAULTS := (\{.*\})/.exec(gd);
  assert.ok(m, "REFLECT_DEFAULTS is in room_data.gd");
  assert.deepEqual(JSON.parse(m![1]), Object.fromEntries(REFLECT_FIELDS.map((f) => [f.k, f.def])));
});
