// What can be selected in a room, and the pure edits on a spec (the undo
// history keeps whole specs: rooms are small).
import { footprint, isRound, solids, type Part, type Poly, type Prop, type RoomSpec, type Vec2, type Vec3 } from "../../../shared/schema.ts";

export type ListKind = "prop" | "light" | "door" | "enemy" | "area" | "item" | "mesh" | "emitter" | "glass" | "camera";
export type Sel =
  | { k: "floor"; v?: number; e?: number }
  | { k: ListKind; i: number; v?: number; e?: number; part?: "pos" | "look" | "zone" }
  | { k: "spawn"; key: string }
  | null;

export const r3 = (n: number) => Math.round(n * 1000) / 1000;
export const clone = <T,>(x: T): T => structuredClone(x);
export const centroid = (p: Poly): Vec2 => [p.reduce((s, q) => s + q[0], 0) / p.length, p.reduce((s, q) => s + q[1], 0) / p.length];

/** The spec's list for a kind (created if missing). */
export function list(spec: RoomSpec, k: ListKind): unknown[] {
  switch (k) {
    case "prop": return (spec.props ??= []);
    case "light": return (spec.lights ??= []);
    case "door": return (spec.doors ??= []);
    case "enemy": return (spec.enemies ??= []);
    case "area": return (spec.areas ??= []);
    case "item": return (spec.items ??= []);
    case "mesh": return (spec.meshes ??= []);
    case "emitter": return (spec.emitters ??= []);
    case "glass": return (spec.glass_areas ??= []);
    case "camera": return spec.cameras;
  }
}

/** The polygon a selection edits, if it is one. */
/** The floor's width (x) and depth (z). */
export function floorSize(floor: Poly): [number, number] {
  const span = (k: 0 | 1) => r3(Math.max(...floor.map((p) => p[k])) - Math.min(...floor.map((p) => p[k])));
  return [span(0), span(1)];
}

/** Sets the room's width and depth: its floor stretched about its middle, as on the map (D-060). */
export function stretchFloor(floor: Poly, size: number[]): void {
  for (const k of [0, 1] as const) {
    const vals = floor.map((p) => p[k]);
    const lo = Math.min(...vals), hi = Math.max(...vals);
    if (!(size[k] >= 1) || hi - lo < 1e-6 || Math.abs(size[k] - (hi - lo)) < 1e-9) continue;
    const mid = (lo + hi) / 2;
    for (const p of floor) p[k] = r3(mid + ((p[k] - mid) * size[k]) / (hi - lo));
  }
}

export function polyOf(spec: RoomSpec, sel: Sel): Poly | null {
  if (!sel) return null;
  if (sel.k === "floor") return spec.floor;
  if (sel.k === "door") return spec.doors?.[sel.i]?.zone ?? null;
  if (sel.k === "area") return spec.areas?.[sel.i]?.poly ?? null;
  if (sel.k === "enemy" && sel.part === "zone") return spec.enemies?.[sel.i]?.patrol ?? null;   // its patrol area (D-152)
  if (sel.k === "camera" && sel.part === "zone") return spec.cameras[sel.i]?.zone ?? null;
  return null;
}

export function label(spec: RoomSpec, sel: Sel): string {
  if (!sel) return "";
  switch (sel.k) {
    case "floor": return sel.v !== undefined ? `floor point ${sel.v + 1}` : "floor";
    case "spawn": return `spawn ${sel.key}`;
    case "prop": return spec.props?.[sel.i]?.name ?? "prop";
    case "camera": return `camera ${spec.cameras[sel.i]?.id} ${sel.part ?? ""}${sel.v !== undefined ? ` point ${sel.v + 1}` : ""}`;
    case "door": return `door ${spec.doors?.[sel.i]?.id}${sel.v !== undefined ? ` point ${sel.v + 1}` : ""}`;
    case "area": return `area ${spec.areas?.[sel.i]?.id}${sel.v !== undefined ? ` point ${sel.v + 1}` : ""}`;
    case "mesh": return `3D mesh ${spec.meshes?.[sel.i]?.id}`;
    case "emitter": { const e = spec.emitters?.[sel.i]; return `emitter ${e?.id ?? `${e?.preset} ${sel.i + 1}`}`; }
    case "item": return `item ${spec.items?.[sel.i]?.id ?? spec.items?.[sel.i]?.kind}`;
    case "enemy": return `enemy ${spec.enemies?.[sel.i]?.id ?? `${spec.enemies?.[sel.i]?.kind} ${sel.i + 1}`}${sel.part === "zone" ? " patrol area" : ""}${sel.v !== undefined ? ` point ${sel.v + 1}` : ""}`;
    default: return `${sel.k} ${sel.i + 1}`;
  }
}

