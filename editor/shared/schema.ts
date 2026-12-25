// The room data the editor reads and writes (D-058). spec.json is the source
// of truth (D-021); room.json is derived from it here, exactly as
// scripts/tools/build_room.py derives it, so a room edited in the browser
// plays without Blender. Coordinates are Godot's: x right, y up, z toward the
// viewer, metres. Yaw in degrees about +y (Godot's and three.js's sense).

import { readArchitecture, bakeArchitecture, type Architecture, type Bake } from "./architecture.ts";
import { arr, bool, fail, ID_RE, int, num, obj, oneOf, opt, poly, SpecError, str, vec, type Poly, type Vec2, type Vec3 } from "./check.ts";
import { sanitizeEvents, type GameEvent } from "./events.ts";
import { sanitizePanel, type PanelDef } from "./library.ts";
import { lightEnergy, readArt, readEnvironment, type Art, type Environment } from "./roomArt.ts";
import { migrateSpec } from "./migrate.ts";

export { ID_RE, SpecError };
export type { Poly, Vec2, Vec3 };

/** The primitives a prop is made of (D-188). Round ones (cylinder, sphere,
 *  cone) stand upright: w is their diameter, d is ignored and they don't turn.
 *  A wedge is a ramp: full height at its back (-z), nothing at its front (+z). */
export const SHAPES = ["box", "cylinder", "sphere", "cone", "wedge"] as const;
export type Shape = (typeof SHAPES)[number];
export const isRound = (shape?: string) => shape === "cylinder" || shape === "sphere" || shape === "cone";

/** One primitive of a joined prop (D-188): its base centre and yaw in the prop's own frame. */
export interface Part { shape?: Shape; pos: Vec3; size: Vec3; rot?: number }

export const RELIEF = ["bench","bunk","cart","case","cell","cold","console","elevator","grille","lab","monitor","motor","pipes","plant","rack","sandbags","switch","vat","vent","window"] as const;
export const PASSAGES = ["split","lift_up","lift_down","ladder_up","ladder_down"] as const;
export const HATCHES = ["ice","warm","red","pink"] as const;
export const BOLTS = ["release","plate"] as const;
export interface Prop {
  art?: Art;
  relief?: typeof RELIEF[number];
  vessel?: boolean;
  name: string;
  pos: Vec3;            // centre of the base
  size: Vec3;           // w, h, d (a round shape: w = diameter, d ignored); with parts, their bounds
  color?: Vec3;
  emit?: number;
  rough?: number;
  block?: boolean;
  glass?: boolean;
  shape?: Shape;
  rot?: number;         // yaw, degrees
  parts?: Part[];       // joined primitives (D-188): then shape is unused
  model?: string;       // res-relative .glb, drawn live in the game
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
  combat_hold?: number;   // D-224: ticks a cut away waits while fighting; 0 = off. Absent: the game default
  combat_margin?: number; // D-224: metres past the zone that cut at once while fighting
  combat?: boolean;       // D-239: preferred while fighting where its zone overlaps another's
}

/** A door (D-052). `locked`: it starts locked; events unlock it (D-152). */
export interface Door { hatch?: typeof HATCHES[number]; passage?: typeof PASSAGES[number]; bolt?: typeof BOLTS[number]; sign?: string; violet?: boolean; id: string; zone: Poly; to: string; spawn: string; look?: DoorLook; locked?: boolean }

/** How a door's sequence (D-053) opens (D-075). New kinds of doorway go here. */
export const DOOR_TYPES = [
  { v: "swing", label: "Swinging, on hinges" },
  { v: "slide_up", label: "Sliding up" },
  { v: "slide_down", label: "Sliding down" },
  { v: "slide_left", label: "Sliding left" },
  { v: "slide_right", label: "Sliding right" },
  { v: "video", label: "A video (door_<id>.ogv)" },   // D-300: a filmed transition, a door or a flight of stairs
] as const;
export type DoorType = (typeof DOOR_TYPES)[number]["v"];

/** A door's sequence paintings, door_<id>.png over door_<id>_frame.png (same
 *  size, in register), and how the door moves (D-075). Pixels are the door
 *  painting's. */
export interface DoorLook {
  type: DoorType;
  offset?: Vec2;   // where the door painting sits on the frame, in pixels
  push?: boolean;  // opposite face of a pull door, with concealed hinges
  hinge?: number;  // swing: the hinge barrel's x in the door painting; right of its middle = hinged on the right
  scale?: number;  // the door's size over the frame (D-080): 1 = as painted, pixel for pixel
  length?: number; // video (D-300): the video's seconds; the transition lasts as long, set on upload
}
/** An enemy spawn (D-152): where it starts and which way it faces. With a
 *  `patrol` area it walks about inside it until it sees her; without, it waits.
 *  `respawn`: killed, it is back once she has left the room that many times
 *  (0 or absent: the dead stay dead). `off`: it waits for an event to switch it on.
 *  `down` (D-197): it starts lying on the floor until woken (an event, a blow, or with
 *  `wake_sees` the moment it sees her), then gets up. */
