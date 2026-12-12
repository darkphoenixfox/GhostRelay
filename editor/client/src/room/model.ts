// What can be selected in a room, and the pure edits on a spec (the undo
// history keeps whole specs: rooms are small).
import type { Poly, RoomSpec, Vec2, Vec3 } from "../../../shared/schema.ts";

export type ListKind = "prop" | "light" | "door" | "enemy" | "area" | "item" | "glass" | "camera";
export type Sel =
  | { k: "floor"; v?: number }
  | { k: ListKind; i: number; v?: number; part?: "pos" | "look" | "zone" }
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
    case "area": return (spec.enemy_areas ??= []);
    case "item": return (spec.items ??= []);
    case "glass": return (spec.glass_areas ??= []);
    case "camera": return spec.cameras;
  }
}

/** The polygon a selection edits, if it is one. */
export function polyOf(spec: RoomSpec, sel: Sel): Poly | null {
  if (!sel) return null;
  if (sel.k === "floor") return spec.floor;
  if (sel.k === "door") return spec.doors?.[sel.i]?.zone ?? null;
  if (sel.k === "area") return spec.enemy_areas?.[sel.i]?.poly ?? null;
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
    case "area": return `enemy area ${sel.i + 1}${sel.v !== undefined ? ` point ${sel.v + 1}` : ""}`;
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
  if (!sel || sel.k === "floor" || sel.k === "spawn" || sel.k === "camera") return [spec, sel];
  const s = clone(spec);
  const l = list(s, sel.k);
  const copy = clone(l[sel.i]) as Record<string, unknown>;
  if (Array.isArray(copy.pos)) {
    const p = copy.pos as number[];
    if (p.length === 3) copy.pos = [r3(p[0] + 0.5), p[1], r3(p[2] + 0.5)] as Vec3;
    else copy.pos = [r3(p[0] + 0.5), r3(p[1] + 0.5)];
  }
  if (typeof copy.name === "string") copy.name = `${copy.name}_copy`;
  if (typeof copy.id === "string") copy.id = `${copy.id}_2`;
  for (const key of ["zone", "poly"]) {
    if (Array.isArray(copy[key])) copy[key] = (copy[key] as Poly).map(([x, z]) => [r3(x + 0.5), r3(z + 0.5)]);
  }
  l.push(copy);
  return [s, { k: sel.k, i: l.length - 1 }];
}

/** Whether a selection still points at something (after undo, delete…). */
export function exists(spec: RoomSpec, sel: Sel): boolean {
  if (!sel) return true;
  if (sel.k === "floor") return sel.v === undefined || sel.v < spec.floor.length;
  if (sel.k === "spawn") return !!spec.spawns?.[sel.key];
  const thing = list(clone(spec), sel.k)[sel.i];
  if (!thing) return false;
  const poly = polyOf(spec, sel);
  return !poly || sel.v === undefined || sel.v < poly.length;
}