/** Removes what is selected: a polygon point (if more than 3 remain) or the thing. */
export function remove(spec: RoomSpec, sel: Sel): RoomSpec {
  if (!sel) return spec;
  const s = clone(spec);
  const poly = polyOf(s, sel);
  if (poly && "v" in sel && sel.v !== undefined) {
    if (poly.length > 3) poly.splice(sel.v, 1);
    return s;
  }
  if (sel.k === "floor") return spec;
  if (sel.k === "spawn") {
    delete s.spawns?.[sel.key];
    return s;
  }
  if (sel.k === "camera" && s.cameras.length <= 1) return spec;   // a room needs a camera
  if (sel.k === "enemy" && sel.part === "zone") {   // its patrol area goes, the enemy stays: it waits at its spot
    delete s.enemies![sel.i].patrol;
    return s;
  }
  list(s, sel.k).splice(sel.i, 1);
  return s;
}

/** Adds a point to a polygon after the selected one (halfway to the next). */
export function insertPoint(spec: RoomSpec, sel: Sel): [RoomSpec, Sel] {
  const s = clone(spec);
  const poly = polyOf(s, sel);
  if (!poly || !sel) return [spec, sel];
  const at = "v" in sel && sel.v !== undefined ? sel.v : poly.length - 1;
  const a = poly[at];
  const b = poly[(at + 1) % poly.length];
  poly.splice(at + 1, 0, [r3((a[0] + b[0]) / 2), r3((a[1] + b[1]) / 2)]);
  return [s, { ...sel, v: at + 1 } as Sel];
}

export function duplicate(spec: RoomSpec, sel: Sel): [RoomSpec, Sel] {
  if (!sel || sel.k === "floor") return [spec, sel];
  const s = clone(spec);
  const unique = (base: string, taken: (n: string) => boolean) => {
    let n = 2;
    const stem = base.replace(/_\d+$/, "");
    while (taken(`${stem}_${n}`)) n++;
    return `${stem}_${n}`;
  };
  if (sel.k === "spawn") {
    const sp = s.spawns![sel.key];
    const key = unique(sel.key, (n) => !!s.spawns![n]).slice(0, 32);
    s.spawns![key] = [sp[0], sp[1], sp[2]];
    return [s, { k: "spawn", key }];
  }
  const l = list(s, sel.k);
  // The copy lands exactly on the original (D-189): move it off with the gizmo.
  const copy = clone(l[sel.i]) as Record<string, unknown>;
  delete copy.locked;   // a copy of locked scenery is new: free to move (D-068)
  if (sel.k === "camera") {
    // Camera ids name image files (cam_<id>.png): the next free letter.
    const ids = new Set(s.cameras.map((c) => c.id));
    copy.id = "abcdefghijklmnopqrstuvwxyz".split("").find((c) => !ids.has(c)) ?? unique("c", (n) => ids.has(n.replace("_", "")));
  } else if (typeof copy.id === "string") {
    const ids = new Set((l as { id?: string }[]).map((x) => x.id));
    copy.id = unique(copy.id as string, (n) => ids.has(n));
  }
  if (typeof copy.name === "string") {
    const names = new Set((l as { name?: string }[]).map((x) => x.name));
    copy.name = unique(copy.name as string, (n) => names.has(n));
  }
  l.push(copy);
  if (sel.k === "item" && copy.id === undefined) delete copy.id;
  return [s, { k: sel.k, i: l.length - 1, ...(sel.k === "camera" ? { part: "pos" as const } : {}) }];
}

