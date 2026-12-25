import { ArtInspector, EnvironmentInspector } from "./ArtInspector";
import { localStairs } from "../../../shared/triggers";
import { useEffect, useState } from "react";
import {
  Aperture, ArrowDownToLine, Weight, ArrowUpDown, Blend, Box, BrickWall, Camera, Combine, Compass, Crosshair, DoorOpen, Droplets, Eye, Footprints, Gem, Glasses, Grid2x2,
  Hash, Hand, KeyRound, Lightbulb, Lock, LockOpen, Link, MapPin, Move3d, Package, Palette, Pentagon, Plus, Radius, Ruler, Shapes, Shield, Skull, Sparkles, Square, Sun, Tag, Trash2, TriangleAlert, Ungroup, Users, Waves, Zap,
  Flame, Swords, Timer,
} from "lucide-react";
import { api, type Files } from "../api";
import { releaseEvents, setOccupants } from "../../../shared/containment.ts";
import PassagePreview, { missingTransitions } from "./PassagePreview";
import { ENEMY_BODIES, PASSAGES, RELIEF, BOLTS, HATCHES } from "../../../shared/schema.ts";
import DoorFitter from "./DoorFitter";
import { harshCuts, unreachableUsables, ID_RE, isRound, MESH_MATERIALS, MESH_SHAPES, type MeshMaterial, type MeshShape, type Part, type Shape, REFLECT_FIELDS, REFLECT_ID_RE, REFLECT_MAX, reflectFile, reflectSurfaces, type RoomSpec, type Vec3 } from "../../../shared/schema.ts";
import { clone, fitParts, floorSize, joinProps, joinRefusal, polyOf, r3, resizeProp, splitProp, stretchFloor, toParts, type Sel } from "./model";
import { propIcon, SHAPE_INFO, shapeInfo } from "./shapes";
import { previewState } from "./scene";
import { ColorField, Hint, Section, Segmented, Select, Slider, TextField, Toggle, VecField } from "../ui";
import EventsEditor, { type Refs } from "../events/EventsEditor";
import { isAbout, namesIn, renameInEvents, type GameEvent } from "../../../shared/events.ts";
import type { Library } from "../../../shared/library.ts";
import { shown } from "../lib";
import { cuts } from "../../../shared/combat.ts";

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
  lib: Library;
  stale?: string[];   // painted cameras whose layout changed since their render (D-310)
  refs: Refs;
  setSel: (s: Sel) => void;
  /** The height that sets mesh i's model on the surface under it (D-266), or null while its model loads. */
  dropMesh?: (i: number) => number | null;
  /** Mesh i's model's own footprint and its bottom and top (D-270, D-271), or null while it loads. */
  footOf?: (i: number) => { foot: [number, number]; rise: [number, number]; shape: MeshShape } | null;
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
/** A dynamic mesh's shape (D-341): a box is the default and isn't written; `round` is how a cylinder was written before. */
function setShape(q: { shape?: MeshShape; round?: boolean }, v: MeshShape) {
  delete q.round;
  if (v === "box") delete q.shape; else q.shape = v;
}

