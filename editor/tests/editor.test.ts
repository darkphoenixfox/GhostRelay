import { releaseEvents, setOccupants } from "../shared/containment.ts";
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import crypto from "node:crypto";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { cameraLayout, unreachableUsables, harshCuts, zoneGap, reflectFile, reflectSurfaces, REFLECT_FIELDS, constrainDoorZone, deriveRoom, doorZoneOk, footprint, inside, MESH_MATERIALS, MESH_SHAPES, sanitizeSpec, sanitizeWorld, SpecError, toJson, type Poly } from "../shared/schema.ts";
import { authConfig, makeSession, readSession } from "../server/src/auth.ts";
import { tuning } from "../shared/combat.ts";
import { snapPoints, snapRoom, snapWall } from "../shared/map_snapping.ts";
import { Store } from "../server/src/store.ts";
import { ENEMY_AWARE, sanitizeLibrary } from "../shared/library.ts";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");
const ROOMS = ["lz_hall", "lz_office", "training"];
const read = (p: string) => JSON.parse(fs.readFileSync(path.join(ROOT, p), "utf8"));

test("combat settings reject unsafe timings and match all eleven default moves", () => {
  const values = tuning({});
  assert.throws(() => tuning({ punch1_start: 0 }), SpecError);
  assert.throws(() => tuning({ kick2_active: 1 }), SpecError);
  assert.throws(() => tuning({ enemies: 4 }), SpecError);
  assert.equal(tuning({ run: 4.5, unknown: 4 }).unknown, undefined);
  const sim = fs.readFileSync(path.join(ROOT, "game/rooms/room_sim.gd"), "utf8");
  const stops = JSON.parse(sim.match(/^const HIT_STOP := (.+)$/m)![1]);
  assert.equal(Object.keys(stops).length, 11);
  for (const [move, stop] of Object.entries(stops)) {
    assert.equal(values[move + "_stop"], stop);
    const line = sim.split("\n").find(s => s.includes('"' + move + '": {"start":'))!;
    for (const key of ["start", "active", "rec"]) {
      assert.equal(values[move + "_" + key], Number(line.split('"' + key + '": ')[1].split(",")[0]));
    }
  }
});

test("camera combat cut settings match the game and reach room.json (D-224)", () => {
  const sim = fs.readFileSync(path.join(ROOT, "game/rooms/room_sim.gd"), "utf8");
  const values = tuning({});
  assert.equal(values.cam_hold, Number(sim.match(/^const COMBAT_HOLD := (.+)$/m)![1]));
  assert.equal(values.cam_margin, Number(sim.match(/^const COMBAT_MARGIN := (.+)$/m)![1]));
  assert.equal(values.attackers, Number(sim.match(/^const MAX_ATTACKERS := (.+)$/m)![1]));
  assert.equal(values.offscreen, sim.match(/^const OFFSCREEN_ATTACKS := (.+)$/m)![1] === "true" ? 1 : 0);
  assert.equal(values.perfect, Number(sim.match(/^const PERFECT_WINDOW := (.+)$/m)![1]));
  assert.equal(values.counter, Number(sim.match(/^const COUNTER_WINDOW := (.+)$/m)![1]));
  assert.equal(values.focus, Number(sim.match(/^const FOCUS_TICKS := (.+)$/m)![1]));
  assert.equal(values.focus_scale, Number(sim.match(/^const FOCUS_SCALE := (.+)$/m)![1]));
  assert.equal(values.focus_enemy, Number(sim.match(/^const FOCUS_ENEMY := (.+)$/m)![1]));
  assert.equal(values.parry, Number(sim.match(/^const PARRY_WINDOW := (.+)$/m)![1]));
  assert.equal(values.engage, Number(sim.match(/^const ENGAGE_TICKS := (.+)$/m)![1]));
  const spec = read("assets/rooms/training/spec.json");
  spec.cameras[1].combat_hold = 20;
  spec.cameras[1].combat_margin = 0.5;
  const cams = (deriveRoom(sanitizeSpec(spec)) as any).cameras;
  assert.equal(cams[1].combat_hold, 20);
  assert.equal(cams[1].combat_margin, 0.5);
  assert.equal("combat_hold" in cams[0], false);
  spec.cameras[1].combat_margin = 4;
  assert.throws(() => sanitizeSpec(spec), SpecError);
});

test("a dynamic mesh's shape and material are the game's (D-341)", () => {
  const body = fs.readFileSync(path.join(ROOT, "game/rooms/dyn_body.gd"), "utf8");
  const table = body.slice(body.indexOf("const MATERIALS := {"), body.indexOf("\n}", body.indexOf("const MATERIALS := {")));
  assert.deepEqual([...table.matchAll(/^\t"(\w+)":/gm)].map((m) => m[1]), [...MESH_MATERIALS], "the same materials, in the same order");
  for (const k of MESH_SHAPES) assert.ok(body.includes(`"${k}"`), `the game has the shape ${k}`);
  const spec = read("assets/rooms/lz_office/spec.json");
  const mesh = (more: object) => sanitizeSpec({ ...spec, meshes: [{ id: "can", type: "x", pos: [0, 0, 0], dynamic: true, ...more }] }).meshes![0];
  assert.deepEqual(mesh({ shape: "cylinder", material: "metal", round: true }), { id: "can", type: "x", pos: [0, 0, 0], dynamic: true, shape: "cylinder", material: "metal" }, "a shape replaces round");
  assert.equal(mesh({ shape: "box" }).shape, undefined, "a box is the default and isn't written");
  assert.equal(mesh({ round: true }).round, true, "an older spec's round is kept");
  assert.throws(() => mesh({ shape: "cone" }), SpecError);
  assert.throws(() => mesh({ material: "glass" }), SpecError);
});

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
  const spec = read("assets/rooms/lz_office/spec.json");
  for (const bad of [
    { ...spec, id: "../x" },
    { ...spec, floor: [[0, 0], [1, 1]] },
    { ...spec, cameras: [] },
    { ...spec, props: [{ name: "x", pos: [0, 0, 0], size: [1, 1, 1], shape: "pyramid" }] },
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
  fs.cpSync(path.join(ROOT, "assets", "rooms", "lz_office"), path.join(tmp, "assets", "rooms", "lz_office"), {
    recursive: true, filter: (f) => !f.endsWith(".png") && !f.endsWith(".import"),
  });
  const store = new Store(tmp, path.join(tmp, "backup"));
  const spec = store.readSpec("lz_office");
  spec.props!.push({ name: "drum", pos: [1, 0, 1], size: [0.6, 0.9, 0.6], shape: "cylinder", block: true, color: [0.5, 0.2, 0.1] });
  store.writeSpec("lz_office", spec);
  const room = JSON.parse(fs.readFileSync(path.join(tmp, "assets/rooms/lz_office/room.json"), "utf8"));
  assert.equal(room.obstacles.at(-1).length, 12, "the cylinder blocks as a 12-gon");
  assert.ok(fs.readdirSync(path.join(tmp, "backup")).length > 0, "the old files were kept");
  assert.throws(() => store.writeSpec("lz_hall", spec), /match/);
  assert.throws(() => store.writePng("lz_office", "evil.png", Buffer.from("x")), /allowed/);
  assert.throws(() => store.writePng("lz_office", "cam_a.png", Buffer.from("notapng!")), /PNG/);
  assert.equal(store.assetPath("../secret"), null);
  assert.equal(store.assetPath("assets/../../x"), null);
  fs.rmSync(tmp, { recursive: true, force: true });
});

