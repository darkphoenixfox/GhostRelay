import { useEffect, useState } from "react";
import { api } from "../api";
import { ENEMY_KINDS, ITEM_KINDS, type RoomSpec, type Vec3 } from "../../../shared/schema.ts";
import { clone, polyOf, r3, type Sel } from "./model";

// --- small fields ------------------------------------------------------------

function Num({ value, onChange, step = 0.05, min, max }: { value: number | undefined; onChange: (v: number) => void; step?: number; min?: number; max?: number }) {
  const [text, setText] = useState(String(value ?? ""));
  useEffect(() => setText(String(value ?? "")), [value]);
  return (
    <input
      className="field"
      type="number"
      step={step}
      min={min}
      max={max}
      value={text}
      onChange={(e) => setText(e.target.value)}
      onBlur={() => {
        const v = parseFloat(text);
        if (Number.isFinite(v) && v !== value) onChange(r3(v));
        else setText(String(value ?? ""));
      }}
      onKeyDown={(e) => e.key === "Enter" && (e.target as HTMLInputElement).blur()}
    />
  );
}

function Vec({ value, onChange, labels = ["x", "y", "z"], step }: { value: number[]; onChange: (v: number[]) => void; labels?: string[]; step?: number }) {
  return (
    <div className="grid gap-1" style={{ gridTemplateColumns: `repeat(${value.length}, 1fr)` }}>
      {value.map((v, i) => (
        <label key={i} className="text-[10px] text-zinc-500">
          {labels[i]}
          <Num value={v} step={step} onChange={(n) => onChange(value.map((x, j) => (j === i ? n : x)))} />
        </label>
      ))}
    </div>
  );
}

const toHex = (c: Vec3) =>
  "#" + c.map((v) => Math.round(Math.min(1, Math.max(0, v <= 0.0031308 ? v * 12.92 : 1.055 * Math.pow(v, 1 / 2.4) - 0.055)) * 255).toString(16).padStart(2, "0")).join("");
const fromHex = (h: string): Vec3 =>
  [1, 3, 5].map((i) => {
    const s = parseInt(h.slice(i, i + 2), 16) / 255;
    return r3(s <= 0.04045 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4));
  }) as Vec3;

/** A colour as the spec keeps it (linear, like Blender's), picked as sRGB. */
function Colour({ value, onChange }: { value: Vec3 | undefined; onChange: (v: Vec3) => void }) {
  const v = value ?? [0.3, 0.3, 0.3];
  return (
    <div className="flex items-center gap-2">
      <input type="color" value={toHex(v)} onChange={(e) => onChange(fromHex(e.target.value))} className="w-8 h-6 bg-transparent" />
      <span className="text-[10px] text-zinc-500">{v.join(", ")}</span>
    </div>
  );
}

function Check({ value, onChange, label }: { value: boolean | undefined; onChange: (v: boolean) => void; label: string }) {
  return (
    <label className="flex items-center gap-1.5 text-xs">
      <input type="checkbox" checked={!!value} onChange={(e) => onChange(e.target.checked)} /> {label}
    </label>
  );
}

function Row({ label, children }: { label: string; children: React.ReactNode }) {
  return (
    <div className="mb-2">
      <div className="text-[10px] text-zinc-500 mb-0.5">{label}</div>
      {children}
    </div>
  );
}

function Text({ value, onChange, placeholder }: { value: string | undefined; onChange: (v: string) => void; placeholder?: string }) {
  const [t, setT] = useState(value ?? "");
  useEffect(() => setT(value ?? ""), [value]);
  return <input className="field" value={t} placeholder={placeholder} onChange={(e) => setT(e.target.value)} onBlur={() => t !== (value ?? "") && onChange(t)} />;
}

// --- the panel -------------------------------------------------------------------

interface Props {
  spec: RoomSpec;
  sel: Sel;
  commit: (s: RoomSpec) => void;
  rooms: string[];
  models: string[];
}

