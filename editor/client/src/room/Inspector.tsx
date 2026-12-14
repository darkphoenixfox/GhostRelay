import { useEffect, useState } from "react";
import {
  Aperture, ArrowUpDown, Blend, Box, BrickWall, Camera, Compass, Crosshair, Cylinder, DoorOpen, Droplets, Eye, Footprints, Gem, Glasses, Grid2x2,
  Hash, Hand, KeyRound, Lightbulb, Lock, LockOpen, Link, ListChecks, MapPin, Move3d, Package, Palette, Pentagon, Plus, Radius, Ruler, Shield, Skull, Sparkles, Square, Sun, Tag, Trash2, TriangleAlert, Users, Waves, Zap,
} from "lucide-react";
import { api, type Files } from "../api";
import DoorFitter from "./DoorFitter";
import { ENEMY_KINDS, harshCuts, HOLD_KINDS, ITEM_KINDS, type DoorLock, type Effect, type Need, REFLECT_FIELDS, REFLECT_ID_RE, REFLECT_MAX, reflectFile, reflectSurfaces, type RoomSpec, type Vec3 } from "../../../shared/schema.ts";
import { clone, polyOf, type Sel } from "./model";
import { previewState } from "./scene";
import { ColorField, Hint, Section, Segmented, Select, Slider, TextField, Toggle, VecField } from "../ui";

interface Props {
  spec: RoomSpec;
  sel: Sel;
  commit: (s: RoomSpec) => void;
  /** Shows a change live without putting it in the undo history (while dragging a slider). */
  preview: (s: RoomSpec) => void;
  rooms: string[];
  models: string[];
  files: Files;
  setFiles: (f: Files) => void;
  onStatus: (msg: string) => void;
}

const YAW = { min: -180, max: 180, step: 15, unit: "°" } as const;

/** The note on locked things (D-068, D-077), with its Unlock button. */
function LockNote({ text, onUnlock }: { text: string; onUnlock: () => void }) {
  return (
    <div className="mx-2 mt-2 flex items-center gap-2 rounded border border-amber-700/60 bg-amber-950/40 px-2 py-1.5 text-[11px] text-amber-300">
      <Lock size={13} className="shrink-0" />
      <span className="flex-1">{text}</span>
      <button className="btn !h-5 !py-0" onClick={onUnlock}><LockOpen size={12} /> Unlock</button>
    </div>
  );
}

/** Greys out and blocks the fields a lock covers. */
const Frozen = ({ on, children }: { on?: boolean; children: React.ReactNode }) => (
  <div className={on ? "pointer-events-none opacity-50 select-none" : ""} aria-disabled={!!on}>{children}</div>
);
const normYaw = (v: number) => ((((v + 180) % 360) + 360) % 360) - 180;

/** The selection's fields (D-061): grouped in sections, bounded values as
 *  sliders, positions as drag fields with axis colours. */
