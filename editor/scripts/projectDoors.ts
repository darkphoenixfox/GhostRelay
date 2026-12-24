// From editor/ run node --import tsx scripts/projectDoors.ts shared/relayDoor.json
import { execFileSync } from "node:child_process";
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { projectDoor, WIDTH, HEIGHT, type DoorProjection } from "../shared/doorProjection.ts";

const recipes: Record<string, DoorProjection & {painting:string}> = JSON.parse(readFileSync(process.argv[2],"utf8"));
for (const [id, q] of Object.entries(recipes)) {
  if (!/^[a-z0-9_]+\/[a-z0-9_]+$/.test(id) || !/^cam_\w+\.png$/.test(q.painting)) throw Error(id);
  const [room,door] = id.split("/");
  const dir = join("../assets/rooms",room);
  const src = join(dir,q.painting);
  const [w,h] = execFileSync("ffprobe",["-v","error","-show_entries","stream=width,height","-of","csv=p=0",src]).toString().trim().split(",").map(Number);
  const data = execFileSync("ffmpeg",["-v","error","-i",src,"-pix_fmt","rgba","-f","rawvideo","pipe:1"],{maxBuffer:w*h*4+1024});
  const layers = projectDoor(data,w,h,q);
  for (const [k,pixels] of Object.entries(layers)) {
    const png = execFileSync("ffmpeg",["-v","error","-f","rawvideo","-pix_fmt","rgba","-s",WIDTH+"x"+HEIGHT,"-i","pipe:0","-frames:v","1","-c:v","png","-f","image2pipe","pipe:1"],{input:Buffer.from(pixels),maxBuffer:WIDTH*HEIGHT*5});
    writeFileSync(join(dir,"door_"+door+(k==="frame"?"_frame":"")+".png"),png);
  }
}
