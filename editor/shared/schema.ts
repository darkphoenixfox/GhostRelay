// The room data the editor reads and writes (D-058). spec.json is the source
// of truth (D-021); room.json is derived from it here, exactly as
// scripts/tools/build_room.py derives it, so a room edited in the browser
// plays without Blender. Coordinates are Godot's: x right, y up, z toward the
// viewer, metres. Yaw in degrees about +y (Godot's and three.js's sense).

export type Vec2 = [number, number];
export type Vec3 = [number, number, number];
export type Poly = Vec2[];

export interface Prop {
  name: string;
  pos: Vec3;            // centre of the base
  size: Vec3;           // w, h, d (a cylinder: w = diameter, d ignored)
  color?: Vec3;
  emit?: number;
  rough?: number;
  block?: boolean;
  glass?: boolean;
  shape?: "box" | "cylinder";
  rot?: number;         // yaw, degrees
  model?: string;       // res-relative .glb, drawn live in the game
  interact?: string;    // event id raised by INTERACT next to it
  locked?: boolean;     // editor only (D-068): painted into a backdrop, so it can't be moved
}

export interface Light {
  name?: string;
  pos: Vec3;
  color?: Vec3;
  power?: number;       // Blender watts (the greybox render)
  energy?: number;      // Godot (the characters)
  range?: number;
  locked?: boolean;     // editor only (D-077): in a painted backdrop's light; position, colour and power stay
}

export interface Camera {
  id: string;
  pos: Vec3;
  look: Vec3;
  fov?: number;         // vertical, degrees
  zone: Poly;
  aim_zone?: boolean;   // editor (D-069): looks at the middle of its zone, at look's height
  locked?: boolean;     // editor only (D-077): its backdrop is painted; position, aim, fov and id stay
}

export interface Door { id: string; zone: Poly; to: string; spawn: string; look?: DoorLook; lock?: DoorLock; needs?: Need[] }
/** A condition on a door or an item (D-124), checked before anything else:
 *  she wears her armor, a flag is set, or she carries an item (which she
 *  keeps). `say` is her line when it is not met. */
export type Need = ({ kind: "armor" } | { kind: "flag"; flag: string } | { kind: "item"; item: string }) & { say?: string };
/** What happens when she takes an item, takes what it holds, or uses it (D-124). */
export type Effect = { kind: "armor"; on: boolean } | { kind: "flag"; flag: string } | { kind: "unlock"; door: string; room?: string } | { kind: "say"; text: string } | { kind: "picture"; image: string };
/** How an item looks in a state (D-124): as it is, its glass gone dark, hidden, or as another item kind's model. */
export const LOOKS = ["same", "dark_glass", "hidden"];
export type ItemLook = { opened?: string; emptied?: string };

/** How a door's sequence (D-053) opens (D-075). New kinds of doorway go here. */
export const DOOR_TYPES = [
  { v: "swing", label: "Swinging, on hinges" },
  { v: "slide_up", label: "Sliding up" },
  { v: "slide_down", label: "Sliding down" },
  { v: "slide_left", label: "Sliding left" },
  { v: "slide_right", label: "Sliding right" },
] as const;
export type DoorType = (typeof DOOR_TYPES)[number]["v"];

/** A door's sequence paintings, door_<id>.png over door_<id>_frame.png (same
 *  size, in register), and how the door moves (D-075). Pixels are the door
 *  painting's. */
export interface DoorLook {
  type: DoorType;
  offset?: Vec2;   // where the door painting sits on the frame, in pixels
  hinge?: number;  // swing: the hinge barrel's x in the door painting; right of its middle = hinged on the right
  scale?: number;  // the door's size over the frame (D-080): 1 = as painted, pixel for pixel
}
export interface Enemy { kind: string; pos: Vec2; yaw?: number }
export interface EnemyArea { poly: Poly; kinds: string[]; count: number }
export interface Item {
  kind: string;
  pos: Vec3;
  yaw?: number;
  mode?: "collect" | "interact";   // D-087: collectible (to the inventory, the default) or only interactable (stays where it is)
  read?: string;   // D-085: what it shows when she interacts with it
  holds?: string;  // D-121: a container: the item kind inside, offered once it is open
  lock?: DoorLock; // D-121, D-124: a container's keypad code, or the item that opens it
  needs?: Need[];     // D-124
  effects?: Effect[]; // D-124
  look?: ItemLook;    // D-124
}

/** A door's lock (D-085): a PIN typed on its keypad, or an item she carries. */
export type DoorLock = { kind: "pin"; code: string } | { kind: "item"; item: string };

export interface RoomSpec {
  id: string;
  floor: Poly;
  wall_h?: number;
  colors?: { floor?: Vec3; wall?: Vec3; ceiling?: Vec3 };
  props?: Prop[];
  lights?: Light[];
  cameras: Camera[];
  doors?: Door[];
  spawns?: Record<string, [number, number, number]>;
  enemies?: Enemy[];
  enemy_areas?: EnemyArea[];
  items?: Item[];
  glass_areas?: { pos: Vec3; size: Vec3; rot?: number }[];
  reflect?: ReflectSurface[];
}

/**
 * A reflective surface (D-104): a kind of floor in the room (the floor itself,
 * a puddle, a metal plate...) with its own look. Each camera has one greyscale
 * mask per surface: reflectFile(). Values left out are REFLECT_FIELDS' defaults.
 */
