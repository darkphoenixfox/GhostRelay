/** Render the training mattes and 24-bit planar depth together. Node 22+.
 *  Each camera stands beyond one side of the floor. That side stays open and
 *  continues into a dark apron beyond the playable line (D-216, D-224).
 *  Run from the repo root with node scripts/tools/training_grid.mjs.
 *  The room is the neural training simulation (D-257, D-258): near-white panels with
 *  glowing cyan joints, cyan axes and centre ring.
 */
import fs from "node:fs";
import { crc32, deflateSync } from "node:zlib";

const dir = "assets/rooms/training/";
const room = JSON.parse(fs.readFileSync(dir + "room.json"));
const [W,H] = room.size;
const HX = Math.max(...room.floor.map(p => p[0]));
const HZ = Math.max(...room.floor.map(p => p[1]));
// The cut lines: every zone edge that runs across the floor, not along its rim
// (D-224, D-276). Zones are rectangles, so each edge is [axis, at, from, to].
const CUTS = [];
for (const cam of room.cameras) {
  const zone = cam.zone;
  zone.forEach((p, i) => {
    const q = zone[(i + 1) % zone.length];
    const axis = p[0] === q[0] ? 0 : 1;   // 0: a line of constant x
    const at = p[axis], [from, to] = [p[1-axis], q[1-axis]].sort((m, n) => m - n);
    const rim = axis === 0 ? HX : HZ;
    if (Math.abs(Math.abs(at) - rim) > 0.01) CUTS.push([axis, at, from, to]);
  });
}
const {abs, min, max, exp, floor, round, hypot} = Math;
const grid = v => abs(v - round(v));
const sq = v => v*v;
let red, green, blue;
function mix(r,g,b,a) {
  red += a*(r-red); green += a*(g-green); blue += a*(b-blue);
}

// A camera's frame: the floor turned so the open side faces +z. Quarter turns
// keep metre lines on whole numbers. toWorld maps a local [x, z] back.
function frame(cam) {
  const [px,,pz] = cam.pos;
  const sides = [[pz-HZ,0],[px-HX,1],[-pz-HZ,2],[-px-HX,3]];
  const turn = sides.reduce((a,b) => b[0] > a[0] ? b : a)[1];
  const toLocal = ([x,z]) => [[x,z],[-z,x],[-x,-z],[z,-x]][turn];
  const toWorld = ([x,z]) => [[x,z],[z,-x],[-x,-z],[-z,x]][turn];
  const swap = turn % 2 === 1;
  const local = v => { const [x,z] = toLocal([v[0],v[2]]); return [x,v[1],z]; };
  return {pos: local(cam.pos), look: local(cam.look), X: swap ? HZ : HX, Z: swap ? HX : HZ, toWorld};
}
let cx,cy,cz,rx,rz,fx,fy,fz,ux,uy,uz,focal,X,Z,toWorld;
function aim(cam) {
  const f = frame(cam);
  ({X,Z,toWorld} = f);
  [cx,cy,cz] = f.pos;
  const [dx,dy,dz] = f.look.map((p,i) => p - f.pos[i]);
  const length = Math.hypot(dx,dy,dz), horizontal = Math.hypot(dx,dz);
  rx = -dz / horizontal; rz = dx / horizontal;
  fx = dx / length; fy = dy / length; fz = dz / length;
  ux = -fy * rz; uy = horizontal / length; uz = fy * rx;
  focal = H / (2 * Math.tan(cam.fov * Math.PI / 360));
}

