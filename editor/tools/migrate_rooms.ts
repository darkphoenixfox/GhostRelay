// Saves every room again through the editor's checks: a room in an older
// structure is brought to the current one (shared/migrate.ts), and its
// room.json is derived afresh. What a save replaces is kept in editor-backup/.
//   npx tsx tools/migrate_rooms.ts
import path from "node:path";
import { fileURLToPath } from "node:url";
import { Store } from "../server/src/store.ts";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..", "..");
const store = new Store(root, path.join(root, "editor", "editor-backup"));
for (const id of store.listRooms()) {
  const spec = store.writeSpec(id, store.readSpec(id));
  console.log(id, "items", spec.items?.length ?? 0, "meshes", spec.meshes?.length ?? 0, "events", spec.events?.length ?? 0, "panels", Object.keys(spec.panels ?? {}).join(",") || "-");
}