export interface ReflectSurface {
  id: string;
  strength?: number; blur?: number; rise?: number; fade?: number;
  grime?: number; bend?: number; tint?: number; cover?: number;
}
export const REFLECT_ID_RE = /^[a-z][a-z0-9]{0,15}$/;
export const REFLECT_MAX = 4;
/** The sliders, with the game's defaults (REFLECT_DEFAULTS in game/rooms/room_data.gd). */
export const REFLECT_FIELDS = [
  { k: "strength", label: "Strength", tip: "How much of the mirror image a white mask shows", min: 0, max: 1.5, step: 0.01, def: 0.85, unit: "" },
  { k: "blur", label: "Blur at the floor", tip: "How soft the image is where a body meets the floor", min: 0, max: 12, step: 0.1, def: 1.5, unit: " px" },
  { k: "rise", label: "Blur with height", tip: "How much softer for each metre above the floor", min: 0, max: 30, step: 0.5, def: 5, unit: " px/m" },
  { k: "fade", label: "Fade height", tip: "The height above the floor at which the image has faded to about a third", min: 0.2, max: 6, step: 0.05, def: 1.6, unit: " m" },
  { k: "grime", label: "Break-up by floor detail", tip: "How strongly the painting's dirt, scratches and paper break the image up", min: 0, max: 6, step: 0.1, def: 1.6, unit: "" },
  { k: "bend", label: "Bend by floor relief", tip: "How far the painting's relief (tile joints, ripples) bends the image", min: 0, max: 60, step: 1, def: 14, unit: " px" },
  { k: "tint", label: "Floor colour in the image", tip: "How much of the floor's own colour tints the image", min: 0, max: 1, step: 0.01, def: 0.4, unit: "" },
  { k: "cover", label: "Hides the floor", tip: "How much a body's image hides the painted floor under it; the rest is added light", min: 0, max: 1, step: 0.01, def: 0.85, unit: "" },
] as const;
export type ReflectKey = (typeof REFLECT_FIELDS)[number]["k"];
/** The room's surfaces with the floor, which every room has, first if it isn't listed. */
export const reflectSurfaces = (spec: Pick<RoomSpec, "reflect">): ReflectSurface[] => {
  const list = spec.reflect ?? [];
  return list.some((s) => s.id === "floor") ? list : [{ id: "floor" }, ...list];
};
/** A surface's mask for a camera: the floor's is cam_<cam>_reflect.png (D-101). */
export const reflectFile = (cam: string, id: string) => (id === "floor" ? `cam_${cam}_reflect.png` : `cam_${cam}_reflect_${id}.png`);

/** `start` (D-124): how a new game begins. The room is the one with a spawn called "start". */
export interface WorldMap { rooms: Record<string, { pos: Vec2; rot?: number }>; start?: { armored: boolean } }

export const W = 1920;
export const H = 1080;
export const DEPTH_FAR = 64.0;
export const CYL_SIDES = 12;
export const ID_RE = /^[a-z][a-z0-9_]{0,31}$/;
export const ITEM_KINDS = ["blodex", "keycard", "glass_phone", "armor_case", "handgun"];
/** What a container can hold (D-121): her armor, or anything she can carry. */
export const HOLD_KINDS = ["armor", "blodex", "keycard"];
export const ENEMY_KINDS = ["zombie"];

// --- sanitising: every write passes through here ------------------------

export class SpecError extends Error {}

const SPEC_KEYS = ["id", "floor", "wall_h", "colors", "props", "lights", "cameras", "doors", "spawns",
  "enemies", "enemy_areas", "items", "glass_areas", "reflect"];

function fail(path: string, what: string): never {
  throw new SpecError(`${path}: ${what}`);
}

function num(v: unknown, path: string, lo = -1e4, hi = 1e4): number {
  if (typeof v !== "number" || !Number.isFinite(v) || v < lo || v > hi) fail(path, `expected a number in ${lo}..${hi}`);
  return v;
}

function str(v: unknown, path: string, re?: RegExp): string {
  if (typeof v !== "string" || v.length > 200 || (re && !re.test(v))) fail(path, "expected a valid string");
  return v;
}

function vec<N extends 2 | 3>(v: unknown, n: N, path: string, lo = -1e4, hi = 1e4): N extends 2 ? Vec2 : Vec3 {
  if (!Array.isArray(v) || v.length !== n) fail(path, `expected ${n} numbers`);
  return v.map((x, i) => num(x, `${path}[${i}]`, lo, hi)) as never;
}

function poly(v: unknown, path: string): Poly {
  if (!Array.isArray(v) || v.length < 3 || v.length > 256) fail(path, "expected a polygon of 3+ points");
  return v.map((p, i) => vec(p, 2, `${path}[${i}]`));
}

function arr(v: unknown, path: string): unknown[] {
  if (v === undefined) return [];
  if (!Array.isArray(v) || v.length > 1000) fail(path, "expected a list");
  return v;
}

function obj(v: unknown, path: string): Record<string, unknown> {
  if (typeof v !== "object" || v === null || Array.isArray(v)) fail(path, "expected an object");
  return v as Record<string, unknown>;
}

