// End-to-end check of the editor in headless Chromium (D-058), on a scratch
// copy of the rooms (the real files are never touched):
//   node tests/e2e.mjs [outDir]
// Starts the server on the copy, opens the map and a room, exports the
// backdrops, and compares the browser's depth images with Blender's (the
// committed ones): the parity check. Saves screenshots to outDir.
import { spawn } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { chromium } from "playwright";
import { PNG } from "./png.mjs";

const here = path.dirname(fileURLToPath(import.meta.url));
const EDITOR = path.resolve(here, "..");
const ROOT = path.resolve(EDITOR, "..");
const OUT = path.resolve(process.argv[2] ?? path.join(os.tmpdir(), "gr-editor-e2e"));
const sketchOnly = process.argv.includes("--sketch-only");
const PORT = sketchOnly ? 8093 : 8091;
fs.mkdirSync(OUT, { recursive: true });

const data = fs.mkdtempSync(path.join(os.tmpdir(), "gr-data-"));
for (const d of ["assets/rooms", "assets/models/items", "assets/models/characters/kunoichi", "assets/models/anims", "assets/scenes", "assets/sfx/beeps", "assets/models/props", "assets/textures/fx"]) {
  if (fs.existsSync(path.join(ROOT, d))) fs.cpSync(path.join(ROOT, d), path.join(data, d), { recursive: true });   // (props: models uploaded in the editor, D-194)
}
// Pointer locations, light names and camera angles in the interaction tests
// depend on a fixed layout. Use the actual project room for depth parity below.
const officePath = path.join(data, "assets/rooms/lz_office/spec.json");
const liveOffice = fs.readFileSync(officePath);
fs.copyFileSync(path.join(here, "fixtures/office.json"), officePath);
// The director edits the rooms in the editor: the checks start from the copy with what they assume (no camera locks, default reflections).
for (const [room, f] of [["lz_office", (q) => q.cameras.forEach((c) => delete c.locked)], ["lz_hall", (q) => delete q.reflect],
  ["lz_tank_room", (q) => q.meshes.forEach((m) => m.id === "armor_case" && (m.pos[1] = 0.9))]]) {   // (the case floats, to be dropped: D-266)
  const file = path.join(data, "assets/rooms", room, "spec.json");
  const q = JSON.parse(fs.readFileSync(file, "utf8"));
  f(q);
  fs.writeFileSync(file, JSON.stringify(q, null, 2));
}
fs.copyFileSync(path.join(ROOT, "assets/library.json"), path.join(data, "assets/library.json"));

const server = spawn(process.execPath, ["--import", "tsx", "server/src/index.ts"], {
  cwd: EDITOR, env: { ...process.env, DATA_ROOT: data, PORT: String(PORT) }, stdio: ["ignore", "pipe", "pipe"],
});
await new Promise((ok) => server.stdout.on("data", (d) => String(d).includes("editor on") && ok()));

let failed = 0;
const errorsSeen = [];
const check = (ok, what) => {
  console.log(`${ok ? "ok  " : "FAIL"} ${what}`);
  if (!ok) failed++;
};

