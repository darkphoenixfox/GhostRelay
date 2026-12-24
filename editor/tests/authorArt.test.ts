import test from "node:test";
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { assets, finishes } from "../shared/roomArt.ts";
import { type Light, sanitizeSpec, cameraLayout, deriveRoom } from "../shared/schema.ts";

const floor = [
  [-3, 2],
  [3, 2],
  [3, -2],
  [-3, -2],
];
const base = {
  id: "test_art",
  floor,
  props: [{ name: "machine", pos: [0, 0, -1], size: [1, 2, 1], rot: 45, block: true }],
  cameras: [{ id: "a", pos: [0, 2, 2], look: [0, 1, -1], zone: floor }],
};
const withArt = (art: unknown) => ({ ...base, props: [{ ...base.props[0], art }] });
test("Medbay keeps a locked medication cabinet for its keypad puzzle", () => {
  const { rooms } = JSON.parse(readFileSync("../scripts/room_art/profiles.json", "utf8"));
  const spec = JSON.parse(readFileSync("../assets/rooms/lz_medbay/spec.json", "utf8"));
  const cabinet = spec.props.find((p: { name: string }) => p.name === "drug_cabinet");
  assert.ok(cabinet);
  assert.equal(spec.panels[cabinet.name].type, "keypad");
  assert.equal(rooms.lz_medbay.props[cabinet.name], "medlock");
  assert.equal(cabinet.art?.asset ?? rooms.lz_medbay.props[cabinet.name], "medlock");
  const original = sanitizeSpec(spec);
  cabinet.art = { asset: "medlock" };
  const saved = sanitizeSpec(spec);
  const loaded = sanitizeSpec(JSON.parse(JSON.stringify(saved)));
  assert.equal(loaded.props?.find((p) => p.name === cabinet.name)?.art?.asset, "medlock");
  assert.deepEqual(deriveRoom(loaded), deriveRoom(original));
});

test("art settings round-trip without changing collision or gameplay", () => {
  const original = sanitizeSpec(base);
  const scene = sanitizeSpec({
    ...withArt({
      asset: "tickets",
      fit: "repeat",
      count: 2,
      material: "stainless",
      wear: "worn",
      tint: [1, 0.8, 0.2],
      glow: 1,
    }),
    environment: {
      building: "lt",
      wall: "teal",
      ceiling: "steel",
      floor: "dark",
      door: "pressure",
      lights: true,
      exposure: 0.8,
      intensity: 0.45,
    },
  });
  assert.equal(scene.environment?.door, "pressure");
  assert.equal(scene.props?.[0].art?.count, 2);
  assert.deepEqual(sanitizeSpec(JSON.parse(JSON.stringify(scene))), scene);
  assert.deepEqual(deriveRoom(scene), deriveRoom(original));
  assert.notEqual(cameraLayout(scene, "a"), cameraLayout(original, "a"));
  assert.notEqual(
    cameraLayout({ ...original, environment: scene.environment }, "a"),
    cameraLayout(original, "a"),
  );
  assert.notEqual(cameraLayout({ ...original, props: scene.props }, "a"), cameraLayout(original, "a"));
});
test("only catalog assets, finishes and bounded options are accepted", () => {
  for (const asset of Object.keys(assets)) {
    assert.equal(sanitizeSpec(withArt({ asset })).props?.[0].art?.asset, asset);
    if (asset !== "omit") assert(existsSync("client/public/room-art/" + asset + ".png"));
  }
  for (const floor of Object.keys(finishes))
    assert.equal(sanitizeSpec({ ...base, environment: { floor } }).environment?.floor, floor);
  for (const invalid of [
    { asset: "../test" },
    { asset: "cold", fit: "invalid" },
    { asset: "vent", count: 99 },
    { asset: "primitive", tint: [-1, 0, 0] },
  ])
    assert.throws(() => sanitizeSpec(withArt(invalid)));
  for (const environment of [
    { door: "anything" },
    { wall: "missing" },
    { intensity: 9 },
    { key: [1, 2] },
    { lights: "yes" },
  ])
    assert.throws(() => sanitizeSpec({ ...base, environment }));
});
test("legacy specs keep automatic assets and no lighting overrides", () => {
  const scene = sanitizeSpec({ ...base, props: [{ ...base.props[0], relief: "cold" }] });
  assert.equal(scene.environment, undefined);
  assert.equal(scene.props?.[0].art, undefined);
  assert.equal(scene.props?.[0].relief, "cold");
});