test("doors stay on the floor or halfway through a wall", () => {
  for (const r of ROOMS) {
    const spec = read(`assets/rooms/${r}/spec.json`);
    for (const d of spec.doors ?? []) assert.ok(doorZoneOk(spec.floor, d.zone), `${r}'s own doors are valid`);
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
  const spec = read("assets/rooms/lz_office/spec.json");
  const s = withFloor(spec, [[-4, 2], [4, 2], [4, -3], [-4, -3]]);   // the door wall moves in 1 m
  assert.ok(doorZoneOk(s.floor, s.doors![0].zone), "the door was pulled in with its wall");
});

test("new things start as squares wholly inside the room, even an L-shaped one", async () => {
  const { fitSquare, squareAt, doorZoneOk } = await import("../shared/schema.ts");
  const hall = read("assets/rooms/lz_hall/spec.json");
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
  const spec = read("assets/rooms/lz_office/spec.json");
  const [s1, n1] = duplicate(spec, { k: "camera", i: 0, part: "pos" });
  assert.equal(s1.cameras.length, spec.cameras.length + 1);
  assert.ok(!spec.cameras.some((c: { id: string }) => c.id === s1.cameras.at(-1)!.id), "a new camera id");
  assert.deepEqual(n1, { k: "camera", i: s1.cameras.length - 1, part: "pos" });
  const key = Object.keys(spec.spawns)[0];
  const [s2, n2] = duplicate(spec, { k: "spawn", key });
  assert.equal(Object.keys(s2.spawns!).length, Object.keys(spec.spawns).length + 1);
  assert.ok(n2 && n2.k === "spawn" && n2.key !== key);
  const [s3] = duplicate(spec, { k: "prop", i: 0 });
  const [s4] = duplicate(s3, { k: "prop", i: 0 });
  const names = s4.props!.map((p: { name: string }) => p.name);
  assert.equal(new Set(names).size, names.length, "prop names stay unique");
  assert.deepEqual(s3.props!.at(-1)!.pos, spec.props[0].pos, "the copy is on the original's exact spot (D-189)");
  assert.deepEqual(s1.cameras.at(-1)!.zone, spec.cameras[0].zone, "a camera's copy has the same zone");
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
  const spec = read("assets/rooms/lz_office/spec.json");
  spec.cameras[0].aim_zone = true;
  delete spec.cameras[0].locked;   // (a locked camera keeps its aim, D-077: the room may have it locked)
  const s = sanitizeSpec(spec);
  const [zx, zz] = polyCentroid(s.cameras[0].zone);
  assert.ok(Math.abs(s.cameras[0].look[0] - zx) < 1e-3 && Math.abs(s.cameras[0].look[2] - zz) < 1e-3, "the server aims it");
  assert.equal(s.cameras[0].look[1], spec.cameras[0].look[1], "at the look's own height");
  assert.ok(!("aim_zone" in (deriveRoom(s).cameras as object[])[0]), "room.json doesn't carry the flag");
  assert.equal(aimCameras(read("assets/rooms/lz_office/spec.json")).cameras[0].look.join(), read("assets/rooms/lz_office/spec.json").cameras[0].look.join(), "cameras without the flag are left alone");
});

test("a door's look is checked and carried into room.json (D-075)", () => {
  const spec = read("assets/rooms/lz_office/spec.json");
  spec.doors[0].look = { type: "slide_up", offset: [12, -4] };
  const s = sanitizeSpec(spec);
  assert.deepEqual((deriveRoom(s).doors as { look: unknown }[])[0].look, { type: "slide_up", offset: [12, -4] });
  spec.doors[0].look = { type: "revolving" };
  assert.throws(() => sanitizeSpec(spec), /look.type/);
});

test("locked cameras keep their aim; locks never reach room.json (D-077)", async () => {
  const { aimCameras } = await import("../shared/schema.ts");
  const spec = read("assets/rooms/lz_office/spec.json");
  const look = [...spec.cameras[0].look];
  spec.cameras[0].aim_zone = true;
  spec.cameras[0].locked = true;
  spec.lights[0].locked = true;
  const s = sanitizeSpec(spec);
  assert.deepEqual(s.cameras[0].look, look, "the server leaves a locked camera's aim");
  assert.deepEqual(aimCameras(s).cameras[0].look, look, "and so does the editor");
  assert.ok(s.cameras[0].locked && s.lights![0].locked, "spec.json keeps the locks");
  const room = deriveRoom(s);
  assert.ok(!("locked" in (room.cameras as object[])[0]) && !("locked" in (room.lights as object[])[0]), "room.json doesn't");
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

// A room as it was saved before D-152: mechanics on the things themselves.
const OLD_ROOM = () => {
  const base = read("assets/rooms/lz_hall/spec.json");
  return {
    ...base,
    meshes: undefined, // The legacy fixture stored its meshes in items.
    doors: [
      { ...base.doors[0], id: "pin_door", lock: { kind: "pin", code: "7193" } },
      { ...base.doors[0], id: "card_door", lock: { kind: "item", item: "keycard" }, needs: [{ kind: "armor", say: "Not like this." }, { kind: "flag", flag: "power" }] },
    ],
    items: [
      { kind: "glass_phone", pos: [0, 0.8, 0], mode: "interact", read: "CODE 7193" },
      { kind: "armor_case", pos: [1, 0, 0], yaw: 90, mode: "interact", holds: "armor", lock: { kind: "pin", code: "2142" }, look: { emptied: "dark_glass" }, effects: [{ kind: "picture", image: "armor_on" }] },
      { kind: "keycard", pos: [2, 0, 0], needs: [{ kind: "item", item: "blodex" }], effects: [{ kind: "flag", flag: "got_card" }, { kind: "unlock", door: "pin_door" }, { kind: "say", text: "Hm." }, { kind: "armor", on: false }] },
      { kind: "blodex", pos: [3, 0, 0] },
    ],
    props: [{ ...base.props[0], interact: "terminal" }, ...base.props.slice(1)],
    enemy_areas: [{ poly: [[0, 0], [1, 0], [1, 1]], kinds: ["zombie"], count: 2 }],
  };
};

test("a room saved before D-152 is brought to events, meshes and panels", async () => {
  const { isOldSpec, migrateSpec } = await import("../shared/migrate.ts");
  const old = OLD_ROOM();
  assert.ok(isOldSpec(old));
  const s = sanitizeSpec(old);
  assert.ok(!isOldSpec(s), "what comes out is in the new structure");
  assert.deepEqual(migrateSpec(s), s, "and is left alone the next time");
  assert.deepEqual(sanitizeSpec(s), s, "saving it again changes nothing");
  // Doors: locked, with the events that open them; conditions come first and stop her.
  assert.deepEqual(s.doors!.map((d) => [d.id, d.locked]), [["pin_door", true], ["card_door", true]]);
  assert.ok(!("lock" in s.doors![0]) && !("needs" in s.doors![1]));
  assert.deepEqual(s.panels!.pin_door_pad, { type: "keypad", code: "7193" });
  const on = (what: string, id: string) => s.events!.filter((e) => e.when.on === "interact" && e.when.what === what && e.when.id === id);
  const card = on("door", "card_door");
  assert.equal(card.length, 4);
  assert.deepEqual(card[0], { when: { on: "interact", what: "door", id: "card_door" }, if: [{ is: "has", item: "armor", count: 1, not: true }], do: [{ do: "message", text: "Not like this.", arg: "" }, { do: "stop" }] });
  assert.deepEqual(card[1].if, [{ is: "var", var: "power", op: ">=", value: 1, not: true }]);
  assert.equal((card[1].do[0] as any).text, "NEEDS_DEFAULT", "a condition without a line says the stock one");
  assert.deepEqual(card[2].do.map((a) => a.do), ["unlock", "message", "stop"]);
  assert.deepEqual(card[3].do[0], { do: "message", text: "LOCK_NEEDS", arg: "keycard" });
  assert.deepEqual(s.events!.find((e) => e.when.on === "panel_solved" && e.when.panel === "pin_door_pad")!.do.map((a) => a.do), ["unlock", "message"]);
  // What only stood there is a 3D mesh; what she picks up is still an item.
  assert.deepEqual(s.meshes, [{ id: "glass_phone", type: "glass_phone", pos: [0, 0.8, 0] }, { id: "armor_case", type: "armor_case", pos: [1, 0, 0], yaw: 90, state: "closed" }]);
  assert.deepEqual(s.items, [{ id: "keycard", kind: "keycard", pos: [2, 0, 0] }, { kind: "blodex", pos: [3, 0, 0] }]);
  assert.deepEqual(on("mesh", "glass_phone")[0].do, [{ do: "read", text: "CODE 7193", note: true }]);
  // The case: its code, then the offer, the empty state and its effects; later visits skip the code.
  const box = on("mesh", "armor_case");
  assert.deepEqual(box.map((e) => (e.if![0] as any).state), ["closed", "open", "empty"]);
  assert.deepEqual(box[0].do, [{ do: "panel", panel: "armor_case_pad" }]);
  assert.deepEqual(s.events!.find((e) => e.when.panel === "armor_case_pad")!.do.map((a) => a.do), ["state", "offer", "state", "cinematic"]);
  assert.deepEqual(box[1].do.map((a) => a.do), ["offer", "state", "cinematic"]);
  assert.deepEqual(box[2].do, [{ do: "read", text: "CONTAINER_EMPTY", note: false }]);
  // An item's conditions and effects.
  assert.deepEqual(on("item", "keycard")[0].if, [{ is: "has", item: "blodex", count: 1, not: true }]);
  assert.deepEqual(s.events!.find((e) => e.when.on === "pickup")!.do, [{ do: "set", var: "got_card", value: 1 }, { do: "unlock", door: "pin_door", room: "" }, { do: "message", text: "Hm.", arg: "" }, { do: "take", item: "armor", count: 1 }]);
  assert.ok(!("interact" in s.props![0]) && !("enemy_areas" in s));
  // room.json carries the new lists as they are.
  const room = deriveRoom(s) as any;
  assert.deepEqual([room.meshes, room.events, room.panels, room.doors[0].locked], [s.meshes, s.events, s.panels, true]);
  // The game's rooms are all in the new structure, and saving them changes nothing.
  for (const id of ["lz_tank_room", "lz_hall", "lz_office", "lz_decontamination"]) {
    const spec = read(`assets/rooms/${id}/spec.json`);
    assert.ok(!isOldSpec(spec), `${id} is in the new structure`);
    assert.deepEqual(sanitizeSpec(spec), spec, `${id} passes its checks unchanged`);
  }
  const lab = read("assets/rooms/lz_tank_room/spec.json");
  assert.equal(lab.panels.armor_case_pad.code, "2142");
  for (const d of lab.doors) assert.ok(lab.events.some((e: any) => e.when.id === d.id && e.if?.some((c: any) => c.is === "has" && c.item === "armor" && c.not)), `lab door ${d.id} needs her armor`);
});

test("events: every kind is checked, filled in and described (D-152)", async () => {
  const { ACTIONS, CONDITIONS, TRIGGERS, describe, fresh, isAbout, renameInEvents, sanitizeEvent, sanitizeEvents } = await import("../shared/events.ts");
  const clue = { when: { on: "interact", what: "prop", id: "desk" }, do: [{ do: "read", text: "Look", note: true, preview: "lift_key" }] };
  assert.deepEqual(sanitizeEvent(clue, "clue"), clue);
  for (const timing of [{}, { rise_skip: 0 }, { rise_skip: 90 }]) {
    const wake = { do: "wake", enemy: "worker", ...timing };
    assert.deepEqual(sanitizeEvent({ when: { on: "enter_room" }, do: [wake] }, "room").do[0], wake);
  }
  // A fresh one of every kind passes the checks once its names are filled in.
  const fill = (f: any) => (f.t === "id" || f.t === "name" ? "thing" : f.t === "file" ? "beeps/beep_01.wav" : undefined);
  for (const t of TRIGGERS) {
    const e = { when: fresh(TRIGGERS, "on", t.v, fill), if: CONDITIONS.map((c) => fresh(CONDITIONS, "is", c.v, fill)), do: ACTIONS.map((a) => fresh(ACTIONS, "do", a.v, fill)) };
    const out = sanitizeEvent(e, "e");
    assert.deepEqual(sanitizeEvent(out, "e"), out, `${t.v} is stable`);
    assert.ok(describe(out).length > 10);
  }
  // Missing fields get their defaults; unknown keys are dropped; keys come in a fixed order.
  const e = sanitizeEvent({ once: true, do: [{ do: "give", item: "blodex", junk: 1 }, { do: "unlock", door: "gate" }], when: { on: "enter_room" }, if: [{ is: "var", var: "power", not: true }], name: "Welcome" }, "e");
  assert.deepEqual(e, { name: "Welcome", when: { on: "enter_room", room: "" }, if: [{ is: "var", var: "power", op: "==", value: 1, not: true }], do: [{ do: "give", item: "blodex", count: 1 }, { do: "unlock", door: "gate", room: "" }], once: true });
  assert.deepEqual(Object.keys(e), ["name", "when", "if", "do", "once"]);
  for (const bad of [
    { when: { on: "explode" }, do: [] }, { when: { on: "enter_area" }, do: [] }, { when: { on: "enter_area", area: "Bad Id" }, do: [] },
    { when: { on: "start" }, do: [{ do: "teleport" }] }, { when: { on: "start" }, do: [{ do: "give", item: "blodex", count: 0 }] },
    { when: { on: "start" }, do: [{ do: "sound", file: "../x.wav" }] }, { when: { on: "start" }, if: [{ is: "var", var: "a", op: "~" }], do: [] },
    { when: { on: "start" }, do: [{ do: "message", text: "x".repeat(301) }] }, { when: { on: "interact", what: "wall", id: "a" }, do: [] },
  ]) assert.throws(() => sanitizeEvent(bad, "e"), SpecError, JSON.stringify(bad));
  assert.throws(() => sanitizeEvents(Array.from({ length: 401 }, () => ({ when: { on: "start" }, do: [] })), "events"), SpecError);
  // Which events are about a thing, and renaming it everywhere.
  const list = sanitizeEvents([
    { when: { on: "interact", what: "door", id: "gate" }, if: [{ is: "state", what: "door", id: "gate", state: "locked" }], do: [{ do: "panel", panel: "pad" }] },
    { when: { on: "panel_solved", panel: "pad" }, do: [{ do: "unlock", door: "gate" }, { do: "unlock", door: "gate", room: "lz_office" }, { do: "state", mesh: "gate", state: "open" }] },
    { when: { on: "interact", what: "mesh", id: "gate" }, do: [] },
  ], "events");
  assert.deepEqual(list.map((ev) => isAbout(ev, "door", "gate")), [true, true, false]);
  assert.deepEqual(list.map((ev) => isAbout(ev, "mesh", "gate")), [false, true, true]);
  assert.deepEqual(list.map((ev) => isAbout(ev, "panel", "pad")), [true, true, false]);
  const renamed = renameInEvents(list, "door", "gate", "portal");
  assert.deepEqual([renamed[0].when.id, (renamed[0].if![0] as any).id, renamed[1].do.map((a: any) => a.door ?? a.mesh), renamed[2].when.id], ["portal", "portal", ["portal", "gate", "gate"], "gate"],
    "the door's events follow its new name; another room's door and a mesh of the same name do not");
  assert.equal(list[0].when.id, "gate", "the list given is left as it was");
  // The game knows every kind the editor offers, and the other way round.
  const sim = fs.readFileSync(path.join(ROOT, "game/rooms/room_sim.gd"), "utf8");
  const body = (name: string) => sim.slice(sim.indexOf(`\nfunc ${name}(`), sim.indexOf("\nfunc ", sim.indexOf(`\nfunc ${name}(`) + 5));
  // Catch runtime additions that have no entry in the authoring menus.
  const cases = (name: string) => [...body(name).matchAll(/^\t\t((?:"\w+"(?:, )?)+):/gm)]
    .flatMap(m => [...m[1].matchAll(/"(\w+)"/g)].map(v => v[1]));
  const triggers = [...sim.matchAll(/"on": "(\w+)"/g)].map(m => m[1]);
  assert.deepEqual(new Set([...cases("_do"), "stop"]), new Set(ACTIONS.map(a => a.v)));
  assert.deepEqual(new Set(cases("_ok")), new Set(CONDITIONS.map(c => c.v)));
  assert.deepEqual(new Set(triggers), new Set(TRIGGERS.map(t => t.v)));
  for (const a of ACTIONS) assert.ok(a.v === "stop" || body("_do").includes(`"${a.v}"`), `the game does the action ${a.v}`);
  for (const c of CONDITIONS) assert.ok(body("_ok").includes(`"${c.v}"`), `the game checks the condition ${c.v}`);
  for (const t of TRIGGERS) assert.ok(sim.includes(`"on": "${t.v}"`), `the game sets off the trigger ${t.v}`);
});

test("events may name several things in a trigger or an action, never in a condition (D-203)", async () => {
  const { describe, isAbout, renameInEvents, sanitizeEvent } = await import("../shared/events.ts");
  const ev = sanitizeEvent({ when: { on: "enter_area", area: ["a1", "a2", "a1"] }, do: [{ do: "emitter_on", emitter: ["fx1", "fx2"], room: "" }, { do: "emitter_off", emitter: ["fx3"], room: "" }] }, "e");
  assert.deepEqual(ev.when.area, ["a1", "a2"], "a repeated name is dropped");
  assert.equal(ev.do[1].emitter, "fx3", "a list of one is kept as one name");
  assert.ok(isAbout(ev, "area", "a2") && isAbout(ev, "emitter", "fx2") && !isAbout(ev, "emitter", "fx9"));
  assert.match(describe(ev), /a1 or a2.*fx1 and fx2/);
  const renamed = renameInEvents([ev], "emitter", "fx1", "fx2")[0];
  assert.equal(renamed.do[0].emitter, "fx2", "renamed onto a name already in the list: once");
  assert.throws(() => sanitizeEvent({ when: { on: "enter_area", area: ["a1", "Bad name"] }, do: [] }, "e"), SpecError);
  assert.throws(() => sanitizeEvent({ when: { on: "start" }, if: [{ is: "has", item: ["fuse", "key"], count: 1 }], do: [] }, "e"), SpecError);
  assert.throws(() => sanitizeEvent({ when: { on: "start" }, do: [{ do: "set", var: ["a", "b"], value: 1 }] }, "e"), SpecError, "a variable is one name");
});

test("the new room lists are checked: meshes, areas, enemy spawns, panels (D-152)", () => {
  const base = read("assets/rooms/lz_hall/spec.json");
  const s = sanitizeSpec({
    ...base,
    doors: [{ ...base.doors[0], locked: true }, { ...base.doors[0], id: "other", locked: false }],
    enemies: [{ off: true, respawn: 2, patrol: [[0, 0], [1, 0], [1, 1]], yaw: 90, pos: [0, 0], kind: "zombie", id: "guard" }, { kind: "zombie", pos: [1, 1], respawn: 0 }],
    items: [{ kind: "blodex", pos: [0, 0, 0], id: "first" }, { kind: "blodex", pos: [0, 0, 0], id: "" }],
    meshes: [{ id: "case", type: "armor_case", pos: [0, 0, 0], state: "closed" }],
    areas: [{ id: "trap", poly: [[0, 0], [1, 0], [1, 1]] }],
    panels: { pad: { type: "keypad", code: "12#*" } },
    events: [{ when: { on: "enter_area", area: "trap" }, do: [{ do: "spawn", enemy: "guard" }] }],
  });
  assert.deepEqual(s.doors!.map((d) => d.locked), [true, undefined]);
  assert.deepEqual(Object.keys(s.enemies![0]), ["id", "kind", "pos", "yaw", "patrol", "respawn", "off"]);
  assert.deepEqual(s.enemies![1], { kind: "zombie", pos: [1, 1] });
  assert.deepEqual(s.items, [{ id: "first", kind: "blodex", pos: [0, 0, 0] }, { kind: "blodex", pos: [0, 0, 0] }]);
  const room = deriveRoom(s) as any;
  assert.deepEqual([room.enemies, room.areas, room.panels], [s.enemies, s.areas, s.panels]);
  const keys = Object.keys(s);
  assert.ok(keys.indexOf("items") < keys.indexOf("meshes") && keys.indexOf("meshes") < keys.indexOf("areas") && keys.indexOf("areas") < keys.indexOf("events") && keys.indexOf("events") < keys.indexOf("panels"));
  assert.equal(sanitizeSpec({ ...base, meshes: [], areas: [], events: [], panels: {} }).meshes, undefined, "empty lists are not written");
  for (const bad of [
    { meshes: [{ id: "a", type: "x", pos: [0, 0, 0] }, { id: "a", type: "x", pos: [0, 0, 0] }] }, { meshes: [{ type: "x", pos: [0, 0, 0] }] },
    { areas: [{ id: "a", poly: [[0, 0], [1, 1]] }] }, { enemies: [{ kind: "zombie", pos: [0, 0], respawn: 100 }] },
    { enemies: [{ id: "a", kind: "zombie", pos: [0, 0] }, { id: "a", kind: "zombie", pos: [0, 0] }] },
    { panels: { pad: { type: "keypad", code: "abc" } } }, { panels: { "Bad Id": { type: "keypad", code: "1" } } }, { panels: { pad: { type: "sliders", code: "1" } } },
  ]) assert.throws(() => sanitizeSpec({ ...base, ...bad }), SpecError, JSON.stringify(bad));
  // The world file keeps how the game starts (D-124).
  assert.deepEqual(sanitizeWorld({ rooms: {}, start: { armored: false } }).start, { armored: false });
  assert.deepEqual(sanitizeWorld(read("assets/rooms/world.json")).start, { armored: false });
});

test("the Library is checked, and the game's own passes unchanged (D-152)", async () => {
  const { sanitizeLibrary, ITEM_TYPES, PARTICLE_PRESETS } = await import("../shared/library.ts");
  const lib = read("assets/library.json");
  const ok = sanitizeLibrary(lib);
  assert.deepEqual(ok, lib);
  assert.deepEqual(Object.keys(ok), ["items", "meshes", "enemies", "cinematics", "panels", "programs", "particles", "events"]);
  // A Library without particle presets starts with smoke, gas and fire (D-202).
  assert.deepEqual(sanitizeLibrary({}), { items: {}, meshes: {}, enemies: {}, cinematics: {}, panels: {}, programs: {}, particles: PARTICLE_PRESETS, events: [] });
  // A training program (D-257): its room and spawn are ids, and its enemies and items are checked.
  assert.throws(() => sanitizeLibrary({ programs: { p: { name: "P", room: "Bad Room", spawn: "practice" } } }), /room/);
  assert.throws(() => sanitizeLibrary({ programs: { p: { name: "P", room: "training", spawn: "practice", enemies: [{ kind: "zombie", pos: [0] }] } } }), /pos/);
  assert.throws(() => sanitizeLibrary({ enemies: { z: { base: "zombie", name: "Z", look: "ghost" } } }), /look/);
  assert.throws(() => sanitizeLibrary({ particles: { a: { ...PARTICLE_PRESETS.smoke, with: "a" } } }), /with/);
  assert.throws(() => sanitizeLibrary({ particles: { a: { ...PARTICLE_PRESETS.smoke, colors: [[1, 1, 1, 1]] } } }), /colours/);
  assert.equal(ok.items.shotgun.ammo_family, "slug");
  assert.equal(ok.items.slugs.ammo_family, "slug");
  assert.equal(ok.items.handgun.ammo_family, undefined);
  // The item types are the game's (library.gd TYPE_SLOT).
  const gd = fs.readFileSync(path.join(ROOT, "game/rooms/library.gd"), "utf8");
  for (const t of ITEM_TYPES) assert.ok(new RegExp(`"${t.v}":`).test(gd.slice(gd.indexOf("TYPE_SLOT"))), `the game knows the item type ${t.v}`);
  // Everything a room places is in the Library.
  for (const id of ["lz_tank_room", "lz_hall", "lz_office", "lz_decontamination"]) {
    const spec = read(`assets/rooms/${id}/spec.json`);
    for (const it of spec.items ?? []) assert.ok(ok.items[it.kind], `${id}: item type ${it.kind}`);
    for (const m of spec.meshes ?? []) assert.ok(ok.meshes[m.type], `${id}: mesh type ${m.type}`);
    for (const e of spec.enemies ?? []) assert.ok(ok.enemies[e.kind], `${id}: enemy type ${e.kind}`);
  }
  const bad = (section: string, entry: unknown) => assert.throws(() => sanitizeLibrary({ ...lib, [section]: { x: entry } }), SpecError, JSON.stringify(entry));
  bad("items", { type: "hat", name: "x" });
  bad("items", { type: "key", name: "x", model: "../secret.glb" });
  bad("items", { type: "key", name: "x", size: 3 });
  bad("meshes", { name: "x" });
  bad("meshes", { name: "x", model: "assets/models/items/blodex.glb", states: [{ id: "a" }, { id: "a" }] });
  bad("meshes", { name: "x", model: "assets/models/items/blodex.glb", states: [{ id: "Open" }] });
  bad("enemies", { base: "dragon", name: "x" });
  bad("enemies", { base: "zombie", name: "x", speed: 9 });
  bad("cinematics", { kind: "video", file: "armor_on.png" });
  bad("cinematics", { kind: "still", file: "clip.ogv" });
  bad("cinematics", { kind: "still", file: "../x.png" });
  bad("cinematics", { kind: "still", file: "a.png", w: 2 });
  bad("cinematics", { kind: "comic", panels: [] });   // D-227
  bad("cinematics", { kind: "comic", panels: [{ file: "../x.ogv", seconds: 5, rect: [0, 0, 1, 1] }] });
  bad("cinematics", { kind: "comic", panels: [{ file: "a.ogv", seconds: 5, rect: [0, 0, 1] }] });
  bad("cinematics", { kind: "comic", panels: [{ file: "a.ogv", seconds: 5, rect: [0, 0, 1, 1], from: "behind" }] });
  bad("panels", { type: "keypad", code: "" });
  assert.throws(() => sanitizeLibrary({ ...lib, items: { "Bad Id": { type: "key", name: "x" } } }), SpecError);
  assert.throws(() => sanitizeLibrary({ ...lib, events: [{ when: { on: "nope" }, do: [] }] }), SpecError);
  const m = sanitizeLibrary({ meshes: { box: { name: "Box", model: "assets/models/items/blodex.glb", lay: false, desc: "", states: [{ id: "shut", look: "same", loop: true }, { id: "open", anim: "Open", loop: true, look: "hidden" }] } } }).meshes.box;
  assert.deepEqual(m, { name: "Box", model: "assets/models/items/blodex.glb", states: [{ id: "shut" }, { id: "open", look: "hidden", anim: "Open", loop: true }] });
});

test("the server keeps the Library and a cinematic's files (D-152)", async () => {
  const os = await import("node:os");
  const { Store } = await import("../server/src/store.ts");
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "gr-lib-"));
  fs.mkdirSync(path.join(tmp, "assets", "sfx", "beeps"), { recursive: true });
  fs.writeFileSync(path.join(tmp, "assets", "sfx", "beeps", "a.wav"), "x");
  const store = new Store(tmp, path.join(tmp, "backup"));
  assert.deepEqual(store.readLibrary().items, {}, "no file yet: an empty Library");
  const lib = store.writeLibrary(read("assets/library.json"));
  assert.deepEqual(store.readLibrary(), lib);
  assert.equal(store.readLibrary().programs.warmup.choose_enemy, true);
  assert.equal(store.readLibrary().enemies.capoeira.base, "capoeira");
  assert.equal(store.readLibrary().enemies.boxer.base, "boxer");
  assert.equal(store.readLibrary().enemies.boxer.evade, 0.35);
  assert.throws(() => store.writeLibrary({ items: { x: { type: "hat" } } }), SpecError);
  const png = Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), Buffer.alloc(8)]);
  assert.equal(store.writeScene("intro.png", png), "intro.png");
  assert.equal(store.writeScene("clip.ogv", Buffer.from("OggS....")), "clip.ogv");
  assert.throws(() => store.writeScene("clip.ogv", png), /not a PNG/);
  assert.throws(() => store.writeScene("../x.png", png), /names/);
  assert.throws(() => store.writeScene("Intro.PNG", png), /names/);
  assert.deepEqual(store.listMedia(), { scenes: ["clip.ogv", "intro.png"], sounds: ["beeps/a.wav"], music: [] });
  fs.rmSync(tmp, { recursive: true, force: true });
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
  const spec = read("assets/rooms/lz_hall/spec.json");
  assert.deepEqual(reflectSurfaces(spec).map((r) => r.id), ["floor"], "every room has the floor");
  assert.deepEqual(reflectSurfaces(read("assets/rooms/lz_office/spec.json")).map((r) => r.id), ["floor", "desk"], "the office also has its desk top (D-106)");
  const ok = sanitizeSpec({ ...spec, reflect: [{ id: "floor", strength: 0.5 }, { id: "puddle", blur: 0.5, fade: 3 }] });
  assert.deepEqual(ok.reflect, [{ id: "floor", strength: 0.5 }, { id: "puddle", blur: 0.5, fade: 3 }]);
  assert.equal(Object.keys(ok).at(-1), "reflect");
  assert.deepEqual(reflectSurfaces({ reflect: [{ id: "puddle" }] }).map((r) => r.id), ["floor", "puddle"]);
  const floor = { id: "floor", depthFloor: true, strength: 0.21 };
  assert.deepEqual(sanitizeSpec({ ...spec, reflect: [floor] }).reflect, [floor]);
  assert.throws(() => sanitizeSpec({ ...spec, reflect: [{ ...floor, id: "desk" }] }), SpecError);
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

