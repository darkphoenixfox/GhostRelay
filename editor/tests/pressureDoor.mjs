// Run from editor/ after a complete final build. Checks the registered Lazaret door layers.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { PNG } from "./png.mjs";

const [room = "lz_morgue", job = "final"] = process.argv.slice(2);
const folder = path.resolve("../temp/room-art",room,job);
const read = file => PNG.read(fs.readFileSync(path.join(folder,file)));
const spec = JSON.parse(fs.readFileSync("../assets/rooms/"+room+"/spec.json","utf8"));
const manifest = JSON.parse(fs.readFileSync(path.join(folder,"manifest.json"),"utf8"));
assert.equal(manifest.mode,"final");
assert.equal(manifest.room,room);
let count = 0;
for (const d of spec.doors.filter(d => d.passage === "split")) {
  const name = "door_"+d.id;
  const leaf = read(name+".png");
  const frame = read(name+"_frame.png");
  for (const layer of [leaf,frame]) {
    assert.deepEqual([layer.width,layer.height,layer.channels],[784,1288,4]);
  }
  // Sample solid panels, each jamb, header and sill in metres.
  const alpha = (image,x,z) => {
    const col = Math.round(392+560*x);
    const row = Math.round(560*(2.25-z));
    return image.data[(row*784+col)*4+3];
  };
  for (const side of [-1,1]) {
    assert.equal(alpha(leaf,side*.495,1.91),0);
    assert.equal(alpha(frame,side*.495,1.91),255);
    for (const z of [.2,.7,1.35,1.85]) {
      assert.equal(alpha(leaf,side*.26,z),255);
      assert.equal(alpha(frame,side*.26,z),0);
      assert.equal(alpha(leaf,side*.59,z),0);
      assert.equal(alpha(frame,side*.59,z),255);
    }
  }
  for (const z of [.035,2.1]) assert.equal(alpha(frame,0,z),255);
  for (const z of [1.32,1.37]) assert.equal(alpha(leaf,.05,z),255);
  // Sample the recessed horizontal seam on both leaves. A mirrored slope
  // used to move the centre 15 mm below the two ends of this line.
  for (const x of [-.32,-.18,-.045,.045,.18,.32]) {
    const green = row => leaf.data[(row*784+Math.round(392+560*x))*4+1];
    const centre = Math.round(560*(2.25-1.895));
    const groove = (green(centre-1)+green(centre)+green(centre+1))/3;
    assert.ok(groove<.8*Math.min(green(centre-6),green(centre+6)),name+" bent seam at "+x);
  }
  // An over-wide bevel once closed the recess over the luminous keys.
  const blue = (x,z) => frame.data[(Math.round(560*(2.25-z))*784+Math.round(392+560*x))*4+2];
  assert.ok(blue(0,2.1)>180, name+" lens hidden");
  for (const x of [.583,.597,.611]) for (let row=0; row<4; row++)
    assert.ok(blue(x,1.117-row*.021)>150, name+" keypad hidden");
  count++;
}
assert.ok(count>0);
console.log(room,count,"split door pairs registered");