/** Copies the optional keys that are present, checked, in the given order. */
function opt<T extends object>(out: T, src: Record<string, unknown>, key: string, check: (v: unknown) => unknown): void {
  if (src[key] !== undefined) (out as Record<string, unknown>)[key] = check(src[key]);
}

const color = (p: string) => (v: unknown) => vec(v, 3, p, 0, 64);
const bool = (p: string) => (v: unknown) => {
  if (typeof v !== "boolean") fail(p, "expected true or false");
  return v;
};

export function sanitizeSpec(raw: unknown): RoomSpec {
  const s = obj(raw, "spec");
  const out: RoomSpec = { id: str(s.id, "id", ID_RE), floor: poly(s.floor, "floor"), cameras: [] };
  opt(out, s, "wall_h", (v) => num(v, "wall_h", 0.5, 50));
  opt(out, s, "colors", (v) => {
    const c = obj(v, "colors");
    const o: RoomSpec["colors"] = {};
    for (const k of ["floor", "wall", "ceiling"] as const) opt(o, c, k, color(`colors.${k}`));
    return o;
  });
  out.props = arr(s.props, "props").map((v, i) => {
    const p = obj(v, `props[${i}]`);
    const path = `props[${i}]`;
    const o: Prop = {
      name: str(p.name ?? `prop${i}`, `${path}.name`),
      pos: vec(p.pos, 3, `${path}.pos`),
      size: vec(p.size, 3, `${path}.size`, 0, 1e3),
    };
    opt(o, p, "color", color(`${path}.color`));
    opt(o, p, "emit", (x) => num(x, `${path}.emit`, 0, 1000));
    opt(o, p, "rough", (x) => num(x, `${path}.rough`, 0, 1));
    opt(o, p, "block", bool(`${path}.block`));
    opt(o, p, "glass", bool(`${path}.glass`));
    opt(o, p, "shape", (x) => {
      if (x !== "box" && x !== "cylinder") fail(`${path}.shape`, "box or cylinder");
      return x;
    });
    opt(o, p, "rot", (x) => num(x, `${path}.rot`, -360, 360));
    opt(o, p, "model", (x) => str(x, `${path}.model`, /^assets\/models\/[A-Za-z0-9_\-/]+\.glb$/));
    opt(o, p, "interact", (x) => str(x, `${path}.interact`, ID_RE));
    opt(o, p, "locked", bool(`${path}.locked`));
    return o;
  });
  out.lights = arr(s.lights, "lights").map((v, i) => {
    const l = obj(v, `lights[${i}]`);
    const path = `lights[${i}]`;
    const o = {} as Light;
    opt(o, l, "name", (x) => str(x, `${path}.name`));
    o.pos = vec(l.pos, 3, `${path}.pos`);
    opt(o, l, "color", color(`${path}.color`));
    opt(o, l, "power", (x) => num(x, `${path}.power`, 0, 1e6));
    opt(o, l, "energy", (x) => num(x, `${path}.energy`, 0, 100));
    opt(o, l, "range", (x) => num(x, `${path}.range`, 0, 500));
    opt(o, l, "locked", bool(`${path}.locked`));
    return o;
  });
  out.cameras = arr(s.cameras, "cameras").map((v, i) => {
    const c = obj(v, `cameras[${i}]`);
    const path = `cameras[${i}]`;
    const o: Camera = {
      id: str(c.id, `${path}.id`, /^[a-z0-9]{1,16}$/),
      pos: vec(c.pos, 3, `${path}.pos`),
      look: vec(c.look, 3, `${path}.look`),
      zone: [],
    };
    opt(o, c, "fov", (x) => num(x, `${path}.fov`, 5, 150));
    opt(o, c, "aim_zone", bool(`${path}.aim_zone`));
    opt(o, c, "locked", bool(`${path}.locked`));
    o.zone = poly(c.zone, `${path}.zone`);
    if (o.aim_zone && !o.locked) o.look = aimAt(o.zone, o.look);
    // Keep the key order build_room.py writes: id, pos, look, fov, zone.
    return { id: o.id, pos: o.pos, look: o.look, ...(o.fov !== undefined ? { fov: o.fov } : {}), zone: o.zone, ...(o.aim_zone ? { aim_zone: true } : {}), ...(o.locked ? { locked: true } : {}) };
  });
  if (out.cameras.length === 0) fail("cameras", "a room needs at least one camera");
  if (new Set(out.cameras.map((c) => c.id)).size !== out.cameras.length) fail("cameras", "camera ids must differ");
  out.doors = arr(s.doors, "doors").map((v, i) => {
    const d = obj(v, `doors[${i}]`);
    const path = `doors[${i}]`;
    return {
      id: str(d.id, `${path}.id`, ID_RE),
      zone: poly(d.zone, `${path}.zone`),
      to: str(d.to, `${path}.to`, ID_RE),
      spawn: str(d.spawn, `${path}.spawn`, ID_RE),
      ...(d.look !== undefined ? { look: doorLook(d.look, `${path}.look`) } : {}),
      ...(d.lock !== undefined ? { lock: doorLock(d.lock, `${path}.lock`) } : {}),
      ...(d.needs !== undefined && arr(d.needs, `${path}.needs`).length ? { needs: needs(d.needs, `${path}.needs`) } : {}),
    };
  });
  if (s.spawns !== undefined) {
    const sp = obj(s.spawns, "spawns");
    out.spawns = {};
    for (const [k, v] of Object.entries(sp)) out.spawns[str(k, "spawns key", ID_RE)] = vec(v, 3, `spawns.${k}`);
  }
  if (s.enemies !== undefined) {
    out.enemies = arr(s.enemies, "enemies").map((v, i) => {
      const e = obj(v, `enemies[${i}]`);
      const o: Enemy = { kind: str(e.kind, `enemies[${i}].kind`, ID_RE), pos: vec(e.pos, 2, `enemies[${i}].pos`) };
      opt(o, e, "yaw", (x) => num(x, `enemies[${i}].yaw`, -360, 360));
      return o;
    });
  }
  if (s.enemy_areas !== undefined) {
    out.enemy_areas = arr(s.enemy_areas, "enemy_areas").map((v, i) => {
      const a = obj(v, `enemy_areas[${i}]`);
      const path = `enemy_areas[${i}]`;
      const kinds = arr(a.kinds, `${path}.kinds`).map((k, j) => str(k, `${path}.kinds[${j}]`, ID_RE));
      if (kinds.length === 0) fail(`${path}.kinds`, "at least one kind");
      return { poly: poly(a.poly, `${path}.poly`), kinds, count: Math.round(num(a.count, `${path}.count`, 0, 50)) };
    });
  }
  if (s.items !== undefined) {
    out.items = arr(s.items, "items").map((v, i) => {
      const it = obj(v, `items[${i}]`);
      const o: Item = { kind: str(it.kind, `items[${i}].kind`, ID_RE), pos: vec(it.pos, 3, `items[${i}].pos`) };
      opt(o, it, "yaw", (x) => num(x, `items[${i}].yaw`, -360, 360));
      opt(o, it, "mode", (x) => {
        if (x !== "collect" && x !== "interact") fail(`items[${i}].mode`, 'expected "collect" or "interact"');
        return x;
      });
      if (o.mode === "collect") delete o.mode;   // the default
      opt(o, it, "read", (x) => {
        if (typeof x !== "string" || x.length > 2000) fail(`items[${i}].read`, "expected text up to 2000 characters");
        return x;
      });
      opt(o, it, "holds", (x) => str(x, `items[${i}].holds`, ID_RE));
      opt(o, it, "lock", (x) => doorLock(x, `items[${i}].lock`));
      if (it.needs !== undefined && arr(it.needs, `items[${i}].needs`).length) o.needs = needs(it.needs, `items[${i}].needs`);
      if (it.effects !== undefined && arr(it.effects, `items[${i}].effects`).length) o.effects = effects(it.effects, `items[${i}].effects`);
      opt(o, it, "look", (x) => {
        const l = obj(x, `items[${i}].look`);
        const out: ItemLook = {};
        for (const k of ["opened", "emptied"] as const) {
          if (l[k] !== undefined && l[k] !== "same") out[k] = str(l[k], `items[${i}].look.${k}`, ID_RE);
        }
        return Object.keys(out).length ? out : undefined;
      });
      if (o.look === undefined) delete o.look;
      return o;
    });
  }
  if (s.glass_areas !== undefined) {
    out.glass_areas = arr(s.glass_areas, "glass_areas").map((v, i) => {
      const g = obj(v, `glass_areas[${i}]`);
      const o = { pos: vec(g.pos, 3, `glass_areas[${i}].pos`), size: vec(g.size, 3, `glass_areas[${i}].size`, 0, 1e3) } as {
        pos: Vec3; size: Vec3; rot?: number;
      };
      opt(o, g, "rot", (x) => num(x, `glass_areas[${i}].rot`, -360, 360));
      return o;
    });
  }
  if (s.reflect !== undefined) {
    const list = arr(s.reflect, "reflect");
    if (list.length > REFLECT_MAX) fail("reflect", `at most ${REFLECT_MAX} surfaces`);
    out.reflect = list.map((v, i) => {
      const r = obj(v, `reflect[${i}]`);
      const o: ReflectSurface = { id: str(r.id, `reflect[${i}].id`, REFLECT_ID_RE) };
      for (const f of REFLECT_FIELDS) opt(o, r, f.k, (x) => num(x, `reflect[${i}].${f.k}`, f.min, f.max));
      return o;
    });
    if (new Set(out.reflect.map((r) => r.id)).size !== out.reflect.length) fail("reflect", "two surfaces share a name");
  }
  // Empty optional lists that weren't in the source stay out, and the keys
  // keep the order the hand-written specs use.
  for (const k of ["props", "lights", "doors"] as const) if (s[k] === undefined && out[k]?.length === 0) delete out[k];
  const ordered: Record<string, unknown> = {};
  for (const k of SPEC_KEYS) if ((out as unknown as Record<string, unknown>)[k] !== undefined) ordered[k] = (out as unknown as Record<string, unknown>)[k];
  return ordered as unknown as RoomSpec;
}

