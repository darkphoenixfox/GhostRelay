import { useEffect, useMemo, useRef, useState } from "react";
import { Box, DoorOpen, Grid3x3, Link2, Magnet, Map as MapIcon, Pentagon, Play, Plus, Redo2, RotateCcw, RotateCw, Ruler, Save, Shield, SquarePen, Trash2, TriangleAlert, Undo2 } from "lucide-react";
import { Hint, Scrub, Section, Toggle, ToolButton, VecField } from "./ui";
import type { GuardRef } from "./nav";
import { api } from "./api";
import { MAP_SNAP_DIST, snapPoints, snapRoom, snapWall, type MapGuides } from "../../shared/map_snapping.ts";
import { MAP_KINDS, type MapKind } from "../../shared/schema.ts";
import { area, floorOk, ID_RE, offFloor, withFloor, type Poly, type RoomSpec, type Vec2, type WorldMap } from "../../shared/schema.ts";

const SNAP = 0.5;          // m: rooms move on the map in these steps
const SHAPE_SNAP = 0.1;    // m: corners and walls move in these steps (D-060)
const FREE = 0.01;         // m: the steps with the grid snap off (D-295)
const MAX_UNDO = 100;

/** A new room: a 6 x 4 m box with one camera looking in and a spawn. */
export function newRoomSpec(id: string): RoomSpec {
  return {
    id,
    floor: [[-3, 2], [3, 2], [3, -2], [-3, -2]],
    wall_h: 3.0,
    environment: { lights: "sync" },
    colors: { floor: [0.12, 0.1, 0.09], wall: [0.2, 0.17, 0.16] },
    props: [],
    lights: [
      { name:"Ceiling", pos:[0.12,2.57,0.6], color:[1,0.94,0.87], power:300, energy:1.2, range:8 },
      { name:"Side fill", pos:[-2.25,1.3,-0.6], color:[0.2,0.72,1], power:38, energy:0.65, range:3.5 },
    ],
    cameras: [{ id: "a", pos: [-2.6, 2.6, 1.8], look: [1, 0.6, -1], fov: 55, zone: [[-3, 2], [3, 2], [3, -2], [-3, -2]] }],
    doors: [],
    spawns: { start: [0, 0, 0] },
  };
}

const centroid = (p: Poly): Vec2 => [p.reduce((s, q) => s + q[0], 0) / p.length, p.reduce((s, q) => s + q[1], 0) / p.length];
const snap = (v: number, step: number) => Math.round(Math.round(v / step) * step * 1000) / 1000;
/** A room-local point on the map with the room at `pos`, turned `rot` degrees. */
const mapAt = (pos: Vec2, rot: number, p: Vec2): Vec2 => {
  const a = (rot * Math.PI) / 180;
  return [pos[0] + p[0] * Math.cos(a) - p[1] * Math.sin(a), pos[1] + p[0] * Math.sin(a) + p[1] * Math.cos(a)];
};
/** A setting kept between visits (D-295). */
function useStored(key: string): [boolean, (on: boolean) => void] {
  const [v, setV] = useState(() => localStorage.getItem(key) !== "0");
  return [v, (on: boolean) => {
    setV(on);
    localStorage.setItem(key, on ? "1" : "0");
  }];
}

