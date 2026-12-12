import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  Box, Camera as CamIcon, Copy, Cylinder, DoorOpen, Footprints, Image as ImageIcon, Lightbulb, Move, Package,
  Plus, Redo2, RotateCw, Save, Scaling, Skull, Square, Trash2, Undo2, Upload, Grid2x2,
} from "lucide-react";
import { api, assetUrl, type Files } from "../api";
import { constrainDoorZone, type RoomSpec } from "../../../shared/schema.ts";
import Viewport, { type Gizmo, type ViewMode } from "./Viewport";
import Inspector from "./Inspector";
import { centroid, clone, duplicate, exists, insertPoint, label, list, polyOf, r3, remove, type ListKind, type Sel } from "./model";
import { renderBackdrops } from "./exportBackdrops";
import type { Shading } from "./scene";

const MAX_UNDO = 200;

/** Any door zone an edit changed, pulled back inside the room (D-059). */
function keepDoorsInRoom(cur: RoomSpec | null, next: RoomSpec): RoomSpec {
  const doors = next.doors ?? [];
  let out = next;
  doors.forEach((d, i) => {
    const before = cur?.doors?.[i]?.zone;
    if (before && JSON.stringify(before) === JSON.stringify(d.zone) && JSON.stringify(cur?.floor) === JSON.stringify(next.floor)) return;
    const fixed = constrainDoorZone(next.floor, before, d.zone);
    if (fixed !== d.zone) {
      if (out === next) out = clone(next);
      out.doors![i].zone = fixed;
    }
  });
  return out;
}

/** One room's editor (D-058): the 3D view in the middle, the room's things on
 *  the left, the selection's fields on the right. Edits are undoable and
 *  saved together (Save, or Ctrl+S). */
