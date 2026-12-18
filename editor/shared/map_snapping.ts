// Snapping on the world map (D-295): a dragged room, corner or wall catches on
// the corners of the other rooms, and a room's door on the door it links to.
// Everything here is in map coordinates (x, y on the map = x, z in the world).
// Pure, so the tests can run it.
import type { Vec2 } from "./schema.ts";

export const MAP_SNAP_DIST = 0.3;   // m: how close a corner must come to catch

export interface MapGuides { x?: number; y?: number }

/** The move (dx, dy) that brings one of `points` onto a target line on each
 *  axis, the nearest within `dist`; 0 and no guide on an axis that caught nothing. */
export function snapPoints(points: Vec2[], xs: number[], ys: number[], dist = MAP_SNAP_DIST): { d: Vec2; guides: MapGuides } {
  const best = (vals: number[], targets: number[]): [number, number | undefined] => {
    let move = 0, at: number | undefined, bd = dist;
    for (const t of targets) {
      for (const v of vals) {
        if (Math.abs(t - v) < bd) {
          bd = Math.abs(t - v);
          move = t - v;
          at = t;
        }
      }
    }
    return [move, at];
  };
  const [dx, gx] = best(points.map((p) => p[0]), xs);
  const [dy, gy] = best(points.map((p) => p[1]), ys);
  const guides: MapGuides = {};
  if (gx !== undefined) guides.x = gx;
  if (gy !== undefined) guides.y = gy;
  return { d: [dx, dy], guides };
}

/** A dragged room: its doors catch first on the doors they link to (both axes
 *  at once), else its corners on the other rooms' corner lines. */
export function snapRoom(corners: Vec2[], doors: [Vec2, Vec2][], others: Vec2[], dist = MAP_SNAP_DIST): { d: Vec2; guides: MapGuides; door?: boolean } {
  let bd = dist, d: Vec2 | null = null;
  for (const [mine, theirs] of doors) {
    const k = Math.hypot(theirs[0] - mine[0], theirs[1] - mine[1]);
    if (k < bd) {
      bd = k;
      d = [theirs[0] - mine[0], theirs[1] - mine[1]];
    }
  }
  if (d) return { d, guides: {}, door: true };
  return snapPoints(corners, others.map((p) => p[0]), others.map((p) => p[1]), dist);
}

/** A wall moved along its normal `n` (unit) by `dist`: the distance that puts
 *  the wall's line through one of `others`, the nearest within reach, or null.
 *  `a`, `b` are its corners before the move. Only points beside the wall count. */
export function snapWall(a: Vec2, b: Vec2, n: Vec2, dist: number, others: Vec2[], reach = MAP_SNAP_DIST): number | null {
  const ex = b[0] - a[0], ey = b[1] - a[1];
  const len2 = ex * ex + ey * ey || 1;
  let best: number | null = null, bd = reach;
  for (const p of others) {
    const t = ((p[0] - a[0]) * ex + (p[1] - a[1]) * ey) / len2;
    if (t < -0.25 || t > 1.25) continue;   // far off the wall's ends
    const at = (p[0] - a[0]) * n[0] + (p[1] - a[1]) * n[1];
    if (Math.abs(at - dist) < bd) {
      bd = Math.abs(at - dist);
      best = at;
    }
  }
  return best;
}