const browser = await chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
try {
  const page = await browser.newPage({ viewport: { width: 1600, height: 900 } });
  const errors = errorsSeen;
  page.on("pageerror", (e) => errors.push(String(e)));
  page.on("console", (m) => m.type() === "error" && !m.text().includes("Failed to load resource") && errors.push(m.text()));
  // (the scratch copy isn't a git checkout: its sync status fails, as it should)
  page.on("response", (r) => r.status() >= 400 && !r.url().includes("git/status") && errors.push(`${r.status()} ${r.request().method()} ${r.url()}`));

  await page.goto(`http://localhost:${PORT}/#room=lt_subway`);
  await page.getByRole("button", { name: "Camera", exact: true }).click();
  await page.getByRole("slider", {name:"Picture over the view"}).fill("0.5");
  await page.waitForTimeout(600);
  await page.screenshot({path:path.join(OUT,"station-overlay.png")});
  // Test painted depth before the sketch tests modify the station.
  await page.getByRole("button", {name: /^Backdrops:/}).click();
  await page.getByRole("button", {name: /Export greybox/}).click();
  await page.getByText(/Exported \d+ images/).waitFor({timeout: 180000});
  for (const [cam,x0,y0,x1,y1] of [["a",380,310,1915,955],["b",270,530,1915,1070]]) {
    const read = root => PNG.read(fs.readFileSync(path.join(root,"assets/rooms/lt_subway",`cam_${cam}_depth.png`)));
    const ref = read(ROOT), actual = read(data);
    const depth = (im,x,y) => {
      const k=(y*im.width+x)*im.channels;
      return (im.data[k]*65536+im.data[k+1]*256+im.data[k+2])*64/16777215;
    };
    let misses = 0;
    for(let y=y0;y<y1;y++) for(let x=x0;x<x1;x++)
      if(Math.abs(depth(ref,x,y)-depth(actual,x,y)) > .05) misses++;
    check(misses < (x1-x0)*(y1-y0)*.001, "subway gate depth "+cam+" mismatched pixels "+misses);
  }
  await page.reload();
  const workspace = name => page.getByRole("button",{name,exact:true});
  await workspace("Architecture").click();
  await page.getByText("Room outline",{exact:true}).waitFor();
  await workspace("Modelling").click();
  await workspace("Floor sketch").click();
  const sketch=page.locator("svg.cursor-crosshair").first();
  for(const [x,y] of [[85,95],[120,95],[120,125],[85,125]])await sketch.click({position:{x,y}});
  await workspace("Extrude").click();
  await page.getByText("Construction history",{exact:true}).waitFor();
  await page.keyboard.press("Control+s");
  const subwaySpec=()=>JSON.parse(fs.readFileSync(path.join(data,"assets/rooms/lt_subway/spec.json"),"utf8"));
  for(let n=0;n<50&&!subwaySpec().architecture.steps.some(s=>s.id.startsWith("sketch_"));n++)await page.waitForTimeout(100);
  check(subwaySpec().architecture.steps.some(s=>s.id.startsWith("sketch_")),"subway sketch persisted");
  await page.reload();
  await workspace("Modelling").click();
  await page.screenshot({path:path.join(OUT,"modelling.png")});
  await workspace("Create sketch").click();
  await page.mouse.click(713,614);
  await workspace("Rectangle").click();
  await page.mouse.move(691,590);
  await page.mouse.down();
  await page.mouse.move(745,660,{steps:6});
  await page.mouse.up();
  await page.getByLabel("Width",{exact:true}).fill("1.2");
  await page.keyboard.press("Enter");
  await workspace("Extrude").click();
  await page.getByLabel("Distance",{exact:true}).fill("0.8");
  await page.keyboard.press("Enter");
  await page.screenshot({path:path.join(OUT,"extrusion.png")});
  await workspace("Apply extrusion").click();
  await page.keyboard.press("Control+s");
  await page.getByText("✓ saved",{exact:true}).waitFor();
  check(subwaySpec().architecture.steps.at(-1).depth===.8,"viewport extrusion persists");
  await workspace("Create sketch").click();
  await page.mouse.click(705,588);
  await workspace("Polygon").click();
  for(const [x,y] of [[691,570],[730,587],[706,600]])await page.mouse.click(x,y);
  await workspace("Close polygon").click();
  const dragSketch=async (locator,dx,dy)=>{
    const b=await locator.boundingBox();
    const x=b.x+b.width/2,y=b.y+b.height/2;
    await page.mouse.move(x,y);
    await page.mouse.down();
    await page.mouse.move(x+dx,y+dy,{steps:5});
    await page.mouse.up();
  };
  const draft=page.getByLabel("Sketch viewport");
  const shape=()=>draft.locator("polygon").last().getAttribute("points");
  const beforeVertex=await shape();
  await dragSketch(draft.locator("circle").first(),-5,0);
  check(await shape()!==beforeVertex,"drag a sketch vertex");
  const beforeEdge=await shape();
  await dragSketch(draft.locator("line").first(),1,-5);
  check(await shape()!==beforeEdge,"drag a profile edge");
  await workspace("Extrude").click();
  await dragSketch(page.getByLabel("Pull extrusion").locator("circle"),0,-24);
  check(Number(await page.getByLabel("Distance",{exact:true}).inputValue())>.5,"pull along the normal");
  await page.getByLabel("Operation",{exact:true}).selectOption("Join",{timeout:3000});
  await page.screenshot({path:path.join(OUT,"face.png")});
  await workspace("Apply extrusion").click();
  await page.keyboard.press("Control+s");
  await page.getByText("✓ saved",{exact:true}).waitFor();
  check(subwaySpec().architecture.steps.at(-1).join===subwaySpec().architecture.steps.at(-2).id,"joined polygon references its selected solid");
  await workspace("Gameplay").click();
  await page.getByText("Spatial triggers",{exact:true}).waitFor();
  if (!sketchOnly) {
  await page.goto(`http://localhost:${PORT}/`);
  await page.getByText("Links", { exact: true }).waitFor();
  const officeLink = page.locator("svg g.cursor-move polygon").filter({ hasText: "to_office → lz_office" }).first();
  await officeLink.waitFor({ state: "visible" });
  await page.screenshot({ path: path.join(OUT, "map.png") });
  check(await officeLink.isVisible(), "the map shows the hall-office link");

  // Training is isolated from room saves. Verify a round trip and A/B recall.
  await page.getByRole("button", { name: "Combat", exact: true }).click();
  await page.getByText("In sync", { exact: true }).waitFor();
  await page.getByRole("button", { name: "3", exact: true }).click();
  await page.getByRole("button", { name: "Previous timing", exact: true }).click();
  check(await page.locator("#punch1_stop").inputValue() === "4", "previous timing restores the original jab pause");
  await page.getByRole("button", { name: "Current timing", exact: true }).click();
  check(await page.locator("#punch1_stop").inputValue() === "8", "current timing restores the heavier jab");
  await page.getByRole("button", { name: "Running kick", exact: true }).click();
  check(await page.locator("#runup").inputValue() === "24" && await page.locator("#kick_range").inputValue() === "4", "running kick exposes the shorter run-up and extended range");
  await page.getByRole("button", { name: "Kick 2", exact: true }).click();
  await page.locator("#kick2_start").press("ArrowRight");
  await page.getByText("Save A", { exact: true }).click();
  await page.getByText("Reset defaults", { exact: true }).click();
  await page.getByText("Load A", { exact: true }).click();
  await page.getByText("Apply to training", { exact: true }).click();
  await page.getByText(/Applied. Press F10/).waitFor();
  const tuning = JSON.parse(fs.readFileSync(path.join(data, "assets/training/combat.json"), "utf8"));
  check(!fs.existsSync(path.join(data, "temp", "combat.json")), "training needs no local temp preset");
  check(tuning.enemies === 3 && tuning.kick2_start === 17, "training preset survives reset and applies to the checkout");
  await page.reload();
  await page.getByText("In sync", { exact: true }).waitFor();
  check(await page.getByRole("button", { name: "3", exact: true }).getAttribute("aria-pressed") === "true", "training persists across reload");
  await page.screenshot({ path: path.join(OUT, "combat.png") });
  await page.getByRole("button", { name: "Map", exact: true }).click();
  await page.getByText("Links", { exact: true }).waitFor();

  // Reshape a room on the map (D-060): type a width, drag a wall, undo both.
  await page.locator("svg g", { has: page.locator("text", { hasText: /^lz_office$/ }) }).locator("polygon").first().click();
  await page.getByText("48.0 m²").waitFor();
  await page.getByRole("spinbutton", { name: "w" }).click();
  await page.keyboard.press("Control+A");
  await page.keyboard.type("10");
  await page.keyboard.press("Enter");
  check(await page.getByText("60.0 m²").isVisible(), "typing a width stretches the room (8 x 6 m to 10 x 6 m)");
  const wall = await page.locator('[data-wall="1"]').boundingBox();
  await page.mouse.move(wall.x + wall.width / 2, wall.y + wall.height / 2);
  await page.mouse.down();
  await page.mouse.move(wall.x + wall.width / 2 + 40, wall.y + wall.height / 2, { steps: 5 });
  await page.mouse.up();
  const after = await page.getByText(/m² ·/).textContent();
  check(!after.startsWith("60.0"), `dragging a wall resizes the room (${after})`);
  await page.screenshot({ path: path.join(OUT, "map_reshape.png") });
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Undo (Ctrl+Z)").click();
  check(await page.getByText("48.0 m²").isVisible(), "undo restores the room's shape");
  await page.getByTitle(/^Save the map/).click();
  await page.waitForTimeout(300);

  await page.goto(`http://localhost:${PORT}/#room=lz_office`);
  await page.getByRole("button", { name: /^Backdrops:/ }).waitFor();
  await page.waitForTimeout(1500);
  await page.screenshot({ path: path.join(OUT, "room_3d.png") });
  // Particle emitters (D-202): right-click a wall, Add › Particle emitter: it sits on the wall, facing out of it;
  // dragged onto the floor it faces up. Both undone after.
  {
    const emSpec = () => JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_office/spec.json"), "utf8")).emitters ?? [];
    const had = emSpec().length;   // the room may have emitters of its own: the new one comes after them
    await page.mouse.click(820, 255, { button: "right" });
    const cm = page.getByRole("menu", { name: "Context menu" });
    await cm.waitFor();
    await cm.getByRole("menuitem", { name: "Particle emitter" }).click();
    await page.getByTitle("Save (Ctrl+S)").click();
    await page.getByText("✓ saved", { exact: true }).waitFor();
    const onWall = emSpec()[had];
    check(onWall && Math.abs(onWall.normal[1]) < 0.3 && onWall.pos[1] > 0.3 && onWall.preset === "smoke", `an emitter added on a wall faces out of it (${JSON.stringify(onWall)})`);
    await page.waitForTimeout(600);
    await page.screenshot({ path: path.join(OUT, "emitter_wall.png") });
    await page.mouse.move(820, 255);
    await page.mouse.down();
    await page.mouse.move(760, 450, { steps: 6 });
    await page.mouse.move(700, 560, { steps: 6 });
    await page.mouse.up();
    await page.getByTitle("Save (Ctrl+S)").click();
    await page.getByText("✓ saved", { exact: true }).waitFor();
    const onFloor = emSpec()[had];
    check(onFloor && onFloor.normal[1] > 0.99 && Math.abs(onFloor.pos[1]) < 0.02, `dragged onto the floor it faces up (${JSON.stringify(onFloor)})`);
    const offRoom = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_office/room.json"), "utf8"));
    check(JSON.stringify(offRoom.emitters) === JSON.stringify(emSpec()), "the emitters reach the game's room.json");
    await page.screenshot({ path: path.join(OUT, "emitter_floor.png") });
    await page.getByTitle("Undo (Ctrl+Z)").click();
    await page.getByTitle("Undo (Ctrl+Z)").click();
    await page.getByTitle("Save (Ctrl+S)").click();
    await page.getByText("✓ saved", { exact: true }).waitFor();
    await page.keyboard.press("Escape");
  }

  // The view cube (D-190): a click on its middle looks at that face; a drag orbits; the house goes back.
  const cube = page.getByLabel("View cube");
  const cb = await cube.boundingBox();
  const turn = async () => (await cube.getAttribute("data-turn")) ?? "";
  const t0 = await turn();
  await page.mouse.move(cb.x + cb.width / 2, cb.y + cb.height / 2);
  await page.mouse.down();
  await page.mouse.move(cb.x + cb.width / 2 + 40, cb.y + cb.height / 2 + 10, { steps: 5 });
  await page.mouse.up();
  await page.waitForTimeout(200);
  const t1 = await turn();
  check(t0 !== "" && t1 !== t0, `dragging the view cube orbits the view (${t0} → ${t1})`);
  await page.screenshot({ path: path.join(OUT, "view_cube_drag.png") });
  await page.mouse.click(cb.x + cb.width / 2, cb.y + cb.height / 2);   // the middle of the face in front
  await page.waitForTimeout(600);
  const t2 = await turn();
  check(t2.split(",").every((v) => Math.abs(Number(v)) % 45 <= 1 || Math.abs(Number(v)) % 45 >= 44), `a click on the cube looks square-on at that face or edge (${t2})`);
  await page.screenshot({ path: path.join(OUT, "view_cube_face.png") });
  await page.getByRole("button", { name: "Home view" }).click();
  await page.waitForTimeout(600);
  check(await turn() === t0, `the house brings the first view back (${await turn()})`);

  // Several selected (D-191): Shift or Ctrl adds to the selection; Duplicate and Delete take them all; props join into one.
  const officeProps = () => JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_office/spec.json"), "utf8")).props;
  const p0 = officeProps().length;
  await page.getByRole("button", { name: "couch", exact: true }).click();
  await page.getByRole("button", { name: "neon_sign", exact: true }).click({ modifiers: ["Shift"] });
  await page.getByRole("button", { name: "light 1", exact: true }).click({ modifiers: ["Control"] });
  const several = page.getByLabel("Several selected");
  check((await several.textContent()).includes("3 selected"), "Shift and Ctrl clicks select three things");
  check(await several.getByRole("button", { name: /Join into one prop/ }).count() === 0, "with a light among them there's no Join");
  await page.getByRole("button", { name: "light 1", exact: true }).click({ modifiers: ["Control"] });
  check((await several.textContent()).includes("2 selected"), "a Ctrl click on a selected thing takes it out");
  await page.waitForTimeout(300);
  await page.screenshot({ path: path.join(OUT, "multi_select.png") });
  await page.keyboard.press("Control+d");
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  check(officeProps().length === p0 + 2, "Ctrl+D duplicates both");
  await page.keyboard.press("Delete");
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  check(officeProps().length === p0, "Delete deletes both copies");
  await page.getByRole("button", { name: "couch", exact: true }).click();
  await page.getByRole("button", { name: "neon_sign", exact: true }).click({ modifiers: ["Shift"] });
  await several.getByRole("button", { name: /Join into one prop/ }).click();
  await page.getByText(/Joined prop · 2 parts/).waitFor();
  await page.getByTitle("Undo (Ctrl+Z)").click();
  check(await page.getByRole("button", { name: "neon_sign", exact: true }).isVisible(), "the two props join into one, and undo gives them back");
  await page.getByRole("button", { name: "Top", exact: true }).click();
  await page.waitForTimeout(500);
  await page.screenshot({ path: path.join(OUT, "room_top.png") });

  // Right click (D-193), in the Top view (office: its middle at about (768, 478), 76.4 px a metre).
  const px = (x, z) => [768 + x * 76.4, 478 + z * 76.4];
  const officeSpecNow = () => JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_office/spec.json"), "utf8"));
  await page.keyboard.press("Escape");
  const menu = page.getByRole("menu", { name: "Context menu" });
  await page.mouse.click(...px(-1, 0.5), { button: "right" });
  await menu.waitFor();
  check(await menu.getByText("Add here", { exact: true }).isVisible() && await menu.getByRole("menuitem", { name: "Duplicate" }).count() === 0,
    "with nothing selected a right click on the floor offers to add there");
  await page.screenshot({ path: path.join(OUT, "context_add.png") });
  const nl = (officeSpecNow().lights ?? []).length;
  await menu.getByRole("menuitem", { name: "Light", exact: true }).click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  const newLight = officeSpecNow().lights.at(-1);
  check(officeSpecNow().lights.length === nl + 1 && Math.abs(newLight.pos[0] + 1) < 0.2 && Math.abs(newLight.pos[2] - 0.5) < 0.2,
    `the light goes where the click was (${newLight.pos})`);
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.keyboard.press("Escape");
  await page.mouse.click(...px(0, -1.55), { button: "right" });   // the desk
  await menu.waitFor();
  await page.screenshot({ path: path.join(OUT, "context_prop.png") });
  await menu.getByRole("menuitem", { name: "Duplicate" }).waitFor({ timeout: 3000 }).catch(() => {});
  check(await menu.getByRole("menuitem", { name: "Duplicate" }).isVisible() && await menu.getByRole("menuitem", { name: "Shape" }).isVisible(),
    "a right click on a prop selects it and offers Duplicate, Delete and its own actions");
  await page.keyboard.press("Escape");
  await page.getByRole("button", { name: "couch", exact: true }).click();
  await page.getByRole("button", { name: "neon_sign", exact: true }).click({ modifiers: ["Shift"] });
  await page.mouse.click(...px(-2.8, 1.6), { button: "right" });
  await menu.waitFor();
  check(await menu.getByText("2 selected").isVisible(), "a right click on one of several keeps them all");
  await menu.getByRole("menuitem", { name: "Align" }).hover();
  await page.screenshot({ path: path.join(OUT, "context_align.png") });
  const subBox = await page.getByRole("menu", { name: "Align" }).boundingBox();
  const mainBox = await menu.boundingBox();
  check(!!subBox && subBox.x >= mainBox.x + mainBox.width - 6 && subBox.width > 100 && subBox.y + subBox.height <= 900,
    `the Align submenu opens beside the menu, wholly on screen (${JSON.stringify(subBox)})`);
  await page.getByRole("menuitem", { name: "Left sides" }).click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  const al = Object.fromEntries(officeSpecNow().props.map((q) => [q.name, q]));
  check(Math.abs((al.neon_sign.pos[0] - al.neon_sign.size[0] / 2) - (al.couch.pos[0] - al.couch.size[0] / 2)) < 1e-6,
    `Align › Left sides lines their left sides up (neon sign at x ${al.neon_sign.pos[0]})`);
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  await page.keyboard.press("Escape");

  // Visibility switches (D-064): hiding props takes them out of the view.
  const shot = async () => (await page.locator("canvas").first().screenshot()).length;
  const withProps = await shot();
  await page.getByRole("button", { name: "props (shapes, joined props, models)" }).click();
  await page.waitForTimeout(300);
  await page.screenshot({ path: path.join(OUT, "room_hidden_props.png") });
  const withoutProps = await shot();
  check(withProps !== withoutProps, "hiding props changes the view");
  await page.getByRole("button", { name: "props (shapes, joined props, models)" }).click();

  // Duplicate from the outliner (D-066): a spawn gets a free name; a door shows side handles.
  await page.getByRole("button", { name: "from_hall", exact: true }).hover();
  await page.getByRole("button", { name: "Duplicate from_hall" }).click();
  check(await page.getByRole("button", { name: "from_hall_2", exact: true }).isVisible(), "duplicating a spawn from the outliner");
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByRole("button", { name: "to_hall → lz_hall", exact: true }).click();
  await page.waitForTimeout(300);
  await page.screenshot({ path: path.join(OUT, "door_sides.png") });
  // Drag the door's right side out with the gizmo (Top view, 1600x900 page): its width grows, its depth doesn't.
  const zoneOf = () => JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_office/spec.json"), "utf8")).doors[0].zone;
  const z0 = zoneOf();
  await page.mouse.click(814, 687);
  await page.waitForTimeout(300);
  await page.screenshot({ path: path.join(OUT, "door_side_selected.png") });
  await page.mouse.move(814 + 60, 687);
  await page.mouse.down();
  await page.mouse.move(814 + 100, 687, { steps: 8 });
  await page.mouse.up();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  const z1 = zoneOf();
  const span = (z, k) => Math.max(...z.map((p) => p[k])) - Math.min(...z.map((p) => p[k]));
  check(span(z1, 0) > span(z0, 0) + 0.1 && Math.abs(span(z1, 1) - span(z0, 1)) < 1e-6, `dragging a door's side widens it (${span(z0, 0).toFixed(2)} → ${span(z1, 0).toFixed(2)} m)`);
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  // The side bar itself is dragged straight off (D-183): no selecting it first, no gizmo arrow.
  await page.getByRole("button", { name: "to_hall → lz_hall", exact: true }).click();
  await page.waitForTimeout(300);
  await page.mouse.move(814, 687);
  await page.mouse.down();
  await page.mouse.move(814 + 40, 687, { steps: 8 });
  await page.screenshot({ path: path.join(OUT, "door_side_dragged.png") });
  await page.mouse.up();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  const z2 = zoneOf();
  check(span(z2, 0) > span(z0, 0) + 0.1 && Math.abs(span(z2, 1) - span(z0, 1)) < 1e-6, `dragging a door's side bar itself widens it (${span(z0, 0).toFixed(2)} → ${span(z2, 0).toFixed(2)} m)`);
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();

  // Locked scenery (D-068): it stays put; its duplicate is free and moves with the gizmo.
  const officeSpec = () => JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_office/spec.json"), "utf8"));
  await page.getByRole("button", { name: "Lock all props" }).click();
  await page.getByRole("button", { name: "shelf", exact: true }).click();
  check(await page.getByText("Locked: it's painted into a backdrop").isVisible(), "a locked prop says so");
  await page.keyboard.press("Delete");
  check(await page.getByRole("button", { name: "shelf", exact: true }).isVisible(), "a locked prop can't be deleted");
  await page.getByRole("button", { name: "Duplicate", exact: true }).click();
  await page.waitForTimeout(300);
  await page.screenshot({ path: path.join(OUT, "locked_copy.png") });
  // The copy is on the shelf (D-189), at x 3.65, z 0: in the 1600x900 Top view that is about (1047, 478). Drag its red (x) arrow left.
  await page.mouse.move(1047 + 50, 478);
  await page.mouse.down();
  await page.mouse.move(1047 - 150, 478, { steps: 10 });
  await page.mouse.up();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  const sp = officeSpec();
  const copy = sp.props.find((q) => q.name === "shelf_2");
  const orig = sp.props.find((q) => q.name === "shelf");
  check(orig.locked === true && copy && !copy.locked && copy.pos[0] < 3.2 && orig.pos[0] === 3.65,
    `the shelf stays locked where it is; its copy is unlocked and moved (x ${copy && copy.pos[0]})`);
  for (let k = 0; k < 3; k++) await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  check(!officeSpec().props.some((q) => q.locked || q.name === "shelf_2"), "undo takes the lock and the copy back");

  // A wall's bar is always there (D-186): dragged with nothing selected, it moves the wall and the room grows. The Size field sets it too.
  await page.keyboard.press("Escape");
  await page.mouse.click(300, 800);   // (empty space: nothing selected)
  const widthOf = () => { const f = officeSpec().floor; return Math.max(...f.map((q) => q[0])) - Math.min(...f.map((q) => q[0])); };
  const w0 = widthOf();
  await page.mouse.move(1076, 465);
  await page.mouse.down();
  await page.mouse.move(1076 + 60, 465, { steps: 8 });
  await page.screenshot({ path: path.join(OUT, "wall_dragging.png") });
  await page.mouse.up();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  check(widthOf() > w0 + 0.3, `dragging a wall's bar with nothing selected widens the room (${w0.toFixed(2)} → ${widthOf().toFixed(2)} m)`);
  check(await page.getByText("Size (stretches the floor)").isVisible(), "the floor's panel has the room's size");
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  check(Math.abs(widthOf() - w0) < 1e-6, "undo puts the wall back");
  // With Alt held (D-187) the far wall moves as much the other way: twice the growth, the middle stays.
  const midOf = () => { const f = officeSpec().floor; return (Math.max(...f.map((q) => q[0])) + Math.min(...f.map((q) => q[0]))) / 2; };
  const m0 = midOf();
  await page.mouse.click(300, 800);
  await page.keyboard.down("Alt");
  await page.mouse.move(1076, 465);
  await page.mouse.down();
  await page.mouse.move(1076 + 60, 465, { steps: 8 });
  await page.screenshot({ path: path.join(OUT, "wall_dragging_alt.png") });
  await page.mouse.up();
  await page.keyboard.up("Alt");
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  check(widthOf() > w0 + 1.0 && Math.abs(midOf() - m0) < 1e-6, `with Alt, both walls move out from the middle (${w0.toFixed(2)} → ${widthOf().toFixed(2)} m)`);
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  // In the 3D view a selected camera shows its own view, small, in the corner (D-185).
  await page.getByRole("button", { name: "3D", exact: true }).click();
  await page.getByText("camera a", { exact: true }).click();
  await page.waitForTimeout(400);
  check(await page.getByLabel("Camera view").isVisible(), "a selected camera shows its view in the 3D view's corner");
  await page.screenshot({ path: path.join(OUT, "camera_pip.png") });
  await page.getByRole("button", { name: "Top", exact: true }).click();
  check(!(await page.getByLabel("Camera view").isVisible()), "and not in the top view");
  // A camera's marker follows its body while the gizmo drags it (D-184): the shot is looked at by hand.
  await page.getByText("camera a", { exact: true }).click();
  await page.waitForTimeout(300);
  await page.screenshot({ path: path.join(OUT, "camera_before_drag.png") });
  await page.mouse.move(500 + 50, 271);
  await page.mouse.down();
  await page.mouse.move(500 + 250, 271, { steps: 10 });
  await page.screenshot({ path: path.join(OUT, "camera_dragging.png") });
  await page.mouse.move(500 + 50, 271, { steps: 10 });
  await page.mouse.up();   // (back where it began: nothing to undo)
  // Cameras and lights lock too (D-077).
  await page.getByRole("button", { name: "Lock all cameras" }).click();
  await page.getByRole("button", { name: "Lock light 1" }).click({ force: true });
  await page.getByText("camera a", { exact: true }).click();
  check(await page.getByText("Locked: its backdrop is painted").isVisible() && !(await page.getByRole("button", { name: "Delete", exact: true }).isVisible()), "a locked camera says so and can't be deleted");
  check(await page.getByText("Harsh cut: faces 179° away from camera b").isVisible(), "cameras that adjoin and face opposite ways are flagged (D-099)");
  await page.getByText("light 1", { exact: true }).click();
  check(await page.getByText("Locked: the paintings are lit by it").isVisible(), "a locked light says so");
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  const ls = officeSpec();
  check(ls.cameras.every((c) => c.locked) && ls.lights[0].locked && !ls.lights[1]?.locked, "the locks are saved");
  for (let k = 0; k < 2; k++) await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  check(!officeSpec().cameras.some((c) => c.locked) && !officeSpec().lights.some((l) => l.locked), "undo unlocks them");

  // A new camera aims at the middle of its zone (D-069); existing ones don't.
  await page.getByTitle("Add camera").first().click();
  check(await page.getByRole("switch", { name: "Aim at the middle of its zone" }).getAttribute("aria-checked") === "true", "a new camera aims at its zone");
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  const cams = officeSpec().cameras;
  const nc = cams.at(-1);
  const cx = nc.zone.reduce((a, p) => a + p[0], 0) / nc.zone.length, cz = nc.zone.reduce((a, p) => a + p[1], 0) / nc.zone.length;
  check(nc.aim_zone && Math.abs(nc.look[0] - cx) < 1e-3 && Math.abs(nc.look[2] - cz) < 1e-3 && !cams[0].aim_zone, `it looks at its zone's middle; camera a is untouched (${JSON.stringify(nc)})`);
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)

  // Select the shelf, then add a cylinder and save.
  // A slider moves a value live and is one undo step (D-061).
  await page.getByRole("button", { name: "light 1", exact: true }).click();
  const range = page.locator('input[aria-label="Range"]');
  const r0 = await range.inputValue();
  await range.focus();
  await page.keyboard.press("ArrowRight");
  await page.keyboard.press("ArrowRight");
  const r1 = await range.inputValue();
  await page.screenshot({ path: path.join(OUT, "room_light.png") });
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Undo (Ctrl+Z)").click();
  check(Number(r1) === Number(r0) + 1 && (await range.inputValue()) === r0, `a slider changes the light's range (${r0} → ${r1}) and undoes`);

  await page.getByRole("button", { name: "shelf", exact: true }).click();
  await page.waitForTimeout(300);
  check(await page.getByText("nothing selected").count() === 0, "selecting a prop from the list");
  await page.screenshot({ path: path.join(OUT, "room_selected.png") });
  await page.getByRole("button", { name: "Add", exact: true }).click();
  await page.getByRole("menuitem", { name: "Cylinder" }).click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  const room = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_office/room.json"), "utf8"));
  check(room.obstacles.at(-1).length === 12, "a saved cylinder blocks as a 12-sided footprint");

  // A duplicated door stays in the room (D-059): at most halfway through the wall.
  await page.getByRole("button", { name: "to_hall → lz_hall", exact: true }).click();
  await page.getByTitle("Duplicate (Ctrl+D)").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  const spec2 = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_office/spec.json"), "utf8"));
  const zs = spec2.doors.at(-1).zone.map((p) => p[1]);
  check(spec2.doors.length === 2 && Math.max(...zs) <= 3.1 + 1e-6, `a door can't leave the room (z up to ${Math.max(...zs)})`);
  await page.getByTitle("Undo (Ctrl+Z)").click();

  // Undo the cylinder, save, export the backdrops.
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  fs.writeFileSync(officePath, liveOffice);
  for (const r of ["lz_hall", "lz_office"]) {
    await page.goto(`http://localhost:${PORT}/#room=${r}`);
    await page.getByRole("button", { name: /^Backdrops:/ }).waitFor();
    await page.getByRole("button", { name: /^Backdrops:/ }).click();
    await page.getByRole("dialog", { name: "Backdrops" }).waitFor();
    await page.getByRole("button", { name: /Export greybox/ }).click();
    await page.getByText(/Exported \d+ images/).waitFor({ timeout: 180000 });
    const shown = await page.getByLabel("Exported files").textContent();
    check(shown.includes(path.join(data, "assets", "rooms", r)) && shown.includes("cam_a_depth.png"), `${r}: the export shows its folder and files`);
    await page.getByRole("dialog", { name: "Backdrops" }).screenshot({ path: path.join(OUT, `${r}_backdrops.png`) });
    await page.keyboard.press("Escape");
    check(!(await page.getByRole("dialog", { name: "Backdrops" }).isVisible()), `${r}: Esc closes the backdrops window`);
  }
  await page.getByRole("button", { name: "Camera", exact: true }).click();
  await page.waitForTimeout(1000);
  await page.screenshot({ path: path.join(OUT, "room_camera.png") });
  // Her figure on the spawn, at game scale, in the camera view (D-067); the corner switch hides it.
  const figureBtn = page.getByRole("button", { name: /^the character on the spawn points/ });
  if ((await figureBtn.getAttribute("aria-pressed")) !== "true") await figureBtn.click();
  await page.getByRole("slider", { name: "Picture over the view" }).fill("0");
  await page.waitForTimeout(2500);   // the model and its pose load
  const withFigure = (await page.locator("canvas").first().screenshot({ path: path.join(OUT, "room_camera_figure.png") })).length;
  await figureBtn.click();
  await page.waitForTimeout(400);
  const noFigure = (await page.locator("canvas").first().screenshot()).length;
  check(withFigure !== noFigure, "the player figure shows on the spawn in the camera view, and hides");
  await figureBtn.click();
  // Moving things through the camera (D-092): the arrow keys nudge the selected item across the screen.
  await page.getByRole("button", { name: "keycard", exact: true }).click();
  await page.waitForTimeout(300);
  const at = async () => Promise.all(["x", "y", "z"].map(async (a) => Number(await page.locator("aside").last().getByRole("spinbutton", { name: a }).first().getAttribute("aria-valuenow"))));
  const camBefore = await at();
  await page.keyboard.press("Shift+ArrowRight");
  await page.keyboard.press("PageUp");
  await page.waitForTimeout(300);
  const camAfter = await at();
  const moved = Math.hypot(camAfter[0] - camBefore[0], camAfter[2] - camBefore[2]);
  check(Math.abs(moved - 0.1) < 0.002 && Math.abs(camAfter[1] - camBefore[1] - 0.01) < 0.002, `the arrow keys nudge an item in the camera view (${camBefore} -> ${camAfter})`);
  await page.screenshot({ path: path.join(OUT, "room_camera_move.png") });
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.keyboard.press("Escape");

  // Depth parity with Blender's images (planar depth, metres).
  const far = 64;
  for (const r of ["lz_hall", "lz_office"]) {
    const spec = JSON.parse(fs.readFileSync(path.join(ROOT, "assets/rooms", r, "spec.json"), "utf8"));
    for (const c of spec.cameras) {
      const name = `cam_${c.id}_depth.png`;
      const a = PNG.read(fs.readFileSync(path.join(ROOT, "assets/rooms", r, name)));
      const b = PNG.read(fs.readFileSync(path.join(data, "assets/rooms", r, name)));
      let close = 0;
      let n = 0;
      for (let k = 0; k < a.data.length; k += a.channels) {
        const da = ((a.data[k] * 65536 + a.data[k + 1] * 256 + a.data[k + 2]) / 16777215) * far;
        const db = ((b.data[k / a.channels * b.channels] * 65536 + b.data[k / a.channels * b.channels + 1] * 256 + b.data[k / a.channels * b.channels + 2]) / 16777215) * far;
        n++;
        if (Math.abs(da - db) < 0.01) close++;
      }
      const share = close / n;
      check(share > 0.99, `${r} ${name}: ${(share * 100).toFixed(2)}% of pixels within 1 cm of Blender's`);
      fs.copyFileSync(path.join(data, "assets/rooms", r, `cam_${c.id}.png`), path.join(OUT, `${r}_cam_${c.id}_grey.png`));
    }
    for (const f of fs.readdirSync(path.join(ROOT, "assets/rooms", r)).filter((f) => /_glass\.png$/.test(f))) {
      check(fs.existsSync(path.join(data, "assets/rooms", r, f)), `${r} ${f} exported`);
    }
  }
  // Door sequence (D-075): the office door shows its older paintings in the
  // fitter; dragging the door sets its offset; new uploads are named by its id.
  await page.goto(`http://localhost:${PORT}/#room=lz_office`);
  await page.getByRole("button", { name: /^Backdrops:/ }).waitFor();
  await page.getByText("to_hall → lz_hall", { exact: true }).click();
  const fitter = page.getByLabel("Door fitter");
  await fitter.waitFor();
  await page.waitForTimeout(500);
  const door = page.getByLabel("Door painting in the fitter");
  const off0 = officeSpec().doors[0].look?.offset ?? [0, 0];   // the painted door's own fit, whatever it is
  await door.scrollIntoViewIfNeeded();
  const db = await door.boundingBox();
  const gy = db.y + Math.min(db.height * 0.3, 120);   // a point surely on screen
  await page.mouse.move(db.x + db.width / 2, gy);
  await page.mouse.down();
  await page.mouse.move(db.x + db.width / 2 + 30, gy + 10, { steps: 5 });
  await page.mouse.up();
  await page.getByRole("combobox", { name: "How it opens" }).selectOption("slide_up");
  await page.getByLabel("Open (preview)").fill("0.5");
  await fitter.screenshot({ path: path.join(OUT, "door_fitter.png") });
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  const dl = officeSpec().doors[0].look;
  check(dl?.type === "slide_up" && dl.offset && dl.offset[0] > off0[0] + 20 && dl.offset[1] > off0[1], `dragging the door sets its offset; it slides up (${JSON.stringify(dl)})`);
  const roomJson = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_office/room.json"), "utf8"));
  check(roomJson.doors[0].look?.type === "slide_up", "room.json carries the door's look");
  // D-080: dragging the door's corner sizes it; its hinge stays put.
  await page.getByRole("combobox", { name: "How it opens" }).selectOption("swing");
  await page.getByLabel("Open (preview)").fill("0");
  const hingeAt = async () => { const b = await page.getByLabel("Hinge line").boundingBox(); return b.x + b.width / 2; };
  await page.getByLabel("Door size handle").scrollIntoViewIfNeeded();
  await page.getByLabel("Door fitter").screenshot({ path: path.join(OUT, "door_size_before.png") });
  const h0 = await hingeAt();
  const hb = await page.getByLabel("Door size handle").boundingBox();
  await page.mouse.move(hb.x + hb.width / 2, hb.y + hb.height / 2);
  await page.mouse.down();
  await page.mouse.move(hb.x + hb.width / 2 - 30, hb.y + hb.height / 2 - 50, { steps: 6 });
  await page.mouse.up();
  const h1 = await hingeAt();
  await page.getByLabel("Door fitter").screenshot({ path: path.join(OUT, "door_size_after.png") });
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  const sl = officeSpec().doors[0].look;
  check(sl.scale > 0.5 && sl.scale < 0.95 && Math.abs(h1 - h0) < 1.5 && Math.abs(((sl.offset?.[0] ?? 0) + (sl.hinge ?? 0) * sl.scale) - (dl.offset[0] + (sl.hinge ?? 0))) < 2,
    `dragging the corner shrinks the door (scale ${sl.scale}) and the hinge stays put (${h0.toFixed(1)} → ${h1.toFixed(1)} px)`);
  const oldDoor = fs.readFileSync(path.join(data, "assets/rooms/lz_office/door_to_hall.png"));
  const oldFrame = fs.readFileSync(path.join(data, "assets/rooms/lz_office/door_to_hall_frame.png"));
  await page.getByLabel("Frame painting").setInputFiles({ name: "frame.png", mimeType: "image/png", buffer: oldFrame });
  await page.getByText("Frame painting saved as door_to_hall_frame.png").waitFor();
  await page.getByLabel("Door painting", { exact: true }).setInputFiles({ name: "door.png", mimeType: "image/png", buffer: oldDoor });
  await page.getByText("Door painting saved as door_to_hall.png").waitFor();
  check(fs.existsSync(path.join(data, "assets/rooms/lz_office/door_to_hall.png.import")), `door paintings are saved by the door's id, with Godot import settings (${fs.readdirSync(path.join(data, "assets/rooms/lz_office")).filter((f) => f.startsWith("door")).join(", ")})`);

  // A JPG painting (D-073) is saved as a 1920x1080 PNG.
  await page.goto(`http://localhost:${PORT}/#room=lz_office`);
  await page.getByRole("button", { name: /^Backdrops:/ }).waitFor();
  const jpg = await page.evaluate(() => {
    const c = document.createElement("canvas");
    c.width = 1280;
    c.height = 720;
    const g = c.getContext("2d");
    g.fillStyle = "#884422";
    g.fillRect(0, 0, 1280, 720);
    return c.toDataURL("image/jpeg", 0.9).split(",")[1];
  });
  await page.locator('input[type="file"][accept*=".jpg"]').setInputFiles({ name: "paint.jpg", mimeType: "image/jpeg", buffer: Buffer.from(jpg, "base64") });
  await page.getByText(/Painting for camera a uploaded\. Converted from JPG/).waitFor();
  const painted = PNG.read(fs.readFileSync(path.join(data, "assets/rooms/lz_office/cam_a_paint.png")));
  check(painted.width === 1920 && painted.height === 1080, `a JPG painting is saved as a ${painted.width}x${painted.height} PNG`);
  const big = await page.evaluate(() => {
    const c = document.createElement("canvas");
    c.width = 3840;
    c.height = 2160;
    c.getContext("2d").fillRect(0, 0, 10, 10);
    return c.toDataURL("image/png").split(",")[1];
  });
  await page.locator('input[type="file"][accept*=".jpg"]').setInputFiles({ name: "big.png", mimeType: "image/png", buffer: Buffer.from(big, "base64") });
  await page.getByText(/Scaled from 3840×2160 to 2560×1440\.$/).waitFor();
  const big2 = PNG.read(fs.readFileSync(path.join(data, "assets/rooms/lz_office/cam_a_paint.png")));
  check(big2.width === 2560 && big2.height === 1440, "a 3840x2160 painting is scaled to 2560x1440, without a stretch warning");

  if (!(await page.getByRole("dialog", { name: "Backdrops" }).isVisible())) await page.getByRole("button", { name: /^Backdrops:/ }).click();
  await page.getByRole("button", { name: "Align painting for camera a" }).click();
  const align = page.getByRole("dialog", { name: "Align painting for camera a" });
  await align.getByLabel("Choose local painting").setInputFiles({ name: "ai.png", mimeType: "image/png", buffer: Buffer.from(big, "base64") });
  await align.getByAltText("Source painting").click();
  await align.getByAltText("Target greybox").click();
  await align.getByRole("button", { name: "Undo" }).click();
  check(await align.getByText("0 pairs").isVisible(), "undo removes the last registration pair");
  await align.getByAltText("Source painting").click();
  await align.getByAltText("Target greybox").click();
  await align.getByRole("button", { name: "Preview" }).click();
  await align.getByRole("button", { name: /Upload aligned painting/ }).click();
  await align.waitFor({ state: "hidden" });
  const aligned = PNG.read(fs.readFileSync(path.join(data, "assets/rooms/lz_office/cam_a_paint.png")));
  check(aligned.width === 2560 && aligned.height === 1440, "AI registration saves a QHD colour plate");
  // A hand-painted glass mask (D-100): saved beside the painting as cam_<id>_glassmask.png, with import settings; it can be removed.
  if (!(await page.getByRole("dialog", { name: "Backdrops" }).isVisible())) await page.getByRole("button", { name: /^Backdrops:/ }).click();
  const [chooser] = await Promise.all([page.waitForEvent("filechooser"), page.getByRole("button", { name: "Upload glass mask for camera a" }).click()]);
  await chooser.setFiles({ name: "mask.png", mimeType: "image/png", buffer: fs.readFileSync(path.join(data, "assets/rooms/lz_office/cam_a_glass.png")) });
  await page.getByText("Glass mask for camera a uploaded.").waitFor();
  const gmask = path.join(data, "assets/rooms/lz_office/cam_a_glassmask.png");
  check(fs.existsSync(gmask) && fs.existsSync(gmask + ".import"), "a glass mask is saved as cam_a_glassmask.png with Godot import settings");
  await page.getByRole("button", { name: "Remove glass mask for camera a" }).click();
  await page.getByText("Glass mask for camera a removed.").waitFor();
  check(!fs.existsSync(gmask) && !fs.existsSync(gmask + ".import"), "and removed again");
  // A reflection mask (D-101) is saved the same way, as cam_<id>_reflect.png.
  const [chooser2] = await Promise.all([page.waitForEvent("filechooser"), page.getByRole("button", { name: "Upload reflection mask for camera a" }).click()]);
  await chooser2.setFiles({ name: "mask.png", mimeType: "image/png", buffer: fs.readFileSync(path.join(data, "assets/rooms/lz_office/cam_a_glass.png")) });
  await page.getByText("Reflection mask for camera a uploaded.").waitFor();
  const rmask = path.join(data, "assets/rooms/lz_office/cam_a_reflect.png");
  check(fs.existsSync(rmask) && fs.existsSync(rmask + ".import"), "a reflection mask is saved as cam_a_reflect.png with Godot import settings");
  // Ctrl+V (D-078): an image pasted with a camera selected is its painting;
  // with a door selected, it fills the frame, then the door.
  const paste = (w, h) => page.evaluate(async ([w, h]) => {
    const c = document.createElement("canvas");
    c.width = w;
    c.height = h;
    c.getContext("2d").fillRect(0, 0, 8, 8);
    const blob = await new Promise((ok) => c.toBlob(ok, "image/png"));
    const dt = new DataTransfer();
    dt.items.add(new File([blob], "image.png", { type: "image/png" }));
    window.dispatchEvent(new ClipboardEvent("paste", { clipboardData: dt, bubbles: true, cancelable: true }));
  }, [w, h]);
  await page.getByText("camera b", { exact: true }).click();
  await paste(2560, 1440);
  await page.getByText("Painting for camera b uploaded.").waitFor();
  const pb = PNG.read(fs.readFileSync(path.join(data, "assets/rooms/lz_office/cam_b_paint.png")));
  check(pb.width === 2560 && pb.height === 1440, "pasting a native 1440p painting preserves its resolution on camera b");
  // Pointing at a camera's Paint button picks which painting a paste replaces (D-094), whatever is selected.
  if (!(await page.getByRole("dialog", { name: "Backdrops" }).isVisible())) await page.getByRole("button", { name: /^Backdrops:/ }).click();
  const paintA = path.join(data, "assets/rooms/lz_office/cam_a_paint.png");
  const aBefore = fs.statSync(paintA).mtimeMs;
  await page.getByRole("button", { name: "Upload painting for camera a" }).hover();
  await paste(1920, 1080);
  await page.getByText("Painting for camera a uploaded.").waitFor();
  check(fs.statSync(paintA).mtimeMs > aBefore, "pasting while pointing at camera a's Paint button replaces camera a's painting, with camera b selected");
  check(await page.getByRole("button", { name: "Unlock camera a" }).count() > 0 && await page.getByRole("button", { name: "Unlock camera b" }).count() > 0, "cameras lock when their paintings are uploaded (D-097)");
  await page.mouse.move(5, 5);
  await page.getByText("to_hall → lz_hall", { exact: true }).click();
  await page.getByLabel("Door fitter").waitFor();
  await page.getByRole("button", { name: "Frame", exact: true }).click();
  await paste(300, 600);
  await page.getByText("Frame painting saved as door_to_hall_frame.png").waitFor();
  check(PNG.read(fs.readFileSync(path.join(data, "assets/rooms/lz_office/door_to_hall_frame.png"))).width === 300, "pasting with a door selected fills its frame");
  // D-079: Photoshop's clipboard flattens onto white; a frame pasted like that
  // gets its white surround and opening back as see-through.
  await page.getByRole("button", { name: "Frame", exact: true }).click();
  await page.evaluate(async () => {
    const c = document.createElement("canvas");
    c.width = 200;
    c.height = 400;
    const g = c.getContext("2d");
    g.fillStyle = "#fff";
    g.fillRect(0, 0, 200, 400);
    g.fillStyle = "#4a4038";
    g.fillRect(20, 20, 160, 380);      // the frame
    g.fillStyle = "#fff";
    g.fillRect(45, 45, 110, 355);      // its opening, white
    g.fillStyle = "#f8f8f8";
    g.fillRect(25, 25, 10, 10);        // a near-white highlight on the frame: stays
    const blob = await new Promise((ok) => c.toBlob(ok, "image/jpeg", 0.95));
    const dt = new DataTransfer();
    dt.items.add(new File([blob], "image.jpg", { type: "image/jpeg" }));
    window.dispatchEvent(new ClipboardEvent("paste", { clipboardData: dt, bubbles: true, cancelable: true }));
  });
  await page.getByText(/white background was made see-through/).waitFor();
  const kf = PNG.read(fs.readFileSync(path.join(data, "assets/rooms/lz_office/door_to_hall_frame.png")));
  const A = (x, y) => kf.data[(y * kf.width + x) * kf.channels + 3];
  check(kf.channels === 4 && A(5, 5) === 0 && A(100, 200) === 0 && A(30, 100) === 255 && A(29, 29) === 255,
    `a frame pasted on white gets its surround and opening back as see-through (corner ${A(5, 5)}, opening ${A(100, 200)}, frame ${A(30, 100)}, highlight ${A(29, 29)})`);

  // Auto-save (D-062): leaving a room saves it; with auto-save off, it asks.
  const props = () => JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_office/spec.json"), "utf8")).props.length;
  await page.goto(`http://localhost:${PORT}/#room=lz_office`);
  await page.getByRole("button", { name: /^Backdrops:/ }).waitFor();
  const n0 = props();
  await page.getByTitle("Add box").first().click();
  const nav = page.getByRole("navigation", { name: "Editor views" });
  let releaseSave;
  const gate = new Promise(resolve => { releaseSave = resolve; });
  let writes = 0;
  const slowSave = async route => {
    if (route.request().method() === "PUT") { writes++; await gate; }
    await route.continue();
  };
  await page.route("**/api/rooms/lz_office", slowSave);
  await nav.getByRole("button", { name: "Library" }).click({position:{x:16,y:18}});
  await page.getByText("Saving…", { exact:true }).first().waitFor();
  await nav.getByRole("button", { name: "Combat" }).click();
  await nav.getByRole("button", { name: "Map" }).click({position:{x:12,y:3}});
  releaseSave();
  await page.getByText("Links", { exact: true }).waitFor();
  await page.unroute("**/api/rooms/lz_office", slowSave);
  check(writes === 1, "navigation during auto-save follows the last click and saves just once");
  await page.getByText("Links", { exact: true }).waitFor();
  check(props() === n0 + 1, "going to the map saves the room");
  await page.getByRole("switch", { name: "Auto-save" }).click();
  await page.locator("svg g", { has: page.locator("text", { hasText: /^lz_office$/ }) }).locator("polygon").first().dblclick();
  await page.getByRole("button", { name: /^Backdrops:/ }).waitFor();
  await page.getByRole("button", { name: /^box\d+$/ }).last().click();
  await page.keyboard.press("Delete");
  await page.getByRole("button", { name: "Map", exact: true }).click();
  await page.getByRole("dialog", { name: "Unsaved changes" }).waitFor();
  await page.screenshot({ path: path.join(OUT, "unsaved_prompt.png") });
  await page.getByRole("button", { name: "Discard" }).click();
  await page.getByText("Links", { exact: true }).waitFor();
  check(props() === n0 + 1, "with auto-save off, Discard leaves the file as it was");
  await page.getByRole("switch", { name: "Auto-save" }).click();   // back on for next time
  await page.getByRole("combobox", { name: "Room" }).selectOption("lz_hall");
  await page.getByRole("button", { name: /^Backdrops:/ }).waitFor();
  check(page.url().endsWith("#room=lz_hall"), "the header's room picker opens a room");
  await page.screenshot({ path: path.join(OUT, "room_picker.png"), clip: { x: 0, y: 0, width: 700, height: 80 } });

  // Shapes and joined props (D-188): the toolbar's shape menu adds a cone and a sphere; the sphere joins the cone in.
  const hallProps = () => JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_hall/spec.json"), "utf8")).props;
  const hp0 = hallProps().length;
  for (const shape of ["Cone", "Sphere"]) {
    await page.getByRole("button", { name: "Add", exact: true }).click();
    await page.getByRole("menuitem", { name: shape }).click();
  }
  await page.getByRole("button", { name: "Add", exact: true }).click();
  await page.screenshot({ path: path.join(OUT, "shape_menu.png"), clip: { x: 0, y: 0, width: 700, height: 260 } });
  await page.keyboard.press("Escape");
  check(await page.getByRole("menu").count() === 0, "Escape closes the shape menu");
  const joinBox = page.getByRole("combobox", { name: "Join with…" });
  const coneOpt = await joinBox.locator("option", { hasText: /^cone/ }).first().getAttribute("value");
  await joinBox.selectOption(coneOpt);
  await page.getByText(/Joined prop · 2 parts/).waitFor();
  await page.screenshot({ path: path.join(OUT, "joined_prop.png") });
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  const joined = hallProps().at(-1);
  check(hallProps().length === hp0 + 1 && joined.parts?.length === 2 && joined.parts.some((q) => q.shape === "cone") && joined.parts.some((q) => q.shape === "sphere"),
    `the sphere and the cone are one prop of 2 parts (${JSON.stringify(joined)})`);
  await page.getByRole("button", { name: /Split into separate props/ }).click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  check(hallProps().length === hp0 + 2, "Split gives two props back");
  for (let k = 0; k < 2; k++) {
    await page.getByRole("button", { name: /^sphere\d+(_\d+)?$/ }).last().click();
    await page.keyboard.press("Delete");
  }
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  check(hallProps().length === hp0, "and they can be deleted again");

  // A new door in the L-shaped hall (whose centroid is off the floor) starts as a 1 m square on the floor (D-063).
  await page.getByTitle("Add door").first().click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  const hall = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_hall/spec.json"), "utf8"));
  const z = hall.doors.at(-1).zone;
  const w = Math.max(...z.map((p) => p[0])) - Math.min(...z.map((p) => p[0]));
  const d = Math.max(...z.map((p) => p[1])) - Math.min(...z.map((p) => p[1]));
  const onFloor = z.every(([x, y]) => { let c = false; const f = hall.floor;
    for (let i = 0, j = f.length - 1; i < f.length; j = i++) if ((f[i][1] > y) !== (f[j][1] > y) && x < ((f[j][0] - f[i][0]) * (y - f[i][1])) / (f[j][1] - f[i][1]) + f[i][0]) c = !c;
    return c; });
  check(z.length === 4 && Math.abs(w - 1) < 1e-6 && Math.abs(d - 1) < 1e-6 && onFloor, `a new door is a 1 m square on the floor (${JSON.stringify(z)})`);

  // Reflective surfaces (D-104): the room panel has the floor's sliders; a new surface is saved in the spec and gets its own mask upload.
  await page.reload();
  await page.getByRole("button", { name: /^Backdrops:/ }).waitFor();
  await page.getByText("Reflections: floor").waitFor();
  check(await page.getByText("Blur with height").isVisible(), "the room panel has the floor's reflection sliders");
  await page.getByRole("button", { name: "Add reflective surface" }).click();
  await page.getByText("Reflections: surface2").waitFor();
  await page.screenshot({ path: path.join(OUT, "room_reflections.png") });
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  const hall2 = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_hall/spec.json"), "utf8"));
  check(JSON.stringify(hall2.reflect) === JSON.stringify([{ id: "floor" }, { id: "surface2" }]), `a new reflective surface is saved in the spec (${JSON.stringify(hall2.reflect)})`);
  await page.getByRole("button", { name: /^Backdrops:/ }).click();
  check(await page.getByRole("button", { name: "Upload reflection mask (surface2) for camera a" }).isVisible(), "and has its own mask upload per camera");
  await page.screenshot({ path: path.join(OUT, "room_reflect_masks.png") });

  // Rooms as data (D-152): the lab's armor case is a 3D mesh with states, and what happens is events.
  await page.goto(`http://localhost:${PORT}/#room=lz_tank_room`);
  await page.getByRole("button", { name: "armor_case", exact: true }).click();
  const panel = page.locator("aside").last();
  check(await panel.getByText("3D mesh", { exact: true }).isVisible() && await panel.getByText("States", { exact: true }).isVisible() && await panel.getByText("Ready-made").isVisible(), "a 3D mesh has its type, its states and ready-made events");
  check(await panel.locator("[data-event]").count() === 4, `the case shows the four events about it (${await panel.locator("[data-event]").count()})`);
  await page.waitForTimeout(2500);   // the case's model loads
  const canvasShot = async () => (await page.locator("canvas").first().screenshot()).length;
  const placed = await canvasShot();
  if (!(await panel.getByRole("button", { name: "empty", exact: true }).isVisible()))
    await panel.getByText("States", { exact: true }).click();
  await panel.getByRole("button", { name: "empty", exact: true }).click();
  await page.waitForTimeout(600);
  const emptied = await canvasShot();
  await page.screenshot({ path: path.join(OUT, "room_state_emptied.png") });
  check(placed !== emptied, "the view shows the case as it looks in its empty state");
  await panel.getByRole("button", { name: "closed", exact: true }).click();
  // Dropped onto the surface below (D-266): from 0.9 m up, its model's bottom on the floor.
  const dropMesh = panel.getByRole("button", { name: "Drop onto the surface below" });
  if (!(await dropMesh.isVisible())) await panel.getByText("3D mesh", { exact: true }).click();
  await dropMesh.click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  const dropped = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_tank_room/spec.json"), "utf8")).meshes.find((m) => m.id === "armor_case");
  check(Math.abs(dropped.pos[1]) < 0.03, `a floating mesh dropped onto the surface below stands on the floor (${dropped.pos[1]})`);
  // A new event for it, edited: its trigger is filled in, its action is changed to set a variable.
  await panel.getByRole("button", { name: "Add an event for it" }).click();
  const added = panel.locator("[data-event]").last();
  check(await added.getByLabel("Kind", { exact: true }).first().inputValue() === "interact" && await added.getByLabel("Which", { exact: true }).inputValue() === "armor_case", "a new event for the case starts as “Player presses X at” the case");
  await added.getByLabel("Kind", { exact: true }).nth(1).selectOption("set");
  await added.getByLabel("Variable", { exact: true }).fill("case_seen");
  await added.getByLabel("Variable", { exact: true }).blur();
  await added.getByRole("button", { name: "Add a condition" }).click();
  await added.getByLabel("Not", { exact: true }).check();
  await added.getByLabel("Once", { exact: true }).check();
  await page.screenshot({ path: path.join(OUT, "room_events_mesh.png") });
  // A door: locked with a code by one button, then renamed; its events follow the new name.
  await page.getByRole("button", { name: /^door1/ }).first().click();
  await page.waitForTimeout(300);
  check(await panel.locator("[data-event]").count() === 1 && await panel.locator("[data-event]").first().getByText(/I don't know what's out/).isVisible(), "a door shows the event that keeps the player in without the player's armor");
  await panel.getByRole("button", { name: "Lock with code" }).click();
  check(await panel.locator("[data-event]").count() === 3 && (await panel.getByRole("switch", { name: "Starts locked" }).getAttribute("aria-checked")) === "true", "“Lock with code” locks the door and writes its two events");
  await panel.getByRole("textbox", { name: "Id", exact: true }).fill("exit");
  await panel.getByRole("textbox", { name: "Id", exact: true }).blur();
  await page.screenshot({ path: path.join(OUT, "room_events_door.png") });
  // An area, and an enemy spawn that patrols and comes back.
  await page.getByRole("button", { name: "Add area (walking in or out sets off events)" }).first().click();
  check(await panel.getByText("walking into it or out of it sets off its events").isVisible(), "a new area says what it is for");
  await page.getByRole("button", { name: "Add area (walking in or out sets off events)" }).first().click();
  await page.getByRole("button", { name: "Add enemy spawn" }).first().click();
  await panel.getByRole("switch", { name: "Waits at its spot" }).click();
  check(await panel.getByRole("switch", { name: "Patrols its area" }).isVisible(), "an enemy spawn can be given a patrol area");
  await page.screenshot({ path: path.join(OUT, "room_enemy_patrol.png") });
  // Lying in wait (D-197): its new event is “she walks into the area: wake it”, and an
  // event whose trigger changes stays listed while it is edited.
  await panel.getByRole("textbox", { name: "Id", exact: true }).fill("sleeper");
  await panel.getByRole("textbox", { name: "Id", exact: true }).blur();
  await panel.getByRole("switch", { name: "Starts lying down" }).click();
  await panel.getByRole("button", { name: "Add an event for it" }).click();
  const wakeEv = panel.locator("[data-event]").last();
  check(await wakeEv.getByLabel("Kind", { exact: true }).first().inputValue() === "enter_area" && await wakeEv.getByLabel("Kind", { exact: true }).nth(1).inputValue() === "wake",
    "a new event for an enemy lying in wait: she walks into an area, it wakes");
  await wakeEv.getByLabel("Kind", { exact: true }).nth(1).selectOption("message");
  check(await panel.locator("[data-event]").count() >= 1 && await panel.getByText("not about it yet").isVisible(), "an event that no longer names it stays listed while it is edited");
  await wakeEv.getByLabel("Kind", { exact: true }).nth(1).selectOption("wake");
  await wakeEv.getByLabel("Enemy", { exact: true }).selectOption("sleeper").catch(() => {});
  // Several things in one field (D-203): “or another area” in the trigger.
  await wakeEv.getByRole("button", { name: "or another area" }).click();
  check(await wakeEv.getByRole("button", { name: /^Take .* out$/ }).count() === 2 && await wakeEv.getByRole("button", { name: "or another area" }).count() === 0,
    "“or another area” adds the room's other area, each can be taken out, and none is left to add");
  await page.screenshot({ path: path.join(OUT, "event_several.png") });
  // The room's own panel code, changed in the room's panel.
  await page.keyboard.press("Escape");
  await page.getByRole("button", { name: "Floor", exact: true }).click().catch(() => {});
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  const lab = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_tank_room/spec.json"), "utf8"));
  const mine = lab.events.find((e) => e.do.some((a) => a.do === "set" && a.var === "case_seen"));
  check(mine && mine.once === true && mine.if?.[0]?.not === true && mine.when.id === "armor_case", `the new event is saved with its condition and “once” (${JSON.stringify(mine)})`);
  check(lab.doors[0].id === "exit" && lab.doors[0].locked === true && lab.panels.exit_pad === undefined && lab.panels.door1_pad?.code === "0000", `the door is renamed and locked, with its keypad (${JSON.stringify(lab.panels)})`);
  check(lab.events.filter((e) => e.when.id === "exit" || e.do.some((a) => a.door === "exit")).length === 3 && !JSON.stringify(lab.events).includes('"door1"'), "its three events follow its new name");
  check(lab.enemies?.at(-1).down === true && lab.events.some((e) => e.when.on === "enter_area" && JSON.stringify(e.when.area) === '["area1","area2"]' && e.do.some((d) => d.do === "wake" && d.enemy === "sleeper")),
    `the enemy lying in wait and its wake event are saved (${JSON.stringify(lab.enemies?.at(-1))})`);
  check(lab.areas?.length === 2 && lab.areas[0].id === "area1" && lab.enemies?.at(-1).patrol?.length === 4, `the area and the patrol are saved (${JSON.stringify(lab.areas?.[0]?.id)}, ${JSON.stringify(lab.enemies?.at(-1))})`);
  const labRoom = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_tank_room/room.json"), "utf8"));
  check(JSON.stringify(labRoom.events) === JSON.stringify(lab.events) && JSON.stringify(labRoom.meshes) === JSON.stringify(lab.meshes) && labRoom.doors[0].locked === true && JSON.stringify(labRoom.areas) === JSON.stringify(lab.areas), "and all of it reaches the game's room.json");

  // The Library (D-152): types, cinematics, panels and global events, edited and saved.
  await page.getByRole("button", { name: "Library", exact: true }).click();
  await page.getByRole("tab", { name: /^Items/ }).waitFor();
  await page.getByRole("button", { name: "shotgun", exact: true }).click();
  check(await page.getByRole("combobox", { name: "Ammunition" }).inputValue() === "slug" && await page.getByText("Tube capacity").isVisible(), "the shotgun loads slugs");
  await page.getByRole("button", { name: "blodex", exact: true }).click();
  check(await page.getByText("Life it gives back when used").isVisible() && await page.getByRole("combobox", { name: "Type" }).inputValue() === "single_use", "an item type shows its type and that type's numbers");
  await page.getByRole("textbox", { name: "New item type id" }).fill("test_fuse");
  await page.getByRole("button", { name: "Add item type" }).click();
  check(await page.getByText("It does nothing by itself: events ask whether the player has it").isVisible(), "a new item type starts as a key");
  check(await page.getByText("Inventory squares when stored").isVisible(), "keys have an editable belt cost");
  // A .glb from this PC (D-194): uploaded into assets/models/items and set as the new type's model.
  const glbCopy = path.join(OUT, "My Fuse.glb");
  fs.copyFileSync(path.join(ROOT, "assets/models/items/blodex.glb"), glbCopy);
  await page.getByLabel("glb file").setInputFiles(glbCopy);
  await page.getByText(/^Uploaded assets\/models\/items\/my_fuse\.glb/).waitFor();
  check(fs.existsSync(path.join(data, "assets/models/items/my_fuse.glb")) && await page.getByRole("combobox", { name: "3D model" }).inputValue() === "assets/models/items/my_fuse.glb",
    "a .glb uploaded in the Library lands in assets/models/items and becomes the type's model");
  await page.getByRole("button", { name: "keycard", exact: true }).click();
  check(await page.getByText(/Used by room lz_office, room lz_tank_room/).isVisible() && await page.getByRole("button", { name: "Delete item type" }).isDisabled(), "a type the rooms use says where, and can't be deleted");
  await page.getByRole("tab", { name: /^3D meshes/ }).click();
  await page.getByRole("button", { name: "armor_case", exact: true }).click();
  check(await page.getByRole("textbox", { name: /^State/ }).count() === 3 && await page.getByText("Blocks: width").isVisible(), "a mesh type shows its states and the floor it blocks");
  // How it is shown (D-196): a live preview of the window, and its framing.
  const preview = page.getByLabel("In the pickup and examine window preview");
  await preview.scrollIntoViewIfNeeded();
  await page.waitForTimeout(800);
  check(await preview.locator("canvas").count() === 1, "a mesh type shows a preview of its window");
  await page.getByRole("combobox", { name: "A flat thing lying down" }).selectOption("keep");
  await page.getByRole("combobox", { name: "Loose prop impact" }).selectOption("plastic_chair");
  await page.screenshot({ path: path.join(OUT, "library_show.png") });
  await page.getByRole("tab", { name: /^Enemies/ }).click();
  check(await page.getByText("Blows to drop it").isVisible(), "an enemy type shows its numbers");
  await page.getByRole("tab", { name: /^Cinematics/ }).click();
  await page.getByRole("button", { name: "armor_on", exact: true }).click();
  // armor_on is a comic page (D-229): its preview draws the panels, and Play runs it.
  await page.waitForTimeout(800);
  check(await page.getByText(/^Layout: drag a panel/).isVisible() && await page.getByText("Panel 8").isVisible(), "a comic page shows its panels in a preview, with each panel's settings");
  await page.screenshot({ path: path.join(OUT, "library_comic.png") });
  await page.getByRole("button", { name: "Play" }).click();
  await page.waitForTimeout(1500);
  check(!(await page.getByText(/^Layout: drag a panel/).isVisible()), "Play runs the page in the preview");
  await page.getByRole("combobox", { name: "Kind" }).selectOption("still");
  check(await page.getByText("Width on the screen").isVisible() && await page.getByText("Room behind it").isVisible(), "a still has its place and size on the screen");
  await page.getByRole("combobox", { name: "Kind" }).selectOption("scroll");
  await page.screenshot({ path: path.join(OUT, "library_cinematic.png") });
  await page.getByRole("tab", { name: /^Panels/ }).click();
  await page.getByRole("textbox", { name: "New panel id" }).fill("vault");
  await page.getByRole("button", { name: "Add panel" }).click();
  // Particle presets (D-202): smoke, gas and fire, each with a live preview.
  await page.getByRole("tab", { name: /^Particles/ }).click();
  await page.getByRole("button", { name: "fire", exact: true }).click();
  await page.getByLabel("Particle preview").locator("canvas").waitFor();
  await page.waitForTimeout(1200);
  await page.screenshot({ path: path.join(OUT, "library_particles.png") });
  check(await page.getByText("Particle preset fire").isVisible() && await page.getByRole("combobox", { name: "Comes with" }).inputValue() === "fire_smoke", "the fire preset shows, with its smoke");
  await page.getByRole("button", { name: "On the wall" }).click();
  await page.getByRole("button", { name: "Add a colour" }).count().then((n) => check(n === 0, "fire has its four colours already"));
  await page.getByRole("tab", { name: /^Global events/ }).click();
  const previousEvents = await page.locator("[data-event]").count();
  await page.getByRole("button", { name: "Add an event" }).click();
  await page.locator("[data-event]").last().getByLabel("Kind", { exact: true }).first().selectOption("death");
  // A sound field lists every sound, by folder (not only those matching what is chosen).
  await page.locator("[data-event]").last().getByLabel("Kind", { exact: true }).nth(1).selectOption("sound");
  const soundSel = page.locator("[data-event]").last().getByRole("combobox", { name: "Sound", exact: true });
  await soundSel.selectOption("beeps/beep_01.wav");
  check(await soundSel.locator("option").count() > 1 && await soundSel.locator("optgroup").count() >= 1 && await soundSel.inputValue() === "beeps/beep_01.wav",
    `the Sound list offers every sound, by folder (${await soundSel.locator("option").count()} options)`);
  await page.screenshot({ path: path.join(OUT, "library_events.png") });
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText(/^Saved: assets\/library.json/).waitFor();
  const libNow = JSON.parse(fs.readFileSync(path.join(data, "assets/library.json"), "utf8"));
  check(libNow.items.test_fuse?.model === "assets/models/items/my_fuse.glb", "the uploaded model is saved with its type");
  check(libNow.particles?.fire?.with === "fire_smoke" && libNow.particles?.gas, "the particle presets are saved with the Library");
  check(libNow.meshes.range_target.impact_sound === "range_target" && libNow.meshes.armor_case.impact_sound === "plastic_chair" && libNow.meshes.office_chair.impact_sound === "office_chair", "mesh impact presets survive the Library round trip");
  check(libNow.meshes.armor_case.show?.dialog?.flat === "keep", `how a model is shown is saved (${JSON.stringify(libNow.meshes.armor_case.show)})`);
  check(libNow.items.test_fuse?.type === "key" && libNow.panels.vault?.code === "0000" && libNow.events.length === previousEvents + 1 && libNow.events.at(-1).when.on === "death" && libNow.cinematics.armor_on.kind === "scroll" && libNow.items.blodex.heal === 50,
    `the Library is saved: a new item type, a panel and a global event (${JSON.stringify(libNow.events)})`);
  check(libNow.events.some(e => e.when?.on === "signal_lost" && e.do.some(a => a.do === "cinematic" && a.cinematic === "signal_loss")) &&
    libNow.cinematics.signal_loss?.file === "signal_loss.ogv" && libNow.cinematics.signal_loss.skip,
    "saving the Library keeps the skippable death cinematic and its trigger");
  // The room editor offers the new type at once.
  await page.goto(`http://localhost:${PORT}/#room=lz_office`);
  await page.getByRole("button", { name: "blodex", exact: true }).click();
  check(await page.locator("aside").last().getByRole("combobox", { name: "Type" }).locator("option", { hasText: /^test_fuse/ }).count() === 1, "a room's item can be of the new type");
  // The game start setting on the map.
  await page.getByRole("button", { name: "Map", exact: true }).click();
  const armorSwitch = page.getByRole("switch", { name: "Player starts with armor" });
  await page.waitForTimeout(1500);   // the map loads its rooms and the world file
  check((await armorSwitch.getAttribute("aria-checked")) === "false", "the map shows the player starts without the player's armor");
  await armorSwitch.click();
  await page.getByTitle(/^Save the map/).click();
  await page.waitForTimeout(600);
  const worldNow = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/world.json"), "utf8"));
  check(worldNow.start.armored === true && Object.keys(worldNow.rooms).length >= 4, `the start setting is saved in the world file (${JSON.stringify(worldNow.start)})`);
  await page.screenshot({ path: path.join(OUT, "map_start.png") });
  // Renaming a room (D-198): its folder moves, and the doors that lead to it follow.
  const box = await page.locator("svg text", { hasText: /^lz_office$/ }).boundingBox();
  await page.mouse.click(box.x + box.width / 2, box.y + box.height / 2);
  await page.getByLabel("Room name").fill("bureau");
  await page.getByRole("button", { name: "Rename", exact: true }).click();
  await page.locator("svg text", { hasText: /^bureau$/ }).waitFor();
  const hallNow = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/lz_hall/spec.json"), "utf8"));
  check(fs.existsSync(path.join(data, "assets/rooms/bureau/spec.json")) && !fs.existsSync(path.join(data, "assets/rooms/lz_office"))
    && hallNow.doors.some((d) => d.to === "bureau"), "a renamed room's folder moves and the hall's door leads to its new name");
  await page.screenshot({ path: path.join(OUT, "map_rename.png") });

  }
  check(errors.length === 0, `no page errors${errors.length ? ": " + errors.slice(0, 3).join(" | ") : ""}`);
} catch (e) {
  failed++;
  console.log("FAIL", e.message, "\n", (e.stack ?? "").split("\n").filter((l) => l.includes("e2e.mjs"))[0] ?? "");
  if (errorsSeen.length) console.log("page errors:", errorsSeen.slice(0, 3).join(" | "));
  for (const pg of browser.contexts().flatMap((c) => c.pages())) await pg.screenshot({ path: path.join(OUT, "failure.png") });
} finally {
  await browser.close();
  if(server.exitCode===null){
    const ended=new Promise(resolve=>server.once("exit",resolve));
    server.kill();
    await ended;
  }
  fs.rmSync(data, { recursive: true, force: true, maxRetries:8, retryDelay:200 });
}
console.log(`${failed ? "FAILED" : "passed"} · screenshots in ${OUT}`);
process.exit(failed ? 1 : 0);