export const ENEMY_BODIES = [
  { base: "alter_ego", v: "kunoichi_blue", label: "Alter Ego · Original" },
  { base: "alter_ego", v: "kunoichi_white", label: "Alter Ego · White and blue" },
  { base: "alter_ego", v: "kunoichi_uber", label: "Uber Ego · Gold" },
  { base: "zombie", v: "mortuary_staff", label: "Mortuary staff" },
  { base: "zombie", v: "clinical_staff", label: "Clinical staff" },
  { base: "zombie", v: "decontamination_worker", label: "Decontamination worker" },
] as const;
export interface Enemy { id?: string; body?: string; kind: string; pos: Vec2; yaw?: number; patrol?: Poly; hp_scale?: number; slug_step?: boolean; respawn?: number; off?: boolean; down?: boolean; wake_sees?: boolean }
/** An item lying in the room, to pick up (D-057): a Library item type. */
export interface Item { id?: string; kind: string; pos: Vec3; yaw?: number; scale?: Vec3 }
/** A 3D mesh standing in the room (D-152): a Library mesh type, in one of its states. */
/** `scale` (D-195): its size against the model's own, along its own x, y and z; absent = 1, 1, 1. */
/** `dynamic` (D-268): the player pushes it by walking into it and her blows send it sliding; `weight` in kg (absent = 20).
 *  `foot` (D-270): the model's own footprint [across, along] in m, measured by the editor; its body against walls.
 *  `rise` (D-271): the model's bottom and top over its origin, measured too: how tall it is.
 *  `shape` (D-341): its body, of the model's size: a box (absent), a cylinder or a ball; `round` is how D-271 wrote a cylinder.
 *  `material` (D-341): what it is made of: its grip, its bounce and how it sounds; absent = middling. */
export const MESH_SHAPES = ["box", "cylinder", "ball"] as const;
export type MeshShape = (typeof MESH_SHAPES)[number];
export const MESH_MATERIALS = ["metal", "plastic", "wood", "cardboard", "rubber"] as const;
export type MeshMaterial = (typeof MESH_MATERIALS)[number];
export interface Mesh {
  id: string; type: string; pos: Vec3; yaw?: number; state?: string; scale?: Vec3; dynamic?: boolean; weight?: number; foot?: [number, number]; rise?: [number, number];
  round?: boolean; shape?: MeshShape; material?: MeshMaterial;
}
/** A particle emitter (D-202) on a surface: the floor, a wall, the ceiling or a
 *  prop's face. `normal` is the way the surface faces (unit); particles leave
 *  along it. `preset` is a Library particle preset; `rate` and `size` scale
 *  its amount and its particles' size. `off`: it starts switched off, for an
 *  event to switch on. */
export interface Emitter { id?: string; preset: string; pos: Vec3; normal: Vec3; rate?: number; size?: number; off?: boolean; cold?: boolean }
/** An area of the floor that only sets events off (D-152). */
export interface Area { id: string; poly: Poly }

export interface RoomSpec {
  environment?: Environment;
  architecture?: Architecture;
  baked?: Bake;
  services?: "clinic" | "power" | "security";
  map_goals?: string[];
  foot_surface?: "concrete" | "steel" | "tile" | "rubber";
  ambience?: { sound: "vent" | "server" | "motor" | "fluid"; pos: Vec2; db: number };
  sky_fill?: number;
  display_brightness?: number;
  return_chance?: number;
  return_kind?: string;
  containment?: { subject: string; enemy: string; state: string; timer: string; linked?: { subject: string; enemy: string }[] };
  id: string;
  floor: Poly;
  wall_h?: number;
  /** Character shadows' strength on this room's floor and walls (D-263): 0 none, 1 full; absent = 1. */
  shadow?: number;
  wall_shadow_gain?: number;
  outdoor?: boolean;
  light_item?: string;
  floor_only_depth?: boolean;
  colors?: { floor?: Vec3; wall?: Vec3; ceiling?: Vec3 };
  props?: Prop[];
  lights?: Light[];
  cameras: Camera[];
  doors?: Door[];
  spawns?: Record<string, [number, number, number]>;
  enemies?: Enemy[];
  items?: Item[];
  meshes?: Mesh[];
  areas?: Area[];
  emitters?: Emitter[];
  events?: GameEvent[];
  panels?: Record<string, PanelDef>;   // this room's own puzzle panels (the Library has the shared ones)
  glass_areas?: { pos: Vec3; size: Vec3; rot?: number }[];
  reflect?: ReflectSurface[];
}

/**
 * A reflective surface (D-104): a kind of floor in the room (the floor itself,
 * a puddle, a metal plate...) with its own look. Each camera has one greyscale
 * mask per surface: reflectFile(). Values left out are REFLECT_FIELDS' defaults.
 */