export default function Inspector({ spec, sel, commit, preview, rooms, models, files, setFiles, onStatus }: Props) {
  const [targetSpawns, setTargetSpawns] = useState<string[]>([]);
  const door = sel?.k === "door" ? spec.doors?.[sel.i] : undefined;
  useEffect(() => {
    if (!door?.to) return setTargetSpawns([]);
    api.room(door.to).then((r) => setTargetSpawns(Object.keys(r.spec.spawns ?? {}))).catch(() => setTargetSpawns([]));
  }, [door?.to]);

  /** A field's pair of callbacks: f edits a copy of the spec; onChange commits, onPreview only shows. */
  function bind<T>(f: (s: RoomSpec, v: T) => void) {
    const run = (to: (s: RoomSpec) => void) => (v: T) => {
      const s = clone(spec);
      f(s, v);
      to(s);
    };
    return { onChange: run(commit), onPreview: run(preview) };
  }
  const yaw = (get: (s: RoomSpec) => { rot?: number; yaw?: number }, key: "rot" | "yaw") =>
    bind<number>((s, v) => {
      const o = get(s) as Record<string, number>;
      if (v || key === "yaw") o[key] = normYaw(v);
      else delete o[key];
    });

  if (!sel) {
    // Reflective surfaces (D-104): the floor, and up to three more, each with its own look.
    const surfaces = reflectSurfaces(spec);
    const R = (i: number, f: (q: NonNullable<RoomSpec["reflect"]>[number], v: any) => void) =>
      bind<any>((s, v) => {
        s.reflect = reflectSurfaces(s).map((q) => ({ ...q }));
        f(s.reflect[i], v);
      });
    const addSurface = () => {
      const s = clone(spec);
      s.reflect = reflectSurfaces(s).map((q) => ({ ...q }));
      let n = s.reflect.length + 1;
      while (s.reflect.some((q) => q.id === `surface${n}`)) n++;
      s.reflect.push({ id: `surface${n}` });
      commit(s);
    };
    return (
      <>
      <Section icon={BrickWall} title={`Room ${spec.id}`}>
        <Slider icon={ArrowUpDown} label="Wall height" unit=" m" min={2} max={8} step={0.1} value={spec.wall_h ?? 3.2}
          {...bind<number>((s, v) => (s.wall_h = v))} />
        <ColorField icon={Palette} label="Floor colour" value={spec.colors?.floor} {...bind<Vec3>((s, v) => ((s.colors ??= {}).floor = v))} />
        <ColorField icon={Palette} label="Wall colour" value={spec.colors?.wall} {...bind<Vec3>((s, v) => ((s.colors ??= {}).wall = v))} />
        <ColorField icon={Palette} label="Ceiling colour" value={spec.colors?.ceiling} {...bind<Vec3>((s, v) => ((s.colors ??= {}).ceiling = v))} />
        <Hint>Click something in the view or the outliner to edit it. Select the floor to move its corners; reshape the whole room on the map.</Hint>
      </Section>
      {surfaces.map((r, i) => (
        <Section key={i} icon={Waves} title={`Reflections: ${r.id}`} open={i === 0}
          actions={r.id !== "floor" ? (
            <button className="text-zinc-400 hover:text-rose-300 p-1" title={`Remove the surface ${r.id} (its masks stay in the folder)`} aria-label={`Remove reflective surface ${r.id}`}
              onClick={() => { const s = clone(spec); s.reflect = reflectSurfaces(s).filter((_, j) => j !== i); commit(s); }}><Trash2 size={12} /></button>
          ) : undefined}>
          {r.id !== "floor" && (
            <TextField icon={Hash} label="Name" tip="Lower-case letters and digits. Its masks are cam_<camera>_reflect_<name>.png: renaming it does not rename them" value={r.id}
              {...R(i, (q, v) => REFLECT_ID_RE.test(v) && v !== "floor" && !surfaces.some((o, j) => j !== i && o.id === v) && (q.id = v))} />
          )}
          {REFLECT_FIELDS.map((f) => (
            <Slider key={f.k} icon={Waves} label={f.label} tip={f.tip} min={f.min} max={f.max} step={f.step} unit={f.unit}
              value={r[f.k] ?? f.def} {...R(i, (q, v) => (q[f.k] = v))} />
          ))}
          <Hint>Upload its mask for each camera in Backdrops ({reflectFile("<camera>", r.id)}): black is matt, lighter reflects more. Save the room and a running game shows the new values.</Hint>
        </Section>
      ))}
      {surfaces.length < REFLECT_MAX && (
        <div className="p-2">
          <button className="btn w-full justify-center h-7" onClick={addSurface} aria-label="Add reflective surface"><Waves size={13} /> Add reflective surface</button>
          <Hint>For surfaces with a different look, such as a puddle, a metal plate or a mirror on a wall: it gets its own sliders and its own mask per camera.</Hint>
        </div>
      )}
      </>
    );
  }

  const poly = polyOf(spec, sel);
  const vertex = poly && "v" in sel && sel.v !== undefined ? (
    <Section icon={Pentagon} title={`Point ${sel.v + 1}`}>
      <VecField icon={MapPin} label="Position" axes={["x", "z"]} value={poly[sel.v]}
        {...bind<number[]>((s, v) => (polyOf(s, sel)![sel.v!] = [v[0], v[1]]))} />
    </Section>
  ) : poly && "e" in sel && sel.e !== undefined ? (
    <Section icon={Pentagon} title={`Side ${sel.e + 1}`}>
      <Hint>Drag the bar in the view to move this side in or out; its two corners go with it.</Hint>
    </Section>
  ) : null;

  switch (sel.k) {
    case "floor":
      return (
        <>
          <Section icon={Pentagon} title="Floor">
            <ColorField icon={Palette} label="Floor colour" tip="A plain colour in the greybox: name the floor you want in the painting prompt"
              value={spec.colors?.floor} {...bind<Vec3>((s, v) => ((s.colors ??= {}).floor = v))} />
            <Hint>Click a corner dot to move it; “+ point” adds a corner after the selected one.</Hint>
          </Section>
          {vertex}
        </>
      );
    case "prop": {
      const p = spec.props![sel.i];
      const P = (f: (q: NonNullable<RoomSpec["props"]>[number], v: any) => void) => bind<any>((s, v) => f(s.props![sel.i], v));
      const cyl = p.shape === "cylinder";
      const lockNote = p.locked ? (
        <LockNote text="Locked: it's painted into a backdrop. Duplicate it to place a copy elsewhere." onUnlock={() => P((q) => delete q.locked).onChange(null)} />
      ) : null;
      return (
        <>
          {lockNote}
          <div className={p.locked ? "pointer-events-none opacity-50 select-none" : ""} aria-disabled={!!p.locked}>
          <Section icon={p.model ? Package : cyl ? Cylinder : Box} title={p.model ? "3D model" : cyl ? "Cylinder" : "Box"}>
            <TextField icon={Tag} label="Name" value={p.name} {...P((q, v) => (q.name = v))} />
            {!p.model && (
              <Segmented value={cyl ? "cylinder" : "box"} onChange={(v) => P((q) => (v === "box" ? delete q.shape : (q.shape = "cylinder"))).onChange(v)}
                options={[{ v: "box", icon: Box, label: "Box" }, { v: "cylinder", icon: Cylinder, label: "Cylinder" }]} />
            )}
          </Section>
          <Section icon={Move3d} title="Transform">
            <VecField icon={MapPin} label="Position (base centre)" unit="" value={p.pos} {...P((q, v) => (q.pos = v))} />
            <VecField icon={Ruler} label={cyl ? "Size (diameter, height)" : "Size"} axes={cyl ? ["⌀", "h"] : ["w", "h", "d"]} min={0.02}
              value={cyl ? [p.size[0], p.size[1]] : p.size}
              {...P((q, v) => (q.size = cyl ? [v[0], v[1], v[0]] : v))} />
            {!cyl && <Slider icon={Compass} label="Turn" {...YAW} value={p.rot ?? 0} {...yaw((s) => s.props![sel.i], "rot")} />}
          </Section>
          {!p.model && (
            <Section icon={Palette} title="Look">
              <ColorField icon={Palette} label="Colour" tip="Flat colour in the greybox: name it in the painting prompt" value={p.color} {...P((q, v) => (q.color = v))} />
              <Slider icon={Sparkles} label="Glow" min={0} max={20} step={0.5} value={p.emit ?? 0} lo="none" hi="lamp"
                {...P((q, v) => (v ? (q.emit = v) : delete q.emit))} />
              <Slider icon={Droplets} label="Roughness" min={0} max={1} step={0.05} value={p.rough ?? 0.6} lo="glossy" hi="matte"
                {...P((q, v) => (q.rough = v))} />
            </Section>
          )}
          <Section icon={Shield} title="Behaviour">
            <div className="grid grid-cols-1 gap-1">
              <Toggle icon={Shield} label="Blocks walking" value={p.block} onChange={(v) => P((q) => (v ? (q.block = true) : delete q.block)).onChange(v)} />
              {!p.model && <Toggle icon={Glasses} label="See-through glass" tip="Characters behind it show through" value={p.glass}
                onChange={(v) => P((q) => (v ? (q.glass = true) : delete q.glass)).onChange(v)} />}
            </div>
            <Select icon={Package} label="3D model" tip="Drawn live in the game, not painted into the backdrop" value={p.model ?? ""}
              options={[{ v: "", label: "none: a painted shape" }, ...models.map((m) => ({ v: m, label: m.replace("assets/models/", "") }))]}
              onChange={(v) => P((q) => (v ? (q.model = v) : delete q.model)).onChange(v)} />
            {p.model && <TextField icon={Hand} label="Interact event" tip="X next to it raises this event id" value={p.interact} placeholder="e.g. terminal"
              {...P((q, v) => (v ? (q.interact = v) : delete q.interact))} />}
          </Section>
          </div>
        </>
      );
    }
    case "light": {
      const l = spec.lights![sel.i];
      const L = (f: (q: NonNullable<RoomSpec["lights"]>[number], v: any) => void) => bind<any>((s, v) => f(s.lights![sel.i], v));
      return (
        <>
          {l.locked && <LockNote text="Locked: the paintings are lit by it. Its in-game energy and range can still change." onUnlock={() => L((q) => delete q.locked).onChange(null)} />}
          <Frozen on={l.locked}>
          <Section icon={Lightbulb} title="Light">
            <TextField icon={Tag} label="Name" value={l.name} placeholder={`light ${sel.i + 1}`} {...L((q, v) => (v ? (q.name = v) : delete q.name))} />
            <VecField icon={MapPin} label="Position" value={l.pos} {...L((q, v) => (q.pos = v))} />
            <ColorField icon={Palette} label="Colour" value={l.color ?? [1, 1, 1]} {...L((q, v) => (q.color = v))} />
          </Section>
          </Frozen>
          <Section icon={Sun} title="Strength">
            <Frozen on={l.locked}>
            <Slider icon={Zap} label="Power (greybox)" tip="Blender watts: how bright the exported greybox is" min={0} max={2000} step={25} unit=" W"
              value={l.power ?? 300} {...L((q, v) => (q.power = v))} />
            </Frozen>
            <Slider icon={Sun} label="Energy (characters)" tip="How strongly it lights her and the zombies in the game" min={0} max={5} step={0.1}
              value={l.energy ?? 1} {...L((q, v) => (q.energy = v))} />
            <Slider icon={Radius} label="Range" min={0.5} max={30} step={0.5} unit=" m" value={l.range ?? 8} {...L((q, v) => (q.range = v))} />
            <Hint>Switch shading to Lit to see the lights live.</Hint>
          </Section>
        </>
      );
    }
    case "camera": {
      const c = spec.cameras[sel.i];
      const C = (f: (q: RoomSpec["cameras"][number], v: any) => void) => bind<any>((s, v) => f(s.cameras[sel.i], v));
      // Harsh cuts (D-099): cameras next to this one that face nearly the other way.
      const harsh = harshCuts(spec).filter((h) => h.a === sel.i || h.b === sel.i);
      return (
        <>
          {harsh.map((h) => {
            const o = spec.cameras[h.a === sel.i ? h.b : h.a];
            return (
              <div key={o.id} className="mx-2 mt-2 flex gap-2 rounded border border-amber-700/60 bg-amber-950/40 px-2 py-1.5 text-[11px] text-amber-300">
                <TriangleAlert size={13} className="mt-0.5 shrink-0" />
                <span>Harsh cut: faces {h.deg}° away from camera {o.id}, whose zone adjoins this one. She keeps her direction through the cut, but steering feels mirrored until the stick is let go.</span>
              </div>
            );
          })}
          {c.locked && <LockNote text="Locked: its backdrop is painted, so its framing stays. Its zone can still change." onUnlock={() => C((q) => delete q.locked).onChange(null)} />}
          <Frozen on={c.locked}>
          <Section icon={Camera} title={`Camera ${c.id}`}>
            <TextField icon={Hash} label="Id" tip="Its images are cam_<id>.png, _depth, _paint…" value={c.id}
              {...C((q, v) => /^[a-z0-9]{1,16}$/.test(v) && (q.id = v))} />
            <VecField icon={MapPin} label="Position" value={c.pos} {...C((q, v) => (q.pos = v))} />
            <Toggle icon={Crosshair} label="Aim at the middle of its zone" tip="The look-at point follows the zone's middle as you move or reshape the zone; set its height below"
              value={c.aim_zone} onChange={(on) => C((q) => (on ? (q.aim_zone = true) : delete q.aim_zone)).onChange(on)} />
            {c.aim_zone ? (
              <Slider icon={ArrowUpDown} label="Look height" tip="How high above the zone's middle it looks" min={0} max={3} step={0.05} unit=" m"
                value={c.look[1]} {...C((q, v) => (q.look = [q.look[0], v, q.look[2]]))} />
            ) : (
              <VecField icon={Crosshair} label="Looks at" value={c.look} {...C((q, v) => (q.look = v))} />
            )}
            <Slider icon={Aperture} label="Field of view" tip="Vertical, in degrees" min={10} max={120} step={1} unit="°" lo="tele" hi="wide"
              value={c.fov ?? 50} {...C((q, v) => (q.fov = v))} />
            <Hint>Its zone (blue) is the floor where this camera is in use. Click the body, the look-at dot or the zone to move them.</Hint>
          </Section>
          </Frozen>
          {vertex}
        </>
      );
    }
    case "door": {
      const d = spec.doors![sel.i];
      const D = (f: (q: NonNullable<RoomSpec["doors"]>[number], v: any) => void) => bind<any>((s, v) => f(s.doors![sel.i], v));
      return (
        <>
          <Section icon={DoorOpen} title="Door">
            <TextField icon={Tag} label="Id" value={d.id} {...D((q, v) => (q.id = v))} />
            <Select icon={Link} label="Leads to room" value={d.to}
              options={[...(!rooms.includes(d.to) ? [{ v: d.to, label: `${d.to} (missing)` }] : []), ...rooms.filter((r) => r !== spec.id).map((r) => ({ v: r }))]}
              onChange={D((q, v) => (q.to = v)).onChange} />
            <Select icon={Footprints} label="Arrives at spawn" value={d.spawn}
              options={[...(!targetSpawns.includes(d.spawn) ? [{ v: d.spawn, label: `${d.spawn} (missing)` }] : []), ...targetSpawns.map((s) => ({ v: s }))]}
              onChange={D((q, v) => (q.spawn = v)).onChange} />
            <Hint>The green zone is where she stands to open it with X. It stays on the floor or at most halfway through a wall.</Hint>
          </Section>
          <Section icon={Lock} title="Lock">
            <Segmented value={d.lock?.kind ?? "none"} onChange={(v) => D((q) => {
              if (v === "none") delete q.lock;
              else if (v === "pin") q.lock = { kind: "pin", code: q.lock?.kind === "pin" ? q.lock.code : "0000" };
              else q.lock = { kind: "item", item: q.lock?.kind === "item" ? q.lock.item : "keycard" };
            }).onChange(v)} options={[{ v: "none", icon: LockOpen, label: "Open" }, { v: "pin", icon: Hash, label: "PIN code" }, { v: "item", icon: KeyRound, label: "Needs item" }]} />
            {d.lock?.kind === "pin" && (
              <TextField icon={Hash} label="Code" tip="3 to 8 digits, typed on the door's keypad" value={d.lock.code}
                onChange={(v) => /^\d{0,8}$/.test(v) && v.length >= 3 && D((q) => (q.lock = { kind: "pin", code: v })).onChange(v)} />
            )}
            {d.lock?.kind === "item" && (
              <Select icon={KeyRound} label="Item" value={d.lock.item} options={ITEM_KINDS.map((k) => ({ v: k }))}
                onChange={D((q, v) => (q.lock = { kind: "item", item: v })).onChange} />
            )}
            <Hint>{d.lock?.kind === "pin" ? "X at the door brings up its keypad; once the code is typed it stays open." : d.lock?.kind === "item" ? "It opens once she carries the item, and stays open." : "Opens with X."}</Hint>
          </Section>
          <Section icon={ListChecks} title="Conditions" count={(d.needs ?? []).length}>
            <NeedsEditor value={d.needs ?? []} onChange={(v) => D((q) => { if (v.length) q.needs = v; else delete q.needs; }).onChange(undefined)} />
            <Hint>Checked before the lock, in order. The first one not met stops her, and she says its line.</Hint>
          </Section>
          <DoorFitter room={spec.id} index={sel.i} doorId={d.id} look={d.look} files={files} setFiles={setFiles} onStatus={onStatus}
            setLook={(look, only) => {
              const s = clone(spec);
              s.doors![sel.i].look = look;
              (only ? preview : commit)(s);
            }} />
          {vertex}
        </>
      );
    }
    case "spawn": {
      const s0 = spec.spawns![sel.key];
      return (
        <Section icon={Footprints} title="Spawn">
          <TextField icon={Tag} label="Name" tip="Doors in other rooms arrive here by this name" value={sel.key}
            onChange={(v) => /^[a-z][a-z0-9_]{0,31}$/.test(v) && !spec.spawns![v] && commit((() => {
              const s = clone(spec);
              s.spawns![v] = s.spawns![sel.key];
              delete s.spawns![sel.key];
              return s;
            })())} />
          <VecField icon={MapPin} label="Position" axes={["x", "z"]} value={[s0[0], s0[1]]}
            {...bind<number[]>((s, v) => (s.spawns![sel.key] = [v[0], v[1], s0[2]]))} />
          <Slider icon={Compass} label="Facing" tip="0° = toward the viewer (+z), 90° = +x" {...YAW} value={normYaw(s0[2])}
            {...bind<number>((s, v) => (s.spawns![sel.key] = [s0[0], s0[1], normYaw(v)]))} />
        </Section>
      );
    }
    case "enemy": {
      const e = spec.enemies![sel.i];
      return (
        <Section icon={Skull} title="Enemy">
          <Select icon={Skull} label="Kind" value={e.kind} options={ENEMY_KINDS.map((k) => ({ v: k }))}
            onChange={bind<string>((s, v) => (s.enemies![sel.i].kind = v)).onChange} />
          <VecField icon={MapPin} label="Position" axes={["x", "z"]} value={e.pos} {...bind<number[]>((s, v) => (s.enemies![sel.i].pos = [v[0], v[1]]))} />
          <Slider icon={Compass} label="Facing" {...YAW} value={normYaw(e.yaw ?? 0)} {...yaw((s) => s.enemies![sel.i], "yaw")} />
        </Section>
      );
    }
    case "area": {
      const a = spec.enemy_areas![sel.i];
      return (
        <>
          <Section icon={Grid2x2} title="Enemy spawn area">
            <div className="flex flex-col gap-1">
              {ENEMY_KINDS.map((k) => (
                <Toggle key={k} icon={Skull} label={k} value={a.kinds.includes(k)} onChange={(on) => commit((() => {
                  const s = clone(spec);
                  const q = s.enemy_areas![sel.i];
                  q.kinds = on ? [...new Set([...q.kinds, k])] : q.kinds.filter((x) => x !== k);
                  if (q.kinds.length === 0) q.kinds = [k];
                  return s;
                })())} />
              ))}
            </div>
            <Slider icon={Users} label="How many" min={0} max={20} step={1} value={a.count}
              {...bind<number>((s, v) => (s.enemy_areas![sel.i].count = Math.round(v)))} />
            <Hint>Each visit, this many appear at random spots inside the red area, clear of scenery and of the door she came in by.</Hint>
          </Section>
          {vertex}
        </>
      );
    }
    case "item": {
      const it = spec.items![sel.i];
      return (
        <>
        <Section icon={Gem} title="Item">
          <Select icon={Gem} label="Kind" value={it.kind} options={ITEM_KINDS.map((k) => ({ v: k }))}
            onChange={bind<string>((s, v) => (s.items![sel.i].kind = v)).onChange} />
          <VecField icon={MapPin} label="Position" value={it.pos} {...bind<number[]>((s, v) => (s.items![sel.i].pos = v as Vec3))} />
          <Slider icon={Compass} label="Turn" {...YAW} value={normYaw(it.yaw ?? 0)} {...yaw((s) => s.items![sel.i], "yaw")} />
          <Segmented value={it.mode ?? "collect"} onChange={(v) => bind<string>((s, m) => {
            if (m === "interact") s.items![sel.i].mode = "interact";
            else delete s.items![sel.i].mode;
          }).onChange(v)} options={[{ v: "collect", icon: Gem, label: "Collectible" }, { v: "interact", icon: Hand, label: "Interactable" }]} />
          {it.mode === "interact" && (
            <label className="flex flex-col gap-1">
              <span className="text-[11px] text-zinc-400">What it shows (optional) · _between underscores_ = written on it, in cyan</span>
              <textarea className="field min-h-24 font-mono text-[11px]" value={it.read} aria-label="What it shows"
                onChange={(e) => bind<string>((s, v) => (s.items![sel.i].read = v)).onChange(e.target.value)} />
            </label>
          )}
          <Select icon={Gem} label="Holds" value={it.holds ?? ""} options={[{ v: "", label: "nothing" }, ...HOLD_KINDS.map((k) => ({ v: k }))]}
            onChange={bind<string>((s, v) => {
              if (v) s.items![sel.i].holds = v;
              else delete s.items![sel.i].holds;
            }).onChange} />
          <Hint>{it.holds ? "A container: it stays where it is. With X she opens it (past its lock, if it has one) and is offered what it holds." : it.mode === "interact" ? "It stays where it is: with X, standing close and facing it, she looks at it and reads what it shows." : "Collectible: with X, standing close and facing it, she picks it up into her inventory."}</Hint>
        </Section>
        <Section icon={Lock} title="Lock">
          <LockFields lock={it.lock} set={(l) => bind<void>((s) => { if (l) s.items![sel.i].lock = l; else delete s.items![sel.i].lock; }).onChange()} />
          <Hint>{it.lock?.kind === "pin" ? "X brings up its keypad; once the code is typed it stays open." : it.lock?.kind === "item" ? "It opens once she carries the item, and stays open. She keeps the item." : "Not locked."}</Hint>
        </Section>
        <Section icon={ListChecks} title="Conditions" count={(it.needs ?? []).length}>
          <NeedsEditor value={it.needs ?? []} onChange={(v) => bind<void>((s) => { if (v.length) s.items![sel.i].needs = v; else delete s.items![sel.i].needs; }).onChange()} />
        </Section>
        <Section icon={Zap} title="When taken or used" count={(it.effects ?? []).length}>
          <EffectsEditor value={it.effects ?? []} doors={(spec.doors ?? []).map((d) => d.id)}
            onChange={(v) => bind<void>((s) => { if (v.length) s.items![sel.i].effects = v; else delete s.items![sel.i].effects; }).onChange()} />
          <Hint>These happen when she picks it up, takes what it holds, or (if it only stays there) each time she uses it.</Hint>
        </Section>
        {(it.holds || it.lock) && (
          <Section icon={Eye} title="Look by state">
            {(["opened", "emptied"] as const).filter((k) => k === "opened" ? !!it.lock : !!it.holds).map((k) => (
              <Select key={k} icon={Eye} label={k === "opened" ? "Once opened" : "Once emptied"} value={it.look?.[k] ?? "same"}
                options={[{ v: "same", label: "no change" }, { v: "dark_glass", label: "its glass goes dark" }, { v: "hidden", label: "hidden" }, ...ITEM_KINDS.filter((x) => x !== it.kind).map((x) => ({ v: x, label: `model: ${x}` }))]}
                onChange={bind<string>((s, v) => {
                  const look = { ...(s.items![sel.i].look ?? {}) };
                  if (v === "same") delete look[k]; else look[k] = v;
                  if (Object.keys(look).length) s.items![sel.i].look = look; else delete s.items![sel.i].look;
                }).onChange} />
            ))}
            <span className="text-[11px] text-zinc-400">Show in the view as</span>
            <Segmented value={previewState.value} onChange={(v) => { previewState.value = v; preview(clone(spec)); }}
              options={[{ v: "placed", label: "Placed" }, { v: "opened", label: "Opened" }, { v: "emptied", label: "Emptied" }]} />
            <Hint>In the game the picture goes briefly to black while a look changes. The view switch here is only for looking; it is not saved.</Hint>
          </Section>
        )}
        </>
      );
    }
    case "glass": {
      const g = spec.glass_areas![sel.i];
      return (
        <Section icon={Square} title="See-through area">
          <VecField icon={MapPin} label="Position (base centre)" value={g.pos} {...bind<number[]>((s, v) => (s.glass_areas![sel.i].pos = v as Vec3))} />
          <VecField icon={Ruler} label="Size" axes={["w", "h", "d"]} min={0.02} value={g.size} {...bind<number[]>((s, v) => (s.glass_areas![sel.i].size = v as Vec3))} />
          <Slider icon={Compass} label="Turn" {...YAW} value={g.rot ?? 0} {...yaw((s) => s.glass_areas![sel.i], "rot")} />
          <Hint><Blend size={10} className="inline" /> Not drawn in the backdrop: where it covers the view, characters behind show through (the glass mask).</Hint>
        </Section>
      );
    }
  }
}