export function sanitizeWorld(raw: unknown): WorldMap {
  const w = obj(raw, "world");
  const rooms = obj(w.rooms ?? {}, "world.rooms");
  const out: WorldMap = { rooms: {} };
  for (const [id, v] of Object.entries(rooms)) {
    const r = obj(v, `world.rooms.${id}`);
    const o: { pos: Vec2; rot?: number } = { pos: vec(r.pos, 2, `world.rooms.${id}.pos`) };
    opt(o, r, "rot", (x) => num(x, `world.rooms.${id}.rot`, -360, 360));
    out.rooms[str(id, "world room id", ID_RE)] = o;
  }
  if (w.start !== undefined) out.start = { armored: obj(w.start, "world.start").armored !== false };
  return out;
}

// --- geometry ---------------------------------------------------------------

/** A prop's footprint on the floor (x, z): 4 corners for a box (turned by its
 *  yaw), CYL_SIDES for a cylinder. Matches build_room.py's _footprint. */
export function footprint(p: Pick<Prop, "pos" | "size" | "shape" | "rot">): Poly {
  const [x, , z] = p.pos;
  const [w, , d] = p.size;
  const a = ((p.rot ?? 0) * Math.PI) / 180;
  const c = Math.cos(a);
  const s = Math.sin(a);
  // Godot / three.js yaw: x' = x cos + z sin, z' = -x sin + z cos.
  const turn = (lx: number, lz: number): Vec2 => [x + lx * c + lz * s, z - lx * s + lz * c];
  if (p.shape === "cylinder") {
    const r = w / 2;
    const out: Poly = [];
    for (let i = 0; i < CYL_SIDES; i++) {
      const t = (2 * Math.PI * i) / CYL_SIDES;
      out.push([x + r * Math.cos(t), z + r * Math.sin(t)]);
    }
    return out;
  }
  if (!p.rot) return [[x - w / 2, z - d / 2], [x + w / 2, z - d / 2], [x + w / 2, z + d / 2], [x - w / 2, z + d / 2]];
  return [turn(-w / 2, -d / 2), turn(w / 2, -d / 2), turn(w / 2, d / 2), turn(-w / 2, d / 2)];
}