export interface ReflectSurface {
  depthFloor?: boolean;
  id: string;
  strength?: number; blur?: number; rise?: number; fade?: number;
  grime?: number; bend?: number; tint?: number; cover?: number;
}
export const REFLECT_ID_RE = /^[a-z][a-z0-9]{0,15}$/;
export const REFLECT_MAX = 4;
/** The sliders, with the game's defaults (REFLECT_DEFAULTS in game/rooms/room_data.gd). */
export const REFLECT_FIELDS = [
  { k: "strength", label: "Strength", tip: "How much of the mirror image a white mask shows", min: 0, max: 1.5, step: 0.01, def: 0.5, unit: "" },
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
/** What a space on the map is (D-299): drawn by kind, the ones she can't enter hatched. */
export const MAP_KINDS = ["room", "corridor", "vertical", "sealed", "collapsed", "plant"] as const;
export type MapKind = (typeof MAP_KINDS)[number];
/** A room on the world map: where, turned how far, in which act and on which floor (D-298, D-299), and what it is. */
export interface MapRoom { pos: Vec2; rot?: number; act?: string; level?: string; name?: string; kind?: MapKind }
/** A space on the map that is no room of the game (D-299): sealed, collapsed or plant. Its outline is in map coordinates. */
export interface MapZone { name: string; kind: MapKind; act?: string; level?: string; poly: Poly }
export interface WorldMap { rooms: Record<string, MapRoom>; zones?: Record<string, MapZone>; start?: { armored: boolean } }

export const W = 1920;
export const H = 1080;
export const DEPTH_FAR = 64.0;
export const CYL_SIDES = 12;
// --- sanitising: every write passes through here ------------------------

const SPEC_KEYS = ["id", "environment", "architecture", "baked", "floor", "wall_h", "shadow", "wall_shadow_gain", "outdoor", "light_item", "floor_only_depth", "colors", "props", "lights", "cameras", "doors", "spawns",
  "enemies", "items", "meshes", "areas", "emitters", "events", "panels", "glass_areas", "map_goals", "sky_fill", "display_brightness", "foot_surface", "ambience", "reflect", "containment", "return_kind", "return_chance", "services"];

const color = (p: string) => (v: unknown) => vec(v, 3, p, 0, 64);
/** Checks a room's spec. One saved before D-152 is brought to the new structure first (migrate.ts). */
export function sanitizeSpec(raw: unknown): RoomSpec {
  const s = obj(migrateSpec(raw), "spec");
  const out: RoomSpec = { id: str(s.id, "id", ID_RE), floor: poly(s.floor, "floor"), cameras: [] };
  opt(out,s,"environment",readEnvironment);
  opt(out, s, "services", v=>oneOf(v, "services", ["clinic","power","security"] as const));
  opt(out, s, "map_goals", v => [...new Set(arr(v, "map_goals").map(g =>
    str(g, "map_goals", /^(flag|door|item):[a-z][a-z0-9_]{0,31}$/)))]);
  opt(out, s, "sky_fill", v => int(v, "sky_fill", 0, 100));
  opt(out, s, "display_brightness", v => int(v, "display_brightness", 0, 100));
  opt(out, s, "foot_surface", v => oneOf(v, "foot_surface", ["concrete","steel","tile","rubber"] as const));
  opt(out, s, "ambience", v => {
    const a = obj(v, "ambience");
    return { sound: oneOf(a.sound, "ambience.sound", ["vent","server","motor","fluid"] as const),
      pos: vec(a.pos, 2, "ambience.pos") as Vec2, db: num(a.db, "ambience.db", -48, -6) };
  });
  opt(out, s, "return_chance", v => int(v, "return_chance", 0, 24));
  opt(out, s, "return_kind", v => str(v, "return_kind", ID_RE));
  opt(out, s, "containment", v => {
    const c = obj(v, "containment");
    const id = (k: string) => str(c[k], "containment." + k, ID_RE);
    const main = { subject: str(c.subject,"containment.subject",/^.{1,64}$/), enemy: id("enemy"), state: id("state"), timer: id("timer") };
    const linked = arr(c.linked ?? [], "containment.linked").map((v, i) => {
      const key = `containment.linked[${i}]`;
      const pair = obj(v, key);
      return { subject: str(pair.subject, key + ".subject", /^.{1,64}$/), enemy: str(pair.enemy, key + ".enemy", ID_RE) };
    });
    for (const k of ["subject", "enemy"] as const)
      if (new Set([main, ...linked].map(p => p[k])).size !== linked.length + 1) fail("containment", "Use each vessel and landing enemy only once");
    return linked.length ? { ...main, linked } : main;
  });
  opt(out, s, "wall_h", (v) => num(v, "wall_h", 0.5, 50));
  opt(out, s, "outdoor", bool("outdoor"));
  opt(out, s, "light_item", v => str(v, "light_item", ID_RE));
  opt(out, s, "floor_only_depth", bool("floor_only_depth"));
  opt(out, s, "wall_shadow_gain", (v) => num(v, "wall_shadow_gain", 0, 3));
  opt(out, s, "shadow", (v) => num(v, "shadow", 0, 1));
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
    opt(o,p,"art",readArt);
    opt(o, p, "relief", x => oneOf(x, path + ".relief", RELIEF));
    opt(o, p, "vessel", bool(path + ".vessel"));
    opt(o, p, "block", bool(`${path}.block`));
    opt(o, p, "glass", bool(`${path}.glass`));
    opt(o, p, "shape", (x) => oneOf(x, `${path}.shape`, SHAPES));
    opt(o, p, "rot", (x) => num(x, `${path}.rot`, -360, 360));
    opt(o, p, "model", (x) => str(x, `${path}.model`, /^assets\/models\/[A-Za-z0-9_\-/]+\.glb$/));
    opt(o, p, "parts", (x) => {
      const parts = arr(x, `${path}.parts`).map((v, j) => {
        const q = obj(v, `${path}.parts[${j}]`);
        const pp = `${path}.parts[${j}]`;
        const out: Part = {} as Part;
        opt(out, q, "shape", (y) => oneOf(y, `${pp}.shape`, SHAPES));
        out.pos = vec(q.pos, 3, `${pp}.pos`);
        out.size = vec(q.size, 3, `${pp}.size`, 0, 1e3);
        opt(out, q, "rot", (y) => num(y, `${pp}.rot`, -360, 360));
        return out;
      });
      if (parts.length < 1 || parts.length > 64) fail(`${path}.parts`, "1 to 64 parts");
      return parts;
    });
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
    opt(o, c, "combat_hold", (x) => Math.round(num(x, `${path}.combat_hold`, 0, 120)));
    opt(o, c, "combat_margin", (x) => num(x, `${path}.combat_margin`, 0, 3));
    opt(o, c, "combat", bool(`${path}.combat`));
    o.zone = poly(c.zone, `${path}.zone`);
    if (o.aim_zone && !o.locked) o.look = aimAt(o.zone, o.look);
    // Keep the key order build_room.py writes: id, pos, look, fov, zone.
    return { id: o.id, pos: o.pos, look: o.look, ...(o.fov !== undefined ? { fov: o.fov } : {}), zone: o.zone, ...fight(o), ...(o.aim_zone ? { aim_zone: true } : {}), ...(o.locked ? { locked: true } : {}) };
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
      ...(d.hatch !== undefined ? { hatch: oneOf(d.hatch, path + ".hatch", HATCHES) } : {}),
      ...(d.passage !== undefined ? { passage: oneOf(d.passage, path + ".passage", PASSAGES) } : {}),
      ...(d.bolt !== undefined ? { bolt: oneOf(d.bolt, path + ".bolt", BOLTS) } : {}),
      ...(d.sign !== undefined ? { sign: str(d.sign, path + ".sign", /^[ A-Za-z0-9_\/-]{1,22}$/) } : {}),
      ...(d.violet === true ? { violet: true } : {}),
      ...(d.locked === true ? { locked: true } : {}),
    };
  });
  if (s.spawns !== undefined) {
    const sp = obj(s.spawns, "spawns");
    out.spawns = {};
    for (const [k, v] of Object.entries(sp)) out.spawns[str(k, "spawns key", ID_RE)] = vec(v, 3, `spawns.${k}`);
  }
  const unique = (list: { id?: string }[], path: string) => {
    const ids = list.map((x) => x.id).filter((x) => x !== undefined);
    if (new Set(ids).size !== ids.length) fail(path, "two share an id");
  };
  if (s.enemies !== undefined) {
    out.enemies = arr(s.enemies, "enemies").map((v, i) => {
      const e = obj(v, `enemies[${i}]`);
      const o: Enemy = { kind: str(e.kind, `enemies[${i}].kind`, ID_RE), pos: vec(e.pos, 2, `enemies[${i}].pos`) };
      if (typeof e.id === "string" && e.id !== "") o.id = str(e.id, `enemies[${i}].id`, ID_RE);
      if (e.body !== undefined) o.body = oneOf(e.body, `enemies[${i}].body`, ENEMY_BODIES.map(b => b.v));
      opt(o, e, "yaw", (x) => num(x, `enemies[${i}].yaw`, -360, 360));
      opt(o, e, "patrol", (x) => poly(x, `enemies[${i}].patrol`));
      if (e.slug_step === true) o.slug_step = true;
      if (e.hp_scale !== undefined && e.hp_scale !== 1) o.hp_scale = num(e.hp_scale, `enemies[${i}].hp_scale`, 0.1, 10);
      if (e.respawn !== undefined && e.respawn !== 0) o.respawn = int(e.respawn, `enemies[${i}].respawn`, 0, 99);
      if (e.off === true) o.off = true;
      if (e.down === true) o.down = true;
      if (o.down && e.wake_sees === true) o.wake_sees = true;
      // key order: id, kind, body, pos, yaw, patrol, hp_scale, slug_step, respawn, off, down, wake_sees
      return { ...(o.id ? { id: o.id } : {}), kind: o.kind, ...(o.body ? { body: o.body } : {}), pos: o.pos, ...(o.yaw !== undefined ? { yaw: o.yaw } : {}), ...(o.patrol ? { patrol: o.patrol } : {}), ...(o.hp_scale ? { hp_scale: o.hp_scale } : {}), ...(o.slug_step ? { slug_step: true } : {}), ...(o.respawn ? { respawn: o.respawn } : {}), ...(o.off ? { off: true } : {}), ...(o.down ? { down: true } : {}), ...(o.wake_sees ? { wake_sees: true } : {}) };
    });
    unique(out.enemies, "enemies");
  }
  if (s.items !== undefined) {
    out.items = arr(s.items, "items").map((v, i) => {
      const it = obj(v, `items[${i}]`);
      const o: Item = { kind: str(it.kind, `items[${i}].kind`, ID_RE), pos: vec(it.pos, 3, `items[${i}].pos`) };
      opt(o, it, "yaw", (x) => num(x, `items[${i}].yaw`, -360, 360));
      opt(o, it, "scale", (x) => vec(x, 3, `items[${i}].scale`, 0.05, 20));
      if (o.scale?.every((axis) => axis === 1)) delete o.scale;
      return { ...(typeof it.id === "string" && it.id !== "" ? { id: str(it.id, `items[${i}].id`, ID_RE) } : {}), ...o };
    });
    unique(out.items, "items");
  }
  if (s.meshes !== undefined) {
    out.meshes = arr(s.meshes, "meshes").map((v, i) => {
      const m = obj(v, `meshes[${i}]`);
      const o: Mesh = { id: str(m.id, `meshes[${i}].id`, ID_RE), type: str(m.type, `meshes[${i}].type`, ID_RE), pos: vec(m.pos, 3, `meshes[${i}].pos`) };
      opt(o, m, "yaw", (x) => num(x, `meshes[${i}].yaw`, -360, 360));
      opt(o, m, "scale", (x) => vec(x, 3, `meshes[${i}].scale`, 0.05, 20));
      if (o.scale && o.scale.every((v) => v === 1)) delete o.scale;
      if (typeof m.state === "string" && m.state !== "") o.state = str(m.state, `meshes[${i}].state`, ID_RE);
      if (m.dynamic === true) {
        o.dynamic = true;
        opt(o, m, "weight", (x) => num(x, `meshes[${i}].weight`, 0.5, 1000));
        opt(o, m, "foot", (x) => vec(x, 2, `meshes[${i}].foot`, 0.01, 50) as [number, number]);
        opt(o, m, "rise", (x) => vec(x, 2, `meshes[${i}].rise`, -50, 50) as [number, number]);
        if (m.shape !== undefined) {
          if (!MESH_SHAPES.includes(m.shape as MeshShape)) throw new SpecError(`meshes[${i}].shape must be one of ${MESH_SHAPES.join(", ")}`);
          if (m.shape !== "box") o.shape = m.shape as MeshShape;
        } else if (m.round === true) o.round = true;
        if (m.material !== undefined) {
          if (!MESH_MATERIALS.includes(m.material as MeshMaterial)) throw new SpecError(`meshes[${i}].material must be one of ${MESH_MATERIALS.join(", ")}`);
          o.material = m.material as MeshMaterial;
        }
      }
      return o;
    });
    unique(out.meshes, "meshes");
  }
  if (s.areas !== undefined) {
    out.areas = arr(s.areas, "areas").map((v, i) => {
      const a = obj(v, `areas[${i}]`);
      return { id: str(a.id, `areas[${i}].id`, ID_RE), poly: poly(a.poly, `areas[${i}].poly`) };
    });
    unique(out.areas, "areas");
  }
  if (s.emitters !== undefined) {
    out.emitters = arr(s.emitters, "emitters").map((v, i) => {
      const e = obj(v, `emitters[${i}]`);
      const n = vec(e.normal ?? [0, 1, 0], 3, `emitters[${i}].normal`, -1, 1);
      const len = Math.hypot(n[0], n[1], n[2]);
      if (len < 0.5) fail(`emitters[${i}].normal`, "expected a direction");
      const o: Emitter = { preset: str(e.preset, `emitters[${i}].preset`, ID_RE), pos: vec(e.pos, 3, `emitters[${i}].pos`),
        normal: n.map((x) => Math.round((x / len) * 1e4) / 1e4) as Vec3 };
      if (typeof e.id === "string" && e.id !== "") o.id = str(e.id, `emitters[${i}].id`, ID_RE);
      opt(o, e, "rate", (x) => num(x, `emitters[${i}].rate`, 0.05, 10));
      opt(o, e, "size", (x) => num(x, `emitters[${i}].size`, 0.05, 10));
      if (o.rate === 1) delete o.rate;
      if (o.size === 1) delete o.size;
      if (e.off === true) o.off = true;
      if (e.cold === true) o.cold = true;
      return { ...(o.id ? { id: o.id } : {}), preset: o.preset, pos: o.pos, normal: o.normal, ...(o.rate ? { rate: o.rate } : {}), ...(o.size ? { size: o.size } : {}), ...(o.off ? { off: true } : {}), ...(o.cold ? { cold: true } : {}) };
    });
    unique(out.emitters.filter((e) => e.id), "emitters");
  }
  if (s.events !== undefined) out.events = sanitizeEvents(s.events, "events");
  if (s.panels !== undefined) {
    out.panels = {};
    for (const [id, v] of Object.entries(obj(s.panels, "panels"))) out.panels[str(id, "panels key", ID_RE)] = sanitizePanel(v, `panels.${id}`);
  }
  for (const k of ["meshes", "areas", "emitters", "events"] as const) if (out[k]?.length === 0) delete out[k];
  if (out.panels && Object.keys(out.panels).length === 0) delete out.panels;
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
      if (r.depthFloor !== undefined) {
        if (o.id !== "floor") fail("reflect", "only the floor can use depth coverage");
        opt(o, r, "depthFloor", bool(`reflect[${i}].depthFloor`));
      }
      for (const f of REFLECT_FIELDS) opt(o, r, f.k, (x) => num(x, `reflect[${i}].${f.k}`, f.min, f.max));
      return o;
    });
    if (new Set(out.reflect.map((r) => r.id)).size !== out.reflect.length) fail("reflect", "two surfaces share a name");
  }
  // Empty optional lists that weren't in the source stay out, and the keys
  // keep the order the hand-written specs use.
  for (const k of ["props", "lights", "doors"] as const) if (s[k] === undefined && out[k]?.length === 0) delete out[k];
  if (s.architecture) {
    out.architecture = readArchitecture(s.architecture);
    out.baked = bakeArchitecture(out.floor,out.architecture,out.colors?.floor);
  }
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
    const o: MapRoom = { pos: vec(r.pos, 2, `world.rooms.${id}.pos`) };
    opt(o, r, "rot", (x) => num(x, `world.rooms.${id}.rot`, -360, 360));
    opt(o, r, "act", (x) => str(x, `world.rooms.${id}.act`, /^[A-Za-z0-9 _-]{1,24}$/));
    opt(o, r, "level", (x) => str(x, `world.rooms.${id}.level`, /^[A-Za-z0-9 _-]{1,24}$/));
    opt(o, r, "name", (x) => str(x, `world.rooms.${id}.name`, /^.{1,60}$/));
    opt(o, r, "kind", (x) => oneOf(x, `world.rooms.${id}.kind`, MAP_KINDS));
    out.rooms[str(id, "world room id", ID_RE)] = o;
  }
  if (w.zones !== undefined) {
    out.zones = {};
    for (const [id, v] of Object.entries(obj(w.zones, "world.zones"))) {
      const z = obj(v, `world.zones.${id}`);
      const o: MapZone = { name: str(z.name, `world.zones.${id}.name`, /^.{1,60}$/), kind: oneOf(z.kind, `world.zones.${id}.kind`, MAP_KINDS), poly: poly(z.poly, `world.zones.${id}.poly`) };
      opt(o, z, "act", (x) => str(x, `world.zones.${id}.act`, /^[A-Za-z0-9 _-]{1,24}$/));
      opt(o, z, "level", (x) => str(x, `world.zones.${id}.level`, /^[A-Za-z0-9 _-]{1,24}$/));
      out.zones[str(id, "world zone id", ID_RE)] = o;
    }
  }
  if (w.start !== undefined) out.start = { armored: obj(w.start, "world.start").armored !== false };
  return out;
}