// Analytic intersections with the inward-facing walls and the mat.
// The wall panels extend above camera framing. No ceiling or front wall.
function sample(px,py) {
  const i = (px-W/2)/focal, j = (H/2-py)/focal;
  const vx = fx + rx*i + ux*j, vy = fy + uy*j, vz = fz + rz*i + uz*j;
  // A wall the camera stands beyond is cut away: a camera outside a corner
  // (D-369) sees the far walls through it, so a hit behind the eye is no hit.
  const ahead = t => t > 0 ? t : Infinity;
  const side = ahead(((vx>0 ? X : -X)-cx)/vx);
  let back = ahead((-Z-cz)/vz);
  if (abs(cx+back*vx) > X) back = Infinity;   // the end wall stops at the corners
  const ground = vy < 0 ? -cy/vy : Infinity;
  const t = min(side,back,ground);
  if (t === Infinity) { red=7; green=15; blue=27; return room.depth_far; }   // the void past a corner
  const x = cx+t*vx, y = cy+t*vy, z = cz+t*vz;
  const mat = t === ground, end = t === back;
  const u = mat || end ? x : z, v = mat ? z : y;
  const a = grid(u), b = grid(v), seam = min(a,b);
  const rim = mat ? min(X-abs(x),Z+z) : y;
  const corner = end ? X-abs(x) : Z+z;
  const tile = Math.sin(floor(u)*31.2 + floor(v)*13.4);
  const [wx,wz] = toWorld([x,z]);
  const light = 21*exp(-.08*sq(wx+1.4)-.12*sq(wz+.7));
  let tone = (mat ? 153 : end ? 158 : x<0 ? 135 : 123) + light + 2.6*tile;
  tone += mat ? -4*z : 24*min(1,y/3);
  tone -= 40*exp(-max(rim,0)*5) + 22*exp(-max(rim,0)*32);
  if (!mat) tone -= 28*exp(-corner*4);
  tone -= 5*(sq(2*px/W-1)+sq(2*py/H-1));
  red=tone+44; green=tone+53; blue=tone+64;   // near-white tiles (director, D-258)

  // Recessed joints, lit bevels, panel fasteners and 10 cm subdivisions.
  mix(60,190,255,.22*exp(-seam*60));   // the joints glow into the panels
  if (seam<.016) mix(120,215,255,.55);
  if (seam<.010) mix(70,200,255,.85);
  if (seam<.004) mix(205,245,255,.8);
  if (a<.065 && b<.065) {
    const d = hypot(a-.046,b-.046);
    if (d<.011) mix(245,252,255,.75);
    if (d<.0085) mix(40,120,190,.92);
  }
  if ((a<(grid(v*2) < .01 ? .055 : .023) && grid(v*10)<.043) ||
      (b<(grid(u*2) < .01 ? .055 : .023) && grid(u*10)<.043)) mix(80,190,245,.75);

  // The cyan datum continues up the three walls. Cross marks at each metre.
  const axis = mat ? min(abs(x),abs(z)) : abs(u);
  mix(90,220,255,.35*exp(-axis*40));
  if (axis<.036) mix(200,245,255,.8);
  if (axis<.026) mix(120,235,255,.97);
  if (axis<.072 && max(a,b)<.072 && seam<.011) mix(235,252,255,.96);
  if (mat) {
    const dist = hypot(x,z);
    if (abs(dist-.31)<.012 || abs(dist-.37)<.005) mix(120,235,255,.95);
    if (dist<.055) mix(235,252,255,.95);
    if (dist<.03) mix(60,170,240,1);
    // Dashed amber line where the camera zones meet (D-224).
    for (const [axis, at, from, to] of CUTS) {
      const across = axis === 0 ? wx : wz, along = axis === 0 ? wz : wx;
      const rim = axis === 0 ? HZ : HX;
      if (abs(across-at) < .028 && grid(along*4) < .3 && along > from && along < to && abs(along) < rim-.09) mix(226,164,52,.92);
    }
    // Flat painted perimeter and dark non-playable apron.
    const edge = min(rim,Z-z);
    if (edge<.09) mix(28,42,56,.82);
    if (edge<.065 && edge>.043) mix(201,230,238,1);
    if (edge<0) mix(17,26,39,.79);
    // Beyond an open side: the lip's hazard ticks, then the dark apron. A camera
    // outside a corner sees a second open side along x (D-369).
    const out = max(z-Z, abs(x)-X);
    if (out>.018 && out<.075 && grid((x+z)*5)<.22) mix(152,176,187,.7);
    if (out>.13) mix(7,15,27,min(.8,(out-.13)*.75));
  } else {
    // Skirting, inset strip lights and a narrow rail at the three-metre mark.
    const rail = abs(y-room.wall_h);
    if (y<.12 || rail<.105) mix(24,37,51,.93);
    const strip = min(abs(y-.067),rail);
    if (grid(u/2)>.045) {
      mix(116,224,255,.32*exp(-strip*10));
      if (strip<.019) mix(168,237,255,1);
      if (strip<.010) mix(241,255,255,1);
    }
    if (y>room.wall_h+.105) mix(26,41,57,.8);
    if (z>Z) mix(15,26,39,.75);
  }
  return t;
}

const samples = Array.from({length:9}, (_,n) => [(n%3+.5)/3,(floor(n/3)+.5)/3]);
function word(n) { const b=Buffer.alloc(4); b.writeUInt32BE(n); return b; }
function chunk(id,data) {
  const bytes=Buffer.concat([Buffer.from(id),data]);
  return Buffer.concat([word(data.length),bytes,word(crc32(bytes))]);
}
room.cameras.forEach((cam, index) => {
  aim(cam);
  const paint = Buffer.alloc(H * (3*W+1)), depth = Buffer.alloc(paint.length);
  let seed = 215 + index;
  const random = () => (seed = Math.imul(seed,1664525)+1013904223 >>> 0) / 4294967296;
  for (let y=0;y<H;y++) for (let x=0;x<W;x++) {
    const k = y*(W*3+1)+3*x+1;
    let r=0,g=0,b=0;
    for (const [i,j] of samples) {
      const t = sample(x+i,y+j);
      if (i===.5 && j===.5) depth.writeUIntBE(round(min(t,room.depth_far)/room.depth_far*16777215),k,3);
      r+=red; g+=green; b+=blue;
    }
    const grain = (random()+random()-1)*4;
    paint[k]=min(255,round(r/9+grain)); paint[k+1]=min(255,round(g/9+grain)); paint[k+2]=min(255,round(b/9+grain));
  }
  for (const [type,pixels] of [["paint",paint],["depth",depth]]) {
    const file=dir+"cam_"+cam.id+"_"+type+".png";
    fs.writeFileSync(file,Buffer.concat([
      Buffer.from("89504e470d0a1a0a","hex"),
      chunk("IHDR",Buffer.concat([word(W),word(H),Buffer.from([8,2,0,0,0])])),
      chunk("IDAT",deflateSync(pixels)),chunk("IEND",Buffer.alloc(0))
    ]));
    if (!fs.existsSync(file+".import")) {
      const settings=fs.readFileSync("tools/paint_imports.gd","utf8").split('"""')[1];
      fs.writeFileSync(file+".import",settings.replace("%s","res://"+file));
    }
  }
  console.log("painted camera", cam.id);
});