test("joined props (D-188): join keeps parts in place, split gives them back, room.json blocks each part", async () => {
  const { joinProps, splitProp, resizeProp } = await import("../client/src/room/model.ts");
  const { solids } = await import("../shared/schema.ts");
  const base = sanitizeSpec(read("assets/rooms/lz_office/spec.json"));
  const spec = {
    ...base, events: undefined,
    props: [
      { name: "desk", pos: [1, 0, 2], size: [2, 0.8, 1], rot: 90, block: true, color: [0.5, 0.1, 0.1] },
      { name: "lamp", pos: [1.2, 0.8, 2.3], size: [0.3, 0.5, 0.3], shape: "cone" },
      { name: "ramp", pos: [-3, 0, 0], size: [1, 0.5, 2], shape: "wedge", rot: 30 },
    ],
  } as unknown as Parameters<typeof joinProps>[0];
  const world = (s: typeof spec) => s.props!.flatMap((p) => solids(p)).map((w) => [w.shape ?? "box", ...w.pos.map((v) => Math.round(v * 1000) / 1000)]);
  const before = world(spec).slice(0, 2);
  const [joined, at] = joinProps(spec, 1, 0);   // the desk into the lamp
  assert.equal(at, 0, "the lamp moved up one");
  assert.equal(joined.props!.length, 2);
  const j = joined.props![0];
  assert.equal(j.name, "lamp");
  assert.equal(j.parts!.length, 2);
  assert.deepEqual(j.size, [1, 1.3, 2], "its bounds: the turned desk, with the lamp on it");
  assert.deepEqual(world(joined).slice(0, 2).sort(), before.sort(), "nothing moved in the room");
  // Sanitised as it is saved; each part blocks (the lamp has no block flag, so the joined prop doesn't).
  const again = sanitizeSpec(JSON.parse(JSON.stringify(joined)));
  assert.deepEqual(again.props![0].parts, j.parts);
  const [j2] = joinProps(spec, 0, 1);   // the lamp into the desk: blocks
  const room = deriveRoom(j2) as { obstacles: Poly[]; props: { parts?: unknown[] }[] };
  assert.equal(room.obstacles.length, 2, "the desk's box and the lamp's circle");
  assert.ok(room.props[0].parts, "room.json keeps the parts for the shadow catcher");
  // Split: two props again, where they were.
  const split = splitProp(j2, 0);
  assert.deepEqual(split.props!.map((p) => p.name), ["desk", "desk_2", "ramp"]);
  assert.deepEqual(world(split).slice(0, 2).sort(), before.sort());
  assert.equal(split.props![1].shape, "cone");
  // Resize scales the parts to the new bounds.
  const p = structuredClone(j2.props![0]);
  resizeProp(p, [p.size[0] * 2, p.size[1], p.size[2] * 2]);
  assert.deepEqual(p.size.map((v) => Math.round(v * 100) / 100), [j2.props![0].size[0] * 2, j2.props![0].size[1], j2.props![0].size[2] * 2].map((v) => Math.round(v * 100) / 100));
});