export function inside(poly: Poly, x: number, z: number): boolean {
  let c = false;
  for (let i = 0; i < poly.length; i++) {
    const [ax, az] = poly[i];
    const [bx, bz] = poly[(i + 1) % poly.length];
    if (az > z !== bz > z && x < ax + ((z - az) * (bx - ax)) / (bz - az)) c = !c;
  }
  return c;
}

// --- room.json ----------------------------------------------------------------

/** room.json as build_room.py writes it (same keys, same order). */
export function deriveRoom(spec: RoomSpec): Record<string, unknown> {
  const props = spec.props ?? [];
  return {
    id: spec.id,
    floor: spec.floor,
    obstacles: props.filter((p) => p.block).map(footprint),
    cameras: spec.cameras.map((c) => ({ id: c.id, pos: c.pos, look: c.look, fov: c.fov ?? 50.0, zone: c.zone })),
    doors: spec.doors ?? [],
    enemies: spec.enemies ?? [],
    ...(spec.enemy_areas ? { enemy_areas: spec.enemy_areas } : {}),
    items: spec.items ?? [],
    spawns: spec.spawns ?? {},
    lights: (spec.lights ?? []).map((l) => ({
      pos: l.pos, color: l.color ?? [1, 1, 1], energy: l.energy ?? 1.0, range: l.range ?? 8.0,
    })),
    depth_far: DEPTH_FAR,
    wall_h: spec.wall_h ?? 3.2,
    props: props.map((p, i) => ({
      name: p.name ?? `prop${i}`, pos: p.pos, size: p.size,
      ...(p.shape && p.shape !== "box" ? { shape: p.shape } : {}),
      ...(p.rot ? { rot: p.rot } : {}),
      ...(p.model ? { model: p.model } : {}),
      ...(p.interact ? { interact: p.interact } : {}),
    })),
    size: [W, H],
  };
}

/** JSON as Python's json.dump(indent=1) lays it out (a trailing newline-free
 *  document); numbers JS prints as integers stay integers (the game reads either). */
export function toJson(v: unknown): string {
  return JSON.stringify(v, null, 1);
}

// --- door placement (D-059) ---------------------------------------------------

/** How far past a wall line a door zone may reach: halfway through the wall
 *  (build_room.py's walls are 0.2 m thick). */
export const DOOR_MARGIN = 0.1;

/** The nearest point on the polygon's outline to (x, z). */
export function closestOnOutline(poly: Poly, x: number, z: number): Vec2 {
  let best: Vec2 = poly[0];
  let bd = Infinity;
  for (let i = 0; i < poly.length; i++) {
    const [ax, az] = poly[i];
    const [bx, bz] = poly[(i + 1) % poly.length];
    const ex = bx - ax, ez = bz - az;
    const l2 = ex * ex + ez * ez;
    const t = l2 > 0 ? Math.max(0, Math.min(1, ((x - ax) * ex + (z - az) * ez) / l2)) : 0;
    const px = ax + ex * t, pz = az + ez * t;
    const d = (px - x) ** 2 + (pz - z) ** 2;
    if (d < bd) {
      bd = d;
      best = [px, pz];
    }
  }
  return best;
}

/** A door zone point may lie on the floor or up to DOOR_MARGIN past its outline. */
export function doorPointOk(floor: Poly, x: number, z: number): boolean {
  if (inside(floor, x, z)) return true;
  const [px, pz] = closestOnOutline(floor, x, z);
  return Math.hypot(px - x, pz - z) <= DOOR_MARGIN + 1e-9;
}

