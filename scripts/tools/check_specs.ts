// Checks drafted rooms with the editor's own rules (D-290): each spec.json must
// pass sanitizeSpec, its doors must sit on the floor's edge, and every door must
// lead to a room and spawn that exist.
//   cd editor; node --import tsx ../scripts/tools/check_specs.ts [room ...]
import { readFileSync, readdirSync, existsSync } from "node:fs";
import { join } from "node:path";
import { sanitizeSpec, doorZoneOk, inside, solids, footprint, harshCuts } from "../../editor/shared/schema.ts";

const ROOMS = join(import.meta.dirname, "..", "..", "assets", "rooms");
const ids = process.argv.slice(2).length ? process.argv.slice(2) : readdirSync(ROOMS).filter((d) => existsSync(join(ROOMS, d, "spec.json")));
const specs = new Map<string, any>();
for (const id of readdirSync(ROOMS)) {
  const p = join(ROOMS, id, "spec.json");
  if (existsSync(p)) specs.set(id, JSON.parse(readFileSync(p, "utf8")));
}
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
// A new game opens in the first room (alphabetically) with a spawn called "start" (D-065): only one may have it.
const starts = [...specs.entries()].filter(([, r]) => (r.spawns ?? {}).start).map(([k]) => k);
if (starts.length > 1) fail(starts.join(", "), `more than one room has a "start" spawn; a new game opens in ${starts.sort()[0]}`);
console.log(bad ? `${bad} problems` : `${ids.length} rooms ok`);
process.exit(bad ? 1 : 0);