/** The kinds that can be locked: props (D-068), cameras and lights (D-077). */
export const LOCKABLE = ["prop", "camera", "light"] as const;
export type Lockable = (typeof LOCKABLE)[number];

/** Whether a selection is locked (D-068, D-077): it can be selected and duplicated, not moved or deleted. */
export const isLocked = (spec: RoomSpec, sel: Sel): boolean => {
  if (!sel) return false;
  if (sel.k === "prop") return !!spec.props?.[sel.i]?.locked;
  if (sel.k === "camera") return !!spec.cameras[sel.i]?.locked;
  if (sel.k === "light") return !!spec.lights?.[sel.i]?.locked;
  return false;
};

/** Whether a selection still points at something (after undo, delete…). */
export function exists(spec: RoomSpec, sel: Sel): boolean {
  if (!sel) return true;
  if (sel.k === "floor") return (sel.v === undefined || sel.v < spec.floor.length) && (sel.e === undefined || sel.e < spec.floor.length);
  if (sel.k === "spawn") return !!spec.spawns?.[sel.key];
  const thing = list(clone(spec), sel.k)[sel.i];
  if (!thing) return false;
  const poly = polyOf(spec, sel);
  return !poly || ((sel.v === undefined || sel.v < poly.length) && (sel.e === undefined || sel.e < poly.length));
}

// --- joined props (D-188) -------------------------------------------------------

/** A yaw kept in (-180, 180]; 0 or a round shape's: none. */
const yawOf = (deg: number, shape?: string): number | undefined => {
  if (isRound(shape)) return undefined;
  let a = r3(((deg % 360) + 360) % 360);
  if (a > 180) a = r3(a - 360);
  return a === 0 ? undefined : a;
};

/** Puts a joined prop's origin back at the middle of its parts' base, and its
 *  size to their bounds, without moving anything in the room. */
export function fitParts(p: Prop): void {
  if (!p.parts?.length) return;
  let x0 = Infinity, x1 = -Infinity, z0 = Infinity, z1 = -Infinity, y0 = Infinity, y1 = -Infinity;
  for (const q of p.parts) {
    for (const [x, z] of footprint(q)) {
      x0 = Math.min(x0, x); x1 = Math.max(x1, x); z0 = Math.min(z0, z); z1 = Math.max(z1, z);
    }
    y0 = Math.min(y0, q.pos[1]); y1 = Math.max(y1, q.pos[1] + q.size[1]);
  }
  const cx = (x0 + x1) / 2, cz = (z0 + z1) / 2;
  const a = ((p.rot ?? 0) * Math.PI) / 180, c = Math.cos(a), sn = Math.sin(a);
  p.pos = [r3(p.pos[0] + cx * c + cz * sn), r3(p.pos[1] + y0), r3(p.pos[2] - cx * sn + cz * c)];
  for (const q of p.parts) q.pos = [r3(q.pos[0] - cx), r3(q.pos[1] - y0), r3(q.pos[2] - cz)];
  p.size = [r3(x1 - x0), r3(y1 - y0), r3(z1 - z0)];
}

/** A prop as a list of parts in its own frame (a plain one becomes its only part). */
function partsOf(p: Prop): Part[] {
  if (p.parts) return p.parts;
  return [{ ...(p.shape && p.shape !== "box" ? { shape: p.shape } : {}), pos: [0, 0, 0], size: [...p.size] as Vec3 }];
}

/** Makes a plain prop a joined one (its shape becomes its first part). */
export function toParts(p: Prop): void {
  if (p.parts || p.model) return;
  p.parts = partsOf(p);
  if (isRound(p.shape)) delete p.rot;   // (a round shape never turned)
  delete p.shape;
}

