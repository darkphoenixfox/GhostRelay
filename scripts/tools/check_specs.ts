// Checks drafted rooms with the editor's own rules (D-290): each spec.json must
// pass sanitizeSpec, its doors must sit on the floor's edge, and every door must
// lead to a room and spawn that exist.
//   cd editor; node --import tsx ../scripts/tools/check_specs.ts [room ...]
import { readFileSync, readdirSync, existsSync } from "node:fs";
import { join } from "node:path";
import { sanitizeSpec, doorZoneOk, inside, solids, footprint, harshCuts, unreachableUsables } from "../../editor/shared/schema.ts";


// What part of its zone a camera shows (D-291): points 0.5 m apart at chest height (1 m) where
// she can stand, counted when they are in the 16:9 picture and no prop stands between.
const CHEST = 1.0;
function occludes(part: any, a: number[], b: number[]): boolean {
  // The segment a->b against the part's box, in the box's own frame (it may be turned about y).
  const r = ((part.rot ?? 0) * Math.PI) / 180, c = Math.cos(r), s = Math.sin(r);
  const local = (p: number[]) => { const dx = p[0] - part.pos[0], dz = p[2] - part.pos[2]; return [dx * c - dz * s, p[1] - part.pos[1], dx * s + dz * c]; };
  const A = local(a), B = local(b);
  const lo = [-part.size[0] / 2, 0, -part.size[2] / 2], hi = [part.size[0] / 2, part.size[1], part.size[2] / 2];
  let t0 = 0, t1 = 1;
  for (let k = 0; k < 3; k++) {
    const d = B[k] - A[k];
    if (Math.abs(d) < 1e-9) { if (A[k] < lo[k] || A[k] > hi[k]) return false; continue; }
    let u = (lo[k] - A[k]) / d, v = (hi[k] - A[k]) / d;
    if (u > v) [u, v] = [v, u];
    t0 = Math.max(t0, u); t1 = Math.min(t1, v);
    if (t0 > t1) return false;
  }
  return t1 > 0.001 && t0 < 0.97;   // not the end point's own prop surface
}
export function cameraView(raw: any, cam: any): number {
  const P = cam.pos, L = cam.look;
  const f = [L[0] - P[0], L[1] - P[1], L[2] - P[2]], n = Math.hypot(f[0], f[1], f[2]);
  const fw = f.map((v) => v / n);
  const rt = [-fw[2], 0, fw[0]], rn = Math.hypot(rt[0], rt[2]); rt[0] /= rn; rt[2] /= rn;
  const up = [rt[1] * fw[2] - rt[2] * fw[1], rt[2] * fw[0] - rt[0] * fw[2], rt[0] * fw[1] - rt[1] * fw[0]];
  const tv = Math.tan(((cam.fov ?? 60) * Math.PI) / 360), th = tv * 16 / 9;
  const parts = (raw.props ?? []).filter((p: any) => !String(p.name).startsWith("door_") && !p.glass && p.size[1] > 0.05).flatMap((p: any) => solids(p));
  const stand = (raw.props ?? []).filter((p: any) => p.block).flatMap((p: any) => solids(p).map(footprint));
  const xs = cam.zone.map((q: number[]) => q[0]), zs = cam.zone.map((q: number[]) => q[1]);
  let all = 0, seen = 0;
  for (let x = Math.min(...xs) + 0.25; x < Math.max(...xs); x += 0.5)
    for (let z = Math.min(...zs) + 0.25; z < Math.max(...zs); z += 0.5) {
      if (!inside(cam.zone, x, z) || !inside(raw.floor, x, z) || stand.some((q: any) => inside(q, x, z))) continue;
      all++;
      const d = [x - P[0], CHEST - P[1], z - P[2]];
      const cz = d[0] * fw[0] + d[1] * fw[1] + d[2] * fw[2];
      if (cz <= 0.1) continue;
      const cx = d[0] * rt[0] + d[2] * rt[2], cy = d[0] * up[0] + d[1] * up[1] + d[2] * up[2];
      if (Math.abs(cx / cz) > th * 0.95 || Math.abs(cy / cz) > tv * 0.95) continue;
      if (parts.some((q: any) => occludes(q, P, [x, CHEST, z]))) continue;
      seen++;
    }
  return all ? seen / all : 1;
}

