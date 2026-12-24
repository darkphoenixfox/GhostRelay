// Opt-in local integration test. Start after npm run build, with Blender available.
import { spawn } from "node:child_process";
import { once } from "node:events";
import fs from "node:fs";
import path from "node:path";
import os from "node:os";
import assert from "node:assert/strict";
import { chromium } from "playwright";

const data = fs.mkdtempSync(path.join(os.tmpdir(),"ghostrelay-art-"));
const room = "assets/rooms/lz_morgue";
fs.cpSync("../"+room,path.join(data,room),{ recursive:true });
for (const name of ["assets/rooms/world.json","assets/library.json"])
  fs.copyFileSync("../"+name,path.join(data,name));
const base = "http://localhost:8097/";
const server = spawn(process.execPath, ["--import","tsx","server/src/index.ts"], {
  env:{...process.env,PORT:"8097",DATA_ROOT:data},stdio:["ignore","pipe","inherit"]
});
let browser;
try {
  await once(server.stdout,"data");
  browser = await chromium.launch({args:["--enable-unsafe-swiftshader"]});
  const page = await browser.newPage({viewport:{width:1600,height:900}});
  await page.goto(base+"#room=lz_morgue");
  await page.getByRole("button",{name:/^Backdrops:/}).click();
  await page.getByLabel("Build camera").selectOption("a");
  await page.getByRole("button",{name:"Preview",exact:true}).click();
  await page.getByLabel("Build output").waitFor({timeout:180000});
  const url=base+"api/room-art/lz_morgue";
  const job=await (await fetch(url)).json();
  assert.equal(job.stale,false);
  assert(job.files.includes("door_to_lz_corridor_frame.png"));
  assert(!job.files.includes("cam_b_paint.png"));
  assert.equal((await fetch(url+"/"+job.key+"/cam_a_paint.png")).status,200);
  assert.equal((await fetch(url+"/"+job.key+"/spec.json")).status,404);
  assert.equal((await fetch(url,{headers:{"X-Forwarded-For":"127.0.0.1"}})).status,401);
  const post = (url,body) => fetch(url,{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify(body)});
  assert.equal((await post(url,{mode:"preview",camera:"../x"})).status,400);
  assert(!(await post(url+"/"+job.key+"/install",{})).ok);
  fs.appendFileSync(path.join(data,room,"spec.json"),"\n");
  assert.equal((await (await fetch(url)).json()).stale,true);
  console.log("Editor preview, file access, installation guard and stale detection passed");
} finally {
  await browser?.close();
  server.kill();
  fs.rmSync(data,{recursive:true,force:true});
}
