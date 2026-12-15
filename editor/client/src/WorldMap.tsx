import { useEffect, useMemo, useRef, useState } from "react";
import { Box, DoorOpen, Link2, Map as MapIcon, Pentagon, Play, Plus, Redo2, RotateCcw, RotateCw, Ruler, Save, Shield, SquarePen, Trash2, TriangleAlert, Undo2 } from "lucide-react";
import { Hint, Scrub, Section, Toggle, ToolButton, VecField } from "./ui";
import type { GuardRef } from "./nav";
import { api } from "./api";
import { area, floorOk, ID_RE, offFloor, withFloor, type Poly, type RoomSpec, type Vec2, type WorldMap } from "../../shared/schema.ts";

const SNAP = 0.5;          // m: rooms move on the map in these steps
const SHAPE_SNAP = 0.1;    // m: corners and walls move in these steps (D-060)
const MAX_UNDO = 100;

/** A new room: a 6 x 4 m box with one camera looking in and a spawn. */
export function newRoomSpec(id: string): RoomSpec {
  return {
    id,
    floor: [[-3, 2], [3, 2], [3, -2], [-3, -2]],
    wall_h: 3.0,
    colors: { floor: [0.12, 0.1, 0.09], wall: [0.2, 0.17, 0.16] },
    props: [],
    lights: [{ pos: [0, 2.6, 0], color: [1, 0.85, 0.7], power: 300, energy: 1.2, range: 8 }],
    cameras: [{ id: "a", pos: [-2.6, 2.6, 1.8], look: [1, 0.6, -1], fov: 55, zone: [[-3, 2], [3, 2], [3, -2], [-3, -2]] }],
    doors: [],
    spawns: { start: [0, 0, 0] },
  };
}

const centroid = (p: Poly): Vec2 => [p.reduce((s, q) => s + q[0], 0) / p.length, p.reduce((s, q) => s + q[1], 0) / p.length];
const snap = (v: number, step: number) => Math.round(Math.round(v / step) * step * 1000) / 1000;

type Drag =
  | { kind: "room"; id: string; sx: number; sy: number; ox: number; oy: number }
  | { kind: "pan"; sx: number; sy: number; ox: number; oy: number }
  | { kind: "corner"; id: string; v: number; floor: Poly }
  | { kind: "wall"; id: string; e: number; floor: Poly; start: Vec2 };

interface Snapshot { world: WorldMap; specs: Record<string, RoomSpec>; changed: string[] }

/** The world map (D-058): every room's floor at its place, doors linked. Drag
 *  a room to move it; select it to reshape it (D-060): drag its corners, drag
 *  a wall to move it in or out, double-click a wall to add a corner. */