/** Why two props can't be joined, or null. */
export function joinRefusal(spec: RoomSpec, i: number, j: number): string | null {
  const a = spec.props?.[i], b = spec.props?.[j];
  if (!a || !b || i === j) return "Pick another prop.";
  if (a.model || b.model) return "3D models can't be joined: only boxes, cylinders and the other shapes.";
  if (a.locked || b.locked) return "A locked prop is painted into a backdrop: unlock it first.";
  return null;
}

/** Joins prop j into prop i (D-188): one prop, with i's name, look and
 *  behaviour, made of both's primitives where they stand. Returns the new spec
 *  and the joined prop's index. */
export function joinProps(spec: RoomSpec, i: number, j: number): [RoomSpec, number] {
  const s = clone(spec);
  const a = s.props![i], b = s.props![j];
  if (isRound(a.shape)) delete a.rot;   // (a round shape never turned)
  const parts = partsOf(a).map((q) => clone(q));
  const ang = ((a.rot ?? 0) * Math.PI) / 180, c = Math.cos(ang), sn = Math.sin(ang);
  for (const w of solids(b)) {
    const dx = w.pos[0] - a.pos[0], dz = w.pos[2] - a.pos[2];
    const rot = yawOf((w.rot ?? 0) - (a.rot ?? 0), w.shape);
    parts.push({
      ...(w.shape && w.shape !== "box" ? { shape: w.shape } : {}),
      pos: [r3(dx * c - dz * sn), r3(w.pos[1] - a.pos[1]), r3(dx * sn + dz * c)],
      size: [...w.size] as Vec3,
      ...(rot !== undefined ? { rot } : {}),
    });
  }
  delete a.shape;
  a.parts = parts;
  fitParts(a);
  s.props!.splice(j, 1);
  return [s, j < i ? i - 1 : i];
}

/** Splits a joined prop into one prop per part (D-188), each with its look and behaviour. */
export function splitProp(spec: RoomSpec, i: number): RoomSpec {
  const s = clone(spec);
  const p = s.props![i];
  if (!p.parts) return s;
  const names = new Set(s.props!.map((q) => q.name));
  const { parts: _, size: _s, pos: _p, rot: _r, shape: _sh, ...look } = p;
  const out: Prop[] = solids(p).map((w, k) => {
    let name = p.name;
    if (k > 0) {
      let n = k + 1;
      while (names.has(`${p.name}_${n}`)) n++;
      name = `${p.name}_${n}`;
      names.add(name);
    }
    const rot = yawOf(w.rot ?? 0, w.shape);
    return {
      ...look, name,
      pos: [r3(w.pos[0]), r3(w.pos[1]), r3(w.pos[2])] as Vec3,
      size: [...w.size] as Vec3,
      ...(w.shape && w.shape !== "box" ? { shape: w.shape } : {}),
      ...(rot !== undefined ? { rot } : {}),
    };
  });
  s.props!.splice(i, 1, ...out);
  return s;
}

/** Sets a prop's size; a joined prop's parts are scaled to fit (D-188). */
export function resizeProp(p: Prop, size: number[]): void {
  if (!p.parts) {
    p.size = [size[0], size[1], size[2]];
    return;
  }
  const f = [0, 1, 2].map((k) => (p.size[k] > 1e-6 && size[k] > 0 ? size[k] / p.size[k] : 1));
  for (const q of p.parts) {
    // A part turned a quarter has its width along the prop's depth.
    const quarter = Math.round((q.rot ?? 0) / 90) % 2 !== 0;
    const [fw, fd] = isRound(q.shape) ? [(f[0] + f[2]) / 2, (f[0] + f[2]) / 2] : quarter ? [f[2], f[0]] : [f[0], f[2]];
    q.pos = [r3(q.pos[0] * f[0]), r3(q.pos[1] * f[1]), r3(q.pos[2] * f[2])];
    q.size = [r3(q.size[0] * fw), r3(q.size[1] * f[1]), r3(q.size[2] * fd)];
  }
  fitParts(p);
}

