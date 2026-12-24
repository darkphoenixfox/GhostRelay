// Run from editor after npm run build. A disposable game root keeps production rooms untouched.
import { spawn } from "node:child_process";
import { once } from "node:events";
import fs from "node:fs";
import path from "node:path";
import assert from "node:assert/strict";
import { chromium } from "playwright";
const root = fs.mkdtempSync(path.resolve("../temp/room-art/author-"));
const id = "test_clinic";
const dir = path.join(root, "assets/rooms", id);
fs.mkdirSync(dir, { recursive: true });
for (const f of ["assets/rooms/world.json", "assets/library.json"])
  fs.copyFileSync("../" + f, path.join(root, f));
const floor = [
  [-3, 2],
  [3, 2],
  [3, -2],
  [-3, -2],
];
const spec = {
  id,
  floor,
  wall_h: 3.2,
  props: [
    { name: "kiosk", pos: [0, 0, -1.45], size: [0.97, 2.1, 1] },
    {
      name: "cabinet",
      pos: [1.5, 0, -1.33],
      size: [1.8, 1.3, 1.2],
      art: { asset: "counter", material: "wall", wear: "worn" },
    },
    {
      name: "reader",
      pos: [1.4, 0, 0.7],
      size: [1.2, 1.1, 0.98],
      rot: 20,
      art: { asset: "turnstile", fit: "repeat", count: 2, glow: 1, tint: [1, 0.34, 0.1] },
    },
    {
      name: "bin",
      pos: [-2.2, 0, -1.61],
      size: [0.48, 0.8, 0.48],
      shape: "cylinder",
      art: { asset: "primitive", material: "stainless" },
    },
  ],
  lights: [
    { name: "Ceiling", pos: [0.12, 2.77, 0.6], color: [1, 0.94, 0.87], energy: 1.2, range: 8 },
    { name: "Blue", pos: [-2.25, 1.3, -0.6], color: [0.2, 0.72, 1], energy: 0.65, range: 3.5 },
  ],
  cameras: [{ id: "a", pos: [-0.6, 2.35, 3.8], look: [0, 1, -1.1], zone: floor, fov: 46 }],
  doors: [
    {
      id: "exit",
      to: "lz_morgue",
      spawn: "start",
      zone: [
        [-1.95, -1.9],
        [-0.85, -1.9],
        [-0.85, -1.7],
        [-1.95, -1.7],
      ],
      passage: "split",
    },
  ],
  spawns: { start: [0, 0, 0] },
};
fs.writeFileSync(path.join(dir, "spec.json"), JSON.stringify(spec));
const base = "http://localhost:8098/";
const server = spawn(process.execPath, ["--import", "tsx", "server/src/index.ts"], {
  env: { ...process.env, PORT: "8098", DATA_ROOT: root },
  stdio: ["ignore", "pipe", "inherit"],
});
let browser, p;
try {
  await once(server.stdout, "data");
  console.log(root);
  browser = await chromium.launch({ args: ["--enable-unsafe-swiftshader"] });
  p = await browser.newPage({ viewport: { width: 1600, height: 960 } });
  p.setDefaultTimeout(9000);
  p.on("pageerror", (e) => console.log(e.message));
  p.on("dialog", (d) => d.accept());
  await p.goto(base + "#room=" + id);
  await p.getByText("Environment", { exact: true }).click();
  await p.getByLabel("Building", { exact: true }).selectOption("lt");
  await p.getByLabel("Wall finish").selectOption("teal");
  await p.getByLabel("Door model").selectOption("pressure");
  const section = (title) =>
    p
      .locator("section")
      .filter({ has: p.getByText(title, { exact: true }) })
      .last();
  await p.getByLabel("Lighting", { exact: true }).selectOption("sync");
  await section("Environment").screenshot({ path: "../temp/room-art/environment.png" });
  await p.getByText("kiosk", { exact: true }).first().click();
  await section("Blender Art").screenshot({ path: "../temp/room-art/picker.png" });
  await p.getByLabel("Search Blender assets").fill("subway");
  await p.getByRole("button", { name: "Ticket machine", exact: true }).click();
  await p.getByLabel("Fit", { exact: true }).selectOption("contain");
  await p.getByLabel("Wear", { exact: true }).selectOption("clean");
  await section("Blender Art").screenshot({ path: "../temp/room-art/asset.png" });
  await p.keyboard.press("Control+s");
  await p.waitForTimeout(1400);
  const saved = JSON.parse(fs.readFileSync(path.join(dir, "spec.json")));
  assert.equal(saved.environment.lights, "sync");
  assert.equal(saved.environment.wall, "teal");
  assert.equal(saved.props[0].art.asset, "tickets");
  await p.reload();
  await p.getByRole("button", { name: /^Backdrops:/ }).click();
  await p.getByRole("button", { name: "Render final", exact: true }).click();
  const url = base + "api/room-art/" + id;
  for (let i = 0; i < 240; i++) {
    await p.waitForTimeout(1000);
    const job = await (await fetch(url)).json();
    if (job && !job.running) {
      console.log(job);
      assert(!job.error);
      assert(!job.stale);
      break;
    }
  }
  await p.getByRole("button", { name: "Install in game" }).click();
  await p.getByText(/Installed. Backup/).waitFor();
  for (const name of ["cam_a_paint", "cam_a_art_depth", "door_exit", "door_exit_frame"])
    assert(fs.existsSync(path.join(dir, name + ".png")));
  console.log("New room saved, compiled, and installed");
} finally {
  if (p) await p.screenshot({ path: "../temp/room-art/authoring-test.png" }).catch(() => {});
  await browser?.close();
  server.kill();
}