test("footprints: round shapes are circles, a wedge is a box", () => {
  for (const shape of ["sphere", "cone"] as const) {
    const f = footprint({ pos: [0, 0, 0], size: [2, 1, 1], shape, rot: 40 });
    assert.equal(f.length, 12);
    for (const [x, z] of f) assert.ok(Math.abs(Math.hypot(x, z) - 1) < 1e-9);
  }
  assert.equal(footprint({ pos: [0, 0, 0], size: [2, 1, 1], shape: "wedge" }).length, 4);
});

test("several selected (D-191): moved, duplicated, deleted and joined together", async () => {
  const { moveBy, removeMany, duplicateMany, joinMany, sameItem } = await import("../client/src/room/model.ts");
  const spec = sanitizeSpec(read("assets/rooms/lz_office/spec.json"));
  const s = structuredClone(spec);
  moveBy(s, { k: "camera", i: 0, part: "zone" }, [1, 0, 2]);
  assert.deepEqual(s.cameras[0].pos, spec.cameras[0].pos.map((v, k) => Math.round((v + [1, 0, 2][k]) * 1000) / 1000));
  assert.equal(s.cameras[0].zone[0][1], Math.round((spec.cameras[0].zone[0][1] + 2) * 1000) / 1000, "its zone goes with it");
  assert.ok(sameItem({ k: "camera", i: 0, part: "zone" }, { k: "camera", i: 0, part: "pos" }), "a camera's zone is the camera");
  const n = spec.props!.length;
  const del = removeMany(spec, [{ k: "prop", i: 0 }, { k: "prop", i: 2 }, { k: "light", i: 0 }]);
  assert.equal(del.props!.length, n - 2);
  assert.deepEqual(del.props!.map((p) => p.name), spec.props!.filter((_, i) => i !== 0 && i !== 2).map((p) => p.name), "the right ones go");
  const [dup, sels] = duplicateMany(spec, [{ k: "prop", i: 0 }, { k: "prop", i: 1 }]);
  assert.equal(dup.props!.length, n + 2);
  assert.deepEqual(sels, [{ k: "prop", i: n }, { k: "prop", i: n + 1 }]);
  const free = { ...spec, props: spec.props!.map((p) => ({ ...p, model: undefined, locked: undefined })) };
  const [joined, at] = joinMany(free, 2, [0, 4]);
  assert.equal(joined.props!.length, n - 2);
  assert.equal(joined.props![at].name, spec.props![2].name);
  assert.equal(joined.props![at].parts!.length, 3);
});