/** A lock (D-085, D-124): none, a PIN typed on a keypad, or an item she carries. */
function LockFields({ lock, set }: { lock: DoorLock | undefined; set: (l: DoorLock | undefined) => void }) {
  return (
    <>
      <Segmented value={lock?.kind ?? "none"} onChange={(v) => set(v === "none" ? undefined : v === "pin" ? { kind: "pin", code: lock?.kind === "pin" ? lock.code : "0000" } : { kind: "item", item: lock?.kind === "item" ? lock.item : "keycard" })}
        options={[{ v: "none", icon: LockOpen, label: "Open" }, { v: "pin", icon: Hash, label: "PIN code" }, { v: "item", icon: KeyRound, label: "Needs item" }]} />
      {lock?.kind === "pin" && (
        <TextField icon={Hash} label="Code" tip="3 to 8 digits, typed on its keypad" value={lock.code}
          onChange={(v) => /^\d{3,8}$/.test(v) && set({ kind: "pin", code: v })} />
      )}
      {lock?.kind === "item" && (
        <Select icon={KeyRound} label="Item" value={lock.item} options={ITEM_KINDS.map((k) => ({ v: k }))} onChange={(v) => set({ kind: "item", item: v })} />
      )}
    </>
  );
}

const ID_OK = /^[a-z][a-z0-9_]{0,31}$/;
const rowBox = "flex flex-col gap-1 rounded border border-zinc-800 p-1.5";
function AddRow({ label, onClick }: { label: string; onClick: () => void }) {
  return <button className="flex items-center gap-1 text-[11px] text-cyan-300 hover:text-cyan-200 self-start" onClick={onClick}><Plus size={12} />{label}</button>;
}
function RowHead<T extends string>({ value, options, onChange, onRemove }: { value: T; options: { v: T; label: string }[]; onChange: (v: T) => void; onRemove: () => void }) {
  return (
    <div className="flex items-center gap-1">
      <select className="field flex-1 text-[11px]" aria-label="Kind" value={value} onChange={(e) => onChange(e.target.value as T)}>
        {options.map((o) => <option key={o.v} value={o.v}>{o.label}</option>)}
      </select>
      <button title="Remove" aria-label="Remove" className="text-zinc-500 hover:text-red-400" onClick={onRemove}><Trash2 size={13} /></button>
    </div>
  );
}