export default function Inspector({ stale = [], spec, sel, commit, preview, rooms, models, files, setFiles, onStatus, lib, refs, setSel, dropMesh, footOf }: Props) {
  const [target, setTarget] = useState<RoomSpec>();
  const door = sel?.k === "door" ? spec.doors?.[sel.i] : undefined;
  useEffect(() => {
    setTarget(undefined);
    if (!door?.to) return;
    let active = true;
    api.room(door.to).then(r => { if (active) setTarget(r.spec); }).catch(() => {});
    return () => { active = false; };
  }, [door?.to]);
  const destination = target?.id === door?.to ? target : undefined;
  const [landing,setLanding]=useState(""), [clip,setClip]=useState("");
  const targetSpawns = Object.keys(destination?.spawns ?? {});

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

  const events = spec.events ?? [];
  const setEvents = (s: RoomSpec, v: GameEvent[]) => {
    if (v.length) s.events = v;
    else delete s.events;
  };
  /** The events about the selected thing, with a button that adds one for it. */
  const eventsOf = (kind: "door" | "mesh" | "prop" | "item" | "area" | "enemy" | "emitter", id: string | undefined, make: () => GameEvent, hint: string, also?: (e: GameEvent) => boolean) => (
    <Section key="thing-events" icon={Zap} title="Events" count={id ? events.filter((e) => isAbout(e, kind, id) || !!also?.(e)).length : 0}>
      {id ? (
        <EventsEditor key={`${kind}:${id}`} value={events} refs={refs} only={(e) => isAbout(e, kind, id) || !!also?.(e)} make={make} addLabel="Add an event for it"
          onChange={(v) => bind<void>((s) => setEvents(s, v)).onChange()} />
      ) : <Hint>Give it an id first: events name it by its id.</Hint>}
      <Hint>{hint}</Hint>
    </Section>
  );
  /** A new id's edit: unique in its list, and the events that named the old one follow. */
  const reId = (kind: "door" | "mesh" | "area" | "enemy" | "item" | "prop" | "emitter", taken: string[], from: string | undefined, to: string, put: (s: RoomSpec) => void) => {
    if (to === (from ?? "")) return;
    if (!(kind === "prop" ? to.length > 0 && to.length <= 64 : ID_RE.test(to))) return onStatus("An id is small letters, digits and _, starting with a letter.");
    if (taken.includes(to)) return onStatus(`There is already a ${kind} called ${to}.`);
    const s = clone(spec);
    put(s);
    if (s.containment && from) {
      for (const pair of [s.containment, ...s.containment.linked ?? []]) {
        if (kind === "enemy" && pair.enemy === from) pair.enemy = to;
        if (kind === "prop" && pair.subject === from) pair.subject = to;
      }
    }
    if (from && s.events) s.events = renameInEvents(s.events, kind, from, to);
    commit(s);
  };
  /** A name not in the list yet: base, base_2, … */
  const freeId = (base: string, taken: string[]) => {
    let id = base, n = 2;
    while (taken.includes(id)) id = `${base}_${n++}`;
    return id;
  };

  if (!sel) {
    // Reflective surfaces (D-104): the floor, and up to three more, each with its own look.
    const missing = missingTransitions(spec.id, spec.doors ?? [], files);
    const vessels = (spec.props ?? []).filter(p => p.vessel && p.name);
    const subjects = (spec.enemies ?? []).filter(e => e.id && e.off);
    const c = spec.containment;
    const pairs = c ? [c, ...c.linked ?? []].map(({subject, enemy}) => ({subject, enemy})) : [];
    const freeVessels = vessels.filter(p => !pairs.some(q => q.subject === p.name));
    const freeEnemies = subjects.filter(e => !pairs.some(q => q.enemy === e.id));
    const updatePairs = (next: typeof pairs) => {
      const s = clone(spec);
      setOccupants(s, next);
      commit(s);
    };
    const goals = new Set(spec.map_goals ?? []);
    for (const door of spec.doors ?? []) if (door.locked) goals.add("door:" + door.id);
    for (const a of events.flatMap(e => e.do)) {
      if ((a.do === "set" || a.do === "add") && a.var) goals.add("flag:" + a.var);
      if ((a.do === "offer" || a.do === "give") && a.item && lib.items[String(a.item)]?.type === "key")
        goals.add("item:" + a.item);
    }
    const release = releaseEvents(spec);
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
        <VecField icon={Ruler} label="Size (stretches the floor)" axes={["w", "d"]} step={0.1} min={1} unit=" m" value={floorSize(spec.floor)}
          {...bind<number[]>((s, v) => stretchFloor(s.floor, v))} />
        <Hint>Or drag a wall's bar in the 3D or top view to move that wall in or out.</Hint>
        <Slider icon={ArrowUpDown} label="Wall height" unit=" m" min={0.5} max={8} step={0.1} value={spec.wall_h ?? 3.2}
          {...bind<number>((s, v) => (s.wall_h = v))} />
        <Slider icon={ArrowUpDown} label="Shadow strength" unit="" min={0} max={1} step={0.05} value={spec.shadow ?? 1}
          {...bind<number>((s, v) => (s.shadow = v))} />
        <Slider icon={ArrowUpDown} label="Wall shadow contrast" unit="×" min={0} max={3} step={0.1} value={spec.wall_shadow_gain ?? 1}
          tip="Adjust moving shadows on upright surfaces without changing floor shadows or rebaking."
          {...bind<number>((s, v) => { if (v === 1) delete s.wall_shadow_gain; else s.wall_shadow_gain = v; })} />
        <Toggle label="Use room lights and sky fill" value={spec.sky_fill !== undefined}
          {...bind<boolean>((s, v) => { if (v) s.sky_fill = 5; else delete s.sky_fill; })} />
        {spec.sky_fill !== undefined && <Slider icon={Lightbulb} label="Sky fill" unit="%" min={0} max={100} step={1} value={spec.sky_fill}
          tip="Replaces camera lights and studio reflections with room lights and a faint ambient sky. Save to preview in game."
          {...bind<number>((s, v) => (s.sky_fill = v))} />}
        <Slider icon={Lightbulb} label="In-game brightness" unit="%" min={0} max={100} step={1} value={spec.display_brightness ?? 100}
          tip="Dims the finished room including characters. Save to update in game without rendering again."
          {...bind<number>((s, v) => { if (v === 100) delete s.display_brightness; else s.display_brightness = v; })} />
        <Toggle label="Outdoor skyline (no roof)" value={!!spec.outdoor}
          {...bind<boolean>((s, v) => (s.outdoor = v))} />
        <Select icon={Lightbulb} label="Dark room light" value={spec.light_item ?? ""}
          options={[{v:"", label:"Normal lighting"}, ...Object.keys(lib.items).map(v => ({ v, label: shown(v, lib.items[v].name) }))]}
          onChange={bind<string>((s,v) => { if (v) s.light_item = v; else delete s.light_item; }).onChange} />
        <Hint>Use a door event on the approach to require the light before entry.</Hint>
        <Toggle label="Floor-only depth" value={!!spec.floor_only_depth}
          {...bind<boolean>((s, v) => (s.floor_only_depth = v))} />
        <Hint>For open rooms without foreground props. Only the floor hides characters.</Hint>
        <ColorField icon={Palette} label="Floor colour" value={spec.colors?.floor} {...bind<Vec3>((s, v) => ((s.colors ??= {}).floor = v))} />
        <ColorField icon={Palette} label="Wall colour" value={spec.colors?.wall} {...bind<Vec3>((s, v) => ((s.colors ??= {}).wall = v))} />
        <Select icon={Lightbulb} label="Overhead services" value={spec.services??""} options={[{v:"",label:"Bare"},{v:"clinic",label:"Clinic · cold strip"},{v:"security",label:"Security · violet"},{v:"power",label:"Service · amber"}]}
          onChange={bind<string>((s,v)=>{if(v)s.services=v as RoomSpec["services"];else delete s.services}).onChange}/>
        <ColorField icon={Palette} label="Ceiling colour" value={spec.colors?.ceiling} {...bind<Vec3>((s, v) => ((s.colors ??= {}).ceiling = v))} />
        <Hint>Click something in the view or the outliner to edit it. Select the floor to move its corners; reshape the whole room on the map.</Hint>
      </Section>
      {spec.id!=="lt_subway" ? <EnvironmentInspector spec={spec} onChange={bind<RoomSpec["environment"]>((s,v)=>{if(v)s.environment=v; else delete s.environment}).onChange}/> : <Hint>The subway uses its own fixed Blender scene.</Hint>}
      <Section icon={DoorOpen} title="Travel and encounters" count={missing.length} open={!!missing.length}>
        <Hint>{missing.length ? "No transition assigned" : "Every exit has a transition."}</Hint>
        {missing.map(d => <button key={d.id} className="btn text-amber-300" onClick={()=>setSel({ k:"door", i:spec.doors!.indexOf(d) })}>{d.id} → {d.to}</button>)}
        <Slider icon={Users} label="Cleared room return" min={0} max={24} unit="%" step={1} value={spec.return_chance ?? 20}
          {...bind<number>((s,v)=>{s.return_chance=v})}/>
        <Select icon={Skull} label="Visitor pool" value={spec.return_kind ?? ""}
          options={[{v:"",label:"All eligible local zombies"}, ...Array.from(new Set((spec.enemies??[]).filter(e=>!e.off && (lib.enemies[e.kind]?.base??"zombie")==="zombie").map(e=>e.kind))).map(v=>({v}))]}
          onChange={bind<string>((s,v)=>{if(v) s.return_kind=v; else delete s.return_kind}).onChange}/>
        <Hint>Zero disables new visitors. Safe rooms, scripted returns and uncleared rooms remain protected.</Hint>
      </Section>
      {!!(vessels.length || c) && <Section icon={Droplets} title="Containment">
        <Select label="Occupied vessel" value={c?.subject??""} options={[{v:"",label:"Empty tanks"},...vessels.filter(p=>!c?.linked?.some(q=>q.subject===p.name)).map(p=>({v:p.name!}))]}
          onChange={v=>{
            if (v && c) return updatePairs([{ ...pairs[0], subject:v }, ...pairs.slice(1)]);
            if(v && !subjects.length) return onStatus("Add a named inactive enemy at its landing point first.");
            bind<string>((s,name)=>{if(!name) delete s.containment; else s.containment={enemy:subjects[0].id!,state:s.id.slice(0,24)+"_breach",timer:s.id.slice(0,24)+"_release",...s.containment,subject:name}}).onChange(v);
          }}/>
        {c && <>
          {pairs.map((pair, i) => <div key={i} className="space-y-1">
            {i > 0 && <Select label="Linked vessel" value={pair.subject}
              options={vessels.filter(p=>p.name===pair.subject || freeVessels.includes(p)).map(p=>({v:p.name!}))}
              onChange={v=>updatePairs(pairs.map((q,j)=>j===i?{...q,subject:v}:q))}/>}
            <Select label="Landing enemy" value={pair.enemy}
              options={subjects.filter(e=>e.id===pair.enemy || freeEnemies.includes(e)).map(e=>({v:e.id!}))}
              onChange={v=>updatePairs(pairs.map((q,j)=>j===i?{...q,enemy:v}:q))}/>
            {i > 0 && <button className="btn" onClick={()=>updatePairs(pairs.filter((_,j)=>j!==i))}>Unlink vessel</button>}
          </div>)}
          <button className="btn" disabled={!freeVessels.length || !freeEnemies.length}
            onClick={()=>updatePairs([...pairs,{subject:freeVessels[0].name!,enemy:freeEnemies[0].id!}])}>
            <Plus size={12}/> Link another vessel
          </button>
          <Hint>Each linked vessel needs its own named inactive enemy. All break on the same timer.</Hint>
          {(["state","timer"] as const).map(key=><TextField key={key} label={key==="state"?"Breach variable":"Release timer"} value={c[key]}
            onChange={v=>ID_RE.test(v)? bind<string>((s,x)=>{s.containment![key]=x}).onChange(v):onStatus("Use a lowercase event identifier.")}/>)}
          <Hint>Move the inactive enemy to aim the glass burst. Its arrow sets the facing after landing.</Hint>
          {!!release.length && <button className="btn" onClick={() => bind<void>(s => {
            (s.events ??= []).push(...release);
          }).onChange()}><Plus size={12}/> Add inspect and shoot release events</button>}
          <Hint>Set the variable to 1 and start the timer for 2.4 seconds. On expiry set it to 2 and spawn every linked enemy.</Hint>
          {(pairs.some(q=>!subjects.some(e=>e.id===q.enemy)|| !vessels.some(p=>p.name===q.subject)) || !events.some(e=>e.when.on==="timer" && e.when.timer===c.timer)) && <p className="text-xs text-amber-300">Check the tank, inactive enemy and release event.</p>}
        </>}
      </Section>}
      <Section key="room-events" icon={Zap} title="Events" count={events.length}>
        <EventsEditor value={events} refs={refs} onChange={(v) => bind<void>((s) => setEvents(s, v)).onChange()} />
        <Hint>What happens in this room: WHEN something happens, IF conditions hold, DO actions. They are tried in order; an event that ends with “Stop” keeps the later ones, and the usual thing (going through the door, picking the item up), from happening. Events for the whole game are in the Library.</Hint>
      </Section>
      <Section key="room-panels" icon={Hash} title="Panels" count={Object.keys(spec.panels ?? {}).length} open={Object.keys(spec.panels ?? {}).length > 0}>
        {Object.entries(spec.panels ?? {}).map(([id, pn]) => (
          <div key={id} className="flex items-end gap-1">
            <div className="flex-1"><TextField icon={Hash} label={`Keypad ${id}: code`} tip="1 to 8 keypad characters: digits, * and #" value={pn.code}
              onChange={(v) => /^[0-9*#]{1,8}$/.test(v) ? bind<void>((s) => (s.panels![id] = { type: "keypad", code: v })).onChange() : onStatus("A code is 1 to 8 digits, * or #.")} /></div>
            <button className="text-zinc-500 hover:text-rose-400 p-1" aria-label={`Remove panel ${id}`} title="Remove this panel (its events stay: remove them too)"
              onClick={() => bind<void>((s) => { delete s.panels![id]; if (!Object.keys(s.panels!).length) delete s.panels; }).onChange()}><Trash2 size={12} /></button>
          </div>
        ))}
        <button className="btn self-start" onClick={() => bind<void>((s) => ((s.panels ??= {})[freeId("pad", Object.keys(s.panels))] = { type: "keypad", code: "0000" })).onChange()}><Plus size={12} /> Add a keypad</button>
        <Hint>A puzzle screen an event opens (“Open a panel”); solving it, failing or leaving it sets off other events. This room's own panels are here; panels used in several rooms are in the Library.</Hint>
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
          {r.id === "floor" && <Toggle icon={Waves} label="Reflect on visible floor" value={!!r.depthFloor}
            tip="Use the camera depth map wherever a floor mask has not been painted. An uploaded mask takes priority."
            onChange={R(i, (q, v) => { if (v) q.depthFloor = true; else delete q.depthFloor; }).onChange} />}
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
      <Section key="map-sound" icon={MapPin} title="Map and sound" open={false}>
        <Select icon={Footprints} label="Footsteps" value={spec.foot_surface ?? ""}
          options={["","concrete","steel","tile","rubber"].map(v=>({v,label:v || "Original"}))}
          onChange={bind<string>((s,v)=>{if(v) s.foot_surface=v as RoomSpec["foot_surface"]; else delete s.foot_surface}).onChange}/>
        <Select icon={MapPin} label="Ambient source" value={spec.ambience?.sound ?? ""}
          options={["","vent","server","motor","fluid"].map(v=>({v,label:v || "Off"}))}
          onChange={bind<string>((s,v)=>{
            if (!v) delete s.ambience;
            else s.ambience={sound:v as NonNullable<RoomSpec["ambience"]>["sound"],pos:s.ambience?.pos ?? [0,0],db:s.ambience?.db ?? -18};
          }).onChange}/>
        {spec.ambience && <>
          <VecField icon={MapPin} label="Source position" axes={["x","z"]} value={spec.ambience.pos}
            {...bind<number[]>((s,v)=>{s.ambience!.pos=[v[0],v[1]]})}/>
          <Slider icon={Ruler} label="Source volume" min={-48} max={-6} unit=" dB" step={1} value={spec.ambience.db}
            {...bind<number>((s,v)=>{s.ambience!.db=v})}/>
        </>}
        <Hint>Show a puzzle marker until every selected door opens, flag is set or key item is held. Options come from locked doors and room events.</Hint>
        {Array.from(goals).map(goal=><Toggle key={goal} label={goal.replace(":", " / ")} value={spec.map_goals?.includes(goal)}
          onChange={bind<boolean>((s,v)=>{
            const next = (s.map_goals ?? []).filter(g=>g!==goal);
            if(v) next.push(goal);
            if(next.length) s.map_goals=next; else delete s.map_goals;
          }).onChange}/>)}
      </Section>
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
            <VecField icon={Ruler} label="Size (stretches the floor)" axes={["w", "d"]} step={0.1} min={1} unit=" m" value={floorSize(spec.floor)}
          {...bind<number[]>((s, v) => stretchFloor(s.floor, v))} />
            <ColorField icon={Palette} label="Floor colour" tip="A plain colour in the greybox: name the floor you want in the painting prompt"
              value={spec.colors?.floor} {...bind<Vec3>((s, v) => ((s.colors ??= {}).floor = v))} />
            <Hint>Click a corner dot to move it; “+ point” adds a corner after the selected one.</Hint>
          </Section>
          {spec.id!=="lt_subway" && <EnvironmentInspector spec={spec} onChange={bind<RoomSpec["environment"]>((s,v)=>{if(v)s.environment=v; else delete s.environment}).onChange}/>}
          {vertex}
        </>
      );
    case "prop": {
      const p = spec.props![sel.i];
      const P = (f: (q: NonNullable<RoomSpec["props"]>[number], v: any) => void) => bind<any>((s, v) => f(s.props![sel.i], v));
      const round = !p.parts && isRound(p.shape);
      const info = shapeInfo(p.shape);
      const lockNote = p.locked ? (
        <LockNote text="Locked: it's painted into a backdrop. Duplicate it to place a copy elsewhere." onUnlock={() => P((q) => delete q.locked).onChange(null)} />
      ) : null;
      // Joining (D-188): the other props, nearest first.
      const others = (spec.props ?? []).map((q, i) => ({ q, i, d: Math.hypot(q.pos[0] - p.pos[0], q.pos[2] - p.pos[2]) }))
        .filter(({ q, i }) => i !== sel.i && !q.model).sort((x, y) => x.d - y.d);
      const join = (v: string) => {
        if (v === "") return;
        const j = Number(v);
        const why = joinRefusal(spec, sel.i, j);
        if (why) return onStatus(why);
        const gone = spec.props![j].name;
        const [s2, at] = joinProps(spec, sel.i, j);
        commit(s2);
        setSel({ k: "prop", i: at });
        const named = (s2.events ?? []).filter((e) => isAbout(e, "prop", gone)).length;
        onStatus(`${gone} is now part of ${p.name}.${named ? ` ${named} event(s) still name ${gone}: point them at ${p.name}.` : ""}`);
      };
      /** An edit of one part; the prop then fits its parts again. */
      const Q = (k: number, f: (q: Part, v: any) => void) => bind<any>((s, v) => {
        const pr = s.props![sel.i];
        f(pr.parts![k], v);
        fitParts(pr);
      });
      const addPart = (v: string) => {
        if (!v) return;
        const s2 = clone(spec);
        const pr = s2.props![sel.i];
        toParts(pr);
        const sz = SHAPE_INFO.find((x) => x.v === v)!.size.map((n) => n / 2) as Vec3;
        // On top of what is there.
        pr.parts!.push({ ...(v !== "box" ? { shape: v as Shape } : {}), pos: [0, r3(pr.size[1]), 0], size: sz });
        fitParts(pr);
        commit(s2);
      };
      return (
        <>
          <StackedNote spec={spec} lib={lib} what="prop" i={sel.i} />
          {lockNote}
          <div className={p.locked ? "pointer-events-none opacity-50 select-none" : ""} aria-disabled={!!p.locked}>
          <Section icon={propIcon(p)} title={p.model ? "3D model" : p.parts ? `Joined prop · ${p.parts.length} parts` : info.label}>
            <TextField icon={Tag} label="Name" tip="Events name it by this" value={p.name}
              onChange={(v) => reId("prop", spec.props!.map((q) => q.name), p.name, v, (s) => (s.props![sel.i].name = v))} />
            {!p.model && !p.parts && (
              <Select icon={info.icon} label="Shape" value={p.shape ?? "box"} options={SHAPE_INFO.map((x) => ({ v: x.v, label: x.label }))}
                onChange={(v) => P((q) => {
                  if (v === "box") delete q.shape;
                  else q.shape = v as Shape;
                  if (isRound(v)) { q.size = [q.size[0], q.size[1], q.size[0]]; delete q.rot; }
                }).onChange(v)} />
            )}
          </Section>
          <Section icon={Move3d} title="Transform">
            <VecField icon={MapPin} label="Position (base centre)" unit="" value={p.pos} {...P((q, v) => (q.pos = v))} />
            <VecField icon={Ruler} label={round ? "Size (diameter, height)" : p.parts ? "Size (scales its parts)" : "Size"} axes={round ? ["⌀", "h"] : ["w", "h", "d"]} min={0.02}
              value={round ? [p.size[0], p.size[1]] : p.size}
              {...P((q, v) => resizeProp(q, round ? [v[0], v[1], v[0]] : v))} />
            {!round && <Slider icon={Compass} label="Turn" {...YAW} value={p.rot ?? 0} {...yaw((s) => s.props![sel.i], "rot")} />}
          </Section>
          {!p.model && (
            <Section icon={Shapes} title="Parts" count={p.parts?.length}>
              {p.parts?.map((q, k) => {
                const qi = shapeInfo(q.shape);
                const qr = isRound(q.shape);
                return (
                  <div key={k} className="flex flex-col gap-1 rounded border border-zinc-800 p-1.5" aria-label={`Part ${k + 1}`}>
                    <div className="flex items-end gap-1">
                      <div className="flex-1">
                        <Select icon={qi.icon} label={`Part ${k + 1}`} value={q.shape ?? "box"} options={SHAPE_INFO.map((x) => ({ v: x.v, label: x.label }))}
                          onChange={(v) => Q(k, (pt) => {
                            if (v === "box") delete pt.shape;
                            else pt.shape = v as Shape;
                            if (isRound(v)) { pt.size = [pt.size[0], pt.size[1], pt.size[0]]; delete pt.rot; }
                          }).onChange(v)} />
                      </div>
                      <button className="btn !h-[26px]" title="Remove this part" disabled={p.parts!.length < 2}
                        onClick={() => bind<void>((s) => { s.props![sel.i].parts!.splice(k, 1); fitParts(s.props![sel.i]); }).onChange()}>
                        <Trash2 size={12} />
                      </button>
                    </div>
                    <VecField icon={MapPin} label="Offset (in the prop)" unit="" value={q.pos} {...Q(k, (pt, v) => (pt.pos = v))} />
                    <VecField icon={Ruler} label={qr ? "Size (diameter, height)" : "Size"} axes={qr ? ["⌀", "h"] : ["w", "h", "d"]} min={0.02}
                      value={qr ? [q.size[0], q.size[1]] : q.size} {...Q(k, (pt, v) => (pt.size = qr ? [v[0], v[1], v[0]] : v))} />
                    {!qr && <Slider icon={Compass} label="Turn (in the prop)" {...YAW} value={q.rot ?? 0}
                      {...Q(k, (pt, v) => (v ? (pt.rot = normYaw(v)) : delete pt.rot))} />}
                  </div>
                );
              })}
              <Select icon={Plus} label="Add a part" tip="A new shape on top of this prop, joined to it" value=""
                options={[{ v: "", label: "choose a shape…" }, ...SHAPE_INFO.map((x) => ({ v: x.v, label: x.label }))]} onChange={addPart} />
              <Select icon={Combine} label="Join with…" tip="Joins another prop into this one: one prop, with this one's name, look and behaviour" value=""
                options={[{ v: "", label: others.length ? "choose a prop…" : "no other props" },
                  ...others.map(({ q, i, d }) => ({ v: String(i), label: `${q.name} (${d.toFixed(1)} m)${q.locked ? " · locked" : ""}` }))]}
                onChange={join} />
              {p.parts && (
                <button className="btn" title="Turns each part back into a prop of its own"
                  onClick={() => commit(splitProp(spec, sel.i))}><Ungroup size={12} /> Split into separate props</button>
              )}
              <Hint>A joined prop moves, turns, blocks and is painted as one thing. Its parts keep their places in the room when joined.</Hint>
            </Section>
          )}
          {!p.model && (
          <Section icon={Palette} title="Look">
              <ColorField icon={Palette} label="Colour" tip="Flat colour in the greybox: name it in the painting prompt" value={p.color} {...P((q, v) => (q.color = v))} />
              <Slider icon={Sparkles} label="Glow" min={0} max={20} step={0.5} value={p.emit ?? 0} lo="none" hi="lamp"
                {...P((q, v) => (v ? (q.emit = v) : delete q.emit))} />
              <Slider icon={Droplets} label="Roughness" min={0} max={1} step={0.05} value={p.rough ?? 0.6} lo="glossy" hi="matte"
                {...P((q, v) => (q.rough = v))} />
            </Section>
          )}
          {!p.model && spec.id!=="lt_subway" && !p.name.startsWith("shut_") && !spec.doors?.some(d=>"door_"+d.to===p.name) &&
            <ArtInspector room={spec.id} key={sel.i} prop={p} onChange={P((q,v)=>{if(v)q.art=v;else delete q.art}).onChange} onSize={P((q,v)=>resizeProp(q,v)).onChange}/>}
          <Section icon={Shield} title="Behaviour">
            <div className="grid grid-cols-1 gap-1">
              <Toggle icon={Shield} label="Blocks walking" value={p.block} onChange={(v) => P((q) => (v ? (q.block = true) : delete q.block)).onChange(v)} />
              {!p.model && <Toggle icon={Glasses} label="See-through glass" tip="Characters behind it show through" value={p.glass}
                onChange={(v) => P((q) => (v ? (q.glass = true) : delete q.glass)).onChange(v)} />}
            </div>
            {!p.model && !p.parts && <>
              <Select label="Backdrop detailing" icon={Palette} value={p.relief??""} options={[{v:"",label:"Base surface"}, ...RELIEF.map(v=>({v}))]}
                onChange={P((q,v)=>{if(v) q.relief=v; else delete q.relief}).onChange}/>
              {p.relief && <Hint>Blender Art assignments take precedence over backdrop detailing.</Hint>}
              <Toggle label="Live glass vessel" icon={Droplets} value={p.vessel}
                onChange={P((q,v)=>{if(v) q.vessel=true; else delete q.vessel}).onChange}/>
              {p.vessel && <Hint>Allow 1.6 m width and 3 m overhead. Deselect to assign an occupant.</Hint>}
            </>}
            <Select icon={Package} label="3D model" tip="Drawn live in the game, not painted into the backdrop" value={p.model ?? ""}
              options={[{ v: "", label: "none: a painted shape" }, ...models.map((m) => ({ v: m, label: m.replace("assets/models/", "") }))]}
              onChange={(v) => P((q) => {
                if (!v) return delete q.model;
                q.model = v;
                delete q.parts;   // a model is one thing: its parts' bounds stay as its blocking box (D-188)
              }).onChange(v)} />
          </Section>
          </div>
          {eventsOf("prop", p.name, () => ({ when: { on: "interact", what: "prop", id: p.name }, do: [{ do: "message", text: "", arg: "" }] }),
            "A static mesh with an event for “Player presses X at…” can be used: the player must stand close and face it.")}
        </>
      );
    }
    case "light": {
      const l = spec.lights![sel.i];
      const sync = spec.environment?.lights==="sync";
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
          <Section key="light-strength" icon={Sun} title="Strength">
            {!sync && <Frozen on={l.locked}>
            <Slider icon={Zap} label="Power (Blender)" tip="Watts for the greybox and for Blender Art when editor lights are included" min={0} max={2000} step={25} unit=" W"
              value={l.power ?? 300} {...L((q, v) => (q.power = v))} />
            </Frozen>}
            <Slider icon={Sun} label={sync?"Energy (shared)":"Energy (characters)"} tip="How strongly it lights the player and the zombies in the game" min={0} max={5} step={0.1}
              value={l.energy ?? 1} {...L((q, v) => (q.energy = v))} />
            <Slider icon={Radius} label="Range" min={0.5} max={30} step={0.5} unit=" m" value={l.range ?? 8} {...L((q, v) => (q.range = v))} />
            {sync ? <Hint>Shared by Blender and the game. Save and render again after changing a light. {sel.i>=4?"This is a reduced-strength fill light.":""}</Hint> : <Hint>{spec.environment?.lights ? "Blender Art uses this position, colour and power in addition to room fixtures." : "This light affects the greybox and live objects. Blender Art uses its own fixtures."} Energy and range control game lighting. Switch shading to Lit to preview.</Hint>}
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
                <span>Harsh cut: faces {h.deg}° away from camera {o.id}, whose zone adjoins this one. The player keeps their direction through the cut, but steering feels mirrored until the stick is let go.</span>
              </div>
            );
          })}
          {stale.includes(c.id) && (
            <div className="mx-2 mt-2 flex gap-2 rounded border border-amber-700/60 bg-amber-950/40 px-2 py-1.5 text-[11px] text-amber-300">
              <TriangleAlert size={13} className="mt-0.5 shrink-0" />
              <span>The layout changed since this camera's painting was made: the room, its props, lights or the camera itself no longer match the render it was painted over. The game still shows the painting and its old depth. Export this camera's greybox again and repaint it.</span>
            </div>
          )}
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
          <Section icon={Swords} title="Cuts while fighting"
            actions={(c.combat_hold !== undefined || c.combat_margin !== undefined) &&
              <button className="text-[11px] text-zinc-400 hover:text-zinc-200" title="Use the game's defaults (the Combat panel tunes them in training)"
                onClick={() => C((q) => { delete q.combat_hold; delete q.combat_margin; }).onChange(null)}>Default</button>}>
            <Slider icon={Timer} label="Hold" tip="While an enemy close by is hunting the player, a cut away from this camera waits this long. 0 cuts at once."
              min={0} max={120} step={5} unit=" ticks" value={c.combat_hold ?? cuts.cam_hold[1]} {...C((q, v) => (q.combat_hold = Math.round(v)))} />
            <Slider icon={Ruler} label="Margin" tip="Going this far past the zone's edge cuts at once, even while the hold lasts"
              min={0} max={3} step={0.05} unit=" m" value={c.combat_margin ?? cuts.cam_margin[1]} {...C((q, v) => (q.combat_margin = v))} />
            <Toggle icon={Swords} label="Combat priority" tip="Where this camera's zone overlaps another's, a fight picks this one" value={c.combat}
              onChange={(v) => C((q) => (v ? (q.combat = true) : delete q.combat)).onChange(v)} />
            <Hint>Keep the player and the fight in frame for the margin beyond this zone. Unset values use the game's defaults (D-224). Combat priority (D-239): overlap this zone with another camera's, and a fight there cuts to this one.</Hint>
          </Section>
          {vertex}
        </>
      );
    }
    case "door": {
      const d = spec.doors![sel.i];
      const returns = destination?.doors?.filter(q => q.to === spec.id) ?? [];
      const back = returns.length === 1 ? returns[0] : undefined;
      const opposite = back?.hatch && back.look?.type === "swing" ? back.look : undefined;
      const expectedHinge = (opposite?.hinge ?? 0) > 360 ? 95 : 625;
      const mismatch = ((d.look?.hinge ?? 0) > 360) !== (expectedHinge > 360)
        || !!d.look?.push === !!opposite?.push;
      const D = (f: (q: NonNullable<RoomSpec["doors"]>[number], v: any) => void) => bind<any>((s, v) => f(s.doors![sel.i], v));
      return (
        <>
          <Section icon={DoorOpen} title="Door">
            <TextField icon={Tag} label="Id" tip="Events name it by this" value={d.id}
              onChange={(v) => reId("door", spec.doors!.map((q) => q.id), d.id, v, (s) => (s.doors![sel.i].id = v))} />
            <Select icon={Link} label="Leads to room" value={d.to}
              options={[...(!rooms.includes(d.to) ? [{ v: d.to, label: `${d.to} (missing)` }] : []), ...rooms.filter((r) => r !== spec.id).map((r) => ({ v: r }))]}
              onChange={D((q, v) => (q.to = v)).onChange} />
            <Select icon={Footprints} label="Arrives at spawn" value={d.spawn}
              options={[...(!targetSpawns.includes(d.spawn) ? [{ v: d.spawn, label: `${d.spawn} (missing)` }] : []), ...targetSpawns.map((s) => ({ v: s }))]}
              onChange={D((q, v) => (q.spawn = v)).onChange} />
            <Hint>The green zone is where the player stands to open it with X. It stays on the floor or at most halfway through a wall.</Hint>
          </Section>
          <Section icon={Lock} title="Lock">
            <Toggle icon={Lock} label="Starts locked" tip="Events unlock it (and can lock it again)" value={d.locked}
              onChange={(v) => D((q) => (v ? (q.locked = true) : delete q.locked)).onChange(v)} />
            <div className="flex flex-wrap gap-1">
              <button className="btn" title="Locks it, adds a keypad and the two events: X at the door opens the keypad, the right code unlocks it" onClick={() => {
                const s = clone(spec);
                const pad = freeId(`${d.id}_pad`, [...Object.keys(s.panels ?? {}), ...Object.keys(lib.panels)]);
                s.doors![sel.i].locked = true;
                (s.panels ??= {})[pad] = { type: "keypad", code: "0000" };
                s.events = [...(s.events ?? []),
                  { when: { on: "interact", what: "door", id: d.id }, if: [{ is: "state", what: "door", id: d.id, state: "locked" }], do: [{ do: "panel", panel: pad }] },
                  { when: { on: "panel_solved", panel: pad }, do: [{ do: "unlock", door: d.id, room: "" }, { do: "message", text: "LOCK_OPEN", arg: "" }] }];
                commit(s);
                onStatus(`Keypad ${pad} added with code 0000: change the code under Panels, shown when nothing is selected.`);
              }}><Hash size={12} /> Lock with code</button>
              <button className="btn" title="Locks it and adds the two events: with the item it unlocks, without it the player says what it needs" onClick={() => {
                const s = clone(spec);
                const item = Object.entries(lib.items).find(([, it]) => it.type === "key")?.[0] ?? Object.keys(lib.items)[0] ?? "keycard";
                const locked = { is: "state", what: "door", id: d.id, state: "locked" };
                s.doors![sel.i].locked = true;
                s.events = [...(s.events ?? []),
                  { when: { on: "interact", what: "door", id: d.id }, if: [locked, { is: "has", item, count: 1 }], do: [{ do: "unlock", door: d.id, room: "" }, { do: "message", text: "LOCK_USED", arg: item }, { do: "stop" }] },
                  { when: { on: "interact", what: "door", id: d.id }, if: [locked], do: [{ do: "message", text: "LOCK_NEEDS", arg: item }, { do: "stop" }] }];
                commit(s);
              }}><KeyRound size={12} /> Lock with a key item</button>
            </div>
            <Hint>{d.locked ? "Locked until an event unlocks it. With no event for it, the player is told it is locked." : "Opens with X."} The two buttons write the usual events for you; change them below.</Hint>
          </Section>
          {eventsOf("door", d.id, () => ({ when: { on: "interact", what: "door", id: d.id }, do: [{ do: "message", text: "", arg: "" }, { do: "stop" }] }),
            "Tried in order when the player presses X at the door. One that ends with “Stop” keeps the player from going through.")}
          <Section title="Travel" icon={DoorOpen}>
            <Select label="Transition" value={d.passage??""} options={[{v:"",label:"Fitted art or video"}, ...PASSAGES.map(v=>({v,label:v==="split"?"Split sliding door":v.replace("_"," ")}))]}
              onChange={D((q,v)=>{if(v){q.passage=v;delete q.look;delete q.hatch} else delete q.passage}).onChange}/>
            <Select label="Bolt hardware" value={d.bolt??""} options={[{v:"",label:"None"},...BOLTS.map(v=>({v,label:v==="release"?"Visible bolt · release here":"Bolted from other side · hidden"}))]} onChange={D((q,v)=>{if(v)q.bolt=v;else delete q.bolt}).onChange}/>
            {d.bolt && <Hint>{d.bolt==="release" ? "This face has the working bolt. Set the opposite face to hidden." : "This face shows no hardware. The other side has the working bolt."} Use door events to release both sides.</Hint>}
            {d.bolt && back && back.bolt !== (d.bolt==="release" ? "plate" : "release") &&
              <p className="text-xs text-amber-300">Check the bolt on {back.id}. Only the release side should display hardware.</p>}
            {!d.passage && <>
              <Select label="Hatch render kit" value={d.hatch??""} options={[{v:"",label:"Custom art"}, ...HATCHES.map(v=>({v}))]}
                onChange={D((q,v)=>{if(v){q.hatch=v;if(q.look?.type!=="swing")q.look={type:"swing",hinge:95}}else delete q.hatch}).onChange}/>
              {d.hatch && <>
                <Select label="Handle side" value={(d.look?.hinge??0)>360?"left":"right"} options={[{v:"left",label:"Left · hinges right"},{v:"right",label:"Right · hinges left"}]}
                  onChange={D((q,v)=>{q.look={...q.look,type:"swing",hinge:v==="left"?625:95}}).onChange}/>
                {opposite ? <>
                  <Hint>Return face · {back!.id} · {expectedHinge === 95 ? "left" : "right"} handle · {opposite.push ? "push" : "pull"}</Hint>
                  {mismatch ? <button className="btn text-amber-300" onClick={() => D(q => {
                    q.look = { ...q.look, type: "swing", hinge: expectedHinge };
                    if (!opposite.push) q.look.push = true;
                    else delete q.look.push;
                  }).onChange(null)}>Match this face to the return door</button> :
                    <p className="text-xs text-teal-300">Handle and hinges match the return door.</p>}
                </> : destination && <Hint>{returns.length > 1 ? "Multiple return doors. Check each face manually." : "No fitted swing on the return side."}</Hint>}
                <Hint>Rebuild both rooms with lazaret.py and the frame and leaf with hatches.py.</Hint>
              </>}
            </>}
            {(d.passage==="split" || d.hatch) && <>
              <TextField label="Door stencil" value={d.sign} onChange={D((q,v)=>{const name=v.toUpperCase().replace(/[^ A-Z0-9_\/-]/g,"").slice(0,22); if(name) q.sign=name;else delete q.sign}).onChange}/>
              {!d.hatch && <Toggle label="Violet light" icon={Lightbulb} value={d.violet} onChange={D((q,v)=>{if(v)q.violet=true;else delete q.violet}).onChange}/>}
            </>}
            {d.passage && <PassagePreview door={d}/>}
          </Section>
          {!d.passage && <DoorFitter room={spec.id} index={sel.i} doorId={d.id} look={d.look} files={files} setFiles={setFiles} onStatus={onStatus}
            setLook={(look, only) => {
              const s = clone(spec);
              s.doors![sel.i].look = look;
              (only ? preview : commit)(s);
            }} />}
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
      const E = (f: (q: NonNullable<RoomSpec["enemies"]>[number], v: any) => void) => bind<any>((s, v) => f(s.enemies![sel.i], v));
      const types = Object.keys(lib.enemies);
      const bodies = ENEMY_BODIES.filter(b => b.base === lib.enemies[e.kind]?.base);
      return (
        <>
          <Section icon={Skull} title="Enemy spawn">
            <TextField icon={Tag} label="Id" tip="Optional: events name it by this (to switch it on or off, or when it dies)" value={e.id ?? ""} placeholder="none"
              onChange={(v) => (v === "" ? E((q) => delete q.id).onChange(v) : reId("enemy", spec.enemies!.map((q) => q.id ?? ""), e.id, v, (s) => (s.enemies![sel.i].id = v)))} />
            <Select icon={Skull} label="Type" tip="Enemy types and their numbers are in the Library" value={e.kind}
              options={[...(!types.includes(e.kind) ? [{ v: e.kind, label: `${e.kind} (missing)` }] : []), ...types.map((k) => ({ v: k, label: shown(k, lib.enemies[k].name) }))]}
              onChange={E((q, v) => { q.kind = v; delete q.body; delete q.slug_step; }).onChange} />
            {lib.enemies[e.kind]?.base === "alter_ego" && (
              <Toggle label="Shadow step after a slug" tip="After a ranged shotgun hit, roll toward the shooter and jab if close. Recharges in 2.5 seconds." value={e.slug_step}
                onChange={(v) => E((q) => (v ? (q.slug_step = true) : delete q.slug_step)).onChange(v)} />
            )}
            {bodies.length > 0 && (
              <Select icon={Palette} label="Appearance" tip="Changes this spawn’s suit. Health, attacks and speed still come from the enemy type." value={e.body ?? ""}
                options={[{ v: "", label: "Type default" }, ...bodies]}
                onChange={E((q, v) => { if (v) q.body = v; else delete q.body; }).onChange} />
            )}
            <VecField icon={MapPin} label="Starts at" axes={["x", "z"]} value={e.pos} {...E((q, v) => (q.pos = [v[0], v[1]]))} />
            <Slider icon={Compass} label="Facing" {...YAW} value={normYaw(e.yaw ?? 0)} {...yaw((s) => s.enemies![sel.i], "yaw")} />
          </Section>
          <Section icon={Footprints} title="Behaviour">
            <Toggle icon={Grid2x2} label={e.patrol ? "Patrols its area" : "Waits at its spot"} tip="On: it walks about inside its red area until it sees the player" value={!!e.patrol}
              onChange={(on) => {
                const s = clone(spec);
                const q = s.enemies![sel.i];
                if (on) q.patrol = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([x, z]) => [Math.round((q.pos[0] + x) * 100) / 100, Math.round((q.pos[1] + z) * 100) / 100]) as [number, number][];
                else delete q.patrol;
                commit(s);
                setSel(on ? { k: "enemy", i: sel.i, part: "zone" } : { k: "enemy", i: sel.i });
              }} />
            {e.patrol && <Hint>Click the red area to move its corners; “+ point” adds one. It starts at its spot, facing its way, and walks from point to point inside the area, pausing at each.</Hint>}
            <Slider icon={Users} label="Health multiplier" tip="Scales starting and maximum health for this enemy only. Set to 1 to use the Library value."
              min={0.1} max={10} step={0.1} unit="×" value={e.hp_scale ?? 1} {...E((q, v) => (v === 1 ? delete q.hp_scale : (q.hp_scale = v)))} />
            <Slider icon={Users} label="Comes back after the player leaves" tip="Killed, it is back the next time the player comes in, once the player has left the room this many times. 0 = the dead stay dead"
              min={0} max={10} step={1} lo="never" unit="×" value={e.respawn ?? 0} {...E((q, v) => (v ? (q.respawn = Math.round(v)) : delete q.respawn))} />
            <Toggle icon={Eye} label="Starts switched off" tip="It is not there until an event switches this spawn on (it needs an id)" value={e.off}
              onChange={(v) => E((q) => (v ? (q.off = true) : delete q.off)).onChange(v)} />
            <Toggle label="Starts lying down" tip="It lies still on the floor until woken: by a “Wake an enemy lying in wait” event, or by a blow or shot (it needs an id for the event)" value={e.down}
              onChange={(v) => E((q) => (v ? (q.down = true) : (delete q.down, delete q.wake_sees))).onChange(v)} />
            {e.down && <Toggle label="Also wakes when it sees her" value={e.wake_sees}
              onChange={(v) => E((q) => (v ? (q.wake_sees = true) : delete q.wake_sees)).onChange(v)} />}
            {e.down && !e.id && <Hint>Give it an id so an event can wake it.</Hint>}
          </Section>
          {eventsOf("enemy", e.id, () => {
            // One lying in wait, or switched off, starts with what sets it going: she walks into an area (D-197).
            const area = spec.areas?.[0]?.id ?? "";
            if (e.down) return { when: { on: "enter_area", area }, do: [{ do: "wake", enemy: e.id! }], once: true } as GameEvent;
            if (e.off) return { when: { on: "enter_area", area }, do: [{ do: "spawn", enemy: e.id! }], once: true } as GameEvent;
            return { when: { on: "enemy_dead", enemy: e.id! }, do: [{ do: "message", text: "", arg: "" }] };
          },
            "When it sees the player, when it dies, and the events that switch it on, wake it or switch it off: any event that names it, whatever sets it off.")}
          {vertex}
        </>
      );
    }
    case "area": {
      const a = spec.areas![sel.i];
      return (
        <>
          <Section icon={Grid2x2} title="Area">
            <TextField icon={Tag} label="Id" tip="Events name it by this" value={a.id}
              onChange={(v) => reId("area", spec.areas!.map((q) => q.id), a.id, v, (s) => (s.areas![sel.i].id = v))} />
            <Hint>Nothing is seen of it in the game: walking into it or out of it sets off its events. Click a corner to move it; “+ point” adds one.</Hint>
          </Section>
          <Section icon={Footprints} title="Stairs within this room">
            <Hint>Enter this area to change landing and camera. Keep the landing outside both stair triggers. For another room use a door.</Hint>
            <Select label="Landing" value={landing} options={[{v:"",label:"Choose spawn"}, ...Object.keys(spec.spawns??{}).map(v=>({v}))]} onChange={setLanding}/>
            <Select label="Cinematic" value={clip} options={[{v:"",label:"Immediate cut"}, ...refs.cinematic.map(v=>({v}))]} onChange={setClip}/>
            <button className="btn" disabled={!spec.spawns?.[landing]||events.some(e=>e.name==="Stairs "+a.id)}
              onClick={()=>commit({...spec,events:[...events,...localStairs(spec,a.id,landing,clip)]})}>Add stair events</button>
          </Section>
          {eventsOf("area", a.id, () => ({ when: { on: "enter_area", area: a.id }, do: [{ do: "message", text: "", arg: "" }], once: true }),
            "“Player walks into an area” happens once each time the player steps in from outside.")}
          {vertex}
        </>
      );
    }
    case "item": {
      const it = spec.items![sel.i];
      const types = Object.keys(lib.items);
      const def = lib.items[it.kind];
      return (
        <>
          <Section icon={Gem} title="Item">
            <Select icon={Gem} label="Type" tip="Item types are in the Library" value={it.kind}
              options={[...(!types.includes(it.kind) ? [{ v: it.kind, label: `${it.kind} (missing)` }] : []), ...types.map((k) => ({ v: k, label: `${shown(k, lib.items[k].name)} (${lib.items[k].type.replace("_", " ")})` }))]}
              onChange={bind<string>((s, v) => (s.items![sel.i].kind = v)).onChange} />
            <TextField icon={Tag} label="Id" tip="Optional: an event names this one item by it, instead of every item of its type" value={it.id ?? ""} placeholder="none"
              onChange={(v) => (v === "" ? bind<void>((s) => delete s.items![sel.i].id).onChange() : reId("item", spec.items!.map((q) => q.id ?? ""), it.id, v, (s) => (s.items![sel.i].id = v)))} />
            <VecField icon={MapPin} label="Position" value={it.pos} {...bind<number[]>((s, v) => (s.items![sel.i].pos = v as Vec3))} />
            <Slider icon={Compass} label="Turn" {...YAW} value={normYaw(it.yaw ?? 0)} {...yaw((s) => s.items![sel.i], "yaw")} />
            <VecField icon={Ruler} label="Display size along x, y, z" step={0.05} min={0.05} unit="×" value={it.scale ?? [1, 1, 1]}
              {...bind<number[]>((s, v) => {
                const placed = s.items![sel.i];
                const scale = v.map((axis) => Math.min(20, Math.max(0.05, r3(axis)))) as Vec3;
                if (scale.every((axis) => axis === 1)) delete placed.scale;
                else placed.scale = scale;
              })} />
            <Hint>{def ? `With X, standing close and facing it, the player picks it up${def.type === "armor" ? " and puts it on" : def.type === "document" ? " and it is kept in NOTES" : def.type === "ammo" ? ": spare rounds" : ""}.` : "This type is not in the Library."} A thing that stays where it is (a container, a phone to read) is a 3D mesh.</Hint>
          </Section>
          {eventsOf("item", it.id ?? it.kind, () => ({ when: { on: "pickup", item: it.id ?? it.kind }, do: [{ do: "message", text: "", arg: "" }] }),
            it.id ? "Events about this one item." : `Events about every ${it.kind}: give this one an id to make events for it alone.`,
            (e) => e.when.on === "pickup" && namesIn(e.when.item).includes(it.id ?? it.kind))}
        </>
      );
    }
    case "emitter": {   // a particle emitter (D-202)
      const em = spec.emitters![sel.i];
      const X = (f: (q: NonNullable<RoomSpec["emitters"]>[number], v: any) => void) => bind<any>((s, v) => f(s.emitters![sel.i], v));
      const presets = Object.keys(lib.particles);
      const FACES: { v: string; label: string; n: Vec3 }[] = [
        { v: "up", label: "Up (floor, a top)", n: [0, 1, 0] }, { v: "down", label: "Down (ceiling)", n: [0, -1, 0] },
        { v: "+x", label: "+x", n: [1, 0, 0] }, { v: "-x", label: "−x", n: [-1, 0, 0] }, { v: "+z", label: "+z", n: [0, 0, 1] }, { v: "-z", label: "−z", n: [0, 0, -1] },
      ];
      const face = FACES.find((f) => f.n.every((x, k) => Math.abs(x - em.normal[k]) < 1e-3))?.v ?? "";
      return (
        <>
          <Section icon={Flame} title="Particle emitter">
            <TextField icon={Tag} label="Id" tip="Events switch it on and off by this" value={em.id ?? ""} placeholder="none"
              onChange={(v) => reId("emitter", (spec.emitters ?? []).map((q) => q.id ?? ""), em.id, v, (s) => (v ? (s.emitters![sel.i].id = v) : delete s.emitters![sel.i].id))} />
            <Select icon={Flame} label="Preset" tip="Smoke, gas, fire…: the presets are in the Library's Particles tab" value={em.preset}
              options={[...(!presets.includes(em.preset) ? [{ v: em.preset, label: `${em.preset} (missing)` }] : []), ...presets.map((k) => ({ v: k, label: shown(k, lib.particles[k].name) }))]}
              onChange={X((q, v) => (q.preset = v)).onChange} />
            <Slider label="Amount" min={0.1} max={4} step={0.05} unit="×" value={em.rate ?? 1} {...X((q, v) => (v === 1 ? delete q.rate : (q.rate = r3(v))))} />
            <Slider label="Size" min={0.1} max={4} step={0.05} unit="×" value={em.size ?? 1} {...X((q, v) => (v === 1 ? delete q.size : (q.size = r3(v))))} />
            <Toggle icon={Eye} label="Starts switched off" tip="Until an event switches it on (it needs an id)" value={em.off}
              onChange={(v) => X((q) => (v ? (q.off = true) : delete q.off)).onChange(v)} />
            {!em.off && <Toggle label="Already going when she comes in" tip="On: the room is already full of it as she walks in. Off: it starts from nothing then and builds up. Switched on by an event, it always starts from nothing" value={!em.cold}
              onChange={(v) => X((q) => (v ? delete q.cold : (q.cold = true))).onChange(v)} />}
            <VecField icon={MapPin} label="Position" value={em.pos} {...X((q, v) => (q.pos = v))} />
            <Select icon={Compass} label="Faces" tip="The way particles leave the surface. Dragging it in the view sets this from the surface under the pointer" value={face}
              options={[...(face ? [] : [{ v: "", label: `slanted (${em.normal.map((x) => x.toFixed(2)).join(", ")})` }]), ...FACES.map((f) => ({ v: f.v, label: f.label }))]}
              onChange={X((q, v) => { const f = FACES.find((x) => x.v === v); if (f) q.normal = f.n; }).onChange} />
            <Hint>Drag it in the view: it slides over the floor, walls, the ceiling (seen from inside) and props, and turns to face out of the surface under the pointer. Right-click a surface and Add › Particle emitter to place one there.</Hint>
          </Section>
          {eventsOf("emitter", em.id, () => ({ when: { on: "enter_area", area: spec.areas?.[0]?.id ?? "" }, do: [{ do: em.off ? "emitter_on" : "emitter_off", emitter: em.id!, room: "" }], once: true } as GameEvent),
            "The events that switch it on or off: any event that names it.")}
        </>
      );
    }
    case "mesh": {
      const ms = spec.meshes![sel.i];
      const M = (f: (q: NonNullable<RoomSpec["meshes"]>[number], v: any) => void) => bind<any>((s, v) => f(s.meshes![sel.i], v));
      const types = Object.keys(lib.meshes);
      const def = lib.meshes[ms.type];
      const states = def?.states ?? [];
      const me = { on: "interact", what: "mesh", id: ms.id };
      const is = (state: string) => ({ is: "state", what: "mesh", id: ms.id, state });
      const to = (state: string) => ({ do: "state", mesh: ms.id, state, room: "" });
      const addEvents = (more: GameEvent[], f?: (s: RoomSpec) => void) => {
        const s = clone(spec);
        f?.(s);
        s.events = [...(s.events ?? []), ...more];
        commit(s);
      };
      return (
        <>
          <StackedNote spec={spec} lib={lib} what="mesh" i={sel.i} />
          <Section icon={Package} title="3D mesh">
            <TextField icon={Tag} label="Id" tip="Events name it by this" value={ms.id}
              onChange={(v) => reId("mesh", spec.meshes!.map((q) => q.id), ms.id, v, (s) => (s.meshes![sel.i].id = v))} />
            <Select icon={Package} label="Type" tip="Mesh types, their models and their states are in the Library" value={ms.type}
              options={[...(!types.includes(ms.type) ? [{ v: ms.type, label: `${ms.type} (missing)` }] : []), ...types.map((k) => ({ v: k, label: shown(k, lib.meshes[k].name) }))]}
              onChange={M((q, v) => { q.type = v; delete q.state; delete q.foot; delete q.rise; delete q.shape; delete q.round;
                if (v === "staff_seated" || v === "staff_slumped") {
                  q.dynamic = true; q.weight = 76; delete q.material;
                } }).onChange} />
            {ms.type === "staff_slumped" && <small>Place hips on the floor 26 cm outside a 75 cm high table. Face local +Z toward the table. Check arm clearance.</small>}
            {ms.type === "staff_seated" && <small>Place hips 23 cm from the wall. Face local +Z into the room.</small>}
            <VecField icon={MapPin} label="Position" value={ms.pos} {...M((q, v) => (q.pos = v))} />
            <button className="btn h-7 justify-center" title="Sets its height so the bottom of the model stands on the floor, a prop or another mesh under it"
              onClick={() => {
                const y = dropMesh?.(sel.i);
                if (y === null || y === undefined) return onStatus("Its model hasn't loaded in the view yet: try again in a moment.");
                const s = clone(spec);
                s.meshes![sel.i].pos = [ms.pos[0], y, ms.pos[2]];
                commit(s);
                onStatus(`Dropped onto the surface below: height ${y} m.`);
              }}><ArrowDownToLine size={13} /> Drop onto the surface below</button>
            <Slider icon={Compass} label="Turn" {...YAW} value={normYaw(ms.yaw ?? 0)} {...yaw((s) => s.meshes![sel.i], "yaw")} />
            {(() => {   // its size (D-195): all at once, or along each axis
              const sc = ms.scale ?? [1, 1, 1];
              const even = sc[0] === sc[1] && sc[1] === sc[2];
              const put = (q: NonNullable<RoomSpec["meshes"]>[number], v: number[]) => {
                const c = v.map((n) => Math.min(20, Math.max(0.05, r3(n)))) as Vec3;
                if (c.every((n) => n === 1)) delete q.scale; else q.scale = c;
              };
              return (
                <>
                  <Slider icon={Ruler} label={even ? "Size" : "Size (scales all three)"} tip="Its size against the model's own: 1 is as modelled" min={0.1} max={4} step={0.05} unit="×"
                    value={even ? sc[0] : Math.max(...sc)} {...M((q, v: number) => put(q, even ? [v, v, v] : sc.map((n) => (n * v) / Math.max(...sc))))} />
                  <VecField icon={Ruler} label="Size along x, y, z" step={0.05} min={0.05} unit="×" value={sc} {...M((q, v: number[]) => put(q, v))} />
                </>
              );
            })()}
            <Toggle label="Dynamic (loose, with physics)" tip="A loose thing with a body of its own: the player pushes it by walking into it, and blows, bullets, enemies and other loose things knock it about. It slides, turns, tips over, tumbles and rolls by its weight, shape and material" value={ms.dynamic}
              onChange={(v) => {
                const fit = v ? footOf?.(sel.i) : null;   // its body: the model's own footprint, height and shape (D-270, D-271, D-341)
                M((q) => {
                  if (!v) return void (delete q.dynamic, delete q.weight, delete q.foot, delete q.rise, delete q.round, delete q.shape, delete q.material);
                  q.dynamic = true;
                  if (fit) { q.foot = fit.foot; q.rise = fit.rise; setShape(q, fit.shape); } else { delete q.foot; delete q.rise; }
                }).onChange(v);
              }} />
            {ms.dynamic && <Slider icon={Weight} label="Weight" tip="Heavier: the player pushes it more slowly, a blow moves it less, and it is harder to tip over. 1 to 5 kg flies off a kick; 20 kg slides a little; past 60 kg a kick only rocks it" min={1} max={300} step={1} unit=" kg"
              value={ms.weight ?? 20} {...M((q, v: number) => (q.weight = v))} />}
            {ms.dynamic && (
              <>
                <Select icon={Box} label="Shape" tip="Its body, of the model's size. A box slides and tumbles, and lies on the model's own outline once it falls; a cylinder (a barrel, a can, a pipe) rolls once it lies on its side, along whichever way the model is longest or roundest; a ball rolls every way. Guessed from the model when Dynamic is turned on"
                  value={ms.shape ?? (ms.round ? "cylinder" : "box")} options={MESH_SHAPES.map((k) => ({ v: k, label: k[0].toUpperCase() + k.slice(1) }))}
                  onChange={M((q, v: string) => setShape(q, v as MeshShape)).onChange} />
                <Select icon={Gem} label="Material" tip="What it is made of: how it grips the floor, how much it bounces and how it sounds. Metal slides far and rings; plastic is light and lively; wood is middling; cardboard grips and lands dead; rubber grips and bounces"
                  value={ms.material ?? ""} options={[{ v: "", label: "Plain" }, ...MESH_MATERIALS.map((k) => ({ v: k, label: k[0].toUpperCase() + k.slice(1) }))]}
                  onChange={M((q, v: string) => (v ? (q.material = v as MeshMaterial) : delete q.material)).onChange} />
                <button className="btn h-7 justify-center" title="Measures its model again: its body's size, and a guess at its shape"
                  onClick={() => {
                    const fit = footOf?.(sel.i);
                    if (!fit) return onStatus("Its model hasn't loaded in the view yet: try again in a moment.");
                    M((q) => { q.foot = fit.foot; q.rise = fit.rise; setShape(q, fit.shape); }).onChange(null);
                    onStatus(`Its body fits the model: a ${fit.shape}, ${fit.foot[0]} × ${fit.foot[1]} m, ${r3(fit.rise[1] - fit.rise[0])} m tall, before its size.`);
                  }}><Ruler size={13} /> Fit its body to the model</button>
                <Hint>{ms.foot ? `Its body: ${r3(ms.foot[0] * (ms.scale?.[0] ?? 1))} × ${r3(ms.foot[1] * (ms.scale?.[2] ?? 1))} m${ms.rise ? `, ${r3((ms.rise[1] - ms.rise[0]) * (ms.scale?.[1] ?? 1))} m tall` : ""}, as the model.` : def?.block ? "Its body is its type's block. Fit it to the model for its real size." : "Its body is a 0.4 m square: fit it to the model for its real size."}
                  {" Where a blow lands matters: off its middle it turns it, high on a tall thing it tips it over."}</Hint>
              </>
            )}
            {def?.block && <Hint>It blocks {r3(def.block[0] * (ms.scale?.[0] ?? 1))} × {r3(def.block[1] * (ms.scale?.[2] ?? 1))} m of floor (the orange outline), turned by quarter turns only.</Hint>}
          </Section>
          {states.length > 0 && (
            <Section icon={Eye} title="States">
              <Select icon={Eye} label="Starts in state" value={ms.state ?? states[0].id} options={states.map((q) => ({ v: q.id, label: `${q.id}${q.look && q.look !== "same" ? ` · ${q.look}` : ""}${q.anim ? ` · plays ${q.anim}` : ""}` }))}
                onChange={M((q, v) => (v === states[0].id ? delete q.state : (q.state = v))).onChange} />
              <span className="text-[11px] text-zinc-400">Show in the view as</span>
              <Segmented size="sm" value={previewState.value || (ms.state ?? states[0].id)} onChange={(v) => { previewState.value = v; preview(clone(spec)); }}
                options={states.map((q) => ({ v: q.id, label: q.id }))} />
              <Hint>Events put it in another state (“Put a mesh in a state”) and can ask which state it is in. The view switch is only for looking; it is not saved.</Hint>
            </Section>
          )}
          <Section key="ready-made" icon={Sparkles} title="Ready-made" open={!events.some((e) => isAbout(e, "mesh", ms.id))}>
            <div className="flex flex-wrap gap-1">
              <button className="btn" title="X at it: the player looks at it and reads a text, kept in NOTES" onClick={() => addEvents([{ when: me, do: [{ do: "read", text: "", note: true }] }])}><Hand size={12} /> Shows a text</button>
              <button className="btn" disabled={states.length < 2} title={states.length < 2 ? "Its type needs at least two states (in the Library)" : `X at it offers an item; taken, it goes to its last state (${states[states.length - 1]?.id})`}
                onClick={() => {
                  const item = Object.keys(lib.items)[0] ?? "blodex";
                  const last = states[states.length - 1].id;
                  addEvents([
                    { when: me, if: [{ ...is(last), not: true }], do: [{ do: "offer", item }, to(last)] },
                    { when: me, if: [is(last)], do: [{ do: "read", text: "CONTAINER_EMPTY", note: false }] }]);
                }}><Gem size={12} /> Holds an item</button>
              <button className="btn" disabled={states.length < 2} title={states.length < 2 ? "Its type needs at least two states (in the Library)" : `In its first state (${states[0]?.id}) X opens a keypad; the right code puts it in its next state (${states[1]?.id})`}
                onClick={() => {
                  const pad = freeId(`${ms.id}_pad`, [...Object.keys(spec.panels ?? {}), ...Object.keys(lib.panels)]);
                  addEvents([
                    { when: me, if: [is(states[0].id)], do: [{ do: "panel", panel: pad }] },
                    { when: { on: "panel_solved", panel: pad }, do: [to(states[1].id)] }],
                  (s) => ((s.panels ??= {})[pad] = { type: "keypad", code: "0000" }));
                  onStatus(`Keypad ${pad} added with code 0000: change the code under Panels, shown when nothing is selected.`);
                }}><Hash size={12} /> Lock with code</button>
            </div>
            <Hint>Each button writes the usual events for it; change them below. Put “Lock with code” before “Holds an item”: events are tried in order.</Hint>
          </Section>
          {eventsOf("mesh", ms.id, () => ({ when: me, do: [{ do: "message", text: "", arg: "" }] }),
            "A 3D mesh with an event for “Player presses X at…” can be used: the player must stand close and face it.")}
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


/** This interactable can't be used (D-305): something else always takes the interact button. */
function StackedNote({ spec, lib, what, i }: { spec: RoomSpec; lib: Library; what: "prop" | "mesh"; i: number }) {
  const u = unreachableUsables(spec, lib).find((h) => h.what === what && h.i === i);
  if (!u) return null;
  return (
    <div className="mx-2 mt-2 flex gap-2 rounded border border-amber-700/60 bg-amber-950/40 px-2 py-1.5 text-[11px] text-amber-300">
      <TriangleAlert size={13} className="mt-0.5 shrink-0" />
      <span>The player can't interact with this: {u.by.length ? <>wherever it is in reach, {u.by.join(", ")} takes the button instead.</> : "nowhere on the floor reaches it."} The game picks the nearest thing on the floor, ignoring height, and a door's zone always goes to the door. Move it apart, or take the interact events off one.</span>
    </div>
  );
}