test("align (D-193): sides, middles, floor and even spreads", async () => {
  const { alignMany } = await import("../client/src/room/model.ts");
  const spec = sanitizeSpec(read("tests/fixtures/rooms/lz_office.json"));
  const P = (s: typeof spec) => Object.fromEntries(s.props!.map((p) => [p.name, p]));
  const sel = ["desk", "couch", "shelf"].map((n) => ({ k: "prop" as const, i: spec.props!.findIndex((p) => p.name === n) }));
  const { couch, shelf } = P(spec);
  const left = P(alignMany(spec, sel, "x-min"));
  assert.ok(Math.abs((left.desk.pos[0] - 1) - (left.couch.pos[0] - 0.9)) < 1e-9, "left sides meet");
  assert.equal(left.couch.pos[0], couch.pos[0], "the leftmost stays");
  const spread = P(alignMany(spec, sel, "x-spread"));
  assert.ok(Math.abs(spread.desk.pos[0] - (couch.pos[0] + shelf.pos[0]) / 2) < 1e-3, "the middle one goes halfway");
  const floor = P(alignMany(spec, [{ k: "prop", i: spec.props!.findIndex((p) => p.name === "neon_sign") }], "floor"));
  assert.equal(floor.neon_sign.pos[1], 0);
});

test("the Library keeps how a model is shown (D-196), and drops what is as fitted", async () => {
  const { sanitizeLibrary } = await import("../shared/library.ts");
  const lib = read("assets/library.json");
  lib.items.keycard.show = { dialog: { turn: 30, zoom: 1.5, flat: "keep", roll: 0 }, inventory: { zoom: 1, flat: "auto" } };
  const out = sanitizeLibrary(lib);
  assert.deepEqual(out.items.keycard.show, { dialog: { turn: 30, zoom: 1.5, flat: "keep" } });
  lib.items.keycard.show = { dialog: { flat: "sideways" } };
  assert.throws(() => sanitizeLibrary(lib));
});

