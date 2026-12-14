// What can be selected in a room, and the pure edits on a spec (the undo
// history keeps whole specs: rooms are small).
import type { Poly, RoomSpec, Vec2, Vec3 } from "../../../shared/schema.ts";

export type ListKind = "prop" | "light" | "door" | "enemy" | "area" | "item" | "mesh" | "glass" | "camera";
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
    case "glass": return (spec.glass_areas ??= []);
    case "camera": return spec.cameras;
  }
}

/** The polygon a selection edits, if it is one. */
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
  const off = (v: number) => r3(v + 0.5);
  const unique = (base: string, taken: (n: string) => boolean) => {
    let n = 2;
    const stem = base.replace(/_\d+$/, "");
    while (taken(`${stem}_${n}`)) n++;
    return `${stem}_${n}`;
  };
  if (sel.k === "spawn") {
    const sp = s.spawns![sel.key];
    const key = unique(sel.key, (n) => !!s.spawns![n]).slice(0, 32);
    s.spawns![key] = [off(sp[0]), off(sp[1]), sp[2]];
    return [s, { k: "spawn", key }];
  }
  const l = list(s, sel.k);
  const copy = clone(l[sel.i]) as Record<string, unknown>;
  for (const key of ["pos", "look"]) {
    if (!Array.isArray(copy[key])) continue;
    const p = copy[key] as number[];
    copy[key] = p.length === 3 ? [off(p[0]), p[1], off(p[2])] : [off(p[0]), off(p[1])];
  }
  for (const key of ["zone", "poly", "patrol"]) {
    if (Array.isArray(copy[key])) copy[key] = (copy[key] as Poly).map(([x, z]) => [off(x), off(z)]);
  }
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