export const doorZoneOk = (floor: Poly, zone: Poly) => zone.every(([x, z]) => doorPointOk(floor, x, z));

/** A point pulled back to the nearest place a door point may be. */
export function clampDoorPoint(floor: Poly, x: number, z: number): Vec2 {
  if (doorPointOk(floor, x, z)) return [x, z];
  const [px, pz] = closestOnOutline(floor, x, z);
  const d = Math.hypot(x - px, z - pz);
  const k = (DOOR_MARGIN * 0.999) / d;
  const r = (v: number) => Math.round(v * 1000) / 1000;
  return [r(px + (x - px) * k), r(pz + (z - pz) * k)];
}

/** A door zone edited from `prev` to `next`, kept in the room: a zone moved
 *  whole goes as far as it can along the move (keeping its shape); otherwise
 *  each stray point is pulled back. */
export function constrainDoorZone(floor: Poly, prev: Poly | undefined, next: Poly): Poly {
  if (doorZoneOk(floor, next)) return next;
  if (prev && prev.length === next.length && doorZoneOk(floor, prev)) {
    const dx = next[0][0] - prev[0][0];
    const dz = next[0][1] - prev[0][1];
    const whole = next.every((p, i) => Math.abs(p[0] - prev[i][0] - dx) < 1e-6 && Math.abs(p[1] - prev[i][1] - dz) < 1e-6);
    if (whole) {
      let lo = 0, hi = 1;
      for (let k = 0; k < 24; k++) {
        const mid = (lo + hi) / 2;
        if (doorZoneOk(floor, prev.map(([x, z]) => [x + dx * mid, z + dz * mid]))) lo = mid;
        else hi = mid;
      }
      const r = (v: number) => Math.round(v * 1000) / 1000;
      const moved = prev.map(([x, z]) => [r(x + dx * lo), r(z + dz * lo)] as Vec2);
      return doorZoneOk(floor, moved) ? moved : prev;
    }
  }
  return next.map(([x, z]) => clampDoorPoint(floor, x, z));
}

// --- floor shapes (D-060) -------------------------------------------------------

export function area(poly: Poly): number {
  let s = 0;
  for (let i = 0; i < poly.length; i++) {
    const a = poly[i];
    const b = poly[(i + 1) % poly.length];
    s += a[0] * b[1] - b[0] * a[1];
  }
  return s / 2;
}

function cross(a: Vec2, b: Vec2, c: Vec2): number {
  return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]);
}

function segmentsMeet(a: Vec2, b: Vec2, c: Vec2, d: Vec2): boolean {
  const d1 = cross(c, d, a), d2 = cross(c, d, b), d3 = cross(a, b, c), d4 = cross(a, b, d);
  if (((d1 > 0 && d2 < 0) || (d1 < 0 && d2 > 0)) && ((d3 > 0 && d4 < 0) || (d3 < 0 && d4 > 0))) return true;
  const on = (p: Vec2, q: Vec2, r: Vec2) =>
    Math.abs(cross(p, q, r)) < 1e-9 && Math.min(p[0], q[0]) - 1e-9 <= r[0] && r[0] <= Math.max(p[0], q[0]) + 1e-9 &&
    Math.min(p[1], q[1]) - 1e-9 <= r[1] && r[1] <= Math.max(p[1], q[1]) + 1e-9;
  return on(c, d, a) || on(c, d, b) || on(a, b, c) || on(a, b, d);
}

/** A usable floor: 3+ corners, no two the same, edges that don't cross, and
 *  at least MIN_FLOOR square metres. */
export const MIN_FLOOR = 1.0;
export function floorOk(poly: Poly): boolean {
  const n = poly.length;
  if (n < 3 || Math.abs(area(poly)) < MIN_FLOOR) return false;
  for (let i = 0; i < n; i++) {
    for (let j = i + 1; j < n; j++) {
      if (Math.hypot(poly[i][0] - poly[j][0], poly[i][1] - poly[j][1]) < 1e-6) return false;
      const adjacent = j === i + 1 || (i === 0 && j === n - 1);
      if (!adjacent && segmentsMeet(poly[i], poly[(i + 1) % n], poly[j], poly[(j + 1) % n])) return false;
    }
  }
  return true;
}

/** The room after its floor changed: doors pulled back inside (D-059). */
export function withFloor(spec: RoomSpec, floor: Poly): RoomSpec {
  const s: RoomSpec = structuredClone(spec);
  s.floor = floor;
  for (const d of s.doors ?? []) d.zone = constrainDoorZone(floor, undefined, d.zone);
  return s;
}

/** What no longer stands on the floor: spawns, enemies, items, camera zones. */
export function offFloor(spec: RoomSpec): string[] {
  const out: string[] = [];
  for (const [k, sp] of Object.entries(spec.spawns ?? {})) if (!inside(spec.floor, sp[0], sp[1])) out.push(`spawn ${k}`);
  (spec.enemies ?? []).forEach((e, i) => !inside(spec.floor, e.pos[0], e.pos[1]) && out.push(`enemy ${i + 1}`));
  (spec.items ?? []).forEach((it, i) => !inside(spec.floor, it.pos[0], it.pos[2]) && out.push(`item ${it.kind} ${i + 1}`));
  (spec.props ?? []).forEach((p) => !inside(spec.floor, p.pos[0], p.pos[2]) && out.push(`prop ${p.name}`));
  return out;
}