type Drag =
  | { kind: "room"; id: string; sx: number; sy: number; ox: number; oy: number; from: Record<string, Vec2> }
  | { kind: "box"; sx: number; sy: number; keep: string[] }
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
  const [sel, setSel] = useState<string | null>(null);   // the room the panel shows (and the one grabbed last)
  const [group, setGroup] = useState<string[]>([]);       // every selected room (D-296)
  const [box, setBox] = useState<[Vec2, Vec2] | null>(null);   // the selection box being drawn
  const one = group.length <= 1 ? sel : null;              // the one room selected, if only one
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
  const [snapGrid, setSnapGrid] = useStored("gr.mapSnapGrid");
  const [snapObjects, setSnapObjects] = useStored("gr.mapSnapObjects");
  const [guides, setGuides] = useState<MapGuides>({});
  // Each act is a map of its own (D-298): the rooms of the act picked, or all.
  const [act, setActState] = useState(() => localStorage.getItem("gr.mapAct") ?? "all");
  const acts = useMemo(() => [...new Set(Object.values(world.rooms).map((r) => r.act ?? ""))].sort((a, b) =>
    a === "" ? 1 : b === "" ? -1 : a.localeCompare(b, undefined, { numeric: true })), [world]);
  // The maps to pick from: each act, and each floor of an act that has floors (D-299), as "act|floor".
  const views = useMemo(() => {
    const out: string[] = [];
    for (const a of acts) {
      out.push(a);
      const lv = [...new Set([...Object.values(world.rooms), ...Object.values(world.zones ?? {})].filter((r) => (r.act ?? "") === a && r.level).map((r) => r.level!))];
      lv.sort((x, y) => x.localeCompare(y, undefined, { numeric: true }));
      for (const l of lv) out.push(`${a}|${l}`);
    }
    return out;
  }, [world, acts]);
  const [actOf, levelOf] = act.split("|");
  const showsPlace = (r: { act?: string; level?: string } | undefined) =>
    act === "all" || ((r?.act ?? "") === actOf && (levelOf === undefined || (r?.level ?? "") === levelOf));
  const shown = (id: string) => showsPlace(world.rooms[id]);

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
    return mapAt(r.pos, r.rot ?? 0, p);
  };
  /** Every corner on the map but those of room `id` (or but its corner `skip`, if given). */
  const cornersBut = (id: string, skip?: number): Vec2[] =>
    Object.entries(specs).filter(([o]) => shown(o)).flatMap(([o, s]) => s.floor.filter((_, i) => o !== id || (skip !== undefined && i !== skip)).map((p) => toMap(o, p)));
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
    const out: { a: Vec2; b: Vec2 | null; ok: boolean; label: string; away?: boolean; floor?: string; apart?: boolean }[] = [];
    for (const [id, s] of Object.entries(specs)) {
      if (!shown(id)) continue;
      for (const d of s.doors ?? []) {
        if (specs[d.to] && !shown(d.to)) {   // into another act's map
          out.push({ a: toMap(id, centroid(d.zone)), b: null, ok: true, away: true, label: `${id} → ${d.to} (${world.rooms[d.to]?.act ? `act ${world.rooms[d.to].act}` : "no act"})` });
          continue;
        }
        const a = toMap(id, centroid(d.zone));
        const other = specs[d.to];
        const back = other?.doors?.find((x) => x.to === id);
        const sp = other?.spawns?.[d.spawn];
        const b = back ? toMap(d.to, centroid(back.zone)) : sp ? toMap(d.to, [sp[0], sp[1]]) : null;
        const ok = !!other && !!sp;
        // Doors that meet (wall to wall) need no line; one to another floor gets a ring (D-299).
        if (ok && b && Math.hypot(a[0] - b[0], a[1] - b[1]) < 1.7) continue;
        const otherLevel = world.rooms[d.to]?.level, myLevel = world.rooms[id]?.level;
        if (ok && otherLevel && myLevel && otherLevel !== myLevel) {
          out.push({ a, b: null, ok: true, away: true, floor: otherLevel, label: `${id} → ${d.to} (${otherLevel})` });
          continue;
        }
        out.push({ a, b, ok, apart: ok, label: `${id} → ${d.to}${!other ? " (no such room)" : !sp ? ` (no spawn ${d.spawn})` : " (the rooms don't meet)"}` });
      }
    }
    return out;
  }, [specs, world, act]);

  /** Shows one act's map (or all), framed to fit. */
  const pickAct = (a: string) => {
    setActState(a);
    localStorage.setItem("gr.mapAct", a);
    select([], null);
    const [aa, ll] = a.split("|");
    const ids = Object.keys(specs).filter((id) => a === "all" || ((world.rooms[id]?.act ?? "") === aa && (ll === undefined || (world.rooms[id]?.level ?? "") === ll)));
    const pts = ids.flatMap((id) => specs[id].floor.map((p) => toMap(id, p)));
    if (!pts.length) return;
    const x0 = Math.min(...pts.map((p) => p[0])), x1 = Math.max(...pts.map((p) => p[0]));
    const y0 = Math.min(...pts.map((p) => p[1])), y1 = Math.max(...pts.map((p) => p[1]));
    const r = svg.current?.getBoundingClientRect();
    const k = r ? r.height / r.width : 0.6;
    const w = Math.max(x1 - x0, (y1 - y0) / k) + 8;
    setView({ x: (x0 + x1) / 2 - w / 2, y: (y0 + y1) / 2 - (w * k) / 2, w });
  };
  /** Puts the selected rooms in an act ("" for none). */
  const setRoomAct = (a: string) => {
    remember();
    const rooms = { ...world.rooms };
    for (const id of group) {
      const r = { ...rooms[id] };
      if (a) r.act = a;
      else delete r.act;
      rooms[id] = r;
    }
    setWorld({ ...world, rooms });
    setWorldDirty(true);
  };
  /** A room's name, kind or floor on the map ("" clears it, D-299). */
  const setRoomField = (id: string, key: "name" | "kind" | "level", v: string) => {
    remember();
    const r = { ...world.rooms[id] } as Record<string, unknown>;
    if (v && !(key === "kind" && v === "room")) r[key] = v;
    else delete r[key];
    setWorld({ ...world, rooms: { ...world.rooms, [id]: r as unknown as typeof world.rooms[string] } });
    setWorldDirty(true);
  };
  const actName = (a: string) => {
    if (a === "all") return "All acts";
    const [aa, ll] = a.split("|");
    return (aa ? `Act ${aa}` : "No act") + (ll ? ` · ${ll}` : "");
  };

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
  /** Selects these rooms; the panel shows `primary`. */
  const select = (ids: string[], primary: string | null = ids[ids.length - 1] ?? null) => {
    if (primary !== sel || ids.length > 1) setCorner(null);
    setGroup(ids);
    setSel(primary);
    setConfirmDel(false);
  };
  // Click: that room alone, unless it is in the selection (drag them all).
  // Shift or Ctrl+click: add it to the selection, or take it out (D-296).
  const downRoom = (e: React.PointerEvent, id: string) => {
    const [sx, sy] = pt(e);
    let ids = group.includes(id) ? group : [id];
    if (e.shiftKey || e.ctrlKey || e.metaKey) {
      if (group.includes(id)) {
        e.stopPropagation();
        select(group.filter((g) => g !== id));
        return;
      }
      ids = [...group, id];
    }
    select(ids, id);
    const p = world.rooms[id].pos;
    grab(e, { kind: "room", id, sx, sy, ox: p[0], oy: p[1], from: Object.fromEntries(ids.map((g) => [g, [...world.rooms[g].pos] as Vec2])) });
  };
  // Drag the background to pan; Shift+drag draws a box that selects the rooms in it.
  const downBackground = (e: React.PointerEvent) => {
    if (e.shiftKey || e.ctrlKey || e.metaKey) {
      const [sx, sy] = pt(e);
      e.stopPropagation();
      (e.target as Element).setPointerCapture(e.pointerId);
      drag.current = { kind: "box", sx, sy, keep: group };
      setBox([[sx, sy], [sx, sy]]);
      return;
    }
    select([], null);
    grab(e, { kind: "pan", sx: e.clientX, sy: e.clientY, ox: view.x, oy: view.y });
  };
  /** The rooms whose whole floor lies in the box. */
  const inBox = (a: Vec2, b: Vec2) => Object.keys(specs).filter(shown).filter((id) => specs[id].floor.every((p) => {
    const q = toMap(id, p);
    return q[0] >= Math.min(a[0], b[0]) && q[0] <= Math.max(a[0], b[0]) && q[1] >= Math.min(a[1], b[1]) && q[1] <= Math.max(a[1], b[1]);
  }));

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
    if (d.kind === "box") {
      setBox([[d.sx, d.sy], m]);
      const ids = [...d.keep, ...inBox([d.sx, d.sy], m).filter((id) => !d.keep.includes(id))];
      select(ids, ids.length === 1 ? ids[0] : null);
      return;
    }
    const reach = Math.max(MAP_SNAP_DIST, view.w / 140);   // about a handle's size on screen
    if (d.kind === "room") {   // the grabbed room, and every other selected one by as much (D-296)
      const ids = Object.keys(d.from);
      const cur = world.rooms[d.id];
      let nx = d.ox + m[0] - d.sx, ny = d.oy + m[1] - d.sy;
      let caught = [false, false], g: MapGuides = {};
      if (snapObjects) {   // their corners on the other rooms' corners, their doors on the doors they link to outside the group
        const shift: Vec2 = [nx - d.ox, ny - d.oy];
        const at = (id: string, p: Vec2) => mapAt([d.from[id][0] + shift[0], d.from[id][1] + shift[1]], world.rooms[id].rot ?? 0, p);
        const doors: [Vec2, Vec2][] = [];
        const corners: Vec2[] = [];
        for (const id of ids) {
          corners.push(...specs[id].floor.map((p) => at(id, p)));
          for (const dr of specs[id].doors ?? []) {
            const back = !ids.includes(dr.to) ? specs[dr.to]?.doors?.find((x) => x.to === id) : undefined;
            if (back) doors.push([at(id, centroid(dr.zone)), toMap(dr.to, centroid(back.zone))]);
          }
        }
        const others = Object.entries(specs).filter(([o]) => !ids.includes(o) && shown(o)).flatMap(([o, s]) => s.floor.map((p) => toMap(o, p)));
        const r = snapRoom(corners, doors, others, reach);
        nx += r.d[0];
        ny += r.d[1];
        caught = [!!r.door || r.guides.x !== undefined, !!r.door || r.guides.y !== undefined];
        g = r.guides;
      }
      nx = caught[0] ? snap(nx, 0.001) : snap(nx, snapGrid ? SNAP : FREE);
      ny = caught[1] ? snap(ny, 0.001) : snap(ny, snapGrid ? SNAP : FREE);
      setGuides(g);
      if (cur.pos[0] !== nx || cur.pos[1] !== ny) {
        const rooms = { ...world.rooms };
        for (const id of ids) rooms[id] = { ...rooms[id], pos: [snap(d.from[id][0] + nx - d.ox, 0.001), snap(d.from[id][1] + ny - d.oy, 0.001)] };
        setWorld({ ...world, rooms });
        setWorldDirty(true);
      }
      return;
    }
    const step = snapGrid ? SHAPE_SNAP : FREE;
    const [lx, lz] = toLocal(d.id, m);
    if (d.kind === "corner") {
      const f = d.floor.map((p) => [...p] as Vec2);
      const near = snapObjects ? cornersBut(d.id, d.v) : [];
      const r = snapObjects ? snapPoints([m], near.map((p) => p[0]), near.map((p) => p[1]), reach) : null;
      if (r && (r.guides.x !== undefined || r.guides.y !== undefined)) {   // caught: the other axis on the grid, on the map
        const p: Vec2 = [r.guides.x ?? snap(m[0], step), r.guides.y ?? snap(m[1], step)];
        const l = toLocal(d.id, p);
        f[d.v] = [snap(l[0], 0.001), snap(l[1], 0.001)];
        setGuides(r.guides);
      } else {
        f[d.v] = [snap(lx, step), snap(lz, step)];
        setGuides({});
      }
      setFloor(d.id, f);
      return;
    }
    // A wall moves along its own normal (in or out), its two corners with it.
    const a = d.floor[d.e];
    const b = d.floor[(d.e + 1) % d.floor.length];
    const ex = b[0] - a[0], ez = b[1] - a[1];
    const len = Math.hypot(ex, ez) || 1;
    const nx = -ez / len, nz = ex / len;
    const raw = (lx - d.start[0]) * nx + (lz - d.start[1]) * nz;
    const others = snapObjects ? cornersBut(d.id).concat(d.floor.filter((_, i) => i !== d.e && i !== (d.e + 1) % d.floor.length).map((p) => toMap(d.id, p))).map((p) => toLocal(d.id, p)) : [];
    const caught = snapObjects ? snapWall(a, b, [nx, nz], raw, others, reach) : null;
    const dist = caught ?? snap(raw, step);
    const f = d.floor.map((p) => [...p] as Vec2);
    for (const k of [d.e, (d.e + 1) % f.length]) f[k] = [snap(f[k][0] + nx * dist, 0.001), snap(f[k][1] + nz * dist, 0.001)];
    setFloor(d.id, f);
  };
  const up = () => {
    drag.current = null;
    setGuides({});
    setBox(null);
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
      const w = { ...world, rooms: { ...world.rooms, [id]: { pos: [Math.round(view.x + view.w / 2), Math.round(view.y + 10)] as Vec2, ...(act !== "all" && act ? { act } : {}) } } };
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
      select([to], to);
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
    select([], null);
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
        else if (k === "a") select(Object.keys(specs).filter(shown), null);
        else return;
        e.preventDefault();
      } else if ((k === "delete" || k === "backspace") && corner !== null) deleteCorner();
      else if (k === "escape") select([], null);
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
          className="w-full h-full bg-[#0f1115] touch-none select-none"
          viewBox={`${view.x} ${view.y} ${view.w} ${vh}`}
          onPointerDown={downBackground}
          onPointerMove={move}
          onPointerUp={up}
          onWheel={wheel}
        >
          <defs>
            <pattern id="grid" width="1" height="1" patternUnits="userSpaceOnUse">
              <path d="M1 0H0V1" fill="none" stroke="#1c1f26" strokeWidth="0.02" />
            </pattern>
            {(["sealed", "collapsed", "plant"] as const).map((k) => (
              <pattern key={k} id={`h_${k}`} width="0.6" height="0.6" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">
                <line x1="0" y1="0" x2="0" y2="0.6" stroke={HATCH[k]} strokeWidth="0.18" />
              </pattern>
            ))}
          </defs>
          <rect x={view.x} y={view.y} width={view.w} height={vh} fill="url(#grid)" />
          {/* Spaces that are no room (D-299): sealed, collapsed, plant. */}
          {Object.entries(world.zones ?? {}).filter(([, z]) => showsPlace(z)).map(([zid, z]) => {
            const pts = z.poly.map((p) => p.join(",")).join(" ");
            return (
              <g key={zid}>
                <polygon points={pts} fill={KIND_FILL[z.kind]} stroke="#0b0b0d" strokeWidth={0.1}><title>{z.name} ({z.kind})</title></polygon>
                {HATCHED.has(z.kind) && <polygon points={pts} fill={`url(#h_${z.kind})`} pointerEvents="none" />}
                <RoomLabel at={polyCentre(z.poly)} floor={z.poly} name={z.name} kind={z.kind} />
              </g>
            );
          })}
          {Object.entries(specs).filter(([id]) => shown(id)).map(([id, s]) => {
            const pts = s.floor.map((p) => toMap(id, p).join(",")).join(" ");
            const c = toMap(id, centroid(s.floor));
            return (
              <g key={id} onPointerDown={(e) => downRoom(e, id)} onDoubleClick={() => onOpen(id)} className="cursor-move">
                <polygon points={pts} fill={KIND_FILL[world.rooms[id]?.kind ?? "room"]} stroke={group.includes(id) ? "#22d3ee" : "#0b0b0d"} strokeWidth={group.includes(id) ? 0.14 : 0.1} />
                {HATCHED.has(world.rooms[id]?.kind ?? "room") && <polygon points={pts} fill={`url(#h_${world.rooms[id]?.kind})`} pointerEvents="none" />}
                {group.includes(id) && <polygon points={pts} fill="#22d3ee" fillOpacity={0.12} pointerEvents="none" />}
                {(s.doors ?? []).map((d, i) => (
                  <polygon key={i} points={d.zone.map((p) => toMap(id, p).join(",")).join(" ")} fill={d.locked ? "#fbbf24" : "#4ade80"} opacity={0.9}>
                    <title>{d.id} → {d.to}{d.locked ? " (starts locked)" : ""}</title></polygon>
                ))}
                {Object.entries(s.spawns ?? {}).map(([k, sp]) => {
                  const [x, y] = toMap(id, [sp[0], sp[1]]);
                  return <circle key={k} cx={x} cy={y} r={0.15} fill="#facc15"><title>spawn {k}</title></circle>;
                })}
                <RoomLabel at={c} floor={s.floor.map((p) => toMap(id, p))} name={world.rooms[id]?.name} id={id} kind={world.rooms[id]?.kind ?? "room"} />
              </g>
            );
          })}
          {/* The building's outer wall: every edge no other space shares (D-299). */}
          <path d={outerWall([
            ...Object.entries(specs).filter(([id]) => shown(id)).map(([id, s]) => s.floor.map((p) => toMap(id, p))),
            ...Object.values(world.zones ?? {}).filter((z) => showsPlace(z)).map((z) => z.poly),
          ])} stroke="#e5e7eb" strokeWidth={0.22} fill="none" strokeLinecap="square" pointerEvents="none" />
          {links.map((l, i) =>
            l.b ? (
              <line key={i} x1={l.a[0]} y1={l.a[1]} x2={l.b[0]} y2={l.b[1]} stroke="#f43f5e" strokeWidth={0.08}
                strokeDasharray="0.3 0.2"><title>{l.label}</title></line>
            ) : (
              <g key={i}>
                <circle cx={l.a[0]} cy={l.a[1]} r={0.45} fill="#0f1115" stroke={l.floor ? "#a78bfa" : l.away ? "#fbbf24" : "#f43f5e"} strokeWidth={0.08}><title>{l.label}</title></circle>
                {l.floor && <text x={l.a[0]} y={l.a[1]} fontSize={0.42} fill="#c4b5fd" textAnchor="middle" dominantBaseline="central" pointerEvents="none">{l.floor}</text>}
              </g>
            ),
          )}
          {/* What a snap caught on (D-295). */}
          {guides.x !== undefined && <line x1={guides.x} y1={view.y} x2={guides.x} y2={view.y + vh} stroke="#f472b6" strokeWidth={hs / 6} strokeDasharray={`${hs / 2} ${hs / 3}`} pointerEvents="none" />}
          {guides.y !== undefined && <line x1={view.x} y1={guides.y} x2={view.x + view.w} y2={guides.y} stroke="#f472b6" strokeWidth={hs / 6} strokeDasharray={`${hs / 2} ${hs / 3}`} pointerEvents="none" />}
          {/* The selected room's shape handles: walls (drag to move, double-click to add a corner), corners. */}
          {box && (
            <rect x={Math.min(box[0][0], box[1][0])} y={Math.min(box[0][1], box[1][1])} width={Math.abs(box[1][0] - box[0][0])} height={Math.abs(box[1][1] - box[0][1])}
              fill="#22d3ee" fillOpacity={0.08} stroke="#22d3ee" strokeWidth={hs / 8} strokeDasharray={`${hs / 2} ${hs / 3}`} pointerEvents="none" />
          )}
          {selSpec && sel && one && (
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
        <select className="field absolute left-2 top-2 bg-zinc-900" style={{ width: 150 }} aria-label="Act" value={act} onChange={(e) => pickAct(e.target.value)}
          title="Each act has its own map: pick which to show">
          {["all", ...views].map((a) => <option key={a} value={a} className="bg-zinc-900">{actName(a)}</option>)}
        </select>
        <div className="absolute left-2 bottom-2 text-[10px] text-zinc-500">
          Drag rooms to place them · Shift+click or Shift+drag to select several and move them together · select a room to reshape it: drag corners or walls, double-click a wall to add a corner · wheel to zoom · drag the background to pan · double-click a room to edit it in 3D
        </div>
      </div>
      <aside className="w-72 border-l border-zinc-800 bg-zinc-900 text-xs overflow-auto">
        <div className="flex items-center gap-0.5 h-9 px-2 bg-zinc-850 border-b border-zinc-800">
          <MapIcon size={13} className="text-cyan-400 mr-1" />
          <span className="text-[11px] font-semibold uppercase tracking-wider text-zinc-300 flex-1">World map</span>
          <ToolButton icon={Grid3x3} tip={`Snap to grid ${snapGrid ? "on" : "off"}: rooms move in ${SNAP} m steps, corners and walls in ${SHAPE_SNAP * 100} cm`} on={snapGrid} onClick={() => setSnapGrid(!snapGrid)} />
          <ToolButton icon={Magnet} tip={`Snap to objects ${snapObjects ? "on" : "off"}: corners and walls catch on other rooms' corners, doors on the doors they link to`} on={snapObjects} onClick={() => setSnapObjects(!snapObjects)} />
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
        {group.length > 1 && (
          <Section icon={Box} title={`${group.length} rooms`}>
            <div className="text-zinc-300">{group.join(", ")}</div>
            <ActPick acts={acts} value={(() => { const v = new Set(group.map((g) => world.rooms[g]?.act ?? "")); return v.size === 1 ? [...v][0] : "?"; })()} onChange={setRoomAct} />
            <Hint>Drag any of them to move them all. Shift or Ctrl+click a room to add it or take it out; Shift+drag on the map to box-select; Ctrl+A for all, Esc for none.</Hint>
          </Section>
        )}
        {sel && selSpec && one && (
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
              <ActPick acts={acts} value={world.rooms[sel]?.act ?? ""} onChange={setRoomAct} />
              <div className="flex gap-1 items-center">
                <span className="text-[11px] text-zinc-400 w-8">Name</span>
                <input className="field flex-1" aria-label="Name on the map" placeholder={sel} value={world.rooms[sel]?.name ?? ""}
                  onChange={(e) => setRoomField(sel, "name", e.target.value.slice(0, 60))} />
              </div>
              <div className="flex gap-1 items-center">
                <span className="text-[11px] text-zinc-400 w-8">Kind</span>
                <select className="field flex-1" aria-label="Kind" value={world.rooms[sel]?.kind ?? "room"} onChange={(e) => setRoomField(sel, "kind", e.target.value)}>
                  {MAP_KINDS.map((k) => <option key={k} value={k}>{k}</option>)}
                </select>
                <span className="text-[11px] text-zinc-400">Floor</span>
                <input className="field w-14" aria-label="Floor" placeholder="—" value={world.rooms[sel]?.level ?? ""}
                  onChange={(e) => setRoomField(sel, "level", e.target.value.replace(/[^A-Za-z0-9 _-]/g, "").slice(0, 24))} />
              </div>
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
              <Hint>Drag a corner or a wall on the map ({snapGrid ? "10 cm steps" : "free"}{snapObjects ? ", catching on other rooms' corners" : ""}). Double-click a wall to add a corner. Doors move in with their wall.</Hint>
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


/** Which act a room is in: one of the acts on the map, none, or a new one (D-298). */
function ActPick({ acts, value, onChange }: { acts: string[]; value: string; onChange: (a: string) => void }) {
  const [adding, setAdding] = useState(false);
  const [name, setName] = useState("");
  const all = [...new Set([...acts.filter(Boolean), ...(value && value !== "?" ? [value] : [])])];
  return (
    <div className="flex gap-1 items-center">
      <span className="text-[11px] text-zinc-400 w-8">Act</span>
      {!adding ? (
        <select className="field flex-1" aria-label="Room's act" value={value} onChange={(e) => (e.target.value === "+" ? setAdding(true) : onChange(e.target.value))}>
          {value === "?" && <option value="?" disabled>mixed</option>}
          {all.map((a) => <option key={a} value={a}>Act {a}</option>)}
          <option value="">No act</option>
          <option value="+">New act…</option>
        </select>
      ) : (
        <input className="field flex-1" autoFocus placeholder="e.g. IV" value={name} onChange={(e) => setName(e.target.value)}
          onKeyDown={(e) => {
            if (e.key === "Enter" && /^[A-Za-z0-9 _-]{1,24}$/.test(name.trim())) { onChange(name.trim()); setAdding(false); setName(""); }
            if (e.key === "Escape") setAdding(false);
          }} onBlur={() => setAdding(false)} />
      )}
    </div>
  );
}

// --- the map's look (D-299): as the floor plans in docs/maps -------------------
const KIND_FILL: Record<MapKind, string> = { room: "#3a3f47", corridor: "#26303d", vertical: "#3b3352", sealed: "#1b1b1f", collapsed: "#2a1a18", plant: "#1d2420" };
const KIND_TEXT: Record<MapKind, string> = { room: "#e8e8ea", corridor: "#9fb2c8", vertical: "#cbbcf0", sealed: "#8a8a92", collapsed: "#c79286", plant: "#86a08e" };
const HATCH: Record<string, string> = { sealed: "#55555c", collapsed: "#7a3a30", plant: "#3d5a46" };
const HATCHED = new Set<string>(["sealed", "collapsed", "plant"]);
const KIND_NOTE: Partial<Record<MapKind, string>> = { sealed: "sealed", collapsed: "collapsed", plant: "plant, no access" };

function polyCentre(p: Vec2[]): Vec2 {
  let a = 0, cx = 0, cz = 0;
  for (let i = 0; i < p.length; i++) {
    const [x0, z0] = p[i], [x1, z1] = p[(i + 1) % p.length];
    const c = x0 * z1 - x1 * z0;
    a += c; cx += (x0 + x1) * c; cz += (z0 + z1) * c;
  }
  return Math.abs(a) < 1e-9 ? p[0] : [cx / (3 * a), cz / (3 * a)];
}

/** A space's name, its id under it (small), and what it is if no one can go in; turned to run along a tall thin space. */
function RoomLabel({ at, floor, name, id, kind }: { at: Vec2; floor: Vec2[]; name?: string; id?: string; kind: MapKind }) {
  const xs = floor.map((p) => p[0]), zs = floor.map((p) => p[1]);
  const w = Math.max(...xs) - Math.min(...xs), h = Math.max(...zs) - Math.min(...zs);
  const tall = h > w * 2 && w < 4.5;
  const lines: [string, number, string][] = [[name ?? id ?? "", 0.62, KIND_TEXT[kind]]];
  if (name && id) lines.push([id, 0.38, "#71717a"]);
  if (KIND_NOTE[kind]) lines.push([KIND_NOTE[kind]!, 0.42, KIND_TEXT[kind]]);
  return (
    <g transform={tall ? `rotate(-90 ${at[0]} ${at[1]})` : undefined} pointerEvents="none">
      {lines.map(([t, size, col], i) => (
        <text key={i} x={at[0]} y={at[1] + (i - (lines.length - 1) / 2) * 0.62} fontSize={size} fill={col}
          textAnchor="middle" dominantBaseline="middle" fontFamily="Segoe UI, Arial">{t}</text>
      ))}
    </g>
  );
}

/** The outline of a group of spaces: the parts of their edges that no other space's edge lies along. */
function outerWall(shapes: Vec2[][]): string {
  const segs: [Vec2, Vec2][] = shapes.flatMap((p) => p.map((a, i) => [a, p[(i + 1) % p.length]] as [Vec2, Vec2]));
  let d = "";
  segs.forEach(([a, b], i) => {
    const ex = b[0] - a[0], ez = b[1] - a[1], len = Math.hypot(ex, ez);
    if (len < 1e-6) return;
    const ux = ex / len, uz = ez / len;
    const cover: [number, number][] = [];   // the stretches of this edge another edge lies along
    segs.forEach(([c, e], j) => {
      if (j === i) return;
      const d0 = (c[0] - a[0]) * -uz + (c[1] - a[1]) * ux, d1 = (e[0] - a[0]) * -uz + (e[1] - a[1]) * ux;
      if (Math.abs(d0) > 0.06 || Math.abs(d1) > 0.06) return;
      const t0 = (c[0] - a[0]) * ux + (c[1] - a[1]) * uz, t1 = (e[0] - a[0]) * ux + (e[1] - a[1]) * uz;
      const lo = Math.max(0, Math.min(t0, t1)), hi = Math.min(len, Math.max(t0, t1));
      if (hi > lo) cover.push([lo, hi]);
    });
    cover.sort((p, q) => p[0] - q[0]);
    let t = 0;
    const open: [number, number][] = [];
    for (const [lo, hi] of cover) {
      if (lo > t + 0.05) open.push([t, lo]);
      t = Math.max(t, hi);
    }
    if (t < len - 0.05) open.push([t, len]);
    for (const [s0, s1] of open) d += `M${a[0] + ux * s0} ${a[1] + uz * s0}L${a[0] + ux * s1} ${a[1] + uz * s1}`;
  });
  return d;
}