// --- several at once (D-191) ------------------------------------------------------

/** A selection as a whole thing: no corner or side, a camera by its body. The floor and a patrol area are not things. */
export function asItem(sel: Sel): Sel {
  if (!sel || sel.k === "floor") return null;
  if (sel.k === "spawn") return { k: "spawn", key: sel.key };
  if (sel.k === "enemy" && sel.part === "zone") return { k: "enemy", i: sel.i };
  return { k: sel.k, i: sel.i, ...(sel.k === "camera" ? { part: "pos" as const } : {}) };
}
export const sameItem = (a: Sel, b: Sel) => JSON.stringify(asItem(a)) === JSON.stringify(asItem(b));

/** Moves a thing by (dx, dy, dz): its position, or every point of its outline. A camera's aim moves with it. */
export function moveBy(s: RoomSpec, sel: Sel, d: Vec3): void {
  if (!sel || sel.k === "floor") return;
  const p3 = (p: Vec3): Vec3 => [r3(p[0] + d[0]), r3(p[1] + d[1]), r3(p[2] + d[2])];
  const p2 = (p: Poly): Poly => p.map(([x, z]) => [r3(x + d[0]), r3(z + d[2])] as Vec2);
  switch (sel.k) {
    case "spawn": {
      const sp = s.spawns?.[sel.key];
      if (sp) s.spawns![sel.key] = [r3(sp[0] + d[0]), r3(sp[1] + d[2]), sp[2]];
      return;
    }
    case "prop": case "light": case "item": case "mesh": case "emitter": case "glass": {
      const t = list(s, sel.k)[sel.i] as { pos: Vec3 } | undefined;
      if (t) t.pos = p3(t.pos);
      return;
    }
    case "camera": {
      const c = s.cameras[sel.i];
      if (!c) return;
      c.pos = p3(c.pos);
      c.look = p3(c.look);
      c.zone = p2(c.zone);
      return;
    }
    case "enemy": {
      const e = s.enemies?.[sel.i];
      if (!e) return;
      e.pos = [r3(e.pos[0] + d[0]), r3(e.pos[1] + d[2])];
      if (e.patrol) e.patrol = p2(e.patrol);
      return;
    }
    case "door": { const t = s.doors?.[sel.i]; if (t) t.zone = p2(t.zone); return; }
    case "area": { const t = s.areas?.[sel.i]; if (t) t.poly = p2(t.poly); return; }
  }
}

/** Deletes several things: locked ones stay; a room keeps one camera. */
export function removeMany(spec: RoomSpec, sels: Sel[]): RoomSpec {
  let s = spec;
  const items = sels.map(asItem).filter((x): x is NonNullable<Sel> => !!x && !isLocked(spec, x));
  // Highest index first, so the rest keep theirs.
  items.sort((a, b) => ("i" in b ? b.i : -1) - ("i" in a ? a.i : -1));
  for (const it of items) s = remove(s, it);
  return s;
}

/** Duplicates several things; the copies are the new selection. */
export function duplicateMany(spec: RoomSpec, sels: Sel[]): [RoomSpec, Sel[]] {
  let s = spec;
  const out: Sel[] = [];
  for (const it of sels.map(asItem)) {
    if (!it) continue;
    const [s2, n] = duplicate(s, it);
    s = s2;
    out.push(n);
  }
  return [s, out];
}

/** Joins every other prop into prop i (D-188); returns the spec and the joined prop's index. */
export function joinMany(spec: RoomSpec, i: number, others: number[]): [RoomSpec, number] {
  let s = spec, at = i;
  for (const j of [...new Set(others)].filter((j) => j !== i).sort((a, b) => b - a)) {   // highest first: the lower ones keep their index
    [s, at] = joinProps(s, at, j);
  }
  return [s, at];
}

