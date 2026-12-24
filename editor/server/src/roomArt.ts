import { Store, PNG_RE } from "./store.ts";
import { spawn } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { randomUUID, createHash } from "node:crypto";
import { findBlender, Renders } from "./renders.ts";

type Job = { key: string; mode: "preview" | "final"; running: boolean; files: string[];
  warnings: string[]; error?: string; stamp?: string };
const valid = /^[a-zA-Z0-9_][a-zA-Z0-9_-]*$/;

export class RoomArt {
  private jobs = new Map<string, Job>();
  private active = "";
  constructor(private root: string, private source: string) {}

  private folder(id: string, key: string) {
    return path.join(this.root, "temp/room-art", id, key);
  }

  // Match plan.fingerprint. Check on reopening the dialog, including after asset edits.
  private stamp(id: string) {
    const list = (dir: string, suffix: string) => fs.readdirSync(dir).sort()
      .filter(n => !n.startsWith(".") && n.includes(".") && n.endsWith(suffix))
      .map(n => path.join(dir,n)).filter(f => fs.statSync(f).isFile());
    const hash = createHash("sha256");
    for (const f of [path.join(this.root,"assets/rooms",id,"spec.json"), path.join(this.source,"../tools/build_room.py"), ...list(this.source,".py"),
      path.join(this.source,"profiles.json"), ...list(path.join(this.source,"library"),"")]) {
      hash.update(path.basename(f)).update(fs.readFileSync(f));
    }
    return hash.digest("hex");
  }

  status(id: string) {
    const job = this.jobs.get(id);
    return job ? { ...job, stale: !!job.stamp && this.stamp(id) !== job.stamp } : null;
  }

  file(id: string, key: string, name: string) {
    const job = this.jobs.get(id);
    if (!job || job.key !== key || !job.files.includes(name) || !/^(room\.blend|[\w-]+\.png)$/.test(name)) return;
    const file = path.join(this.folder(id,key),name);
    if (fs.existsSync(file)) return file;
  }

  install(store: Store, id: string, key: string, cli = false) {
    if (!valid.test(id) || !valid.test(key)) throw new Error("bad build key");
    const dir = this.folder(id,key);
    if (!cli && this.jobs.get(id)?.key !== key) throw new Error("expected latest job");
    const manifest = JSON.parse(fs.readFileSync(path.join(dir,"manifest.json"),"utf8"));
    if (manifest.room !== id || manifest.mode !== "final" || manifest.stamp !== this.stamp(id))
      throw new Error("A fresh final render is required");
    const files: string[] = manifest.files;
    const spec = store.readSpec(id);
    for (const c of spec.cameras) {
      for (const suffix of ["paint","art_depth"]) {
        if (!files.includes("cam_" + c.id + "_" + suffix + ".png")) throw new Error("Render all cameras before installation");
      }
    }
    for (const d of spec.doors ?? []) {
      if (d.passage?.startsWith("ladder")) continue;
      for (const suffix of [".png","_frame.png"])
        if (!files.includes("door_" + d.id + suffix)) throw new Error("Missing door " + d.id);
    }
    const images = files.map(name => {
      if (!/^(cam_[a-z0-9]+_(art_depth|reflect_runoff|paint(_[a-z0-9_]+)?)|door_[a-z0-9_]+)\.png$/.test(name) || !PNG_RE.test(name))
        throw new Error("bad output name " + name);
      const data = fs.readFileSync(path.join(dir,name));
      if (data.subarray(0,8).toString("hex") !== "89504e470d0a1a0a") throw new Error("bad image " + name);
      return { name, data };
    });
    const target = store.roomDir(id);
    const backup = path.join(this.root,"temp/room-art/backups",id,randomUUID());
    fs.mkdirSync(backup,{recursive:true});
    const newFiles: string[] = [];
    for (const {name} of images) {
      for (const file of [name,name+".import"]) {
        if (fs.existsSync(path.join(target,file))) fs.copyFileSync(path.join(target,file),path.join(backup,file));
        else newFiles.push(file);
      }
    }
    fs.writeFileSync(path.join(backup,"added.json"),JSON.stringify(newFiles,null,2));
    try {
      for (const {name,data} of images) store.writePng(id,name,data);
    } catch (e) {
      for (const file of newFiles) fs.rmSync(path.join(target,file),{force:true});
      for (const file of fs.readdirSync(backup)) if (file !== "added.json")
        fs.copyFileSync(path.join(backup,file),path.join(target,file));
      throw e;
    }
    // A validated final has replaced the painting and its matching depth together.
    const renders = new Renders(this.root, room => store.roomDir(room));
    for (const camera of spec.cameras) renders.uploaded(id, camera.id);
    return { backup, files: store.roomFiles(id) };
  }

  start(id: string, body: unknown) {
    if (this.active) throw new Error("Blender must finish " + this.active + " first");
    const { mode, camera } = (body ?? {}) as { mode?: unknown; camera?: unknown };
    if (!valid.test(id) || (mode !== "preview" && mode !== "final")) throw new Error("bad room or mode");
    const spec = JSON.parse(fs.readFileSync(path.join(this.root,"assets/rooms",id,"spec.json"),"utf8"));
    if (camera !== undefined && (typeof camera !== "string" || !valid.test(camera) ||
        !spec.cameras.some((c: { id: string }) => c.id === camera))) throw new Error("bad camera");
    const key = randomUUID();
    const job: Job = { key, mode, running: true, files: [], warnings: [] };
    const args = ["-b","--factory-startup","--python-exit-code","1","--python",path.join(this.source,"compiler.py"),
      "--",id,"--root",this.root,"--job",key];
    if (camera) args.push("--camera",camera);
    if (mode === "final") args.push("--final");
    const local = "C:/dev/Blender/blender.exe";
    const exe = process.env.BLENDER || (fs.existsSync(local) ? local : findBlender());
    const child = spawn(exe,args,{ windowsHide: true, timeout: 3600000, stdio: ["ignore","pipe","pipe"] });
    this.jobs.set(id,job);
    this.active = id;
    let tail = "";
    const log = (chunk: Buffer) => { tail = (tail + chunk.toString()).slice(-1800); };
    child.stdout.on("data",log);
    child.stderr.on("data",log);
    child.on("error", err => { job.error = err.message; });
    child.on("close", code => {
      this.active = "";
      job.running = false;
      try {
        if (code !== 0) throw new Error(job.error || tail || "Blender stopped");
        const manifest = JSON.parse(fs.readFileSync(path.join(this.folder(id,key),"manifest.json"),"utf8"));
        if (manifest.room !== id || manifest.mode !== mode || !manifest.stamp) throw new Error("Invalid build manifest");
        job.stamp = manifest.stamp;
        job.warnings = manifest.warnings;
        job.files = [...manifest.files, "room.blend"];
      } catch (e) { job.error = String(e); }
    });
    return job;
  }
}