// --- harsh cuts (D-099) -------------------------------------------------------

/** Cameras whose zones adjoin and that face more than this far apart get a warning. */
export const HARSH_CUT_DEG = 120;
/** Zones this close (m) count as adjoining: she can walk from one straight into the other. */
export const ZONE_GAP = 0.25;

function segDist(a: Vec2, b: Vec2, c: Vec2, d: Vec2): number {
  const cross = (o: Vec2, p: Vec2, q: Vec2) => (p[0] - o[0]) * (q[1] - o[1]) - (p[1] - o[1]) * (q[0] - o[0]);
  if (cross(a, b, c) * cross(a, b, d) < 0 && cross(c, d, a) * cross(c, d, b) < 0) return 0;
  const toSeg = (p: Vec2, s: Vec2, e: Vec2) => {
    const dx = e[0] - s[0], dz = e[1] - s[1];
    const l2 = dx * dx + dz * dz;
    const t = l2 === 0 ? 0 : Math.max(0, Math.min(1, ((p[0] - s[0]) * dx + (p[1] - s[1]) * dz) / l2));
    return Math.hypot(p[0] - s[0] - t * dx, p[1] - s[1] - t * dz);
  };
  return Math.min(toSeg(a, c, d), toSeg(b, c, d), toSeg(c, a, b), toSeg(d, a, b));
}

/** How far apart two zones are: 0 when they overlap or touch. */
export function zoneGap(p: Poly, q: Poly): number {
  if (p.length === 0 || q.length === 0) return Infinity;
  if (inside(q, p[0][0], p[0][1]) || inside(p, q[0][0], q[0][1])) return 0;
  let best = Infinity;
  for (let i = 0; i < p.length; i++)
    for (let j = 0; j < q.length; j++)
      best = Math.min(best, segDist(p[i], p[(i + 1) % p.length], q[j], q[(j + 1) % q.length]));
  return best;
}

/** The way a camera faces across the floor, in degrees; null when it looks straight down. */
export function cameraHeading(c: Pick<Camera, "pos" | "look">): number | null {
  const dx = c.look[0] - c.pos[0], dz = c.look[2] - c.pos[2];
  return Math.hypot(dx, dz) < 0.001 ? null : (Math.atan2(dx, dz) * 180) / Math.PI;
}

/**
 * Harsh cuts (D-099): pairs of cameras whose zones adjoin and that face more
 * than HARSH_CUT_DEG apart. She keeps her direction through such a cut, but
 * the screen turns nearly right round, so steering feels mirrored until the
 * stick is let go. `a` and `b` index spec.cameras.
 */
export function harshCuts(spec: Pick<RoomSpec, "cameras">): { a: number; b: number; deg: number }[] {
  const out: { a: number; b: number; deg: number }[] = [];
  const cams = spec.cameras ?? [];
  for (let a = 0; a < cams.length; a++)
    for (let b = a + 1; b < cams.length; b++) {
      const ha = cameraHeading(cams[a]), hb = cameraHeading(cams[b]);
      if (ha === null || hb === null) continue;
      const deg = Math.abs(((hb - ha + 540) % 360) - 180);
      if (deg > HARSH_CUT_DEG && zoneGap(cams[a].zone, cams[b].zone) <= ZONE_GAP) out.push({ a, b, deg: Math.round(deg) });
    }
  return out;
}

// --- placing new things (D-063) ----------------------------------------------

/** An axis-aligned square of half-size `half` centred at (x, z). */
export const squareAt = (x: number, z: number, half: number): Poly => {
  const r = (v: number) => Math.round(v * 1000) / 1000;
  return [[r(x - half), r(z - half)], [r(x + half), r(z - half)], [r(x + half), r(z + half)], [r(x - half), r(z + half)]];
};

/** Whether the square lies wholly on the floor: its corners and middle on it,
 *  and no floor corner poking into it (an L-shaped room's inner corner). */
export function squareFits(floor: Poly, x: number, z: number, half: number): boolean {
  if (!squareAt(x, z, half).every(([px, pz]) => inside(floor, px, pz)) || !inside(floor, x, z)) return false;
  return !floor.some(([fx, fz]) => Math.abs(fx - x) < half - 1e-9 && Math.abs(fz - z) < half - 1e-9);
}

/** The centre, on a 5 cm grid, nearest the floor's middle where a square of
 *  half-size `half` fits on the floor (smaller squares if none fits). */
export function fitSquare(floor: Poly, half: number): { x: number; z: number; half: number } {
  const xs = floor.map((p) => p[0]), zs = floor.map((p) => p[1]);
  const cx = xs.reduce((a, b) => a + b, 0) / xs.length, cz = zs.reduce((a, b) => a + b, 0) / zs.length;
  for (let h = half; h >= 0.05; h /= 2) {
    let best: { x: number; z: number } | null = null;
    let bd = Infinity;
    for (let x = Math.ceil(Math.min(...xs) / 0.05) * 0.05; x <= Math.max(...xs); x += 0.05) {
      for (let z = Math.ceil(Math.min(...zs) / 0.05) * 0.05; z <= Math.max(...zs); z += 0.05) {
        const d = (x - cx) ** 2 + (z - cz) ** 2;
        if (d < bd && squareFits(floor, x, z, h)) {
          bd = d;
          best = { x: Math.round(x * 100) / 100, z: Math.round(z * 100) / 100 };
        }
      }
    }
    if (best) return { ...best, half: h };
  }
  return { x: cx, z: cz, half };
}