test("renaming a room moves it and changes every door and event that names it (D-198)", () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "gr-editor-"));
  for (const r of ["lz_office", "lz_hall"]) fs.cpSync(path.join(ROOT, "assets", "rooms", r), path.join(tmp, "assets", "rooms", r), {
    recursive: true, filter: (f) => !f.endsWith(".png") || f.endsWith("cam_a.png"),
  });
  fs.writeFileSync(path.join(tmp, "assets", "rooms", "world.json"), JSON.stringify({ rooms: { lz_office: { pos: [1, 2] }, lz_hall: { pos: [0, 0] } } }));
  const store = new Store(tmp, path.join(tmp, "backup"));
  const hall = store.readSpec("lz_hall");
  hall.events = [{ when: { on: "enter_room", room: "lz_office" }, do: [{ do: "move", room: "lz_office", spawn: "start" }] }] as typeof hall.events;
  store.writeSpec("lz_hall", hall);
  store.renameRoom("lz_office", "bureau");
  assert.ok(!fs.existsSync(path.join(tmp, "assets/rooms/lz_office")), "the old folder is gone");
  assert.equal(store.readSpec("bureau").id, "bureau");
  const h = store.readSpec("lz_hall");
  assert.ok(h.doors!.some((d) => d.to === "bureau") && !h.doors!.some((d) => d.to === "lz_office"), "doors lead to the new name");
  assert.equal(JSON.stringify(h.events).includes("lz_office"), false, "events name the new name");
  assert.deepEqual(Object.keys(store.readWorld().rooms).sort(), ["bureau", "lz_hall"]);
  const imp = fs.readFileSync(path.join(tmp, "assets/rooms/bureau/cam_a.png.import"), "utf8");
  assert.ok(imp.includes('source_file="res://assets/rooms/bureau/cam_a.png"') && imp.includes("cam_a.png-" + crypto.createHash("md5").update("res://assets/rooms/bureau/cam_a.png").digest("hex")), "its images' imports follow");
  assert.throws(() => store.renameRoom("bureau", "lz_hall"), /already/);
});


test("map snapping: rooms catch on corners and linked doors, walls on corners beside them (D-295)", () => {
  const near = snapPoints([[0.1, 5], [3.1, 5]], [3, 10], [0], 0.3);
  assert.deepEqual(near.d.map((v) => Math.round(v * 1000) / 1000), [-0.1, 0]);
  assert.equal(near.guides.x, 3);
  assert.equal(near.guides.y, undefined);
  const door = snapRoom([[0, 0]], [[[1, 1], [1.2, 0.9]]], [[0.05, 0.05]], 0.3);
  assert.ok(door.door);
  assert.deepEqual(door.d.map((v) => Math.round(v * 1000) / 1000), [0.2, -0.1]);
  const none = snapRoom([[0, 0]], [], [[5, 5]], 0.3);
  assert.deepEqual(none.d, [0, 0]);
  // A wall from (0,0) to (0,4), moved out along +x: catches on (1, 2), not on (1, 9) far past its end.
  assert.equal(snapWall([0, 0], [0, 4], [1, 0], 0.85, [[1, 2]], 0.3), 1);
  assert.equal(snapWall([0, 0], [0, 4], [1, 0], 0.85, [[1, 9]], 0.3), null);
});

test("each enemy base's awareness matches the game (D-301)", () => {
  const zombie = fs.readFileSync(path.join(ROOT, "game/rooms/zombie.gd"), "utf8");
  const aware = JSON.parse(zombie.match(/^const AWARE := (.+)$/m)![1]);
  assert.deepEqual(Object.keys(aware).sort(), Object.keys(ENEMY_AWARE).sort());
  for (const [base, [sight, view, hear]] of Object.entries(aware) as [string, number[]][]) {
    assert.deepEqual(ENEMY_AWARE[base], { sight, view, hear });
  }
});

test("an interactable the player can never use is found (D-305)", () => {
  const floor: Poly = [[-3, -3], [3, -3], [3, 3], [-3, 3]];
  const on = (id: string) => ({ when: { on: "interact", what: "prop", id }, do: [] }) as any;
  const box = (name: string, pos: [number, number, number], size: [number, number, number]) => ({ name, pos, size });
  // Two drawers one above the other: neither can be told apart.
  const stacked = { floor, props: [box("low", [-2.85, 0.2, 0], [0.3, 0.85, 0.9]), box("high", [-2.85, 1.2, 0], [0.3, 0.85, 0.9])], events: [on("low"), on("high")] };
  assert.deepEqual(unreachableUsables(stacked as any).map((u) => u.id).sort(), ["high", "low"]);
  // Side by side, each has its own place.
  const apart = { floor, props: [box("a", [-2.85, 0.2, -1], [0.3, 0.85, 0.9]), box("b", [-2.85, 0.2, 1], [0.3, 0.85, 0.9])], events: [on("a"), on("b")] };
  assert.deepEqual(unreachableUsables(apart as any), []);
  // Without events, a stack is scenery.
  assert.deepEqual(unreachableUsables({ ...stacked, events: [on("low")] } as any), []);
  // A board on the wall beside a door: the door takes its zone, the board is read from beside it.
  const door = { id: "d", zone: [[-3, -0.6], [-3, 0.6], [-2.45, 0.6], [-2.45, -0.6]] };
  const board = { floor, props: [box("board", [-2.98, 1.1, 0.5], [0.04, 0.9, 1.4])], doors: [door], events: [on("board")] };
  assert.deepEqual(unreachableUsables(board as any), []);
  // One reached only from inside a door's zone is the door's.
  const wide = { id: "d", zone: [[-3, -1.2], [-3, 1.2], [-1.9, 1.2], [-1.9, -1.2]] };
  const hidden = { ...board, doors: [wide], props: [box("board", [-2.98, 1.1, 0], [0.04, 0.9, 0.3])] };
  assert.deepEqual(unreachableUsables(hidden as any).map((u) => u.by), [["door d"]]);
});

