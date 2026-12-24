import { test } from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import os from "node:os";
import { Store } from "../server/src/store.ts";
import { deriveRoom, harshCuts, offFloor, unreachableUsables } from "../shared/schema.ts";

test("Lowtide rooms survive an editor save with reachable exits and preserved camera settings", () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "lowtide-"));
  const source = new Store(path.resolve(import.meta.dirname, "../.."), tmp);
  const copy = new Store(tmp, path.join(tmp, "backup"));
  try {
    const ids = source.listRooms().filter(id => id.startsWith("lt_"));
    assert.deepEqual(ids, ["lt_subway"]);
    for (const id of ids) {
      copy.writeSpec(id, source.readSpec(id));
      const spec = copy.readSpec(id);
      assert.deepEqual(spec.enemies?.map(e => e.kind), ["boxer", "capoeira"]);
      assert.ok(spec.spawns?.from_lazaret);
      const data = JSON.parse(fs.readFileSync(path.join(source.roomDir(id), "room.json"), "utf8"));
      assert.deepEqual(deriveRoom(spec), data, id);
      assert.deepEqual(harshCuts(spec), [], id);
      assert.deepEqual(offFloor(spec), [], id);
      assert.deepEqual(unreachableUsables(spec), [], id);
      assert.deepEqual(spec.cameras, source.readSpec(id).cameras);
      for (const door of spec.doors ?? []) {
        const to = source.readSpec(door.to);
        assert.ok(to.spawns?.[door.spawn], id);
        const back = to.doors?.find(d => d.to === id);
        assert.ok(back?.look && door.look, id);
        if (door.look.type === "swing") {
          assert.notEqual(!!back.look.push, !!door.look.push);
          assert.equal((door.look.hinge ?? 0) + (back.look.hinge ?? 0), 443);
        }
      }
    }
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
});