/** The conditions on a door or an item (D-124). */
function NeedsEditor({ value, onChange }: { value: Need[]; onChange: (v: Need[]) => void }) {
  const put = (i: number, n: Need) => onChange(value.map((x, j) => (j === i ? n : x)));
  return (
    <>
      {value.map((n, i) => (
        <div key={i} className={rowBox}>
          <RowHead value={n.kind} options={[{ v: "armor", label: "She wears her armor" }, { v: "flag", label: "A flag is set" }, { v: "item", label: "She carries an item" }]}
            onChange={(k) => put(i, { ...(k === "armor" ? { kind: "armor" } : k === "flag" ? { kind: "flag", flag: "flag" } : { kind: "item", item: "keycard" }), ...(n.say ? { say: n.say } : {}) } as Need)}
            onRemove={() => onChange(value.filter((_, j) => j !== i))} />
          {n.kind === "flag" && <TextField icon={Tag} label="Flag" tip="A name: small letters, digits and _" value={n.flag} onChange={(v) => ID_OK.test(v) && put(i, { ...n, flag: v })} />}
          {n.kind === "item" && <Select icon={KeyRound} label="Item" value={n.item} options={ITEM_KINDS.map((k) => ({ v: k }))} onChange={(v) => put(i, { ...n, item: v })} />}
          <TextField label="She says" tip="Her line when this is not met; empty = a stock line" value={n.say ?? ""} placeholder="I can't do that yet."
            onChange={(v) => { const { say: _old, ...rest } = n; put(i, (v ? { ...rest, say: v } : rest) as Need); }} />
        </div>
      ))}
      <AddRow label="Add a condition" onClick={() => onChange([...value, { kind: "armor" }])} />
    </>
  );
}