export default function Inspector({ spec, sel, commit, rooms, models }: Props) {
  const [targetSpawns, setTargetSpawns] = useState<string[]>([]);
  const door = sel?.k === "door" ? spec.doors?.[sel.i] : undefined;
  useEffect(() => {
    if (!door?.to) return setTargetSpawns([]);
    api.room(door.to).then((r) => setTargetSpawns(Object.keys(r.spec.spawns ?? {}))).catch(() => setTargetSpawns([]));
  }, [door?.to]);

  /** Edits a copy of the spec and commits it. */
  const edit = (f: (s: RoomSpec) => void) => {
    const s = clone(spec);
    f(s);
    commit(s);
  };

  if (!sel) {
    return (
      <div>
        <div className="panel-title">Room {spec.id}</div>
        <Row label="Wall height (m)"><Num value={spec.wall_h ?? 3.2} onChange={(v) => edit((s) => (s.wall_h = v))} /></Row>
        <Row label="Floor colour"><Colour value={spec.colors?.floor} onChange={(v) => edit((s) => ((s.colors ??= {}).floor = v))} /></Row>
        <Row label="Wall colour"><Colour value={spec.colors?.wall} onChange={(v) => edit((s) => ((s.colors ??= {}).wall = v))} /></Row>
        <Row label="Ceiling colour"><Colour value={spec.colors?.ceiling} onChange={(v) => edit((s) => ((s.colors ??= {}).ceiling = v))} /></Row>
        <div className="text-[10px] text-zinc-500 mt-3">Click something in the view or the list to edit it. Select the floor to move its corners.</div>
      </div>
    );
  }

  const poly = polyOf(spec, sel);
  const vertex = poly && "v" in sel && sel.v !== undefined ? (
    <Row label={`Point ${sel.v + 1} (x, z)`}>
      <Vec value={poly[sel.v]} labels={["x", "z"]} onChange={(v) => edit((s) => (polyOf(s, sel)![sel.v!] = [v[0], v[1]]))} />
    </Row>
  ) : null;

  switch (sel.k) {
    case "floor":
      return <div><div className="panel-title">Floor</div>{vertex ?? <div className="text-[10px] text-zinc-500">Click a corner dot to move it; + adds a corner after the selected one.</div>}</div>;
    case "prop": {
      const p = spec.props![sel.i];
      const set = (f: (q: NonNullable<RoomSpec["props"]>[number]) => void) => edit((s) => f(s.props![sel.i]));
      return (
        <div>
          <div className="panel-title">{p.model ? "Model" : p.shape === "cylinder" ? "Cylinder" : "Box"}</div>
          <Row label="Name"><Text value={p.name} onChange={(v) => set((q) => (q.name = v))} /></Row>
          <Row label="Position (base centre)"><Vec value={p.pos} onChange={(v) => set((q) => (q.pos = v as Vec3))} /></Row>
          <Row label={p.shape === "cylinder" ? "Size (diameter, height, -)" : "Size (w, h, d)"}><Vec value={p.size} labels={["w", "h", "d"]} onChange={(v) => set((q) => (q.size = v as Vec3))} /></Row>
          {p.shape !== "cylinder" && <Row label="Yaw (degrees)"><Num value={p.rot ?? 0} step={15} onChange={(v) => set((q) => (v ? (q.rot = v) : delete q.rot))} /></Row>}
          {!p.model && (
            <>
              <Row label="Shape">
                <select className="field" value={p.shape ?? "box"} onChange={(e) => set((q) => (e.target.value === "box" ? delete q.shape : (q.shape = "cylinder")))}>
                  <option value="box">box</option>
                  <option value="cylinder">cylinder</option>
                </select>
              </Row>
              <Row label="Colour (for the greybox and prompting)"><Colour value={p.color} onChange={(v) => set((q) => (q.color = v))} /></Row>
              <Row label="Glow"><Num value={p.emit ?? 0} step={0.5} min={0} onChange={(v) => set((q) => (v ? (q.emit = v) : delete q.emit))} /></Row>
              <Row label="Roughness"><Num value={p.rough ?? 0.6} step={0.05} min={0} max={1} onChange={(v) => set((q) => (q.rough = v))} /></Row>
              <Check label="See-through glass" value={p.glass} onChange={(v) => set((q) => (v ? (q.glass = true) : delete q.glass))} />
            </>
          )}
          <Check label="Blocks walking" value={p.block} onChange={(v) => set((q) => (v ? (q.block = true) : delete q.block))} />
          <Row label="3D model (drawn live, not painted)">
            <select className="field" value={p.model ?? ""} onChange={(e) => set((q) => (e.target.value ? (q.model = e.target.value) : delete q.model))}>
              <option value="">none: a painted shape</option>
              {models.map((m) => <option key={m} value={m}>{m.replace("assets/models/", "")}</option>)}
            </select>
          </Row>
          {p.model && <Row label="Interact event id (X next to it)"><Text value={p.interact} placeholder="e.g. terminal" onChange={(v) => set((q) => (v ? (q.interact = v) : delete q.interact))} /></Row>}
        </div>
      );
    }
    case "light": {
      const l = spec.lights![sel.i];
      const set = (f: (q: NonNullable<RoomSpec["lights"]>[number]) => void) => edit((s) => f(s.lights![sel.i]));
      return (
        <div>
          <div className="panel-title">Light</div>
          <Row label="Position"><Vec value={l.pos} onChange={(v) => set((q) => (q.pos = v as Vec3))} /></Row>
          <Row label="Colour"><Colour value={l.color ?? [1, 1, 1]} onChange={(v) => set((q) => (q.color = v))} /></Row>
          <Row label="Power (greybox, Blender watts)"><Num value={l.power ?? 300} step={25} min={0} onChange={(v) => set((q) => (q.power = v))} /></Row>
          <Row label="Energy (on the characters)"><Num value={l.energy ?? 1} step={0.1} min={0} onChange={(v) => set((q) => (q.energy = v))} /></Row>
          <Row label="Range (m)"><Num value={l.range ?? 8} step={0.5} min={0} onChange={(v) => set((q) => (q.range = v))} /></Row>
          <div className="text-[10px] text-zinc-500">Switch the view to Lit to see the lights live.</div>
        </div>
      );
    }
    case "camera": {
      const c = spec.cameras[sel.i];
      const set = (f: (q: RoomSpec["cameras"][number]) => void) => edit((s) => f(s.cameras[sel.i]));
      return (
        <div>
          <div className="panel-title">Camera {c.id}</div>
          <Row label="Id (its images are cam_<id>…)"><Text value={c.id} onChange={(v) => /^[a-z0-9]{1,16}$/.test(v) && set((q) => (q.id = v))} /></Row>
          <Row label="Position"><Vec value={c.pos} onChange={(v) => set((q) => (q.pos = v as Vec3))} /></Row>
          <Row label="Looks at"><Vec value={c.look} onChange={(v) => set((q) => (q.look = v as Vec3))} /></Row>
          <Row label="Vertical field of view (degrees)"><Num value={c.fov ?? 50} step={1} min={5} max={150} onChange={(v) => set((q) => (q.fov = v))} /></Row>
          {vertex}
          <div className="text-[10px] text-zinc-500">Its zone (blue) is the floor where this camera is the one in use. Click the camera body, its look-at dot or its zone to move them.</div>
        </div>
      );
    }
    case "door": {
      const d = spec.doors![sel.i];
      const set = (f: (q: NonNullable<RoomSpec["doors"]>[number]) => void) => edit((s) => f(s.doors![sel.i]));
      return (
        <div>
          <div className="panel-title">Door</div>
          <Row label="Id"><Text value={d.id} onChange={(v) => set((q) => (q.id = v))} /></Row>
          <Row label="Leads to room">
            <select className="field" value={d.to} onChange={(e) => set((q) => (q.to = e.target.value))}>
              {!rooms.includes(d.to) && <option value={d.to}>{d.to} (missing)</option>}
              {rooms.filter((r) => r !== spec.id).map((r) => <option key={r} value={r}>{r}</option>)}
            </select>
          </Row>
          <Row label="Arrives at spawn">
            <select className="field" value={d.spawn} onChange={(e) => set((q) => (q.spawn = e.target.value))}>
              {!targetSpawns.includes(d.spawn) && <option value={d.spawn}>{d.spawn} (missing)</option>}
              {targetSpawns.map((s) => <option key={s} value={s}>{s}</option>)}
            </select>
          </Row>
          {vertex}
          <div className="text-[10px] text-zinc-500">The green zone is where she stands to open it with X. It stays on the floor or at most halfway through a wall. Door paintings: {spec.id}_door_{sel.i + 1}.png and _frame.png.</div>
        </div>
      );
    }
    case "spawn": {
      const s0 = spec.spawns![sel.key];
      return (
        <div>
          <div className="panel-title">Spawn</div>
          <Row label="Name (doors arrive here)">
            <Text value={sel.key} onChange={(v) => /^[a-z][a-z0-9_]{0,31}$/.test(v) && !spec.spawns![v] && edit((s) => {
              s.spawns![v] = s.spawns![sel.key];
              delete s.spawns![sel.key];
            })} />
          </Row>
          <Row label="x, z, facing (degrees, 0 = toward the viewer)">
            <Vec value={s0} labels={["x", "z", "yaw"]} onChange={(v) => edit((s) => (s.spawns![sel.key] = [v[0], v[1], v[2]]))} />
          </Row>
        </div>
      );
    }
    case "enemy": {
      const e = spec.enemies![sel.i];
      return (
        <div>
          <div className="panel-title">Enemy</div>
          <Row label="Kind">
            <select className="field" value={e.kind} onChange={(ev) => edit((s) => (s.enemies![sel.i].kind = ev.target.value))}>
              {ENEMY_KINDS.map((k) => <option key={k}>{k}</option>)}
            </select>
          </Row>
          <Row label="x, z"><Vec value={e.pos} labels={["x", "z"]} onChange={(v) => edit((s) => (s.enemies![sel.i].pos = [v[0], v[1]]))} /></Row>
          <Row label="Facing (degrees)"><Num value={e.yaw ?? 0} step={15} onChange={(v) => edit((s) => (s.enemies![sel.i].yaw = v))} /></Row>
        </div>
      );
    }
    case "area": {
      const a = spec.enemy_areas![sel.i];
      return (
        <div>
          <div className="panel-title">Enemy spawn area</div>
          <Row label="Kinds (any of)">
            {ENEMY_KINDS.map((k) => (
              <Check key={k} label={k} value={a.kinds.includes(k)} onChange={(on) => edit((s) => {
                const q = s.enemy_areas![sel.i];
                q.kinds = on ? [...new Set([...q.kinds, k])] : q.kinds.filter((x) => x !== k);
                if (q.kinds.length === 0) q.kinds = [k];
              })} />
            ))}
          </Row>
          <Row label="How many"><Num value={a.count} step={1} min={0} max={50} onChange={(v) => edit((s) => (s.enemy_areas![sel.i].count = Math.round(v)))} /></Row>
          {vertex}
          <div className="text-[10px] text-zinc-500">Each visit, this many appear at random spots inside the red area.</div>
        </div>
      );
    }
    case "item": {
      const it = spec.items![sel.i];
      return (
        <div>
          <div className="panel-title">Item</div>
          <Row label="Kind">
            <select className="field" value={it.kind} onChange={(ev) => edit((s) => (s.items![sel.i].kind = ev.target.value))}>
              {ITEM_KINDS.map((k) => <option key={k}>{k}</option>)}
            </select>
          </Row>
          <Row label="Position"><Vec value={it.pos} onChange={(v) => edit((s) => (s.items![sel.i].pos = v as Vec3))} /></Row>
          <Row label="Yaw (degrees)"><Num value={it.yaw ?? 0} step={15} onChange={(v) => edit((s) => (s.items![sel.i].yaw = v))} /></Row>
          <div className="text-[10px] text-zinc-500">She picks it up with X when she stands close, facing it.</div>
        </div>
      );
    }
    case "glass": {
      const g = spec.glass_areas![sel.i];
      return (
        <div>
          <div className="panel-title">See-through area</div>
          <Row label="Position (base centre)"><Vec value={g.pos} onChange={(v) => edit((s) => (s.glass_areas![sel.i].pos = v as Vec3))} /></Row>
          <Row label="Size"><Vec value={g.size} labels={["w", "h", "d"]} onChange={(v) => edit((s) => (s.glass_areas![sel.i].size = v as Vec3))} /></Row>
          <Row label="Yaw (degrees)"><Num value={g.rot ?? 0} step={15} onChange={(v) => edit((s) => (v ? (s.glass_areas![sel.i].rot = v) : delete s.glass_areas![sel.i].rot))} /></Row>
          <div className="text-[10px] text-zinc-500">Not drawn in the backdrop: where it covers the view, characters behind show through (the glass mask).</div>
        </div>
      );
    }
  }
}
