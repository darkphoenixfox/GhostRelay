import { useEffect, useMemo, useRef, useState } from "react";
import { Plus, RotateCcw, RotateCw, Save, Trash2 } from "lucide-react";
import { api } from "./api";
import { ID_RE, type Poly, type RoomSpec, type Vec2, type WorldMap } from "../../shared/schema.ts";

const SNAP = 0.5;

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

/** The world map (D-058): every room's floor at its place, doors linked. Drag
 *  a room to move it; click to select; double-click to open it in 3D. */
export default function WorldMapView({ onOpen, onChanged }: { onOpen: (id: string) => void; onChanged: () => void }) {
  const [specs, setSpecs] = useState<Record<string, RoomSpec>>({});
  const [world, setWorld] = useState<WorldMap>({ rooms: {} });
  const [dirty, setDirty] = useState(false);
  const [sel, setSel] = useState<string | null>(null);
  const [view, setView] = useState({ x: -15, y: -10, w: 40 });
  const [newId, setNewId] = useState("");
  const [error, setError] = useState("");
  const [confirmDel, setConfirmDel] = useState(false);
  const svg = useRef<SVGSVGElement>(null);
  const drag = useRef<{ id?: string; sx: number; sy: number; ox: number; oy: number; pan?: boolean } | null>(null);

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
  };
  useEffect(() => {
    load().catch((e: Error) => setError(e.message));
  }, []);

  /** Room-local (x, z) to map coordinates. */
  const toMap = (id: string, p: Vec2): Vec2 => {
    const r = world.rooms[id] ?? { pos: [0, 0] as Vec2 };
    const a = ((r.rot ?? 0) * Math.PI) / 180;
    return [r.pos[0] + p[0] * Math.cos(a) - p[1] * Math.sin(a), r.pos[1] + p[0] * Math.sin(a) + p[1] * Math.cos(a)];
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

  const pt = (e: React.PointerEvent): Vec2 => {
    const r = svg.current!.getBoundingClientRect();
    const h = (view.w * r.height) / r.width;
    return [view.x + ((e.clientX - r.left) / r.width) * view.w, view.y + ((e.clientY - r.top) / r.height) * h];
  };

  const down = (e: React.PointerEvent, id?: string) => {
    e.stopPropagation();
    (e.target as Element).setPointerCapture(e.pointerId);
    const [sx, sy] = pt(e);
    if (id) {
      setSel(id);
      const p = world.rooms[id].pos;
      drag.current = { id, sx, sy, ox: p[0], oy: p[1] };
    } else {
      setSel(null);
      drag.current = { sx: e.clientX, sy: e.clientY, ox: view.x, oy: view.y, pan: true };
    }
  };
  const move = (e: React.PointerEvent) => {
    const d = drag.current;
    if (!d) return;
    if (d.pan) {
      const r = svg.current!.getBoundingClientRect();
      const k = view.w / r.width;
      setView({ ...view, x: d.ox - (e.clientX - d.sx) * k, y: d.oy - (e.clientY - d.sy) * k });
      return;
    }
    const [x, y] = pt(e);
    const nx = Math.round((d.ox + x - d.sx) / SNAP) * SNAP;
    const ny = Math.round((d.oy + y - d.sy) / SNAP) * SNAP;
    const cur = world.rooms[d.id!];
    if (cur.pos[0] !== nx || cur.pos[1] !== ny) {
      setWorld({ rooms: { ...world.rooms, [d.id!]: { ...cur, pos: [nx, ny] } } });
      setDirty(true);
    }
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

  const rotate = (by: number) => {
    if (!sel) return;
    const cur = world.rooms[sel];
    setWorld({ rooms: { ...world.rooms, [sel]: { ...cur, rot: (((cur.rot ?? 0) + by) % 360 + 360) % 360 } } });
    setDirty(true);
  };
  const saveWorld = async () => {
    try {
      await api.saveWorld(world);
      setDirty(false);
      onChanged();
    } catch (e) {
      setError((e as Error).message);
    }
  };
  const addRoom = async () => {
    const id = newId.trim();
    if (!ID_RE.test(id)) return setError("Room ids: lower case letters, digits and _, starting with a letter.");
    if (specs[id]) return setError(`There is already a room ${id}.`);
    try {
      await api.saveRoom(newRoomSpec(id));
      const w = { rooms: { ...world.rooms, [id]: { pos: [Math.round(view.x + view.w / 2), Math.round(view.y + 10)] as Vec2 } } };
      await api.saveWorld(w);
      setNewId("");
      setError("");
      await load();
      onChanged();
    } catch (e) {
      setError((e as Error).message);
    }
  };
  const deleteRoom = async () => {
    if (!sel) return;
    const rooms = { ...world.rooms };
    delete rooms[sel];
    await api.deleteRoom(sel);
    await api.saveWorld({ rooms });
    setSel(null);
    setConfirmDel(false);
    await load();
    onChanged();
  };

  const r = svg.current?.getBoundingClientRect();
  const vh = r ? (view.w * r.height) / r.width : view.w * 0.6;
  return (
    <div className="h-full flex">
      <div className="flex-1 relative">
        <svg
          ref={svg}
          className="w-full h-full bg-zinc-950 touch-none select-none"
          viewBox={`${view.x} ${view.y} ${view.w} ${vh}`}
          onPointerDown={(e) => down(e)}
          onPointerMove={move}
          onPointerUp={() => (drag.current = null)}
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
              <g key={id} onPointerDown={(e) => down(e, id)} onDoubleClick={() => onOpen(id)} className="cursor-move">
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
        </svg>
        <div className="absolute left-2 bottom-2 text-[10px] text-zinc-500">
          Drag rooms to place them · wheel to zoom · drag the background to pan · double-click a room to edit it
        </div>
      </div>
      <aside className="w-64 border-l border-zinc-800 bg-zinc-900 p-3 text-xs overflow-auto">
        <div className="panel-title">Map</div>
        <button className={`btn ${dirty ? "btn-on" : ""}`} disabled={!dirty} onClick={saveWorld}><Save size={13} /> Save map</button>
        <div className="panel-title">New room</div>
        <div className="flex gap-1">
          <input className="field" placeholder="room id, e.g. lab" value={newId} onChange={(e) => setNewId(e.target.value)} />
          <button className="btn" onClick={addRoom}><Plus size={13} /></button>
        </div>
        {sel && (
          <>
            <div className="panel-title">Room {sel}</div>
            <div className="flex gap-1 flex-wrap">
              <button className="btn btn-on" onClick={() => onOpen(sel)}>Edit in 3D</button>
              <button className="btn" onClick={() => rotate(-90)} title="Turn left"><RotateCcw size={13} /></button>
              <button className="btn" onClick={() => rotate(90)} title="Turn right"><RotateCw size={13} /></button>
              {!confirmDel ? (
                <button className="btn" onClick={() => setConfirmDel(true)} title="Delete room"><Trash2 size={13} /></button>
              ) : (
                <button className="btn btn-warn" onClick={deleteRoom}>Delete {sel} for real</button>
              )}
            </div>
            <div className="mt-2 text-zinc-500">
              Doors: {(specs[sel]?.doors ?? []).map((d) => d.to).join(", ") || "none"}
            </div>
          </>
        )}
        <div className="panel-title">Links</div>
        {links.map((l, i) => (
          <div key={i} className={l.ok ? "text-zinc-400" : "text-rose-400"}>{l.label}</div>
        ))}
        {error && <div className="mt-3 text-rose-400">{error}</div>}
      </aside>
    </div>
  );
}