// --- aligning (D-193) ----------------------------------------------------------------

type Bounds = { min: Vec3; max: Vec3 };

/** A thing's box in the room: a prop's or see-through area's footprint and height, a zone's outline, else its point. */
export function boundsOf(spec: RoomSpec, sel: Sel): Bounds | null {
  const it = asItem(sel);
  if (!it) return null;
  const pt = (p: Vec3): Bounds => ({ min: [...p] as Vec3, max: [...p] as Vec3 });
  const flat = (poly: Poly): Bounds => ({
    min: [Math.min(...poly.map((q) => q[0])), 0, Math.min(...poly.map((q) => q[1]))],
    max: [Math.max(...poly.map((q) => q[0])), 0, Math.max(...poly.map((q) => q[1]))],
  });
  switch (it.k) {
    case "spawn": { const s = spec.spawns?.[it.key]; return s ? pt([s[0], 0, s[1]]) : null; }
    case "prop": case "glass": {
      const t = (it.k === "prop" ? spec.props : spec.glass_areas)?.[it.i];
      if (!t) return null;
      const b = flat(footprint(t));
      b.min[1] = t.pos[1];
      b.max[1] = t.pos[1] + t.size[1];
      return b;
    }
    case "light": case "item": case "mesh": case "emitter": { const t = list(clone(spec), it.k)[it.i] as { pos: Vec3 } | undefined; return t ? pt(t.pos) : null; }
    case "camera": { const c = spec.cameras[it.i]; return c ? pt(c.pos) : null; }
    case "enemy": { const e = spec.enemies?.[it.i]; return e ? pt([e.pos[0], 0, e.pos[1]]) : null; }
    case "door": { const d = spec.doors?.[it.i]; return d ? flat(d.zone) : null; }
    case "area": { const a = spec.areas?.[it.i]; return a ? flat(a.poly) : null; }
  }
  return null;
}

export const ALIGNS = ["x-min", "x-mid", "x-max", "z-min", "z-mid", "z-max", "y-min", "floor", "x-spread", "z-spread"] as const;
export type Align = (typeof ALIGNS)[number];

/** Lines several things up (D-193): their sides or middles on the selection's own
 *  edge or middle, their bases on the lowest base or the floor, or their middles
 *  spread evenly between the outermost two. */
export function alignMany(spec: RoomSpec, sels: Sel[], how: Align): RoomSpec {
  const s = clone(spec);
  const items = sels.map(asItem).filter((x): x is NonNullable<Sel> => !!x && !isLocked(spec, x))
    .map((sel) => ({ sel, b: boundsOf(spec, sel)! })).filter((x) => x.b);
  if (!items.length) return spec;
  const ax = how[0] === "x" ? 0 : how[0] === "z" ? 2 : 1;
  const mid = (b: Bounds) => (b.min[ax] + b.max[ax]) / 2;
  const lo = Math.min(...items.map((x) => x.b.min[ax])), hi = Math.max(...items.map((x) => x.b.max[ax]));
  const shift = (sel: Sel, d: number) => {
    const v: Vec3 = [0, 0, 0];
    v[ax] = d;
    if (Math.abs(d) > 1e-9) moveBy(s, sel, v);
  };
  if (how.endsWith("spread")) {
    if (items.length < 3) return spec;
    const order = [...items].sort((a, b) => mid(a.b) - mid(b.b));
    const a = mid(order[0].b), z = mid(order.at(-1)!.b);
    order.forEach((x, k) => shift(x.sel, a + ((z - a) * k) / (order.length - 1) - mid(x.b)));
    return s;
  }
  for (const x of items) {
    if (how === "floor") shift(x.sel, -x.b.min[1]);
    else if (how.endsWith("min")) shift(x.sel, lo - x.b.min[ax]);
    else if (how.endsWith("max")) shift(x.sel, hi - x.b.max[ax]);
    else shift(x.sel, (lo + hi) / 2 - mid(x.b));
  }
  return s;
}
