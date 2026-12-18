// Checks drafted rooms with the editor's own rules (D-290): each spec.json must
// pass sanitizeSpec, its doors must sit on the floor's edge, and every door must
// lead to a room and spawn that exist.
//   cd editor; node --import tsx ../scripts/tools/check_specs.ts [room ...]
import { readFileSync, readdirSync, existsSync } from "node:fs";
import { join } from "node:path";
import { sanitizeSpec, doorZoneOk, inside } from "../../editor/shared/schema.ts";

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
  for (const c of raw.cameras ?? []) for (const p of c.zone) if (!raw.floor.some(() => true)) fail(id, `camera ${c.id}`);
}
console.log(bad ? `${bad} problems` : `${ids.length} rooms ok`);
process.exit(bad ? 1 : 0);