test("a saved room re-renders its unpainted cameras when their layout changed, and flags painted ones (D-310)", async () => {
  const { cameraLayout, staleCameras } = await import("../shared/schema.ts");
  process.env.BLENDER = process.execPath;   // a stand-in that fails at once: no real render here
  const { Renders } = await import("../server/src/renders.ts");
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "gr-renders-"));
  const room = path.join(dir, "r");
  fs.mkdirSync(room);
  const cam = (id: string, x: number) => ({ id, pos: [x, 2, 3], look: [0, 1, 0], fov: 50, zone: [[-1, -1], [1, -1], [1, 1], [-1, 1]] });
  const spec: any = { id: "r", floor: [[-3, -3], [3, -3], [3, 3], [-3, 3]], props: [{ name: "box", pos: [0, 0, 0], size: [1, 1, 1] }], cameras: [cam("a", 1), cam("b", -1)], events: [] };
  fs.writeFileSync(path.join(room, "spec.json"), JSON.stringify(spec));
  for (const f of ["cam_a.png", "cam_a_depth.png", "cam_a_paint.png", "cam_b.png", "cam_b_depth.png"]) fs.writeFileSync(path.join(room, f), "");
  const r = new Renders(dir, () => room);
  // Saved as it was: nothing to do, and each camera's render is recorded as showing this layout.
  assert.deepEqual(r.saved("r", spec, spec), { rendering: [], stale: [] });
  assert.equal(r.record("r").b, cameraLayout(spec, "b"));
  // An event changes nothing in the picture.
  const evented = { ...spec, events: [{ when: { on: "enter" }, do: [] }] };
  assert.equal(cameraLayout(evented, "a"), cameraLayout(spec, "a"));
  // The box moves: b (unpainted) is re-rendered, a (painted) is stale and left alone.
  const moved = { ...spec, props: [{ name: "box", pos: [1, 0, 0], size: [1, 1, 1] }] };
  fs.writeFileSync(path.join(room, "spec.json"), JSON.stringify(moved));
  const out = r.saved("r", spec, moved);
  assert.deepEqual(out, { rendering: ["b"], stale: ["a"] });
  assert.deepEqual(staleCameras(moved, r.record("r"), { "cam_a_paint.png": 1 }), ["a"]);
  // The stand-in fails: the error is reported, and b's record still shows the old layout.
  for (let i = 0; i < 50 && r.status("r").rendering.length; i++) await new Promise((ok) => setTimeout(ok, 100));
  assert.match(r.status("r").error ?? "", /could not render/);
  assert.equal(r.record("r").b, cameraLayout(spec, "b"));
  // An exported render uploaded for a camera shows the room as saved.
  r.uploaded("r", "a");
  assert.deepEqual(staleCameras(moved, r.record("r"), { "cam_a_paint.png": 1 }), []);
  fs.rmSync(dir, { recursive: true, force: true });
});

test("a camera behind a wall sees the room through it: that wall alone is left out of its renders (D-313)", async () => {
  const { buildRoom, cutWalls } = await import("../client/src/room/scene.ts");
  for (const floor of [[[-3, -2], [3, -2], [3, 2], [-3, 2]], [[-3, 2], [3, 2], [3, -2], [-3, -2]]] as Poly[]) {   // either winding
    const room = buildRoom({ id: "r", floor, cameras: [], props: [] } as any, { shading: "lit", ceiling: false, forExport: true, onLoad: () => {} } as any);
    const walls = room.getObjectByName("walls")!.children;
    const shown = () => walls.filter((w) => w.visible).map((w) => (w.userData.edge as number[]).slice(2).map((v) => Math.sign(v)).join());
    cutWalls(room, [-1.8, 2.7, 2.45]);   // 0.45 m past the z = 2 wall
    assert.equal(walls.length, 4);
    assert.deepEqual(shown().sort(), ["-1,0", "0,-1", "1,0"]);
    cutWalls(room, [0, 2, 0]);           // inside: every wall
    assert.equal(shown().length, 4);
  }
});

test("the armor case keeps all three suit choices on unlock and reopen", () => {
  const dir = "assets/rooms/lz_tank_room/";
  const saved = JSON.parse(JSON.stringify(sanitizeSpec(read(dir + "spec.json"))));
  const reloaded = sanitizeSpec(saved);
  const room = deriveRoom(reloaded);
  assert.deepEqual(room, read(dir + "room.json"));
  const offers = (reloaded.events ?? []).flatMap(event => event.do).filter(action => action?.alternate === "noor_field");
  assert.equal(offers.length, 2);
  assert.ok(offers.every(action => action.third === "noor_third"));
});

test("Lazaret travel, scenery and settings survive an editor save", () => {
  const rooms = fs.readdirSync(path.join(ROOT,"assets/rooms")).filter(id=>id.startsWith("lz_"));
  const seen = new Set(["lz_tank_room"]);
  for (const id of seen) {
    const dir = "assets/rooms/" + id + "/";
    const raw = read(dir + "spec.json");
    const s = sanitizeSpec(raw);
    assert.deepEqual(deriveRoom(s), read(dir+"room.json"), id);
    const records = read(dir + "renders.json");
    for (const cam of s.cameras ?? []) {
      assert.equal(cameraLayout(s, cam.id), records[cam.id], id + "/" + cam.id);
      for (const layer of ["paint", "depth"]) {
        assert.ok(fs.existsSync(path.join(ROOT, dir, "cam_" + cam.id + "_" + layer + ".png")));
      }
    }
    assert.deepEqual(s.props?.map(p=>p.relief),raw.props.map((p:any)=>p.relief));
    assert.equal(s.services,raw.services);
    for(const d of s.doors??[]) {
      const dest=read("assets/rooms/"+d.to+"/spec.json");
      assert.ok(dest.spawns[d.spawn], d.id);
      const back=dest.doors.find((v:any)=>v.to===id);
      assert.ok(back, d.id);
      if(d.passage?.startsWith("lift") || d.passage?.startsWith("ladder"))
        assert.equal(back.passage,d.passage.endsWith("up")?d.passage.replace("_up","_down"):d.passage.replace("_down","_up"));
      if (d.hatch && d.passage === "split") {
        assert.equal(back.passage, "split", d.id);
        assert.equal(back.hatch, d.hatch, d.id);
        assert.ok(!back.look && !d.look, d.id);
        for (const ext of [".png", "_frame.png"])
          assert.ok(fs.existsSync(path.join(ROOT, dir + "door_" + d.id + ext)), d.id);
      } else if (d.hatch) {
        assert.ok(back.hatch, id + " to " + d.to);
        assert.equal(d.look?.type, "swing");
        assert.equal(d.look!.hinge! + back.look.hinge, 720, "opposite latch sides");
        assert.notEqual(!!d.look?.push, !!back.look.push, "only the pull side has exposed hinges");
      }
      if(!d.passage) for(const ext of [".png","_frame.png"])
        assert.ok(fs.existsSync(path.join(ROOT,dir+"door_"+d.id+ext)),d.id);
      seen.add(d.to);
    }
  }
  assert.deepEqual([...seen].sort(),rooms.sort());
  const r=read("assets/rooms/lz_armory/spec.json");
  assert.equal(deriveRoom(sanitizeSpec({...r,return_chance:0})).return_chance,0);
  assert.throws(()=>sanitizeSpec({...r,return_chance:25}),SpecError);
});