/** What an item does when taken or used (D-124). */
function EffectsEditor({ value, doors, onChange }: { value: Effect[]; doors: string[]; onChange: (v: Effect[]) => void }) {
  const put = (i: number, e: Effect) => onChange(value.map((x, j) => (j === i ? e : x)));
  return (
    <>
      {value.map((e, i) => (
        <div key={i} className={rowBox}>
          <RowHead value={e.kind} options={[{ v: "flag", label: "Set a flag" }, { v: "unlock", label: "Unlock a door" }, { v: "armor", label: "Her armor" }, { v: "say", label: "She says" }, { v: "picture", label: "Show a picture" }]}
            onChange={(k) => put(i, k === "flag" ? { kind: "flag", flag: "flag" } : k === "unlock" ? { kind: "unlock", door: doors[0] ?? "door" } : k === "armor" ? { kind: "armor", on: true } : k === "picture" ? { kind: "picture", image: "armor_on" } : { kind: "say", text: "" })}
            onRemove={() => onChange(value.filter((_, j) => j !== i))} />
          {e.kind === "flag" && <TextField icon={Tag} label="Flag" tip="A name: small letters, digits and _" value={e.flag} onChange={(v) => ID_OK.test(v) && put(i, { ...e, flag: v })} />}
          {e.kind === "unlock" && (
            <>
              <TextField icon={DoorOpen} label="Door" tip={`The door's id${doors.length ? ` (here: ${doors.join(", ")})` : ""}`} value={e.door} onChange={(v) => ID_OK.test(v) && put(i, { ...e, door: v })} />
              <TextField label="In room" tip="Another room's id; empty = this room" value={e.room ?? ""} placeholder="this room"
                onChange={(v) => (v === "" || ID_OK.test(v)) && put(i, v ? { ...e, room: v } : { kind: "unlock", door: e.door })} />
            </>
          )}
          {e.kind === "armor" && <Toggle icon={Shield} label={e.on ? "She puts it on" : "She loses it"} value={e.on} onChange={(v) => put(i, { kind: "armor", on: v })} />}
          {e.kind === "say" && <TextField label="Line" value={e.text} onChange={(v) => put(i, { kind: "say", text: v })} />}
          {e.kind === "picture" && <TextField label="Picture" tip="A PNG in assets/scenes, named without .png. It fills the screen, pans from its foot to its top, and waits for X." value={e.image} onChange={(v) => ID_OK.test(v) && put(i, { kind: "picture", image: v })} />}
        </div>
      ))}
      <AddRow label="Add an effect" onClick={() => onChange([...value, { kind: "flag", flag: "flag" }])} />
    </>
  );
}