// --- cameras aimed at their zone (D-069) ----------------------------------------

/** A polygon's area centroid (its middle, also for L shapes' bounding sense). */
export function polyCentroid(p: Poly): Vec2 {
  let a = 0, cx = 0, cz = 0;
  for (let i = 0; i < p.length; i++) {
    const [x0, z0] = p[i], [x1, z1] = p[(i + 1) % p.length];
    const k = x0 * z1 - x1 * z0;
    a += k;
    cx += (x0 + x1) * k;
    cz += (z0 + z1) * k;
  }
  if (Math.abs(a) < 1e-9) return [p.reduce((s, q) => s + q[0], 0) / p.length, p.reduce((s, q) => s + q[1], 0) / p.length];
  return [cx / (3 * a), cz / (3 * a)];
}

/** Where a camera aimed at its zone looks: the zone's middle, at the old look's height. */
export function aimAt(zone: Poly, look: Vec3): Vec3 {
  const [x, z] = polyCentroid(zone);
  const r = (v: number) => Math.round(v * 1000) / 1000;
  return [r(x), look[1], r(z)];
}

/** The spec with every zone-aimed camera's look brought up to date (a copy only if one changed). */
export function aimCameras<T extends RoomSpec>(spec: T): T {
  let out = spec;
  spec.cameras.forEach((c, i) => {
    if (!c.aim_zone || c.locked) return;   // a locked camera keeps its aim (D-077)
    const look = aimAt(c.zone, c.look);
    if (look[0] === c.look[0] && look[2] === c.look[2]) return;
    if (out === spec) out = structuredClone(spec);
    out.cameras[i].look = look;
  });
  return out;
}

// --- door sequences (D-075) -------------------------------------------------------

function doorLook(v: unknown, path: string): DoorLook {
  const o = obj(v, path);
  const type = str(o.type ?? "swing", `${path}.type`) as DoorType;
  if (!DOOR_TYPES.some((t) => t.v === type)) fail(`${path}.type`, `expected one of ${DOOR_TYPES.map((t) => t.v).join(", ")}`);
  const out: DoorLook = { type };
  opt(out, o, "offset", (x) => vec(x, 2, `${path}.offset`, -8192, 8192));
  opt(out, o, "hinge", (x) => num(x, `${path}.hinge`, -8192, 8192));
  opt(out, o, "scale", (x) => num(x, `${path}.scale`, 0.1, 10));
  return out;
}

/** The door's sequence image names (D-075). */
export const doorImages = (id: string) => ({ door: `door_${id}.png`, frame: `door_${id}_frame.png` });

const SAY_MAX = 300;
function line(v: unknown, path: string): string {
  if (typeof v !== "string" || v.length > SAY_MAX) fail(path, `expected text up to ${SAY_MAX} characters`);
  return v as string;
}

function needs(v: unknown, path: string): Need[] {
  return arr(v, path).map((x, i) => {
    const n = obj(x, `${path}[${i}]`);
    const say = typeof n.say === "string" && n.say !== "" ? { say: line(n.say, `${path}[${i}].say`) } : {};
    if (n.kind === "armor") return { kind: "armor", ...say };
    if (n.kind === "flag") return { kind: "flag", flag: str(n.flag, `${path}[${i}].flag`, ID_RE), ...say };
    if (n.kind === "item") return { kind: "item", item: str(n.item, `${path}[${i}].item`, ID_RE), ...say };
    return fail(`${path}[${i}].kind`, 'expected "armor", "flag" or "item"');
  });
}

function effects(v: unknown, path: string): Effect[] {
  return arr(v, path).map((x, i) => {
    const e = obj(x, `${path}[${i}]`);
    if (e.kind === "armor") return { kind: "armor", on: e.on !== false };
    if (e.kind === "flag") return { kind: "flag", flag: str(e.flag, `${path}[${i}].flag`, ID_RE) };
    if (e.kind === "unlock") return { kind: "unlock", door: str(e.door, `${path}[${i}].door`, ID_RE), ...(e.room !== undefined && e.room !== "" ? { room: str(e.room, `${path}[${i}].room`, ID_RE) } : {}) };
    if (e.kind === "say") return { kind: "say", text: line(e.text, `${path}[${i}].text`) };
    if (e.kind === "picture") return { kind: "picture", image: str(e.image, `${path}[${i}].image`, ID_RE) };
    return fail(`${path}[${i}].kind`, 'expected "armor", "flag", "unlock", "say" or "picture"');
  });
}

function doorLock(v: unknown, path: string): DoorLock {
  const o = obj(v, path);
  if (o.kind === "pin") return { kind: "pin", code: str(o.code, `${path}.code`, /^\d{3,8}$/) };
  if (o.kind === "item") return { kind: "item", item: str(o.item, `${path}.item`, ID_RE) };
  fail(`${path}.kind`, 'expected "pin" or "item"');
}