test("synced brightness drives exported light energy once and changes the render stamp", () => {
  const lamps: Light[] = [{ pos: [1, 2, 3], color: [0.2, 0.72, 1], power: 40, energy: 1.2, range: 5 }];
  const normal = sanitizeSpec({ ...base, lights: lamps, environment: { lights: "sync" } });
  const dim = sanitizeSpec({ ...normal, environment: { lights: "sync", brightness: 0.25 } });
  const values = (s: typeof normal) => deriveRoom(s).lights as typeof lamps;
  assert.equal(values(dim)[0].energy, 0.3);
  assert.equal(values(sanitizeSpec(dim))[0].energy, 0.3);
  assert.equal(dim.lights![0].energy, 1.2);
  assert.equal(values(normal)[0].energy, 1.2);
  assert.equal(values(dim)[0].range, 5);
  assert.equal(values({ ...dim, environment: { lights: true, brightness: 0.25 } })[0].energy, 1.2);
  assert.notEqual(cameraLayout(normal, "a"), cameraLayout(dim, "a"));
  assert.notEqual(
    cameraLayout(normal, "a"),
    cameraLayout({ ...normal, lights: [{ ...lamps[0], energy: 0.4 }] }, "a"),
  );
  assert.throws(() => sanitizeSpec({ ...normal, environment: { lights: "sync", brightness: -1 } }));
});

test("Stairwell has a clear approach and connected switchback landings", () => {
  const spec = sanitizeSpec(JSON.parse(readFileSync("../assets/rooms/lz_stairwell/spec.json", "utf8")));
  const bounds = (name: string) => {
    const p = spec.props!.find((item) => item.name === name)!;
    const [x, y, z] = p.pos;
    const [w, h, d] = p.size;
    return { top: y + h, base: y, north: z - d / 2, south: z + d / 2, rot: p.rot ?? 0, x, w };
  };
  const lower = bounds("flight_1");
  const turn = bounds("turn");
  const upper = bounds("flight_2");
  const bridge = bounds("bridge");
  const landing = bounds("landing");
  const close = (a: number, b: number) => assert.ok(Math.abs(a - b) < 0.001);
  assert.equal(lower.rot, 180);
  assert.equal(upper.rot, 0);
  assert.ok(lower.north - Math.min(...spec.floor.map((pt) => pt[1])) > 1.2);
  assert.ok(lower.x - lower.w / 2 >= upper.x + upper.w / 2);
  close(lower.south, turn.north);
  close(upper.south, turn.north);
  close(lower.top, turn.top);
  close(turn.top, upper.base);
  close(upper.north, bridge.south);
  close(upper.top, bridge.top);
  close(bridge.north, landing.south);
  close(bridge.top, landing.top);
  close(landing.top, bounds("shutter").base);
  assert.equal(spec.doors?.find((d) => d.to === "lz_north_b3")?.passage, "lift_up");
});

test("fallen staff save as weighted scenery without joining the enemy list", () => {
  for (const [room, kind] of [["cafeteria", "staff_slumped"], ["stairwell", "staff_seated"]]) {
    const source = JSON.parse(readFileSync(`../assets/rooms/lz_${room}/spec.json`, "utf8"));
    const spec = sanitizeSpec(source);
    const mesh = spec.meshes?.find((m) => m.type === kind);
    assert.ok(mesh?.dynamic);
    assert.equal(mesh.weight, 76);
    assert.ok(existsSync(`../assets/models/props/${kind}.glb`));
    const saved = sanitizeSpec(JSON.parse(JSON.stringify(spec)));
    assert.deepEqual(saved.meshes, spec.meshes);
    assert.deepEqual(deriveRoom(saved).enemies, source.enemies);
  }
});