test("a fresh containment setup generates editable release events only once", () => {
  const tank = read("assets/rooms/lz_tank_hall/spec.json");
  assert.deepEqual(releaseEvents(tank), []);
  const s = sanitizeSpec({ ...tank, events: [] });
  const events = releaseEvents(s);
  assert.equal(events.length, 4);
  assert.deepEqual(events[0].when.id, ["vat_01_base","vat_11_base"]);
  assert.deepEqual(events[3].do[1].enemy, ["relapse_1","relapse_2"]);
  const single = sanitizeSpec(tank);
  setOccupants(single, [{subject:"vat_01_base",enemy:"relapse_1"}]);
  assert.equal(single.events![0].when.id, "vat_01_base");
  assert.equal(single.events![5].do[1].enemy, "relapse_1");
  setOccupants(single, [{subject:"vat_01_base",enemy:"relapse_1"}, ...tank.containment.linked]);
  assert.deepEqual(single.events, tank.events);
  const saved = sanitizeSpec({ ...s, events });
  assert.deepEqual(releaseEvents(saved), []);
  assert.deepEqual(deriveRoom(saved).events, saved.events);
  assert.deepEqual(releaseEvents({ ...s, enemies: [] }), []);
  assert.deepEqual(releaseEvents({ ...s, events: [events[0]] }), []);
});

test("changing hatch hardware or relief invalidates the painting, renaming a door does not", () => {
  const s = sanitizeSpec(read("assets/rooms/lz_tank_room/spec.json"));
  const layout = () => cameraLayout(s, "a");
  const original = layout();
  const door = s.doors!.find(d => d.look?.type === "swing")!;
  door.id = "renamed";
  assert.equal(layout(), original);
  door.look!.push = !door.look!.push;
  assert.notEqual(layout(), original);
  door.look!.push = !door.look!.push;
  const prop = s.props!.find(p => !p.model)!;
  prop.relief = prop.relief === "vat" ? undefined : "vat";
  assert.notEqual(layout(), original);
});

test("Installation staff keep their appearance across a room save and reload", () => {
  for (const room of ["medbay", "morgue", "pharmacy", "decontamination", "service"]) {
    const path = "assets/rooms/lz_" + room;
    const saved = sanitizeSpec(read(path + "/spec.json"));
    const reloaded = sanitizeSpec(JSON.parse(JSON.stringify(saved)));
    const expected = room === "morgue" ? "mortuary_staff" : ["service", "decontamination"].includes(room) ? "decontamination_worker" : "clinical_staff";
    assert.equal(reloaded.enemies?.[0].body, expected);
    if (room === "morgue") {
      const wake = reloaded.events?.flatMap(e => e.do).find(a => a.do === "wake");
      assert.equal(wake?.rise_skip, 90);
    }
    assert.deepEqual(deriveRoom(reloaded).enemies, read(path + "/room.json").enemies);
  }
});

test("Checkpoint keeps its white Alter Ego through editor export", () => {
  const spec = read("assets/rooms/lz_checkpoint/spec.json");
  const enemy = spec.enemies.find((e: { id: string }) => e.id === "first_hollow_meet");
  assert.equal(enemy.kind, "alter_ego");
  assert.equal(enemy.body, "kunoichi_white");
  const exported = deriveRoom(sanitizeSpec(spec));
  assert.deepEqual(exported.enemies, spec.enemies);
  assert.equal(exported.enemies.length, 1);
  assert.equal(enemy.off, true);
  assert.equal(exported.enemies?.[0].slug_step, true);
  enemy.slug_step = false;
  assert.equal(sanitizeSpec(spec).enemies![0].slug_step, undefined);
  const reveal = spec.events.find((event: {when: {on: string}}) => event.when.on === "spawn_in_view");
  assert.ok(reveal.once);
  assert.ok(Array.isArray(exported.events));
  assert.deepEqual(exported.events.find(event => event.when.on === "spawn_in_view"), reveal);
  enemy.body = "../unknown";
  assert.throws(() => sanitizeSpec(spec), SpecError);
});

test("room presentation settings survive edits and reject invalid sources", () => {
  const spec = read("assets/rooms/lz_security/spec.json");
  const saved = sanitizeSpec(spec);
  assert.deepEqual(saved.map_goals, ["flag:safe_taken","door:to_lz_armory"]);
  assert.deepEqual(saved.ambience, spec.ambience);
  assert.equal(saved.foot_surface, "rubber");
  assert.throws(() => sanitizeSpec({...spec, ambience:{...spec.ambience, sound:"../outside"}}), SpecError);
  assert.throws(() => sanitizeSpec({...spec, foot_surface:"glass"}), SpecError);
  assert.throws(() => sanitizeSpec({...spec, map_goals:["bad"]}), SpecError);
});

test("per-spawn health survives room export and resets to the library at 1x", () => {
  const spec = read("assets/rooms/lz_tank_hall/spec.json");
  const enemy = spec.enemies.find((e: { id: string }) => e.id === "relapse_1");
  const room = deriveRoom(sanitizeSpec(spec));
  assert.deepEqual(room.enemies, spec.enemies);
  assert.equal(enemy.hp_scale, 2);
  enemy.hp_scale = 1;
  assert.equal(sanitizeSpec(spec).enemies![0].hp_scale, undefined);
  enemy.hp_scale = 0;
  assert.throws(() => sanitizeSpec(spec), SpecError);
});

test("painting alignment keeps one offset despite a misplaced landmark", async () => {
  const { paintingOffset } = await import("../client/src/room/registration.ts");
  assert.deepEqual(paintingOffset([]), [0, 0]);
  const [x,y] = paintingOffset([[.1,.2,.11,.21],[.5,.4,.51,.41],[.7,.6,.62,.68]]);
  assert.ok(Math.abs(x-.01)<1e-8 && Math.abs(y-.01)<1e-8);
});

test("two message tablets keep separate notifications and notes across a room save", () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "gr-tablets-"));
  const store = new Store(tmp, path.join(tmp, "backup"));
  const s = read("assets/rooms/lz_tank_room/spec.json");
  const source = s.events.find((e: {when: {id?: string}}) => e.when.id === "glass_phone");
  s.meshes.push({ ...s.meshes.find((m: {type: string}) => m.type === "glass_phone"), id: "tablet2" });
  s.events.push({ when: { ...source.when, id: "tablet2" }, do: [{ do: "read", text: "Door sealed.", sender: "Lab", subject: "Isolation", summary: "Warning", note: false }] });
  store.writeSpec(s.id, s);
  const loaded = store.readSpec(s.id);
  assert.equal(loaded.events!.find(e => e.when.id === "glass_phone")!.do[0].subject, "Locker access");
  assert.deepEqual((deriveRoom(loaded).events as unknown[]).at(-1), s.events.at(-1));
});

test("room lighting preserves zero sky fill and leaves camera layouts intact", () => {
  const base = sanitizeSpec(read("assets/rooms/lz_hall/spec.json"));
  for (const sky_fill of [0, 5, 100]) {
    const changed = sanitizeSpec({ ...base, sky_fill });
    assert.equal(deriveRoom(changed).sky_fill, sky_fill);
    for (const cam of base.cameras!) assert.equal(cameraLayout(changed, cam.id), cameraLayout(base, cam.id));
  }
  assert.throws(() => sanitizeSpec({ ...base, sky_fill: 101 }), SpecError);
  assert.equal(deriveRoom(sanitizeSpec({ ...base, sky_fill: undefined })).sky_fill, undefined);
});

test("live dimming changes room output without invalidating the backdrop", () => {
  const base = sanitizeSpec(read("assets/rooms/lz_hall/spec.json"));
  const changed = sanitizeSpec({ ...base, display_brightness: 37 });
  assert.equal(deriveRoom(changed).display_brightness, 37);
  for (const cam of base.cameras!) assert.equal(cameraLayout(changed, cam.id), cameraLayout(base, cam.id));
  assert.throws(() => sanitizeSpec({ ...base, display_brightness: 101 }), SpecError);
  assert.equal(deriveRoom(sanitizeSpec({ ...base, display_brightness: undefined })).display_brightness, undefined);
});


test("Custody gate retains its passable animated state after an editor save", () => {
  const library = sanitizeLibrary(read("assets/library.json"));
  const saved = sanitizeLibrary(JSON.parse(JSON.stringify(library)));
  assert.deepEqual(saved.meshes.custody_gate.states, [
    {id:"closed"}, {id:"open",anim:"slide",passable:true}
  ]);
});