export default function RoomEditor({ id, onSaved, onOpenRoom }: { id: string; onSaved: () => void; onOpenRoom: (id: string) => void }) {
  const [spec, setSpec] = useState<RoomSpec | null>(null);
  const [saved, setSaved] = useState<RoomSpec | null>(null);
  const [files, setFiles] = useState<Files>({});
  const [undo, setUndo] = useState<RoomSpec[]>([]);
  const [redo, setRedo] = useState<RoomSpec[]>([]);
  const [rawSel, setSel] = useState<Sel>(null);
  const [view, setView] = useState<ViewMode>("persp");
  const [camIndex, setCamIndex] = useState(0);
  const [shading, setShading] = useState<Shading>("clay");
  const [gizmo, setGizmo] = useState<Gizmo>("translate");
  const [snap, setSnap] = useState(true);
  const [show, setShow] = useState({ zones: true, cameras: true });
  const [opacity, setOpacity] = useState(0.5);
  const [rooms, setRooms] = useState<string[]>([]);
  const [models, setModels] = useState<string[]>([]);
  const [status, setStatus] = useState("");
  const [busy, setBusy] = useState(false);
  const paintInput = useRef<HTMLInputElement>(null);
  const modelInput = useRef<HTMLInputElement>(null);

  useEffect(() => {
    api.room(id).then((r) => {
      setSpec(r.spec);
      setSaved(r.spec);
      setFiles(r.files);
    }).catch((e: Error) => setStatus(e.message));
    api.rooms().then(setRooms);
    api.models().then(setModels);
  }, [id]);

  const dirty = useMemo(() => spec && saved && JSON.stringify(spec) !== JSON.stringify(saved), [spec, saved]);

  const commit = useCallback((proposed: RoomSpec) => {
    setSpec((cur) => {
      // Doors stay on the floor or at most halfway through a wall (D-059).
      const next = keepDoorsInRoom(cur, proposed);
      if (!cur || JSON.stringify(cur) === JSON.stringify(next)) return cur;
      setUndo((u) => [...u.slice(-MAX_UNDO + 1), cur]);
      setRedo([]);
      return next;
    });
  }, []);

  const doUndo = () => {
    if (!undo.length || !spec) return;
    setRedo((r) => [spec, ...r]);
    setSpec(undo[undo.length - 1]);
    setUndo((u) => u.slice(0, -1));
  };
  const doRedo = () => {
    if (!redo.length || !spec) return;
    setUndo((u) => [...u, spec]);
    setSpec(redo[0]);
    setRedo((r) => r.slice(1));
  };

  const save = async () => {
    if (!spec) return;
    setBusy(true);
    try {
      const r = await api.saveRoom(spec);
      setSaved(r.spec);
      setStatus("Saved: spec.json and room.json");
      onSaved();
    } catch (e) {
      setStatus(`Not saved: ${(e as Error).message}`);
    }
    setBusy(false);
  };

  // Keys: Ctrl+Z / Ctrl+Y / Ctrl+S / Ctrl+D, Delete, W E R for the gizmo.
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if ((e.target as HTMLElement).tagName === "INPUT" || (e.target as HTMLElement).tagName === "SELECT") return;
      const k = e.key.toLowerCase();
      if (e.ctrlKey || e.metaKey) {
        if (k === "z") (e.shiftKey ? doRedo : doUndo)();
        else if (k === "y") doRedo();
        else if (k === "s") save();
        else if (k === "d" && spec) {
          const [s, n] = duplicate(spec, sel);
          commit(s);
          setSel(n);
        } else return;
        e.preventDefault();
      } else if ((k === "delete" || k === "backspace") && spec && sel) {
        commit(remove(spec, sel));
        setSel(null);
      } else if (k === "w") setGizmo("translate");
      else if (k === "e") setGizmo("rotate");
      else if (k === "r") setGizmo("scale");
      else if (k === "escape") setSel(null);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  });

  // Leaving with unsaved changes asks first.
  useEffect(() => {
    const warn = (e: BeforeUnloadEvent) => {
      if (dirty) e.preventDefault();
    };
    window.addEventListener("beforeunload", warn);
    return () => window.removeEventListener("beforeunload", warn);
  }, [dirty]);

  if (!spec) return <div className="p-6 text-sm text-zinc-500">{status || "Loading room…"}</div>;
  const sel: Sel = exists(spec, rawSel) ? rawSel : null;   // undo can take the selected thing away

  const mid = centroid(spec.floor);
  const add = (k: ListKind | "spawn", thing: unknown) => {
    const s = clone(spec);
    if (k === "spawn") {
      let n = 1;
      while (s.spawns?.[`spawn${n}`]) n++;
      (s.spawns ??= {})[`spawn${n}`] = [r3(mid[0]), r3(mid[1]), 0];
      commit(s);
      setSel({ k: "spawn", key: `spawn${n}` });
      return;
    }
    const l = list(s, k);
    l.push(thing);
    commit(s);
    setSel({ k, i: l.length - 1, ...(k === "camera" ? { part: "pos" as const } : {}) });
  };
  const square = (r: number) => [[mid[0] - r, mid[1] - r], [mid[0] + r, mid[1] - r], [mid[0] + r, mid[1] + r], [mid[0] - r, mid[1] + r]].map(([x, z]) => [r3(x), r3(z)]);
  const nextName = (base: string) => {
    let n = 1;
    while ((spec.props ?? []).some((p) => p.name === `${base}${n}`)) n++;
    return `${base}${n}`;
  };
  const nextCam = () => "abcdefghijklmnopqrstuvwxyz".split("").find((c) => !spec.cameras.some((x) => x.id === c)) ?? `c${spec.cameras.length}`;

  const exportAll = async () => {
    setBusy(true);
    try {
      if (dirty) {   // the images must match the saved room.json
        const r = await api.saveRoom(spec);
        setSaved(r.spec);
      }
      const out = await renderBackdrops(spec, shading, (m) => setStatus(`Rendering ${m}…`));
      for (const f of out) {
        setStatus(`Uploading ${f.name}…`);
        setFiles((await api.putFile(id, f.name, f.blob)).files);
      }
      // Glass images a camera no longer has are removed.
      const made = new Set(out.map((f) => f.name));
      for (const name of Object.keys(files)) {
        if (/_(glass|behind)\.png$/.test(name) && !made.has(name)) setFiles((await api.deleteFile(id, name)).files);
      }
      setStatus(`Exported ${out.length} images. Paint over cam_<id>.png and upload it as the camera's painting.`);
      onSaved();
    } catch (e) {
      setStatus(`Export failed: ${(e as Error).message}`);
    }
    setBusy(false);
  };

  const cam = spec.cameras[camIndex] ?? spec.cameras[0];
  const paint = files[`cam_${cam.id}_paint.png`];
  const grey = files[`cam_${cam.id}.png`];
  const backdrop = paint ? assetUrl(`assets/rooms/${id}/cam_${cam.id}_paint.png`, paint) : grey ? assetUrl(`assets/rooms/${id}/cam_${cam.id}.png`, grey) : null;

  const uploadPaint = async (f: File) => {
    setBusy(true);
    try {
      setFiles((await api.putFile(id, `cam_${cam.id}_paint.png`, f)).files);
      setStatus(`Painting for camera ${cam.id} uploaded.`);
      onSaved();
    } catch (e) {
      setStatus((e as Error).message);
    }
    setBusy(false);
  };
  const uploadModel = async (f: File) => {
    const name = f.name.toLowerCase().replace(/[^a-z0-9_.]/g, "_");
    try {
      const r = await api.putModel(name, f);
      setModels(await api.models());
      add("prop", { name: nextName(name.replace(".glb", "")), pos: [r3(mid[0]), 0, r3(mid[1])], size: [0.6, 1, 0.6], model: r.path, block: true });
    } catch (e) {
      setStatus((e as Error).message);
    }
  };

  const groups: [string, ListKind | "spawn", { label: string; sel: Sel }[]][] = [
    ["Props", "prop", (spec.props ?? []).map((p, i) => ({ label: `${p.model ? "◆" : p.shape === "cylinder" ? "○" : "□"} ${p.name}`, sel: { k: "prop", i } }))],
    ["Cameras", "camera", spec.cameras.map((c, i) => ({ label: `camera ${c.id}`, sel: { k: "camera", i, part: "pos" } }))],
    ["Lights", "light", (spec.lights ?? []).map((l, i) => ({ label: l.name ?? `light ${i + 1}`, sel: { k: "light", i } }))],
    ["Doors", "door", (spec.doors ?? []).map((d, i) => ({ label: `${d.id} → ${d.to}`, sel: { k: "door", i } }))],
    ["Spawns", "spawn", Object.keys(spec.spawns ?? {}).map((key) => ({ label: key, sel: { k: "spawn", key } }))],
    ["Enemies", "enemy", (spec.enemies ?? []).map((e, i) => ({ label: `${e.kind} ${i + 1}`, sel: { k: "enemy", i } }))],
    ["Enemy areas", "area", (spec.enemy_areas ?? []).map((a, i) => ({ label: `${a.count} × ${a.kinds.join("/")}`, sel: { k: "area", i } }))],
    ["Items", "item", (spec.items ?? []).map((it, i) => ({ label: it.kind, sel: { k: "item", i } }))],
    ["See-through areas", "glass", (spec.glass_areas ?? []).map((_, i) => ({ label: `area ${i + 1}`, sel: { k: "glass", i } }))],
  ];
  const same = (a: Sel, b: Sel) => JSON.stringify(a && { ...a, v: undefined }) === JSON.stringify(b && { ...b, v: undefined });

  return (
    <div className="h-full flex flex-col">
      {/* Toolbar */}
      <div className="flex items-center gap-1 px-2 h-10 border-b border-zinc-800 bg-zinc-900 shrink-0 overflow-x-auto">
        <button className={`btn ${dirty ? "btn-on" : ""}`} disabled={!dirty || busy} onClick={save} title="Save (Ctrl+S)"><Save size={14} /> Save</button>
        <button className="btn" disabled={!undo.length} onClick={doUndo} title="Undo (Ctrl+Z)"><Undo2 size={14} /></button>
        <button className="btn" disabled={!redo.length} onClick={doRedo} title="Redo (Ctrl+Y)"><Redo2 size={14} /></button>
        <span className="w-px h-6 bg-zinc-700 mx-1" />
        <span className="text-[10px] text-zinc-500">Add</span>
        <button className="btn" title="Add box" onClick={() => add("prop", { name: nextName("box"), pos: [r3(mid[0]), 0, r3(mid[1])], size: [1, 1, 1], color: [0.3, 0.3, 0.3], block: true })}><Box size={14} /></button>
        <button className="btn" title="Add cylinder" onClick={() => add("prop", { name: nextName("cyl"), pos: [r3(mid[0]), 0, r3(mid[1])], size: [0.6, 1, 0.6], color: [0.3, 0.3, 0.3], block: true, shape: "cylinder" })}><Cylinder size={14} /></button>
        <button className="btn" title="Add a 3D model (upload a .glb)" onClick={() => modelInput.current?.click()}><Package size={14} /></button>
        <button className="btn" title="Add light" onClick={() => add("light", { pos: [r3(mid[0]), r3((spec.wall_h ?? 3) - 0.4), r3(mid[1])], color: [1, 0.9, 0.8], power: 300, energy: 1, range: 8 })}><Lightbulb size={14} /></button>
        <button className="btn" title="Add camera" onClick={() => add("camera", { id: nextCam(), pos: [r3(mid[0] - 2), 2.6, r3(mid[1] + 2)], look: [r3(mid[0]), 0.6, r3(mid[1])], fov: 55, zone: square(1.5) })}><CamIcon size={14} /></button>
        <button className="btn" title="Add door" onClick={() => add("door", { id: `door${(spec.doors?.length ?? 0) + 1}`, zone: square(0.5), to: rooms.find((r) => r !== id) ?? id, spawn: "start" })}><DoorOpen size={14} /></button>
        <button className="btn" title="Add spawn point" onClick={() => add("spawn", null)}><Footprints size={14} /></button>
        <button className="btn" title="Add enemy" onClick={() => add("enemy", { kind: "zombie", pos: [r3(mid[0]), r3(mid[1])], yaw: 0 })}><Skull size={14} /></button>
        <button className="btn" title="Add enemy spawn area" onClick={() => add("area", { poly: square(1), kinds: ["zombie"], count: 1 })}><Grid2x2 size={14} /></button>
        <button className="btn" title="Add item" onClick={() => add("item", { kind: "blodex", pos: [r3(mid[0]), 0, r3(mid[1])], yaw: 0 })}><Plus size={14} /></button>
        <button className="btn" title="Add see-through area" onClick={() => add("glass", { pos: [r3(mid[0]), 0, r3(mid[1])], size: [1, 1, 0.1] })}><Square size={14} /></button>
        <span className="w-px h-6 bg-zinc-700 mx-1" />
        <button className={`btn ${gizmo === "translate" ? "btn-on" : ""}`} onClick={() => setGizmo("translate")} title="Move (W)"><Move size={14} /></button>
        <button className={`btn ${gizmo === "rotate" ? "btn-on" : ""}`} onClick={() => setGizmo("rotate")} title="Turn (E)"><RotateCw size={14} /></button>
        <button className={`btn ${gizmo === "scale" ? "btn-on" : ""}`} onClick={() => setGizmo("scale")} title="Resize (R)"><Scaling size={14} /></button>
        <label className="flex items-center gap-1 text-[11px] ml-1"><input type="checkbox" checked={snap} onChange={(e) => setSnap(e.target.checked)} /> snap</label>
        <span className="w-px h-6 bg-zinc-700 mx-1" />
        {(["persp", "top", "cam"] as ViewMode[]).map((v) => (
          <button key={v} className={`btn ${view === v ? "btn-on" : ""}`} onClick={() => setView(v)}>{v === "persp" ? "3D" : v === "top" ? "Top" : "Camera"}</button>
        ))}
        {view === "cam" && (
          <select className="field !w-20" value={camIndex} onChange={(e) => setCamIndex(Number(e.target.value))}>
            {spec.cameras.map((c, i) => <option key={c.id} value={i}>cam {c.id}</option>)}
          </select>
        )}
        <select className="field !w-20" value={shading} onChange={(e) => setShading(e.target.value as Shading)} title="Shading">
          <option value="clay">Clay</option>
          <option value="flat">Flat</option>
          <option value="lit">Lit</option>
        </select>
        <label className="flex items-center gap-1 text-[11px]"><input type="checkbox" checked={show.zones} onChange={(e) => setShow({ ...show, zones: e.target.checked })} /> zones</label>
        <label className="flex items-center gap-1 text-[11px]"><input type="checkbox" checked={show.cameras} onChange={(e) => setShow({ ...show, cameras: e.target.checked })} /> cameras</label>
      </div>
      <div className="flex-1 flex min-h-0">
        {/* Outliner */}
        <aside className="w-52 border-r border-zinc-800 bg-zinc-900 p-2 text-xs overflow-auto shrink-0">
          <button className={`w-full text-left px-1 rounded ${sel?.k === "floor" ? "bg-cyan-900" : "hover:bg-zinc-800"}`} onClick={() => setSel({ k: "floor" })}>Floor</button>
          {groups.map(([title, , items]) => (
            <div key={title}>
              <div className="panel-title">{title}</div>
              {items.length === 0 && <div className="text-zinc-600 px-1">none</div>}
              {items.map((it, j) => (
                <button key={j} className={`w-full text-left px-1 rounded truncate ${same(sel, it.sel) ? "bg-cyan-900" : "hover:bg-zinc-800"}`} onClick={() => setSel(it.sel)}>
                  {it.label}
                </button>
              ))}
            </div>
          ))}
          <div className="panel-title">Doors lead to</div>
          {(spec.doors ?? []).map((d, i) => (
            <button key={i} className="btn mb-1 mr-1" onClick={() => (dirty ? setStatus("Save first.") : onOpenRoom(d.to))}>{d.to}</button>
          ))}
        </aside>
        {/* View */}
        <section className="flex-1 min-w-0 relative">
          <Viewport spec={spec} sel={sel} setSel={setSel} commit={commit} view={view} camIndex={camIndex} shading={shading}
            gizmo={gizmo} snap={snap} show={show} backdrop={backdrop} backdropOpacity={opacity} />
          <div className="absolute left-2 top-2 text-[11px] text-zinc-400 bg-zinc-950/70 rounded px-2 py-1 pointer-events-none">
            {sel ? label(spec, sel) : "nothing selected"} {dirty ? "· unsaved" : ""}
          </div>
          {view === "cam" && (
            <div className="absolute right-2 top-2 flex items-center gap-2 text-[11px] bg-zinc-950/80 rounded px-2 py-1">
              {backdrop ? <>picture <input type="range" min={0} max={1} step={0.05} value={opacity} onChange={(e) => setOpacity(Number(e.target.value))} /></> : "no picture yet: export"}
            </div>
          )}
        </section>
        {/* Inspector */}
        <aside className="w-64 border-l border-zinc-800 bg-zinc-900 p-3 text-xs overflow-auto shrink-0">
          {sel && (
            <div className="flex gap-1 mb-2">
              {polyOf(spec, sel) && (
                <button className="btn" title="Add a point after this one" onClick={() => {
                  const [s, n] = insertPoint(spec, sel);
                  commit(s);
                  setSel(n);
                }}><Plus size={13} /> point</button>
              )}
              <button className="btn" title="Duplicate (Ctrl+D)" onClick={() => {
                const [s, n] = duplicate(spec, sel);
                commit(s);
                setSel(n);
              }}><Copy size={13} /></button>
              <button className="btn" title="Delete (Del)" onClick={() => {
                commit(remove(spec, sel));
                setSel(null);
              }}><Trash2 size={13} /></button>
            </div>
          )}
          <Inspector spec={spec} sel={sel} commit={commit} rooms={rooms} models={models} />
          <div className="panel-title">Backdrops</div>
          <button className="btn w-full justify-center" disabled={busy} onClick={exportAll}><ImageIcon size={13} /> Export greybox + depth ({shading})</button>
          <div className="text-[10px] text-zinc-500 mt-1">Renders every camera's cam_&lt;id&gt;.png (to paint over), its depth and glass images. Saves the room first.</div>
          <div className="mt-2 space-y-1">
            {spec.cameras.map((c) => (
              <div key={c.id} className="flex items-center gap-1">
                <span className="w-12">cam {c.id}</span>
                <span className={files[`cam_${c.id}.png`] ? "text-emerald-400" : "text-zinc-600"}>grey</span>
                <span className={files[`cam_${c.id}_depth.png`] ? "text-emerald-400" : "text-rose-400"}>depth</span>
                <span className={files[`cam_${c.id}_paint.png`] ? "text-emerald-400" : "text-zinc-600"}>painted</span>
              </div>
            ))}
          </div>
          <button className="btn w-full justify-center mt-2" disabled={busy} onClick={() => paintInput.current?.click()}>
            <Upload size={13} /> Upload painting for cam {cam.id}
          </button>
          <div className="text-[10px] text-zinc-500 mt-1">Choose the camera in the Camera view. The painting must keep the greybox framing (1920×1080).</div>
          {status && <div className="mt-3 text-[11px] text-zinc-300 break-words">{status}</div>}
        </aside>
      </div>
      <input ref={paintInput} type="file" accept="image/png" className="hidden" onChange={(e) => e.target.files?.[0] && uploadPaint(e.target.files[0])} />
      <input ref={modelInput} type="file" accept=".glb" className="hidden" onChange={(e) => e.target.files?.[0] && uploadModel(e.target.files[0])} />
    </div>
  );
}