// --- geometry ---------------------------------------------------------------

/** A prop's footprint on the floor (x, z): 4 corners for a box or wedge (turned
 *  by its yaw), CYL_SIDES for a round shape. Matches build_room.py's _footprint. */
export function footprint(p: Pick<Prop, "pos" | "size" | "shape" | "rot">): Poly {
  const [x, , z] = p.pos;
  const [w, , d] = p.size;
  const a = ((p.rot ?? 0) * Math.PI) / 180;
  const c = Math.cos(a);
  const s = Math.sin(a);
  // Godot / three.js yaw: x' = x cos + z sin, z' = -x sin + z cos.
  const turn = (lx: number, lz: number): Vec2 => [x + lx * c + lz * s, z - lx * s + lz * c];
  if (isRound(p.shape)) {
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

/** A prop as the primitives it is made of, in the room's frame (D-188): itself,
 *  or each of its parts turned and moved by the prop. Matches build_room.py's _solids. */
export function solids(p: Pick<Prop, "pos" | "size" | "shape" | "rot" | "parts">): Part[] {
  if (!p.parts) return [{ shape: p.shape, pos: p.pos, size: p.size, rot: p.rot }];
  const a = ((p.rot ?? 0) * Math.PI) / 180;
  const c = Math.cos(a), s = Math.sin(a);
  return p.parts.map((q) => ({
    shape: q.shape,
    pos: [p.pos[0] + q.pos[0] * c + q.pos[2] * s, p.pos[1] + q.pos[1], p.pos[2] - q.pos[0] * s + q.pos[2] * c] as Vec3,
    size: q.size,
    rot: (p.rot ?? 0) + (q.rot ?? 0),
  }));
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

/** A camera's own combat cut settings (D-224), only those it sets. */
function fight(c: Camera): Partial<Camera> {
  return {
    ...(c.combat_hold !== undefined ? { combat_hold: c.combat_hold } : {}),
    ...(c.combat_margin !== undefined ? { combat_margin: c.combat_margin } : {}),
    ...(c.combat ? { combat: true } : {}),
  };
}

/** room.json as build_room.py writes it (same keys, same order). */
export function deriveRoom(spec: RoomSpec): Record<string, unknown> {
  const props = spec.props ?? [];
  return {
    id: spec.id,
    floor: spec.floor,
    ...(spec.architecture ? {walls:spec.architecture.walls,surfaces:spec.baked?.surfaces??[]} : {}),
    obstacles: props.filter((p) => p.block).flatMap((p) => solids(p).map(footprint)).concat(spec.baked?.blocks ?? []),
    cameras: spec.cameras.map((c) => ({ id: c.id, pos: c.pos, look: c.look, fov: c.fov ?? 50.0, zone: c.zone, ...fight(c) })),
    doors: spec.doors ?? [],
    enemies: spec.enemies ?? [],
    items: spec.items ?? [],
    ...(spec.meshes ? { meshes: spec.meshes } : {}),
    ...(spec.areas ? { areas: spec.areas } : {}),
    ...(spec.emitters ? { emitters: spec.emitters } : {}),
    ...(spec.events ? { events: spec.events } : {}),
    ...(spec.panels ? { panels: spec.panels } : {}),
    ...(spec.containment ? { containment: spec.containment } : {}),
    ...(spec.return_kind ? { return_kind: spec.return_kind } : {}),
    ...(spec.sky_fill !== undefined ? { sky_fill: spec.sky_fill } : {}),
    ...(spec.display_brightness !== undefined ? { display_brightness: spec.display_brightness } : {}),
    ...(spec.return_chance !== undefined ? { return_chance: spec.return_chance } : {}),
    spawns: spec.spawns ?? {},
    lights: (spec.lights ?? []).map((l) => ({
      pos: l.pos, color: l.color ?? [1, 1, 1], energy: lightEnergy(spec.environment,l.energy), range: l.range ?? 8.0,
    })),
    depth_far: DEPTH_FAR,
    wall_h: spec.wall_h ?? 3.2,
    ...(spec.outdoor ? { outdoor: true } : {}),
    ...(spec.light_item ? { light_item: spec.light_item } : {}),
    ...(spec.floor_only_depth ? { floor_only_depth: true } : {}),
    ...(spec.wall_shadow_gain !== undefined && spec.wall_shadow_gain !== 1 ? { wall_shadow_gain: spec.wall_shadow_gain } : {}),
    ...(spec.shadow !== undefined && spec.shadow !== 1 ? { shadow: spec.shadow } : {}),
    props: props.map((p, i) => ({
      name: p.name ?? `prop${i}`, pos: p.pos, size: p.size,
      ...(p.shape && p.shape !== "box" ? { shape: p.shape } : {}),
      ...(p.rot ? { rot: p.rot } : {}),
      ...(p.model ? { model: p.model } : {}),
      ...(p.parts ? { parts: p.parts } : {}),
      ...(p.vessel ? { vessel: true } : {}),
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

/** What no longer stands on the floor: spawns, enemies, items, meshes, props. */
export function offFloor(spec: RoomSpec): string[] {
  const out: string[] = [];
  for (const [k, sp] of Object.entries(spec.spawns ?? {})) if (!inside(spec.floor, sp[0], sp[1])) out.push(`spawn ${k}`);
  (spec.enemies ?? []).forEach((e, i) => !inside(spec.floor, e.pos[0], e.pos[1]) && out.push(`enemy ${i + 1}`));
  (spec.items ?? []).forEach((it, i) => !inside(spec.floor, it.pos[0], it.pos[2]) && out.push(`item ${it.kind} ${i + 1}`));
  (spec.meshes ?? []).forEach((m) => !inside(spec.floor, m.pos[0], m.pos[2]) && out.push(`mesh ${m.id}`));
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

// --- what a camera's render shows (D-310) --------------------------------------

/** A fingerprint of what a camera's lit greybox render shows: the room's
 *  floor, walls, colours, the props drawn into it (not the live models), its
 *  lights and glass, and the camera itself. Two specs with the same
 *  fingerprint render the same picture and depth for that camera. null when
 *  the room has no such camera. */
export function cameraLayout(spec: Pick<RoomSpec, "environment" | "architecture" | "floor" | "wall_h" | "outdoor" | "colors" | "props" | "lights" | "cameras" | "glass_areas" | "services" | "doors">, camId: string): string | null {
  const c = (spec.cameras ?? []).find((q) => q.id === camId);
  if (!c) return null;
  const props = (spec.props ?? []).filter((p) => !p.model).map((p) => [p.pos, p.size, p.color, p.emit, p.rough, p.glass, p.shape, p.rot, p.parts]);
  const lights = (spec.lights ?? []).map((l) => [l.pos, l.color, l.power, l.range]);
  const layout: unknown[] = [spec.floor, spec.wall_h, spec.colors, props, lights, spec.glass_areas ?? [], c.pos, c.look, c.fov];
  if (spec.environment?.lights==="sync") layout.push(spec.lights?.map(l=>l.energy??1));
  if (spec.environment || spec.props?.some(p=>p.art)) layout.push(spec.environment, spec.props?.map(p=>p.art));
  if (spec.architecture) layout.push(spec.architecture);
  // The offline painter reads scenic details and the hardware visible in
  // the room. Keep older fingerprints intact where none are authored.
  const relief = (spec.props ?? []).filter(p => !p.model).map(p => p.relief);
  const hatches = (spec.doors ?? []).filter(d => d.hatch).map(d =>
    [d.zone, d.hatch, d.sign ?? "", (d.look?.hinge ?? 0) > 360, !!d.look?.push]);
  if (spec.services || relief.some(Boolean) || hatches.length) layout.push(spec.services, relief, hatches);
  if (spec.outdoor) layout.push("outdoor");
  const key = JSON.stringify(layout);
  // cyrb53: a 53-bit string hash, the same on the server and in the browser.
  let h1 = 0xdeadbeef, h2 = 0x41c6ce57;
  for (let i = 0; i < key.length; i++) {
    const ch = key.charCodeAt(i);
    h1 = Math.imul(h1 ^ ch, 2654435761);
    h2 = Math.imul(h2 ^ ch, 1597334677);
  }
  h1 = Math.imul(h1 ^ (h1 >>> 16), 2246822507) ^ Math.imul(h2 ^ (h2 >>> 13), 3266489909);
  h2 = Math.imul(h2 ^ (h2 >>> 16), 2246822507) ^ Math.imul(h1 ^ (h1 >>> 13), 3266489909);
  return (4294967296 * (2097151 & h2) + (h1 >>> 0)).toString(36);
}

/** Painted cameras whose layout changed since the render they were painted over (D-310). */
export function staleCameras(spec: Pick<RoomSpec, "floor" | "wall_h" | "outdoor" | "colors" | "props" | "lights" | "cameras" | "glass_areas" | "services" | "doors">,
  renders: Record<string, string>, files: Record<string, unknown>): string[] {
  return (spec.cameras ?? []).filter((c) => files[`cam_${c.id}_paint.png`] !== undefined && renders[c.id] !== undefined && renders[c.id] !== cameraLayout(spec, c.id)).map((c) => c.id);
}

// --- interactables the player can't reach (D-305) ------------------------------

/** A prop or mesh the interact button works on. */
export interface UsableRef { what: "prop" | "mesh"; id: string; i: number }
/** Why one can't be reached: what takes the press instead (things, or "door <id>"). */
export interface Unreachable extends UsableRef { by: string[] }
const PICK_RANGE = 0.85;   // m: as the game's PICK_RANGE, from her middle to the thing's footprint
const PICK_MARGIN = 0.05;  // m: nearer than everything else by at least this, to count as hers
const PICK_STEP = 0.05;    // m: the grid of places she might stand

/** Which props and meshes an event answers to with the interact button (as the game's _index_events). */
function usableIds(events: GameEvent[]): Set<string> {
  const out = new Set<string>();
  for (const e of events) {
    const w = (e as { when?: { on?: string; what?: string; id?: string | string[] } }).when;
    if (w?.on !== "interact") continue;
    for (const id of Array.isArray(w.id) ? w.id : [w.id ?? ""]) out.add(`${w.what}/${id}`);
  }
  return out;
}

/** Its reach on the floor, as the game measures it: [x, z, half x, half z]. */
function usableHalf(what: "prop" | "mesh", t: Prop | Mesh, meshBlock: (type: string) => Vec2 | undefined): [number, number, number, number] {
  if (what === "prop") {   // the game takes a prop's size as it stands, unturned
    const p = t as Prop;
    return [p.pos[0], p.pos[2], p.size[0] / 2, p.size[2] / 2];
  }
  const m = t as Mesh;   // a mesh: its Library type's block, scaled and turned with it (the game's _half_block)
  const [w, d] = meshBlock(m.type) ?? [0, 0];
  const side = Math.abs(Math.round(m.yaw ?? 0)) % 180 === 90;
  const hw = (w * (m.scale?.[0] ?? 1)) / 2, hd = (d * (m.scale?.[2] ?? 1)) / 2;
  return [m.pos[0], m.pos[2], side ? hd : hw, side ? hw : hd];
}

/** How far inside a polygon (x, z) lies, 0 outside (the game's Geom.inside_by). */
function insideBy(poly: Poly, x: number, z: number): number {
  if (!inside(poly, x, z)) return 0;
  let best = Infinity;
  for (let i = 0; i < poly.length; i++) {
    const [ax, az] = poly[i], [bx, bz] = poly[(i + 1) % poly.length];
    const ex = bx - ax, ez = bz - az, ln = ex * ex + ez * ez || 1;
    const t = Math.max(0, Math.min(1, ((x - ax) * ex + (z - az) * ez) / ln));
    best = Math.min(best, Math.hypot(x - ax - t * ex, z - az - t * ez));
  }
  return best;
}

const reachTo = (b: [number, number, number, number], x: number, z: number) => {
  const dx = Math.max(Math.abs(x - b[0]) - b[2], 0), dz = Math.max(Math.abs(z - b[1]) - b[3], 0);
  return Math.hypot(dx, dz);
};

/** Interactables the player can never use (D-305). The game gives the
 *  interact button to the nearest thing on the floor within reach, and to the
 *  door when she stands in a door's zone. So each needs a place on the floor,
 *  out of door zones and furniture, where it is in reach and nearer than
 *  anything else. Two things stacked one over the other (a drawer above a
 *  drawer) never are, nor is one crowded by a door or a bigger thing beside
 *  it. `libEvents`: the Library's events, which can answer to a room's things. */
export function unreachableUsables(spec: Pick<RoomSpec, "baked" | "floor" | "props" | "meshes" | "events" | "doors">,
  lib: { events?: GameEvent[]; meshes?: Record<string, { block?: Vec2 }> } = {}): Unreachable[] {
  const ids = usableIds([...(spec.events ?? []), ...(lib.events ?? [])]);
  const meshBlock = (type: string) => lib.meshes?.[type]?.block;
  const blocks = (spec.props ?? []).filter((p) => p.block).flatMap((p) => solids(p).map(footprint)).concat(spec.baked?.blocks ?? []);
  // Raised on furniture (a table, a plinth), a thing's reach counts from the furniture's edge (the game's _on_surface, D-292).
  const surface = (y: number, x: number, z: number) => (y < 0.05 ? 0 : Math.max(0, ...blocks.map((q) => insideBy(q, x, z))));
  const all: { ref: UsableRef; b: [number, number, number, number]; up: number }[] = [];
  (spec.props ?? []).forEach((p, i) => { if (ids.has(`prop/${p.name}`)) all.push({ ref: { what: "prop", id: p.name, i }, b: usableHalf("prop", p, meshBlock), up: 0 }); });
  (spec.meshes ?? []).forEach((m, i) => {
    if (ids.has(`mesh/${m.id}`)) all.push({ ref: { what: "mesh", id: m.id, i }, b: usableHalf("mesh", m, meshBlock), up: surface(m.pos[1], m.pos[0], m.pos[2]) });
  });
  const doors = spec.doors ?? [];
  const out: Unreachable[] = [];
  for (const u of all) {
    const by = new Set<string>();
    let ok = false;
    const [cx, cz, hx, hz] = u.b;
    const far = PICK_RANGE + u.up;
    for (let x = cx - hx - far; x <= cx + hx + far && !ok; x += PICK_STEP)
      for (let z = cz - hz - far; z <= cz + hz + far && !ok; z += PICK_STEP) {
        const mine = reachTo(u.b, x, z) - u.up;
        if (mine >= PICK_RANGE || !inside(spec.floor, x, z) || blocks.some((q) => inside(q, x, z))) continue;
        const door = doors.find((d) => inside(d.zone, x, z));
        if (door) { by.add(`door ${door.id}`); continue; }
        let rival: string | null = null;
        for (const o of all) if (o !== u && reachTo(o.b, x, z) - o.up < mine + PICK_MARGIN) { rival = `${o.ref.what} ${o.ref.id}`; break; }
        if (rival) by.add(rival);
        else ok = true;
      }
    if (!ok) out.push({ ...u.ref, by: [...by] });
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
  if (type === "swing") opt(out, o, "push", bool(path + ".push"));
  opt(out, o, "hinge", (x) => num(x, `${path}.hinge`, -8192, 8192));
  opt(out, o, "scale", (x) => num(x, `${path}.scale`, 0.1, 10));
  opt(out, o, "length", (x) => num(x, `${path}.length`, 0.1, 600));
  return out;
}

/** The door's sequence image names (D-075). */
export const doorImages = (id: string) => ({ door: `door_${id}.png`, frame: `door_${id}_frame.png`, video: `door_${id}.ogv` });
