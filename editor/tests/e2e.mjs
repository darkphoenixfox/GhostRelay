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
const PORT = 8091;
fs.mkdirSync(OUT, { recursive: true });

const data = fs.mkdtempSync(path.join(os.tmpdir(), "gr-data-"));
for (const d of ["assets/rooms", "assets/models/items", "assets/models/characters/kunoichi", "assets/models/anims", "assets/scenes", "assets/sfx/beeps"]) fs.cpSync(path.join(ROOT, d), path.join(data, d), { recursive: true });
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

  await page.goto(`http://localhost:${PORT}/`);
  await page.getByText("Links", { exact: true }).waitFor();
  await page.waitForTimeout(500);
  await page.screenshot({ path: path.join(OUT, "map.png") });
  check(await page.getByText("hall → office", { exact: true }).isVisible(), "the map shows the hall-office link");

  // Reshape a room on the map (D-060): type a width, drag a wall, undo both.
  await page.locator("svg g", { has: page.locator("text", { hasText: /^office$/ }) }).locator("polygon").first().click();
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

  await page.goto(`http://localhost:${PORT}/#room=office`);
  await page.getByRole("button", { name: /^Backdrops:/ }).waitFor();
  await page.waitForTimeout(1500);
  await page.screenshot({ path: path.join(OUT, "room_3d.png") });
  await page.getByRole("button", { name: "Top", exact: true }).click();
  await page.waitForTimeout(500);
  await page.screenshot({ path: path.join(OUT, "room_top.png") });

  // Visibility switches (D-064): hiding props takes them out of the view.
  const shot = async () => (await page.locator("canvas").first().screenshot()).length;
  const withProps = await shot();
  await page.getByRole("button", { name: "props (boxes, cylinders, models)" }).click();
  await page.waitForTimeout(300);
  await page.screenshot({ path: path.join(OUT, "room_hidden_props.png") });
  const withoutProps = await shot();
  check(withProps !== withoutProps, "hiding props changes the view");
  await page.getByRole("button", { name: "props (boxes, cylinders, models)" }).click();

  // Duplicate from the outliner (D-066): a spawn gets a free name; a door shows side handles.
  await page.getByRole("button", { name: "from_hall", exact: true }).hover();
  await page.getByRole("button", { name: "Duplicate from_hall" }).click();
  check(await page.getByRole("button", { name: "from_hall_2", exact: true }).isVisible(), "duplicating a spawn from the outliner");
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByRole("button", { name: "to_hall → hall", exact: true }).click();
  await page.waitForTimeout(300);
  await page.screenshot({ path: path.join(OUT, "door_sides.png") });
  // Drag the door's right side out with the gizmo (Top view, 1600x900 page): its width grows, its depth doesn't.
  const zoneOf = () => JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/office/spec.json"), "utf8")).doors[0].zone;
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

  // Locked scenery (D-068): it stays put; its duplicate is free and moves with the gizmo.
  const officeSpec = () => JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/office/spec.json"), "utf8"));
  await page.getByRole("button", { name: "Lock all props" }).click();
  await page.getByRole("button", { name: "shelf", exact: true }).click();
  check(await page.getByText("Locked: it's painted into a backdrop").isVisible(), "a locked prop says so");
  await page.keyboard.press("Delete");
  check(await page.getByRole("button", { name: "shelf", exact: true }).isVisible(), "a locked prop can't be deleted");
  await page.getByRole("button", { name: "Duplicate", exact: true }).click();
  await page.waitForTimeout(300);
  await page.screenshot({ path: path.join(OUT, "locked_copy.png") });
  // The copy is at x 4.15, z 0.5: in the 1600x900 Top view that is about (1085, 516). Drag its red (x) arrow left.
  await page.mouse.move(1085 + 50, 516);
  await page.mouse.down();
  await page.mouse.move(1085 - 150, 516, { steps: 10 });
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
  await page.getByTitle("Add cylinder").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  const room = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/office/room.json"), "utf8"));
  check(room.obstacles.at(-1).length === 12, "a saved cylinder blocks as a 12-sided footprint");

  // A duplicated door lands 0.5 m further out, through the wall: it must be
  // pulled back to at most halfway through it (D-059).
  await page.getByRole("button", { name: "to_hall → hall", exact: true }).click();
  await page.getByTitle("Duplicate (Ctrl+D)").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  const spec2 = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/office/spec.json"), "utf8"));
  const zs = spec2.doors.at(-1).zone.map((p) => p[1]);
  check(spec2.doors.length === 2 && Math.max(...zs) <= 3.1 + 1e-6, `a door can't leave the room (z up to ${Math.max(...zs)})`);
  await page.getByTitle("Undo (Ctrl+Z)").click();

  // Undo the cylinder, save, export the backdrops.
  await page.getByTitle("Undo (Ctrl+Z)").click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  for (const r of ["hall", "office"]) {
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
  for (const r of ["hall", "office"]) {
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
  await page.goto(`http://localhost:${PORT}/#room=office`);
  await page.getByRole("button", { name: /^Backdrops:/ }).waitFor();
  await page.getByText("to_hall → hall", { exact: true }).click();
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
  const roomJson = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/office/room.json"), "utf8"));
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
  const oldDoor = fs.readFileSync(path.join(data, "assets/rooms/office/door_to_hall.png"));
  const oldFrame = fs.readFileSync(path.join(data, "assets/rooms/office/door_to_hall_frame.png"));
  await page.getByLabel("Frame painting").setInputFiles({ name: "frame.png", mimeType: "image/png", buffer: oldFrame });
  await page.getByText("Frame painting saved as door_to_hall_frame.png").waitFor();
  await page.getByLabel("Door painting", { exact: true }).setInputFiles({ name: "door.png", mimeType: "image/png", buffer: oldDoor });
  await page.getByText("Door painting saved as door_to_hall.png").waitFor();
  check(fs.existsSync(path.join(data, "assets/rooms/office/door_to_hall.png.import")), `door paintings are saved by the door's id, with Godot import settings (${fs.readdirSync(path.join(data, "assets/rooms/office")).filter((f) => f.startsWith("door")).join(", ")})`);

  // A JPG painting (D-073) is saved as a 1920x1080 PNG.
  await page.goto(`http://localhost:${PORT}/#room=office`);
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
  const painted = PNG.read(fs.readFileSync(path.join(data, "assets/rooms/office/cam_a_paint.png")));
  check(painted.width === 1920 && painted.height === 1080, `a JPG painting is saved as a ${painted.width}x${painted.height} PNG`);
  const big = await page.evaluate(() => {
    const c = document.createElement("canvas");
    c.width = 3840;
    c.height = 2160;
    c.getContext("2d").fillRect(0, 0, 10, 10);
    return c.toDataURL("image/png").split(",")[1];
  });
  await page.locator('input[type="file"][accept*=".jpg"]').setInputFiles({ name: "big.png", mimeType: "image/png", buffer: Buffer.from(big, "base64") });
  await page.getByText(/Scaled from 3840×2160 to 1920×1080\.$/).waitFor();
  const big2 = PNG.read(fs.readFileSync(path.join(data, "assets/rooms/office/cam_a_paint.png")));
  check(big2.width === 1920 && big2.height === 1080, "a 3840x2160 painting is scaled to 1920x1080, without a stretch warning");

  // A hand-painted glass mask (D-100): saved beside the painting as cam_<id>_glassmask.png, with import settings; it can be removed.
  if (!(await page.getByRole("dialog", { name: "Backdrops" }).isVisible())) await page.getByRole("button", { name: /^Backdrops:/ }).click();
  const [chooser] = await Promise.all([page.waitForEvent("filechooser"), page.getByRole("button", { name: "Upload glass mask for camera a" }).click()]);
  await chooser.setFiles({ name: "mask.png", mimeType: "image/png", buffer: fs.readFileSync(path.join(data, "assets/rooms/office/cam_a_glass.png")) });
  await page.getByText("Glass mask for camera a uploaded.").waitFor();
  const gmask = path.join(data, "assets/rooms/office/cam_a_glassmask.png");
  check(fs.existsSync(gmask) && fs.existsSync(gmask + ".import"), "a glass mask is saved as cam_a_glassmask.png with Godot import settings");
  await page.getByRole("button", { name: "Remove glass mask for camera a" }).click();
  await page.getByText("Glass mask for camera a removed.").waitFor();
  check(!fs.existsSync(gmask) && !fs.existsSync(gmask + ".import"), "and removed again");
  // A reflection mask (D-101) is saved the same way, as cam_<id>_reflect.png.
  const [chooser2] = await Promise.all([page.waitForEvent("filechooser"), page.getByRole("button", { name: "Upload reflection mask for camera a" }).click()]);
  await chooser2.setFiles({ name: "mask.png", mimeType: "image/png", buffer: fs.readFileSync(path.join(data, "assets/rooms/office/cam_a_glass.png")) });
  await page.getByText("Reflection mask for camera a uploaded.").waitFor();
  const rmask = path.join(data, "assets/rooms/office/cam_a_reflect.png");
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
  const pb = PNG.read(fs.readFileSync(path.join(data, "assets/rooms/office/cam_b_paint.png")));
  check(pb.width === 1920 && pb.height === 1080, "pasting an image with camera b selected makes its painting, scaled to 1920x1080");
  // Pointing at a camera's Paint button picks which painting a paste replaces (D-094), whatever is selected.
  if (!(await page.getByRole("dialog", { name: "Backdrops" }).isVisible())) await page.getByRole("button", { name: /^Backdrops:/ }).click();
  const paintA = path.join(data, "assets/rooms/office/cam_a_paint.png");
  const aBefore = fs.statSync(paintA).mtimeMs;
  await page.getByRole("button", { name: "Upload painting for camera a" }).hover();
  await paste(1920, 1080);
  await page.getByText("Painting for camera a uploaded.").waitFor();
  check(fs.statSync(paintA).mtimeMs > aBefore, "pasting while pointing at camera a's Paint button replaces camera a's painting, with camera b selected");
  check(await page.getByRole("button", { name: "Unlock camera a" }).count() > 0 && await page.getByRole("button", { name: "Unlock camera b" }).count() > 0, "cameras lock when their paintings are uploaded (D-097)");
  await page.mouse.move(5, 5);
  await page.getByText("to_hall → hall", { exact: true }).click();
  await page.getByLabel("Door fitter").waitFor();
  await page.getByRole("button", { name: "Frame", exact: true }).click();
  await paste(300, 600);
  await page.getByText("Frame painting saved as door_to_hall_frame.png").waitFor();
  check(PNG.read(fs.readFileSync(path.join(data, "assets/rooms/office/door_to_hall_frame.png"))).width === 300, "pasting with a door selected fills its frame");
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
  const kf = PNG.read(fs.readFileSync(path.join(data, "assets/rooms/office/door_to_hall_frame.png")));
  const A = (x, y) => kf.data[(y * kf.width + x) * kf.channels + 3];
  check(kf.channels === 4 && A(5, 5) === 0 && A(100, 200) === 0 && A(30, 100) === 255 && A(29, 29) === 255,
    `a frame pasted on white gets its surround and opening back as see-through (corner ${A(5, 5)}, opening ${A(100, 200)}, frame ${A(30, 100)}, highlight ${A(29, 29)})`);

  // Auto-save (D-062): leaving a room saves it; with auto-save off, it asks.
  const props = () => JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/office/spec.json"), "utf8")).props.length;
  await page.goto(`http://localhost:${PORT}/#room=office`);
  await page.getByRole("button", { name: /^Backdrops:/ }).waitFor();
  const n0 = props();
  await page.getByTitle("Add box").first().click();
  await page.getByRole("button", { name: "Map", exact: true }).click();
  await page.getByText("Links", { exact: true }).waitFor();
  check(props() === n0 + 1, "going to the map saves the room");
  await page.getByRole("switch", { name: "Auto-save" }).click();
  await page.locator("svg g", { has: page.locator("text", { hasText: /^office$/ }) }).locator("polygon").first().dblclick();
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
  await page.getByRole("combobox", { name: "Room" }).selectOption("hall");
  await page.getByRole("button", { name: /^Backdrops:/ }).waitFor();
  check(page.url().endsWith("#room=hall"), "the header's room picker opens a room");
  await page.screenshot({ path: path.join(OUT, "room_picker.png"), clip: { x: 0, y: 0, width: 700, height: 80 } });

  // A new door in the L-shaped hall (whose centroid is off the floor) starts as a 1 m square on the floor (D-063).
  await page.getByTitle("Add door").first().click();
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();   // the marker, not the status (which may still show the last save)
  const hall = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/hall/spec.json"), "utf8"));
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
  const hall2 = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/hall/spec.json"), "utf8"));
  check(JSON.stringify(hall2.reflect) === JSON.stringify([{ id: "floor" }, { id: "surface2" }]), `a new reflective surface is saved in the spec (${JSON.stringify(hall2.reflect)})`);
  await page.getByRole("button", { name: /^Backdrops:/ }).click();
  check(await page.getByRole("button", { name: "Upload reflection mask (surface2) for camera a" }).isVisible(), "and has its own mask upload per camera");
  await page.screenshot({ path: path.join(OUT, "room_reflect_masks.png") });

  // Rooms as data (D-152): the lab's armor case is a 3D mesh with states, and what happens is events.
  await page.goto(`http://localhost:${PORT}/#room=start`);
  await page.getByRole("button", { name: "armor_case", exact: true }).click();
  const panel = page.locator("aside").last();
  check(await panel.getByText("3D mesh", { exact: true }).isVisible() && await panel.getByText("States", { exact: true }).isVisible() && await panel.getByText("Ready-made").isVisible(), "a 3D mesh has its type, its states and ready-made events");
  check(await panel.locator("[data-event]").count() === 4, `the case shows the four events about it (${await panel.locator("[data-event]").count()})`);
  await page.waitForTimeout(2500);   // the case's model loads
  const canvasShot = async () => (await page.locator("canvas").first().screenshot()).length;
  const placed = await canvasShot();
  await panel.getByRole("button", { name: "empty", exact: true }).click();
  await page.waitForTimeout(600);
  const emptied = await canvasShot();
  await page.screenshot({ path: path.join(OUT, "room_state_emptied.png") });
  check(placed !== emptied, "the view shows the case as it looks in its empty state");
  await panel.getByRole("button", { name: "closed", exact: true }).click();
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
  check(await panel.locator("[data-event]").count() === 1 && await panel.locator("[data-event]").first().getByText(/I can't go around/).isVisible(), "a door shows the event that keeps the player in without the player's armor");
  await panel.getByRole("button", { name: "Lock with code" }).click();
  check(await panel.locator("[data-event]").count() === 3 && (await panel.getByRole("switch", { name: "Starts locked" }).getAttribute("aria-checked")) === "true", "“Lock with code” locks the door and writes its two events");
  await panel.getByRole("textbox", { name: "Id", exact: true }).fill("exit");
  await panel.getByRole("textbox", { name: "Id", exact: true }).blur();
  await page.screenshot({ path: path.join(OUT, "room_events_door.png") });
  // An area, and an enemy spawn that patrols and comes back.
  await page.getByRole("button", { name: "Add area (walking in or out sets off events)" }).first().click();
  check(await panel.getByText("walking into it or out of it sets off its events").isVisible(), "a new area says what it is for");
  await page.getByRole("button", { name: "Add enemy spawn" }).first().click();
  await panel.getByRole("switch", { name: "Waits at its spot" }).click();
  check(await panel.getByRole("switch", { name: "Patrols its area" }).isVisible(), "an enemy spawn can be given a patrol area");
  await page.screenshot({ path: path.join(OUT, "room_enemy_patrol.png") });
  // The room's own panel code, changed in the room's panel.
  await page.keyboard.press("Escape");
  await page.getByRole("button", { name: "Floor", exact: true }).click().catch(() => {});
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText("✓ saved", { exact: true }).waitFor();
  const lab = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/start/spec.json"), "utf8"));
  const mine = lab.events.find((e) => e.do.some((a) => a.do === "set" && a.var === "case_seen"));
  check(mine && mine.once === true && mine.if?.[0]?.not === true && mine.when.id === "armor_case", `the new event is saved with its condition and “once” (${JSON.stringify(mine)})`);
  check(lab.doors[0].id === "exit" && lab.doors[0].locked === true && lab.panels.exit_pad === undefined && lab.panels.door1_pad?.code === "0000", `the door is renamed and locked, with its keypad (${JSON.stringify(lab.panels)})`);
  check(lab.events.filter((e) => e.when.id === "exit" || e.do.some((a) => a.door === "exit")).length === 3 && !JSON.stringify(lab.events).includes('"door1"'), "its three events follow its new name");
  check(lab.areas?.length === 1 && lab.areas[0].id === "area1" && lab.enemies?.at(-1).patrol?.length === 4, `the area and the patrol are saved (${JSON.stringify(lab.areas?.[0]?.id)}, ${JSON.stringify(lab.enemies?.at(-1))})`);
  const labRoom = JSON.parse(fs.readFileSync(path.join(data, "assets/rooms/start/room.json"), "utf8"));
  check(JSON.stringify(labRoom.events) === JSON.stringify(lab.events) && JSON.stringify(labRoom.meshes) === JSON.stringify(lab.meshes) && labRoom.doors[0].locked === true && JSON.stringify(labRoom.areas) === JSON.stringify(lab.areas), "and all of it reaches the game's room.json");

  // The Library (D-152): types, cinematics, panels and global events, edited and saved.
  await page.getByRole("button", { name: "Library", exact: true }).click();
  await page.getByRole("tab", { name: /^Items/ }).waitFor();
  await page.getByRole("button", { name: "blodex", exact: true }).click();
  check(await page.getByText("Life it gives back when used").isVisible() && await page.getByRole("combobox", { name: "Type" }).inputValue() === "single_use", "an item type shows its type and that type's numbers");
  await page.getByRole("textbox", { name: "New item type id" }).fill("fuse");
  await page.getByRole("button", { name: "Add item type" }).click();
  check(await page.getByText("It does nothing by itself: events ask whether the player has it").isVisible(), "a new item type starts as a key");
  await page.getByRole("button", { name: "keycard", exact: true }).click();
  check(await page.getByText(/Used by room office, room start/).isVisible() && await page.getByRole("button", { name: "Delete item type" }).isDisabled(), "a type the rooms use says where, and can't be deleted");
  await page.getByRole("tab", { name: /^3D meshes/ }).click();
  await page.getByRole("button", { name: "armor_case", exact: true }).click();
  check(await page.getByRole("textbox", { name: /^State/ }).count() === 3 && await page.getByText("Blocks: width").isVisible(), "a mesh type shows its states and the floor it blocks");
  await page.getByRole("tab", { name: /^Enemies/ }).click();
  check(await page.getByText("Blows to drop it").isVisible(), "an enemy type shows its numbers");
  await page.getByRole("tab", { name: /^Cinematics/ }).click();
  check(await page.getByText("Seconds the pan takes").isVisible() && await page.locator("img").count() === 1, "a cinematic shows its picture and its settings");
  await page.getByRole("combobox", { name: "Kind" }).selectOption("still");
  check(await page.getByText("Width on the screen").isVisible() && await page.getByText("Room behind it").isVisible(), "a still has its place and size on the screen");
  await page.getByRole("combobox", { name: "Kind" }).selectOption("scroll");
  await page.screenshot({ path: path.join(OUT, "library_cinematic.png") });
  await page.getByRole("tab", { name: /^Panels/ }).click();
  await page.getByRole("textbox", { name: "New panel id" }).fill("vault");
  await page.getByRole("button", { name: "Add panel" }).click();
  await page.getByRole("tab", { name: /^Global events/ }).click();
  await page.getByRole("button", { name: "Add an event" }).click();
  await page.locator("[data-event]").last().getByLabel("Kind", { exact: true }).first().selectOption("death");
  await page.screenshot({ path: path.join(OUT, "library_events.png") });
  await page.getByTitle("Save (Ctrl+S)").click();
  await page.getByText(/^Saved: assets\/library.json/).waitFor();
  const libNow = JSON.parse(fs.readFileSync(path.join(data, "assets/library.json"), "utf8"));
  check(libNow.items.fuse?.type === "key" && libNow.panels.vault?.code === "0000" && libNow.events.length === 1 && libNow.events[0].when.on === "death" && libNow.cinematics.armor_on.kind === "scroll" && libNow.items.blodex.heal === 50,
    `the Library is saved: a new item type, a panel and a global event (${JSON.stringify(libNow.events)})`);
  // The room editor offers the new type at once.
  await page.goto(`http://localhost:${PORT}/#room=office`);
  await page.getByRole("button", { name: "blodex", exact: true }).click();
  check(await page.locator("aside").last().getByRole("combobox", { name: "Type" }).locator("option", { hasText: /^fuse/ }).count() === 1, "a room's item can be of the new type");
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

  check(errors.length === 0, `no page errors${errors.length ? ": " + errors.slice(0, 3).join(" | ") : ""}`);
} catch (e) {
  failed++;
  console.log("FAIL", e.message.split("\n")[0], "\n", (e.stack ?? "").split("\n").filter((l) => l.includes("e2e.mjs"))[0] ?? "");
  if (errorsSeen.length) console.log("page errors:", errorsSeen.slice(0, 3).join(" | "));
  for (const pg of browser.contexts().flatMap((c) => c.pages())) await pg.screenshot({ path: path.join(OUT, "failure.png") });
} finally {
  await browser.close();
  server.kill();
  fs.rmSync(data, { recursive: true, force: true });
}
console.log(`${failed ? "FAILED" : "passed"} · screenshots in ${OUT}`);
process.exit(failed ? 1 : 0);
