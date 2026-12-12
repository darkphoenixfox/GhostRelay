// Snap to objects (D-066): while a thing is dragged, its edges, middle and base
// catch on the edges and middles of the props around it, on the room's walls,
// and on the floor or the top of a prop it stands over (stacking). Pure, so
// the tests can run it.
import { footprint, type RoomSpec, type Vec3 } from "./schema.ts";

export const SNAP_DIST = 0.15;   // m: how close an edge must come to catch

interface Box { minX: number; maxX: number; minZ: number; maxZ: number; minY: number; maxY: number }

/** What a selection is, for snapping: its box around its position (0 wide for a point). */
export type Moving =
  | { k: "prop"; i: number }
  | { k: "glass"; i: number }
  | { k: "point"; ground: boolean; skip?: { k: "prop" | "glass"; i: number } };

function boxOf(pos: Vec3, size: Vec3, rot = 0, shape?: string): Box {
  const f = footprint({ pos, size, rot, shape: shape as "box" | "cylinder" | undefined });
  const xs = f.map((p) => p[0]), zs = f.map((p) => p[1]);
  return { minX: Math.min(...xs), maxX: Math.max(...xs), minZ: Math.min(...zs), maxZ: Math.max(...zs), minY: pos[1], maxY: pos[1] + size[1] };
}

export interface Guide { axis: "x" | "y" | "z"; at: number }

/** The position snapped to the nearby objects, and the lines it caught on. */
export function snapToObjects(spec: RoomSpec, moving: Moving, pos: Vec3): { pos: Vec3; guides: Guide[] } {
  // The moving thing's offsets from its position to its edges.
  let ext = { x: [0], z: [0], y: [0] };
  let self: { k: "prop" | "glass"; i: number } | undefined;
  if (moving.k === "prop" || moving.k === "glass") {
    const t = moving.k === "prop" ? spec.props![moving.i] : spec.glass_areas![moving.i];
    const b = boxOf(pos, t.size, t.rot, "shape" in t ? (t.shape as string | undefined) : undefined);
    ext = { x: [b.minX - pos[0], 0, b.maxX - pos[0]], z: [b.minZ - pos[2], 0, b.maxZ - pos[2]], y: [0, t.size[1]] };
    self = { k: moving.k, i: moving.i };
  } else {
    self = moving.skip;
  }

  // What it can catch on.
  const others: Box[] = [];
  (spec.props ?? []).forEach((p, i) => {
    if (!(self?.k === "prop" && self.i === i) && !p.model) others.push(boxOf(p.pos, p.size, p.rot, p.shape));
  });
  (spec.glass_areas ?? []).forEach((g, i) => {
    if (!(self?.k === "glass" && self.i === i)) others.push(boxOf(g.pos, g.size, g.rot));
  });
  const xs = new Set<number>(), zs = new Set<number>();
  for (const b of others) {
    [b.minX, b.maxX, (b.minX + b.maxX) / 2].forEach((v) => xs.add(v));
    [b.minZ, b.maxZ, (b.minZ + b.maxZ) / 2].forEach((v) => zs.add(v));
  }
  // Walls that run along an axis.
  const f = spec.floor;
  for (let i = 0; i < f.length; i++) {
    const a = f[i], b = f[(i + 1) % f.length];
    if (Math.abs(a[0] - b[0]) < 1e-6) xs.add(a[0]);
    if (Math.abs(a[1] - b[1]) < 1e-6) zs.add(a[1]);
  }

  const best = (v: number, offsets: number[], targets: Iterable<number>): [number, number | null] => {
    let move = 0, at: number | null = null, bd = SNAP_DIST;
    for (const t of targets) {
      for (const o of offsets) {
        const d = t - (v + o);
        if (Math.abs(d) < bd) {
          bd = Math.abs(d);
          move = d;
          at = t;
        }
      }
    }
    return [move, at];
  };
  const guides: Guide[] = [];
  const out: Vec3 = [...pos];
  const [mx, ax] = best(pos[0], ext.x, xs);
  out[0] += mx;
  if (ax !== null) guides.push({ axis: "x", at: ax });
  const [mz, az] = best(pos[2], ext.z, zs);
  out[2] += mz;
  if (az !== null) guides.push({ axis: "z", at: az });

  // Its base onto the floor or the top of a prop under it.
  if (moving.k !== "point" || moving.ground) {
    const me = moving.k === "point" ? { minX: out[0], maxX: out[0], minZ: out[2], maxZ: out[2] } : {
      minX: out[0] + ext.x[0], maxX: out[0] + ext.x[2], minZ: out[2] + ext.z[0], maxZ: out[2] + ext.z[2],
    };
    const tops = [0];
    for (const b of others) {
      if (me.minX < b.maxX - 1e-6 && me.maxX > b.minX + 1e-6 && me.minZ < b.maxZ - 1e-6 && me.maxZ > b.minZ + 1e-6) tops.push(b.maxY);
      else if (moving.k === "point" && me.minX >= b.minX && me.maxX <= b.maxX && me.minZ >= b.minZ && me.maxZ <= b.maxZ) tops.push(b.maxY);
    }
    const [my, ay] = best(pos[1], [0], tops);
    out[1] += my;
    if (ay !== null) guides.push({ axis: "y", at: ay });
  }
  const r = (v: number) => Math.round(v * 1000) / 1000;
  return { pos: [r(out[0]), r(out[1]), r(out[2])], guides };
}
