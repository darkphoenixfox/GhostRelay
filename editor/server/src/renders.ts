// Keeps each camera's lit greybox render in step with its room (D-310). A room's
// renders.json records the layout (cameraLayout) each camera's render shows.
// When a saved room's layout changed for a camera that has no painting, Blender
// renders that camera again in the background (build_room.py --renders-only).
// A painted camera is never re-rendered, since its picture and depth must match
// the painting; it is reported stale instead, and the editor warns.
import { spawn } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { cameraLayout, type RoomSpec } from "../../shared/schema.ts";

const RECORD = "renders.json";
const TIMEOUT_MS = 15 * 60 * 1000;

/** Blender: $BLENDER, else the newest under Program Files, else `blender` on the PATH. */
export function findBlender(): string {
  if (process.env.BLENDER) return process.env.BLENDER;
  const base = "C:/Program Files/Blender Foundation";
  try {
    const found = fs.readdirSync(base).filter((d) => /^Blender /.test(d)).sort((a, b) => a.localeCompare(b, undefined, { numeric: true })).reverse();
    for (const d of found) {
      const exe = path.join(base, d, "blender.exe");
      if (fs.existsSync(exe)) return exe;
    }
  } catch {
    /* not installed there */
  }
  return "blender";
}

interface Job { running: string[]; pending: Set<string>; error?: string }

export class Renders {
  private jobs = new Map<string, Job>();
  private blender = findBlender();

  constructor(private root: string, private roomDir: (id: string) => string) {}

  record(id: string): Record<string, string> {
    try {
      return JSON.parse(fs.readFileSync(path.join(this.roomDir(id), RECORD), "utf8"));
    } catch {
      return {};
    }
  }

  private writeRecord(id: string, rec: Record<string, string>): void {
    fs.writeFileSync(path.join(this.roomDir(id), RECORD), JSON.stringify(rec, Object.keys(rec).sort(), 1) + "\n");
  }

  /** A room was saved (`prev` as it was before, null when new): what is re-rendered, and which painted cameras are now stale. */
  saved(id: string, prev: RoomSpec | null, spec: RoomSpec): { rendering: string[]; stale: string[] } {
    const dir = this.roomDir(id);
    const rec = this.record(id);
    let changed = false;
    const render: string[] = [];
    const stale: string[] = [];
    for (const c of spec.cameras ?? []) {
      const now = cameraLayout(spec, c.id);
      // Without a record, its render is taken to show the room as it was before this save.
      const was = rec[c.id] ?? (prev ? cameraLayout(prev, c.id) : null);
      if (rec[c.id] === undefined && was !== null) {
        rec[c.id] = was;
        changed = true;
      }
      const painted = fs.existsSync(path.join(dir, `cam_${c.id}_paint.png`));
      const rendered = fs.existsSync(path.join(dir, `cam_${c.id}.png`)) && fs.existsSync(path.join(dir, `cam_${c.id}_depth.png`));
      if (painted) {
        if (was !== null && was !== now) stale.push(c.id);
      } else if (was !== now || !rendered) render.push(c.id);
    }
    for (const k of Object.keys(rec)) if (!(spec.cameras ?? []).some((c) => c.id === k)) { delete rec[k]; changed = true; }
    if (changed) this.writeRecord(id, rec);
    if (render.length) this.enqueue(id, render);
    return { rendering: this.status(id).rendering, stale };
  }

  /** A camera's render was uploaded from the editor's export: it shows the room as saved. */
  uploaded(id: string, cam: string): void {
    try {
      const spec = JSON.parse(fs.readFileSync(path.join(this.roomDir(id), "spec.json"), "utf8")) as RoomSpec;
      const now = cameraLayout(spec, cam);
      if (now === null) return;
      const rec = this.record(id);
      rec[cam] = now;
      this.writeRecord(id, rec);
    } catch {
      /* no spec: nothing to record */
    }
  }

  status(id: string): { rendering: string[]; error?: string } {
    const j = this.jobs.get(id);
    return { rendering: j ? [...new Set([...j.running, ...j.pending])] : [], ...(j?.error ? { error: j.error } : {}) };
  }

  private enqueue(id: string, cams: string[]): void {
    let j = this.jobs.get(id);
    if (!j) {
      j = { running: [], pending: new Set() };
      this.jobs.set(id, j);
    }
    delete j.error;
    for (const c of cams) j.pending.add(c);
    if (!j.running.length) this.run(id, j);
  }

  private run(id: string, j: Job): void {
    const cams = [...j.pending];
    j.pending.clear();
    j.running = cams;
    const dir = this.roomDir(id);
    let snapshot: RoomSpec;
    try {
      snapshot = JSON.parse(fs.readFileSync(path.join(dir, "spec.json"), "utf8"));
    } catch (e) {
      j.running = [];
      j.error = (e as Error).message;
      return;
    }
    const script = path.join(this.root, "scripts", "tools", "build_room.py");
    const args = ["--background", "--python-exit-code", "1", "--python", script, "--", dir, "--renders-only", `--cams=${cams.join(",")}`];
    console.log(`renders: ${id}: blender for cameras ${cams.join(", ")}`);
    const p = spawn(this.blender, args, { cwd: this.root, stdio: ["ignore", "ignore", "pipe"], windowsHide: true });
    let err = "";
    p.stderr.on("data", (d) => (err = (err + d).slice(-2000)));
    const timer = setTimeout(() => p.kill(), TIMEOUT_MS);
    let over = false;
    const done = (ok: boolean, why = "") => {
      if (over) return;
      over = true;
      clearTimeout(timer);
      if (ok) {
        const rec = this.record(id);
        for (const c of cams) {
          const k = cameraLayout(snapshot, c);
          if (k !== null) rec[c] = k;
        }
        this.writeRecord(id, rec);
        console.log(`renders: ${id}: cameras ${cams.join(", ")} done`);
      } else {
        j.error = `Blender could not render ${id} (${why || "failed"})`;
        console.log(`renders: ${j.error}\n${err}`);
      }
      j.running = [];
      if (j.pending.size) this.run(id, j);
      else if (!j.error) this.jobs.delete(id);
    };
    p.on("error", (e) => done(false, e.message));
    p.on("exit", (code) => done(code === 0, `exit ${code}`));
  }
}