export default function WorldMapView({ onOpen, onChanged, guard, autoSave }: { onOpen: (id: string) => void; onChanged: () => void; guard: GuardRef; autoSave: boolean }) {
  const [specs, setSpecs] = useState<Record<string, RoomSpec>>({});
  const [world, setWorld] = useState<WorldMap>({ rooms: {} });
  const [changed, setChanged] = useState<string[]>([]);      // rooms whose spec changed here
  const [worldDirty, setWorldDirty] = useState(false);
  const [sel, setSel] = useState<string | null>(null);
  const [corner, setCorner] = useState<number | null>(null);
  const [view, setView] = useState({ x: -15, y: -10, w: 40 });
  const [newId, setNewId] = useState("");
  const [renameTo, setRenameTo] = useState("");
  useEffect(() => setRenameTo(sel ?? ""), [sel]);
  const [error, setError] = useState("");
  const [confirmDel, setConfirmDel] = useState(false);
  const [undo, setUndo] = useState<Snapshot[]>([]);
  const [redo, setRedo] = useState<Snapshot[]>([]);
  const svg = useRef<SVGSVGElement>(null);
  const drag = useRef<Drag | null>(null);

  const load = async () => {
    const ids = await api.rooms();
    const all: Record<string, RoomSpec> = {};
    await Promise.all(ids.map(async (id) => (all[id] = (await api.room(id)).spec)));
    const w = await api.world();
    // Rooms not on the map yet go in a row along the bottom.
    let x = 0;
    for (const id of ids) {
      if (!w.rooms[id]) {
        w.rooms[id] = { pos: [x, 12] };
        x += 12;
      }
    }
    setSpecs(all);
    setWorld(w);
    setChanged([]);
    setWorldDirty(false);
    setUndo([]);
    setRedo([]);
  };
  useEffect(() => {
    load().catch((e: Error) => setError(e.message));
  }, []);

  const dirty = worldDirty || changed.length > 0;
  const snapshot = (): Snapshot => ({ world: structuredClone(world), specs: structuredClone(specs), changed: [...changed] });
  /** Call before a change: it can then be undone. */
  const remember = () => {
    setUndo((u) => [...u.slice(-MAX_UNDO + 1), snapshot()]);
    setRedo([]);
  };
  const restore = (s: Snapshot) => {
    setWorld(s.world);
    setSpecs(s.specs);
    setChanged(s.changed);
    setWorldDirty(true);
  };
  const doUndo = () => {
    if (!undo.length) return;
    setRedo((r) => [snapshot(), ...r]);
    restore(undo[undo.length - 1]);
    setUndo((u) => u.slice(0, -1));
  };
  const doRedo = () => {
    if (!redo.length) return;
    setUndo((u) => [...u, snapshot()]);
    restore(redo[0]);
    setRedo((r) => r.slice(1));
  };

  /** A room's new floor, if it is a usable shape (doors follow it in). */
  const setFloor = (id: string, floor: Poly): boolean => {
    if (!floorOk(floor)) return false;
    setSpecs((all) => ({ ...all, [id]: withFloor(all[id], floor) }));
    setChanged((c) => (c.includes(id) ? c : [...c, id]));
    return true;
  };

  /** Room-local (x, z) to map coordinates, and back. */
  const toMap = (id: string, p: Vec2): Vec2 => {
    const r = world.rooms[id] ?? { pos: [0, 0] as Vec2 };
    const a = ((r.rot ?? 0) * Math.PI) / 180;
    return [r.pos[0] + p[0] * Math.cos(a) - p[1] * Math.sin(a), r.pos[1] + p[0] * Math.sin(a) + p[1] * Math.cos(a)];
  };
  const toLocal = (id: string, m: Vec2): Vec2 => {
    const r = world.rooms[id] ?? { pos: [0, 0] as Vec2 };
    const a = ((r.rot ?? 0) * Math.PI) / 180;
    const dx = m[0] - r.pos[0];
    const dy = m[1] - r.pos[1];
    return [dx * Math.cos(a) + dy * Math.sin(a), -dx * Math.sin(a) + dy * Math.cos(a)];
  };

  // Door links: from each door to the door in the other room that leads back,
  // else to the spawn it lands on. Broken links are red.
  const links = useMemo(() => {
    const out: { a: Vec2; b: Vec2 | null; ok: boolean; label: string }[] = [];
    for (const [id, s] of Object.entries(specs)) {
      for (const d of s.doors ?? []) {
        const a = toMap(id, centroid(d.zone));
        const other = specs[d.to];
        const back = other?.doors?.find((x) => x.to === id);
        const sp = other?.spawns?.[d.spawn];
        const b = back ? toMap(d.to, centroid(back.zone)) : sp ? toMap(d.to, [sp[0], sp[1]]) : null;
        out.push({ a, b, ok: !!other && !!sp, label: `${id} → ${d.to}${!other ? " (no such room)" : !sp ? ` (no spawn ${d.spawn})` : ""}` });
      }
    }
    return out;
  }, [specs, world]);

  const pt = (e: React.PointerEvent | React.MouseEvent): Vec2 => {
    const r = svg.current!.getBoundingClientRect();
    const h = (view.w * r.height) / r.width;
    return [view.x + ((e.clientX - r.left) / r.width) * view.w, view.y + ((e.clientY - r.top) / r.height) * h];
  };

  const grab = (e: React.PointerEvent, d: Drag) => {
    e.stopPropagation();
    (e.target as Element).setPointerCapture(e.pointerId);
    if (d.kind !== "pan") remember();
    drag.current = d;
  };
  const downRoom = (e: React.PointerEvent, id: string) => {
    const [sx, sy] = pt(e);
    if (sel !== id) setCorner(null);
    setSel(id);
    setConfirmDel(false);
    const p = world.rooms[id].pos;
    grab(e, { kind: "room", id, sx, sy, ox: p[0], oy: p[1] });
  };
  const downBackground = (e: React.PointerEvent) => {
    setSel(null);
    setCorner(null);
    grab(e, { kind: "pan", sx: e.clientX, sy: e.clientY, ox: view.x, oy: view.y });
  };

  const move = (e: React.PointerEvent) => {
    const d = drag.current;
    if (!d) return;
    if (d.kind === "pan") {
      const r = svg.current!.getBoundingClientRect();
      const k = view.w / r.width;
      setView({ ...view, x: d.ox - (e.clientX - d.sx) * k, y: d.oy - (e.clientY - d.sy) * k });
      return;
    }
    const m = pt(e);
    if (d.kind === "room") {
      const nx = snap(d.ox + m[0] - d.sx, SNAP);
      const ny = snap(d.oy + m[1] - d.sy, SNAP);
      const cur = world.rooms[d.id];
      if (cur.pos[0] !== nx || cur.pos[1] !== ny) {
        setWorld({ ...world, rooms: { ...world.rooms, [d.id]: { ...cur, pos: [nx, ny] } } });
        setWorldDirty(true);
      }
      return;
    }
    const [lx, lz] = toLocal(d.id, m);
    if (d.kind === "corner") {
      const f = d.floor.map((p) => [...p] as Vec2);
      f[d.v] = [snap(lx, SHAPE_SNAP), snap(lz, SHAPE_SNAP)];
      setFloor(d.id, f);
      return;
    }
    // A wall moves along its own normal (in or out), its two corners with it.
    const a = d.floor[d.e];
    const b = d.floor[(d.e + 1) % d.floor.length];
    const ex = b[0] - a[0], ez = b[1] - a[1];
    const len = Math.hypot(ex, ez) || 1;
    const nx = -ez / len, nz = ex / len;
    const dist = snap((lx - d.start[0]) * nx + (lz - d.start[1]) * nz, SHAPE_SNAP);
    const f = d.floor.map((p) => [...p] as Vec2);
    for (const k of [d.e, (d.e + 1) % f.length]) f[k] = [snap(f[k][0] + nx * dist, 0.001), snap(f[k][1] + nz * dist, 0.001)];
    setFloor(d.id, f);
  };
  const up = () => {
    drag.current = null;
  };

  const wheel = (e: React.WheelEvent) => {
    const k = e.deltaY > 0 ? 1.15 : 1 / 1.15;
    const r = svg.current!.getBoundingClientRect();
    const fx = (e.clientX - r.left) / r.width;
    const fy = (e.clientY - r.top) / r.height;
    const h = (view.w * r.height) / r.width;
    const w2 = Math.min(400, Math.max(5, view.w * k));
    setView({ x: view.x + fx * (view.w - w2), y: view.y + fy * (h - (w2 * r.height) / r.width), w: w2 });
  };

  const addCorner = (id: string, e: number) => {
    const f = specs[id].floor.map((p) => [...p] as Vec2);
    const a = f[e];
    const b = f[(e + 1) % f.length];
    remember();
    f.splice(e + 1, 0, [snap((a[0] + b[0]) / 2, 0.001), snap((a[1] + b[1]) / 2, 0.001)]);
    if (setFloor(id, f)) setCorner(e + 1);
  };
  const deleteCorner = () => {
    if (!sel || corner === null) return;
    const f = specs[sel].floor.filter((_, i) => i !== corner);
    remember();
    if (setFloor(sel, f)) setCorner(null);
    else setError("A room needs at least 3 corners and a shape that doesn't cross itself.");
  };
  /** Sets the room's width (x) or depth (z): its floor stretched about its middle. */
  const resize = (id: string, axis: 0 | 1, size: number) => {
    const f = specs[id].floor;
    const vals = f.map((p) => p[axis]);
    const lo = Math.min(...vals), hi = Math.max(...vals);
    if (!(size > 0.5) || hi - lo < 1e-6) return;
    const mid = (lo + hi) / 2;
    const k = size / (hi - lo);
    remember();
    setFloor(id, f.map((p) => {
      const q = [...p] as Vec2;
      q[axis] = snap(mid + (p[axis] - mid) * k, 0.001);
      return q;
    }));
  };

  const rotate = (by: number) => {
    if (!sel) return;
    remember();
    const cur = world.rooms[sel];
    setWorld({ ...world, rooms: { ...world.rooms, [sel]: { ...cur, rot: (((cur.rot ?? 0) + by) % 360 + 360) % 360 } } });
    setWorldDirty(true);
  };
  const save = async (): Promise<boolean> => {
    try {
      for (const id of changed) await api.saveRoom(specs[id]);
      await api.saveWorld(world);
      setChanged([]);
      setWorldDirty(false);
      setError("");
      onChanged();
      return true;
    } catch (e) {
      setError((e as Error).message);
      return false;
    }
  };
  /** Before adding or deleting a room: unsaved map edits are saved (auto-save) or must be saved first. */
  const savedFirst = async () => !dirty || (autoSave ? await save() : (setError("Save the map first."), false));

  // App asks before switching to a room (D-062).
  useEffect(() => {
    guard.current = { unsaved: () => (dirty ? (changed.length ? `the map and ${changed.join(", ")}` : "the map") : ""), save };
  });
  useEffect(() => () => {
    guard.current = null;
  }, [guard]);
  const addRoom = async () => {
    const id = newId.trim();
    if (!ID_RE.test(id)) return setError("Room ids: lower case letters, digits and _, starting with a letter.");
    if (specs[id]) return setError(`There is already a room ${id}.`);
    if (!(await savedFirst())) return;
    try {
      await api.saveRoom(newRoomSpec(id));
      const w = { ...world, rooms: { ...world.rooms, [id]: { pos: [Math.round(view.x + view.w / 2), Math.round(view.y + 10)] as Vec2 } } };
      await api.saveWorld(w);
      setNewId("");
      setError("");
      await load();
      onChanged();
    } catch (e) {
      setError((e as Error).message);
    }
  };
  /** Renames the selected room (D-198): the server moves its files and changes every door and event that names it. */
  const renameRoom = async () => {
    const to = renameTo.trim();
    if (!sel || to === sel) return;
    if (!ID_RE.test(to)) return setError("Room ids: lower case letters, digits and _, starting with a letter.");
    if (specs[to]) return setError(`There is already a room ${to}.`);
    if (!(await savedFirst())) return;
    try {
      await api.renameRoom(sel, to);
      setError("");
      await load();
      setSel(to);
      onChanged();
    } catch (e) {
      setError((e as Error).message);
    }
  };
  const deleteRoom = async () => {
    if (!sel) return;
    if (!(await savedFirst())) return;
    const rooms = { ...world.rooms };
    delete rooms[sel];
    await api.deleteRoom(sel);
    await api.saveWorld({ ...world, rooms });   // keeps the start settings (D-212)
    setSel(null);
    setConfirmDel(false);
    await load();
    onChanged();
  };

  // Keys: Ctrl+Z / Ctrl+Y / Ctrl+S, Delete removes the selected corner.
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if ((e.target as HTMLElement).tagName === "INPUT") return;
      const k = e.key.toLowerCase();
      if (e.ctrlKey || e.metaKey) {
        if (k === "z") (e.shiftKey ? doRedo : doUndo)();
        else if (k === "y") doRedo();
        else if (k === "s") save();
        else return;
        e.preventDefault();
      } else if ((k === "delete" || k === "backspace") && corner !== null) deleteCorner();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  });
  useEffect(() => {
    const warn = (e: BeforeUnloadEvent) => {
      if (dirty) e.preventDefault();
    };
    window.addEventListener("beforeunload", warn);
    return () => window.removeEventListener("beforeunload", warn);
  }, [dirty]);

  const r = svg.current?.getBoundingClientRect();
  const vh = r ? (view.w * r.height) / r.width : view.w * 0.6;
  const hs = view.w / 140;   // handle size, constant on screen
  const selSpec = sel ? specs[sel] : undefined;
  const bounds = selSpec ? [0, 1].map((ax) => {
    const v = selSpec.floor.map((p) => p[ax]);
    return Math.round((Math.max(...v) - Math.min(...v)) * 100) / 100;
  }) : [0, 0];
  const strays = selSpec ? offFloor(selSpec) : [];

  return (
    <div className="h-full flex">
      <div className="flex-1 relative">
        <svg
          ref={svg}
          className="w-full h-full bg-zinc-950 touch-none select-none"
          viewBox={`${view.x} ${view.y} ${view.w} ${vh}`}
          onPointerDown={downBackground}
          onPointerMove={move}
          onPointerUp={up}
          onWheel={wheel}
        >
          <defs>
            <pattern id="grid" width="1" height="1" patternUnits="userSpaceOnUse">
              <path d="M1 0H0V1" fill="none" stroke="#27272a" strokeWidth="0.02" />
            </pattern>
          </defs>
          <rect x={view.x} y={view.y} width={view.w} height={vh} fill="url(#grid)" />
          {Object.entries(specs).map(([id, s]) => {
            const pts = s.floor.map((p) => toMap(id, p).join(",")).join(" ");
            const c = toMap(id, centroid(s.floor));
            return (
              <g key={id} onPointerDown={(e) => downRoom(e, id)} onDoubleClick={() => onOpen(id)} className="cursor-move">
                <polygon points={pts} fill={sel === id ? "#164e63" : "#27272a"} stroke={sel === id ? "#22d3ee" : "#71717a"} strokeWidth={0.08} />
                {(s.doors ?? []).map((d, i) => (
                  <polygon key={i} points={d.zone.map((p) => toMap(id, p).join(",")).join(" ")} fill="#16a34a" opacity={0.7} />
                ))}
                {Object.entries(s.spawns ?? {}).map(([k, sp]) => {
                  const [x, y] = toMap(id, [sp[0], sp[1]]);
                  return <circle key={k} cx={x} cy={y} r={0.15} fill="#facc15"><title>spawn {k}</title></circle>;
                })}
                <text x={c[0]} y={c[1]} fontSize={0.7} fill="#e4e4e7" textAnchor="middle" dominantBaseline="middle" pointerEvents="none">{id}</text>
              </g>
            );
          })}
          {links.map((l, i) =>
            l.b ? (
              <line key={i} x1={l.a[0]} y1={l.a[1]} x2={l.b[0]} y2={l.b[1]} stroke={l.ok ? "#4ade80" : "#f43f5e"} strokeWidth={0.08}
                strokeDasharray={l.ok ? undefined : "0.3 0.2"} pointerEvents="none" />
            ) : (
              <circle key={i} cx={l.a[0]} cy={l.a[1]} r={0.4} fill="none" stroke="#f43f5e" strokeWidth={0.08}><title>{l.label}</title></circle>
            ),
          )}
          {/* The selected room's shape handles: walls (drag to move, double-click to add a corner), corners. */}
          {selSpec && sel && (
            <g>
              {selSpec.floor.map((a, e) => {
                const b = selSpec.floor[(e + 1) % selSpec.floor.length];
                const ma = toMap(sel, a);
                const mb = toMap(sel, b);
                return (
                  <line key={`w${e}`} data-wall={e} x1={ma[0]} y1={ma[1]} x2={mb[0]} y2={mb[1]} stroke="#22d3ee" strokeOpacity={0.001}
                    strokeWidth={hs * 1.6} className="cursor-ew-resize"
                    onPointerDown={(ev) => grab(ev, { kind: "wall", id: sel, e, floor: selSpec.floor, start: toLocal(sel, pt(ev)) })}
                    onDoubleClick={(ev) => {
                      ev.stopPropagation();
                      addCorner(sel, e);
                    }}>
                    <title>Drag to move this wall · double-click to add a corner</title>
                  </line>
                );
              })}
              {selSpec.floor.map((p, v) => {
                const [x, y] = toMap(sel, p);
                return (
                  <rect key={`c${v}`} data-corner={v} x={x - hs / 2} y={y - hs / 2} width={hs} height={hs}
                    fill={corner === v ? "#ffffff" : "#22d3ee"} stroke="#0e7490" strokeWidth={hs / 8} className="cursor-move"
                    onPointerDown={(ev) => {
                      setCorner(v);
                      grab(ev, { kind: "corner", id: sel, v, floor: selSpec.floor });
                    }}>
                    <title>Corner {v + 1}: drag to move · Delete removes it</title>
                  </rect>
                );
              })}
            </g>
          )}
        </svg>
        <div className="absolute left-2 bottom-2 text-[10px] text-zinc-500">
          Drag rooms to place them · select a room to reshape it: drag corners or walls, double-click a wall to add a corner · wheel to zoom · drag the background to pan · double-click a room to edit it in 3D
        </div>
      </div>
      <aside className="w-72 border-l border-zinc-800 bg-zinc-900 text-xs overflow-auto">
        <div className="flex items-center gap-0.5 h-9 px-2 bg-zinc-850 border-b border-zinc-800">
          <MapIcon size={13} className="text-cyan-400 mr-1" />
          <span className="text-[11px] font-semibold uppercase tracking-wider text-zinc-300 flex-1">World map</span>
          <ToolButton icon={Save} label="Save" tip="Save the map and reshaped rooms (Ctrl+S)" on={dirty} disabled={!dirty} onClick={save} />
          <ToolButton icon={Undo2} tip="Undo (Ctrl+Z)" disabled={!undo.length} onClick={doUndo} />
          <ToolButton icon={Redo2} tip="Redo (Ctrl+Y)" disabled={!redo.length} onClick={doRedo} />
        </div>
        {changed.length > 0 && <div className="px-2 py-1 text-[11px] text-amber-400 border-b border-zinc-800">● Reshaped, not saved: {changed.join(", ")}</div>}
        <Section icon={Play} title="Game start">
          <Toggle icon={Shield} label="Player starts with armor" tip="Off: a new game starts the player without it; the player cannot strike until they get it back" value={world.start?.armored !== false}
            onChange={(v) => { remember(); setWorld({ ...world, start: { armored: v } }); setWorldDirty(true); }} />
          <Hint>The game opens in the room that has a spawn called "start".</Hint>
        </Section>
        <Section icon={Plus} title="New room">
          <div className="flex gap-1">
            <input className="field" placeholder="room id, e.g. lab" value={newId} onChange={(e) => setNewId(e.target.value)}
              onKeyDown={(e) => e.key === "Enter" && addRoom()} />
            <ToolButton icon={Plus} tip="Add the room" onClick={addRoom} />
          </div>
        </Section>
        {sel && selSpec && (
          <>
            <Section icon={Box} title={`Room ${sel}`}>
              <div className="flex gap-1 flex-wrap items-center">
                <button className="btn btn-on h-7" onClick={() => onOpen(sel)}><SquarePen size={13} /> Edit in 3D</button>
                <ToolButton icon={RotateCcw} tip="Turn on the map, left" onClick={() => rotate(-90)} />
                <ToolButton icon={RotateCw} tip="Turn on the map, right" onClick={() => rotate(90)} />
                <span className="flex-1" />
                {!confirmDel ? (
                  <ToolButton icon={Trash2} tip="Delete room" onClick={() => setConfirmDel(true)} />
                ) : (
                  <ToolButton icon={Trash2} label={`Delete ${sel}`} tip="Delete it for real (its files go to the backup folder)" warn onClick={deleteRoom} />
                )}
              </div>
              <div className="flex gap-1 items-center">
                <input className="field flex-1" aria-label="Room name" value={renameTo} onChange={(e) => setRenameTo(e.target.value)}
                  onKeyDown={(e) => e.key === "Enter" && renameRoom()} />
                <button className="btn h-7" disabled={!renameTo.trim() || renameTo.trim() === sel} onClick={renameRoom}>Rename</button>
              </div>
              <Hint>Renaming moves its files and changes every door and event that leads to it.</Hint>
            </Section>
            <Section icon={Ruler} title="Shape">
              <VecField icon={Ruler} label="Size (stretches the floor)" axes={["w", "d"]} step={0.1} min={1} unit=" m" value={bounds}
                onChange={(v) => {
                  if (v[0] !== bounds[0]) resize(sel, 0, v[0]);
                  else if (v[1] !== bounds[1]) resize(sel, 1, v[1]);
                }} />
              <div className="flex items-center gap-2 text-[11px] text-zinc-400">
                <Pentagon size={12} className="text-zinc-500" /> {Math.abs(area(selSpec.floor)).toFixed(1)} m² · {selSpec.floor.length} corners
              </div>
              {corner !== null && corner < selSpec.floor.length && (
                <div className="flex flex-col gap-1 rounded border border-zinc-700 p-1.5">
                  <div className="flex items-center gap-1 text-[11px] text-zinc-300">
                    <span className="flex-1">Corner {corner + 1}</span>
                    <ToolButton icon={Trash2} tip="Delete corner (Del)" onClick={deleteCorner} />
                  </div>
                  <div className="grid grid-cols-2 gap-1">
                    {[0, 1].map((ax) => (
                      <Scrub key={ax} axis={ax ? "z" : "x"} step={SHAPE_SNAP} value={selSpec.floor[corner][ax]} onChange={(n) => {
                        const f = selSpec.floor.map((p) => [...p] as Vec2);
                        f[corner][ax] = n;
                        remember();
                        if (!setFloor(sel, f)) setError("That would make the floor cross itself.");
                      }} />
                    ))}
                  </div>
                </div>
              )}
              <Hint>Drag a corner or a wall on the map (10 cm steps). Double-click a wall to add a corner. Doors move in with their wall.</Hint>
              {strays.length > 0 && (
                <div className="flex gap-1.5 text-[11px] text-amber-400"><TriangleAlert size={13} className="shrink-0" /> Now off the floor (move them in 3D): {strays.join(", ")}</div>
              )}
            </Section>
            <Section icon={DoorOpen} title="Doors" count={(selSpec.doors ?? []).length}>
              {(selSpec.doors ?? []).map((d, i) => <div key={i} className="flex items-center gap-1.5 text-zinc-300"><DoorOpen size={12} className="text-zinc-500" /> {d.id} → {d.to}</div>)}
              {!(selSpec.doors ?? []).length && <Hint>None yet: add them in 3D.</Hint>}
            </Section>
          </>
        )}
        <Section icon={Link2} title="Links" count={links.length}>
          {links.map((l, i) => (
            <div key={i} className={`flex items-center gap-1.5 ${l.ok ? "text-zinc-400" : "text-rose-400"}`}>
              {l.ok ? <Link2 size={12} /> : <TriangleAlert size={12} />} {l.label}
            </div>
          ))}
        </Section>
        {error && <div className="m-2 flex gap-1.5 text-rose-400"><TriangleAlert size={13} className="shrink-0" /> {error}</div>}
      </aside>
    </div>
  );
}
