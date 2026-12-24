// Run from editor/ with node --import tsx server/src/installArt.ts ROOM [JOB]
import path from "node:path";
import { fileURLToPath } from "node:url";
import { RoomArt } from "./roomArt.ts";
import { Store } from "./store.ts";

const root = fileURLToPath(new URL("../../../",import.meta.url));
const store = new Store(root, path.join(root,"editor/editor-backup"));
const art = new RoomArt(root,path.join(root,"scripts/room_art"));
const [, , room, key = "final"] = process.argv;
if (!room) throw new Error("Expected ROOM [JOB]");
console.log(art.install(store,room,key,true).backup);