const ROOMS = join(import.meta.dirname, "..", "..", "assets", "rooms");
const ids = process.argv.slice(2).length ? process.argv.slice(2) : readdirSync(ROOMS).filter((d) => existsSync(join(ROOMS, d, "spec.json")));
const specs = new Map<string, any>();
for (const id of readdirSync(ROOMS)) {
  const p = join(ROOMS, id, "spec.json");
  if (existsSync(p)) specs.set(id, JSON.parse(readFileSync(p, "utf8")));
}
const LIB = JSON.parse(readFileSync(join(ROOMS, "..", "library.json"), "utf8"));
let bad = 0;
const fail = (id: string, what: string) => { bad++; console.log(`${id}: ${what}`); };
for (const id of ids) {
  const raw = specs.get(id);
  try { sanitizeSpec(raw); } catch (e) { fail(id, `sanitizeSpec: ${(e as Error).message}`); continue; }
  for (const d of raw.doors ?? []) {
    if (!doorZoneOk(raw.floor, d.zone)) fail(id, `door ${d.id} is off the floor's edge`);
    const to = specs.get(d.to);
    if (!to) fail(id, `door ${d.id} leads to a missing room ${d.to}`);
    else if (!(to.spawns ?? {})[d.spawn]) fail(id, `door ${d.id} leads to a missing spawn ${d.to}/${d.spawn}`);
  }
  for (const [k, s] of Object.entries(raw.spawns ?? {}) as [string, number[]][])
    if (!inside(raw.floor, s[0], s[1])) fail(id, `spawn ${k} is off the floor`);
  // An event that moves her elsewhere (the end of an act, a tram) names a room and spawn that exist.
  for (const ev of raw.events ?? []) for (const a of ev.do ?? []) if (a.do === "move") {
    const to = specs.get(a.room);
    if (!to) fail(id, `event moves to a missing room ${a.room}`);
    else if (!(to.spawns ?? {})[a.spawn]) fail(id, `event moves to a missing spawn ${a.room}/${a.spawn}`);
  }
  // Each camera shows most of its zone (D-291): a drafted room fails under 55% (a busy market hides some), the director's
  // painted rooms only warn.
  const drafted = existsSync(join(ROOMS, id, ".draft"));
  for (const c of raw.cameras ?? []) {
    const v = cameraView(raw, c);
    if (v < 0.55) (drafted ? fail : (i: string, w: string) => console.log(`${i}: warning: ${w}`))(id, `camera ${c.id} shows ${Math.round(v * 100)}% of its zone`);
  }
  // Every interactable has somewhere it takes the interact button (D-305): not stacked over another, nor crowded by a door.
  for (const u of unreachableUsables(raw, LIB)) fail(id, `${u.what} ${u.id} can't be interacted with: ${u.by.length ? u.by.join(", ") + " always takes the button" : "nowhere on the floor reaches it"}`);
  for (const h of harshCuts(raw)) console.log(`${id}: warning: harsh cut between cameras ${raw.cameras[h.a].id} and ${raw.cameras[h.b].id} (${h.deg} degrees, D-099)`);
  // Every spawn is seen by a camera whose zone holds it.
  for (const [k, s] of Object.entries(raw.spawns ?? {}) as [string, number[]][])
    if (!(raw.cameras ?? []).some((c: any) => inside(c.zone, s[0], s[1]))) fail(id, `spawn ${k} is in no camera's zone`);
  // Nothing stands inside furniture: spawns, and loose things with physics (D-290).
  const blocks = (raw.props ?? []).filter((p: any) => p.block).flatMap((p: any) => solids(p).map((s) => ({ name: p.name, poly: footprint(s) })));
  const blocked = (x: number, z: number, pad: number) =>
    blocks.find((b: any) => [[0, 0], [pad, 0], [-pad, 0], [0, pad], [0, -pad]].some(([dx, dz]) => inside(b.poly, x + dx, z + dz)));
  for (const [k, s] of Object.entries(raw.spawns ?? {}) as [string, number[]][]) {
    const b = blocked(s[0], s[1], 0.25);
    if (b) fail(id, `spawn ${k} stands in prop ${b.name}`);
  }
  for (const m of raw.meshes ?? []) {
    if (!m.dynamic) continue;
    const b = blocked(m.pos[0], m.pos[2], 0.0);
    if (b) fail(id, `mesh ${m.id} is inside prop ${b.name}`);
    if (!inside(raw.floor, m.pos[0], m.pos[2])) fail(id, `mesh ${m.id} is off the floor`);
    for (const [k, s] of Object.entries(raw.spawns ?? {}) as [string, number[]][])
      if (Math.hypot(s[0] - m.pos[0], s[1] - m.pos[2]) < 1.0) fail(id, `mesh ${m.id} is within 1 m of spawn ${k}`);
    for (const d of raw.doors ?? []) {
      const cx = d.zone.reduce((a: number, p: number[]) => a + p[0], 0) / d.zone.length, cz = d.zone.reduce((a: number, p: number[]) => a + p[1], 0) / d.zone.length;
      if (Math.hypot(cx - m.pos[0], cz - m.pos[2]) < 1.2) fail(id, `mesh ${m.id} blocks door ${d.id}`);
    }
  }
}
// On the map (world.json) no two rooms of one floor overlap.
{
  const world = JSON.parse(readFileSync(join(ROOMS, "world.json"), "utf8")).rooms ?? {};
  const bx = Object.entries(world).filter(([k]) => specs.has(k)).map(([k, v]: [string, any]) => {
    // Turned as the map turns it (D-297): x' = x cos - z sin, z' = x sin + z cos.
    const a = ((v.rot ?? 0) * Math.PI) / 180, c = Math.round(Math.cos(a)), s = Math.round(Math.sin(a));
    const fl = specs.get(k).floor.map((p: number[]) => [p[0] * c - p[1] * s + v.pos[0], p[0] * s + p[1] * c + v.pos[1]]);
    const xs = fl.map((p: number[]) => p[0]), zs = fl.map((p: number[]) => p[1]);
    return { k, fl, level: v.level as string | undefined, box: [Math.min(...xs), Math.min(...zs), Math.max(...xs), Math.max(...zs)] };
  });
  // Floors that aren't boxes (an L-shaped passage) are tested by their outline: a point more
  // than 0.15 m inside both floors, on a 0.25 m grid over where their boxes cross.
  const edge = (fl: number[][], x: number, z: number) => Math.min(...fl.map((p, i) => {
    const q = fl[(i + 1) % fl.length], ex = q[0] - p[0], ez = q[1] - p[1], ln = ex * ex + ez * ez || 1;
    const t = Math.max(0, Math.min(1, ((x - p[0]) * ex + (z - p[1]) * ez) / ln));
    return Math.hypot(x - p[0] - t * ex, z - p[1] - t * ez);
  }));
  const deep = (fl: number[][], x: number, z: number) => inside(fl as any, x, z) && edge(fl, x, z) > 0.15;
  for (let i = 0; i < bx.length; i++) for (let j = i + 1; j < bx.length; j++) {
    const a = bx[i], b = bx[j];
    if (a.level && b.level && a.level !== b.level) continue;   // one above the other (D-299)
    const x0 = Math.max(a.box[0], b.box[0]), z0 = Math.max(a.box[1], b.box[1]), x1 = Math.min(a.box[2], b.box[2]), z1 = Math.min(a.box[3], b.box[3]);
    if (x1 - x0 < 0.15 || z1 - z0 < 0.15) continue;
    let hit = false;
    for (let x = x0 + 0.125; x < x1 && !hit; x += 0.25) for (let z = z0 + 0.125; z < z1 && !hit; z += 0.25) hit = deep(a.fl, x, z) && deep(b.fl, x, z);
    if (hit) fail(a.k, `overlaps ${b.k} on the map`);
  }
}
// A new game opens in the first room (alphabetically) with a spawn called "start" (D-065): only one may have it.
const starts = [...specs.entries()].filter(([, r]) => (r.spawns ?? {}).start).map(([k]) => k);
if (starts.length > 1) fail(starts.join(", "), `more than one room has a "start" spawn; a new game opens in ${starts.sort()[0]}`);
console.log(bad ? `${bad} problems` : `${ids.length} rooms ok`);
process.exit(bad ? 1 : 0);
