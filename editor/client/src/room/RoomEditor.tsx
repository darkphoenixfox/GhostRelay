import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  Box, Boxes, Camera as CamIcon, Copy, DoorOpen, Eye, EyeOff, Footprints, Gem, Grid2x2, Image as ImageIcon, Lightbulb, Magnet,
  Move, Package, Grid3x3, CopyPlus, Blend, X, PersonStanding, Lock, LockOpen, FolderOpen, ClipboardCopy, Pentagon, Plus, Redo2, Rotate3d, RotateCw, Save, Scaling, Skull, Square, Sun, Circle, Trash2, Undo2, Upload,
  Video, Map as MapIcon, Layers, Scan, CheckCircle2, CircleDashed, Paintbrush, Combine, AlignCenter, AlignStartVertical, AlignCenterVertical, AlignEndVertical, AlignStartHorizontal, AlignCenterHorizontal, AlignEndHorizontal,
  ArrowDownToLine, AlignHorizontalSpaceAround, AlignVerticalSpaceAround, Crosshair, Ungroup,
  Flame,
} from "lucide-react";
import { RoomArt } from "./RoomArt";
import { api, assetUrl, pastedImage, type Files } from "../api";
import { aimCameras, staleCameras, constrainDoorZone, fitSquare, reflectSurfaces, squareAt, squareFits, type RoomSpec, type Shape, type Vec3, inside, isRound, type MeshShape } from "../../../shared/schema.ts";
import { propIcon, SHAPE_INFO, shapeInfo } from "./shapes";
import Viewport, { type Gizmo, type ViewMode } from "./Viewport";
import { spatialTriggers } from "../../../shared/triggers";
import Sketch from "./Sketch";
import Inspector from "./Inspector";
import { alignMany, asItem, boundsOf, duplicateMany, fitParts, joinMany, joinRefusal, removeMany, sameItem, splitProp, toParts, type Align } from "./model";
import { clone, duplicate, isLocked, LOCKABLE, type Lockable, exists, insertPoint, label, list, polyOf, r3, remove, type ListKind, type Sel } from "./model";
import { renderBackdrops } from "./exportBackdrops";
import AlignPainting from "./AlignPainting";
import type { GuardRef } from "../nav";
import { Divider, Hint, MenuPanel, Section, Segmented, Slider, ToolButton, ToolMenu, Toggle, type Icon, type MenuItem } from "../ui";
import { SHOW_ALL, SHOW_KINDS, previewState, type Shading, type Show, type ShowKind } from "./scene";
import { useLibrary } from "../lib";
import { refsFor } from "../events/EventsEditor";

const MAX_UNDO = 200;

/** A value as JSON with every object's keys sorted. */
const canon = (v: unknown): string =>
  JSON.stringify(v, (_k, x) => (x && typeof x === "object" && !Array.isArray(x) ? Object.fromEntries(Object.entries(x).sort(([a], [b]) => (a < b ? -1 : 1))) : x));

/** What a camera's picture upload is: "paint" for its painting, else a greyscale mask painted over it, saved as
 *  cam_<id>_<kind>.png: "glassmask" (D-100), "reflect" for the floor's reflections (D-101), "reflect_<surface>" (D-104). */
type MaskKind = string;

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
export default function RoomEditor({ id, onSaved, onOpenRoom, guard }: { id: string; onSaved: () => void; onOpenRoom: (id: string) => void; guard: GuardRef }) {
  const [spec, setSpec] = useState<RoomSpec | null>(null);
  const [saved, setSaved] = useState<RoomSpec | null>(null);
  const [files, setFiles] = useState<Files>({});
  const [renders, setRenders] = useState<Record<string, string>>({});   // the layout each camera's render shows (D-310)
  const [rendering, setRendering] = useState<string[]>([]);              // cameras Blender is re-rendering
  const [undo, setUndo] = useState<RoomSpec[]>([]);
  const [redo, setRedo] = useState<RoomSpec[]>([]);
  const [rawSel, setRawSel] = useState<Sel>(null);
  const [rawExtra, setExtra] = useState<Sel[]>([]);   // the others selected with Shift or Ctrl (D-191)
  /** Selects a thing; with `add` (Shift or Ctrl held) it is added to the selection, or taken out if it was in. */
  const [stepIndex,setStepIndex]=useState(-1);
  const [workspace,setWorkspace]=useState("All");
  const setSel = (next: Sel, add = false) => {
    setStepIndex(-1);
    if (!add || !next || !rawSel) {
      setRawSel(next);
      setExtra([]);
      return;
    }
    const all = [...rawExtra, asItem(rawSel)].filter(Boolean);   // oldest first, the shown one last
    if (all.some((x) => sameItem(x, next))) {   // in already: out it goes
      const rest = all.filter((x) => !sameItem(x, next));
      setRawSel(rest.at(-1) ?? null);
      setExtra(rest.slice(0, -1));
    } else {   // the newest is the one the panel shows
      setRawSel(asItem(next));
      setExtra(all);
    }
  };
  const [view, setView] = useState<ViewMode>("persp");
  const [camIndex, setCamIndex] = useState(0);
  const [ctx, setCtx] = useState<{ x: number; y: number; floor: [number, number] | null; surface?: { pos: Vec3; normal: Vec3 } | null } | null>(null);   // the right-click menu (D-193)
  const focusRef = useRef<((p: Vec3) => void) | null>(null);
  const dropRef = useRef<((i: number) => number | null) | null>(null);   // a mesh onto the surface under it (D-266)
  const footRef = useRef<((i: number) => { foot: [number, number]; rise: [number, number]; shape: MeshShape } | null) | null>(null);   // a mesh model's footprint, height and guessed shape (D-270, D-271, D-341)
  const [shading, setShading] = useState<Shading>("clay");
  const [gizmo, setGizmo] = useState<Gizmo>("translate");
  const [snap, setSnap] = useState(true);
  const [gradient, setGradientState] = useState(() => localStorage.getItem("gr.gradient") !== "0");
  const setGradient = (on: boolean) => {
    setGradientState(on);
    localStorage.setItem("gr.gradient", on ? "1" : "0");
  };
  const [snapObjects, setSnapObjectsState] = useState(() => localStorage.getItem("gr.snapObjects") !== "0");
  const setSnapObjects = (on: boolean) => {
    setSnapObjectsState(on);
    localStorage.setItem("gr.snapObjects", on ? "1" : "0");
  };
  const [show, setShowState] = useState<Show>(() => {
    try {
      return { ...SHOW_ALL, ...JSON.parse(localStorage.getItem("gr.show") ?? "{}") };
    } catch {
      return SHOW_ALL;
    }
  });
  const setShow = (s: Show) => {
    setShowState(s);
    localStorage.setItem("gr.show", JSON.stringify(s));
  };
  const [opacity, setOpacity] = useState(0.5);
  const [rooms, setRooms] = useState<string[]>([]);
  const [lib, media] = useLibrary();
  useEffect(() => {
    previewState.value = "";   // another thing selected: meshes show the state they start in again
  }, [rawSel && "i" in rawSel ? `${rawSel.k}${rawSel.i}` : ""]);
  const [models, setModels] = useState<string[]>([]);
  const [status, setStatus] = useState("");
  const [busy, setBusy] = useState(false);
  // The Backdrops window (D-076), placed under its toolbar button.
  const [backdrops, setBackdrops] = useState<{ top: number; left: number } | null>(null);
  const [alignCamera, setAlignCamera] = useState("");
  const backdropsButton = useRef<HTMLSpanElement>(null);
  const backdropsPanel = useRef<HTMLDivElement>(null);
  const toggleBackdrops = () => {
    if (backdrops) return setBackdrops(null);
    const r = backdropsButton.current!.getBoundingClientRect();
    setBackdrops({ top: r.bottom + 4, left: Math.max(8, Math.min(r.left, window.innerWidth - 328)) });
  };
  useEffect(() => {
    if (!backdrops) return;
    const key = (e: KeyboardEvent) => e.key === "Escape" && setBackdrops(null);
    const down = (e: PointerEvent) => {
      const t = e.target as Node;
      if (!backdropsPanel.current?.contains(t) && !backdropsButton.current?.contains(t)) setBackdrops(null);
    };
    window.addEventListener("keydown", key);
    window.addEventListener("pointerdown", down);
    return () => {
      window.removeEventListener("keydown", key);
      window.removeEventListener("pointerdown", down);
    };
  }, [backdrops]);
  const paintFor = useRef("");
  const paintKind = useRef<MaskKind>("paint");   // what the file picker is choosing: a painting, or a hand-painted glass mask (D-100)
  const hoverPaint = useRef("");   // the camera whose Paint button the pointer is on: Ctrl+V replaces its painting (D-094)
  const [root, setRoot] = useState("");   // the checkout the server writes to (D-070)
  const [exported, setExported] = useState<{ names: string[]; at: number } | null>(null);
  const paintInput = useRef<HTMLInputElement>(null);
  const modelInput = useRef<HTMLInputElement>(null);

  useEffect(() => {
    api.room(id).then((r) => {
      setSpec(r.spec);
      setSaved(r.spec);
      setFiles(r.files);
      setRenders(r.renders ?? {});
    }).catch((e: Error) => setStatus(e.message));
    api.rooms().then(setRooms);
    api.me().then((m) => setRoot(m.root ?? "")).catch(() => {});
    api.models().then(setModels);
  }, [id]);

  // Compared with keys in one order: the server writes an item's keys in its own order (D-124),
  // and the same room in another key order is not a change.
  const dirty = useMemo(() => spec && saved && canon(spec) !== canon(saved), [spec, saved]);

  // A slider or drag field shows its value live with preview(); the spec from
  // before the drag is kept so the one commit() at the end is one undo step.
  const beforePreview = useRef<RoomSpec | null>(null);
  const preview = useCallback((proposed: RoomSpec) => {
    setSpec((cur) => {
      if (!cur) return cur;
      beforePreview.current ??= cur;
      return aimCameras(keepDoorsInRoom(cur, proposed));
    });
  }, []);
  const commit = useCallback((proposed: RoomSpec) => {
    setSpec((cur) => {
      const base = beforePreview.current ?? cur;
      beforePreview.current = null;
      // Doors stay on the floor or at most halfway through a wall (D-059).
      const next = aimCameras(keepDoorsInRoom(cur, proposed));   // and zone-aimed cameras follow their zone (D-069)
      if (!cur || !base) return cur;
      if (JSON.stringify(base) === JSON.stringify(next)) return base;
      setUndo((u) => [...u.slice(-MAX_UNDO + 1), base]);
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

  const save = async (): Promise<boolean> => {
    if (!spec) return false;
    setBusy(true);
    let ok = false;
    try {
      const r = await api.saveRoom(spec);
      setSaved(r.spec);
      setRenders(r.renders ?? {});
      setRendering(r.rendering ?? []);
      // D-310: unpainted cameras whose layout changed are re-rendered; painted ones only warned about.
      const notes = [
        r.rendering?.length ? `re-rendering the lit greybox for camera${r.rendering.length > 1 ? "s" : ""} ${r.rendering.join(", ")} in Blender` : "",
        r.stale?.length ? `the layout changed since camera${r.stale.length > 1 ? "s" : ""} ${r.stale.join(", ")} ${r.stale.length > 1 ? "were" : "was"} painted: repaint to match` : "",
      ].filter(Boolean);
      setStatus(`Saved: spec.json and room.json${notes.length ? "; " + notes.join("; ") : ""}`);
      onSaved();
      ok = true;
    } catch (e) {
      setStatus(`Not saved: ${(e as Error).message}`);
    }
    setBusy(false);
    return ok;
  };

  // While Blender re-renders cameras (D-310), check every few seconds; the new pictures show when done.
  useEffect(() => {
    if (!rendering.length) return;
    const t = setInterval(async () => {
      try {
        const r = await api.renders(id);
        setRenders(r.renders);
        setFiles(r.files);
        if (!r.rendering.length) {
          setStatus(r.error ?? `Lit greybox re-rendered for camera${rendering.length > 1 ? "s" : ""} ${rendering.join(", ")}.`);
          setRendering([]);
        } else if (r.rendering.join() !== rendering.join()) setRendering(r.rendering);
      } catch { /* try again next time */ }
    }, 3000);
    return () => clearInterval(t);
  }, [id, rendering]);
  const stale = useMemo(() => (spec ? staleCameras(spec, renders, files) : []), [spec, renders, files]);

  // App asks before switching to the map or another room (D-062).
  useEffect(() => {
    guard.current = { unsaved: () => (dirty ? `room ${id}` : ""), save };
  });
  useEffect(() => () => {
    guard.current = null;
  }, [guard]);

  // Keys: Ctrl+Z / Ctrl+Y / Ctrl+S / Ctrl+D, Delete, W E R for the gizmo.
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (["INPUT", "SELECT", "TEXTAREA"].includes((e.target as HTMLElement).tagName)) return;
      const k = e.key.toLowerCase();
      if (e.ctrlKey || e.metaKey) {
        if (k === "z") (e.shiftKey ? doRedo : doUndo)();
        else if (k === "y") doRedo();
        else if (k === "s") save();
        else if (k === "d" && spec) dupSelected();
        else return;
        e.preventDefault();
      } else if ((k === "delete" || k === "backspace") && spec && sel) delSelected();
      else if (k === "w") setGizmo("translate");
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

  // Ctrl+V with an image (D-078); what it does is set below, once the room is loaded.
  const pasteRef = useRef<(e: ClipboardEvent) => void>(() => {});
  useEffect(() => {
    const h = (e: ClipboardEvent) => pasteRef.current(e);
    window.addEventListener("paste", h);
    return () => window.removeEventListener("paste", h);
  }, []);
  if (!spec) return <div className="p-6 text-sm text-zinc-500">{status || "Loading room…"}</div>;
  const sel: Sel = exists(spec, rawSel) ? rawSel : null;   // undo can take the selected thing away
  const extra = sel ? rawExtra.filter((x) => exists(spec, x) && !sameItem(x, sel)) : [];
  const selected = sel ? [sel, ...extra] : [];
  /** Duplicates or deletes everything selected (D-191). */
  const dupSelected = () => {
    if (!extra.length) {
      const [s, n] = duplicate(spec, sel);
      commit(s);
      return setSel(n);
    }
    const [s, ns] = duplicateMany(spec, selected);
    commit(s);
    setRawSel(ns.at(0) ?? null);
    setExtra(ns.slice(1));
  };
  const delSelected = () => {
    if (!extra.length) {
      if (isLocked(spec, sel)) return setStatus("Locked: unlock it first (the backdrops were painted with it).");
      commit(remove(spec, sel));
      return setSel(null);
    }
    const locked = selected.filter((x) => isLocked(spec, x)).length;
    commit(removeMany(spec, selected));
    setSel(null);
    if (locked) setStatus(`${locked} locked thing(s) stayed: unlock them first.`);
  };

  // New things go where a 1 m square fits on the floor nearest its middle:
  // an L-shaped room's centroid can lie outside it (D-063).
  const spot = fitSquare(spec.floor, 0.5);
  let mid: [number, number] = [spot.x, spot.z];
  /** Runs an add at a floor point instead (the right-click menu, D-193), if it is in the room. */
  const addAt = (at: [number, number] | null, f: () => void) => () => {
    const keep = mid;
    if (at && inside(spec.floor, at[0], at[1])) mid = at;
    try { f(); } finally { mid = keep; }
  };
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
  /** A square zone of half-size r on the floor: around the middle spot if it fits there, else wherever nearest one does. */
  const square = (r: number) => {
    const f = squareFits(spec.floor, mid[0], mid[1], r) ? { x: mid[0], z: mid[1], half: r } : fitSquare(spec.floor, r);
    return squareAt(f.x, f.z, f.half);
  };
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
      const out = await renderBackdrops(spec, shading, (m) => setStatus(`Rendering ${m}…`), gradient);
      for (const f of out) {
        setStatus(`Uploading ${f.name}…`);
        setFiles((await api.putFile(id, f.name, f.blob)).files);
      }
      // Glass images a camera no longer has are removed.
      const made = new Set(out.map((f) => f.name));
      for (const name of Object.keys(files)) {
        if (/_(glass|behind)\.png$/.test(name) && !made.has(name)) setFiles((await api.deleteFile(id, name)).files);
      }
      setExported({ names: out.map((f) => f.name).sort(), at: Date.now() });
      setStatus(`Exported ${out.length} images to ${folder}`);
      onSaved();
    } catch (e) {
      setStatus(`Export failed: ${(e as Error).message}`);
    }
    setBusy(false);
  };

  // Where the room's files are (D-070): the full path on the machine the editor server runs on.
  const sep = root.includes("\\") ? "\\" : "/";
  const folder = root ? [root.replace(/[\\/]+$/, ""), "assets", "rooms", id].join(sep) + sep : `assets/rooms/${id}/`;
  const cam = spec.cameras[camIndex] ?? spec.cameras[0];
  const paint = files[`cam_${cam.id}_paint.png`];
  const grey = files[`cam_${cam.id}.png`];
  const backdrop = paint ? assetUrl(`assets/rooms/${id}/cam_${cam.id}_paint.png`, paint) : grey ? assetUrl(`assets/rooms/${id}/cam_${cam.id}.png`, grey) : null;

  // Ctrl+V with an image (D-078): the painting of the camera whose Paint button
  // the pointer is on (D-094); else a selected camera's, or in the Camera view
  // with nothing else selected, that camera's. A door's paste is handled by its
  // Door sequence section.
  pasteRef.current = (e) => {
    if (alignCamera) return;
    const hovered = spec.cameras.find((c) => c.id === hoverPaint.current);
    const target = hovered ?? (sel?.k === "camera" ? spec.cameras[sel.i] : !sel && view === "cam" ? cam : null);
    if (!target || busy) return;
    const f = pastedImage(e);
    if (!f) return;
    e.preventDefault();
    paintFor.current = target.id;
    uploadPaint(f);
  };
  // The masks a camera can have: glass, and one per reflective surface of the room (D-104).
  const masks = [
    { kind: "glassmask", label: "Glass", name: "glass mask", tip: "black is solid, lighter is more see-through" },
    ...reflectSurfaces(spec).map((r) => ({
      kind: r.id === "floor" ? "reflect" : `reflect_${r.id}`,
      label: r.id === "floor" ? "Reflect" : `Reflect ${r.id}`,
      name: r.id === "floor" ? "reflection mask" : `reflection mask (${r.id})`,
      tip: "black is matt, lighter reflects the characters more, on flat surfaces (floor, walls, tabletops); its sliders are in the room's panel",
    })),
  ];
  const uploadPaint = async (f: File, kind: MaskKind = "paint", cameraId?: string) => {
    setBusy(true);
    try {
      // Colour can exceed the depth grid. Masks stay at depth resolution.
      // Keep native 1080p paintings intact instead of inventing detail.
      const img = await createImageBitmap(f);
      let note = "";
      let blob: Blob = f;
      const hd = kind === "paint" && img.width > 1920 && img.height > 1080;
      const width = hd ? 2560 : 1920;
      const height = hd ? 1440 : 1080;
      if (f.type !== "image/png" || img.width !== width || img.height !== height) {
        const c = document.createElement("canvas");
        c.width = width;
        c.height = height;
        const g = c.getContext("2d")!;
        g.imageSmoothingEnabled = true;
        g.imageSmoothingQuality = "high";   // big 16:9 paintings (Gemini's) scale down cleanly
        g.drawImage(img, 0, 0, width, height);
        blob = await new Promise<Blob>((ok, bad) => c.toBlob((b) => (b ? ok(b) : bad(new Error("PNG failed"))), "image/png"));
        if (f.type !== "image/png") note += ` Converted from ${f.type === "image/jpeg" ? "JPG" : f.type || "its format"} to PNG.`;
        if (img.width !== width || img.height !== height) note += ` Scaled from ${img.width}×${img.height} to ${width}×${height}.`;
        if (Math.abs(img.width / img.height - 16 / 9) > 0.01) note += " Its shape isn't 16:9, so it is stretched: check it lines up in the Camera view.";
      }
      img.close();
      const cid = cameraId || paintFor.current || cam.id;
      setFiles((await api.putFile(id, `cam_${cid}_${kind}.png`, blob)).files);
      if (kind !== "paint") {   // a hand-painted mask (D-100, D-101): nothing else changes
        const what = masks.find((k) => k.kind === kind)?.name ?? "mask";
        setStatus(`${what[0].toUpperCase()}${what.slice(1)} for camera ${cid} uploaded.${note}`);
        onSaved();
        return;
      }
      // A painted camera locks (D-097): moving or re-aiming it would leave the
      // picture, its depth and the game looking from different places.
      const ci = spec.cameras.findIndex((c) => c.id === cid);
      if (ci >= 0 && !spec.cameras[ci].locked) {
        setLocked("camera", [ci], true);
        note += ` Camera ${cid} is now locked, so its framing stays as painted (unlock it to re-frame).`;
      }
      setStatus(`Painting for camera ${cid} uploaded.${note}`);
      onSaved();
      return true;
    } catch (e) {
      setStatus((e as Error).message);
      return false;
    } finally {
      setBusy(false);
    }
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

  /** A new primitive prop (D-188), in the middle of the view. */
  const addShape = (shape: Shape) => add("prop", {
    name: nextName(shape === "cylinder" ? "cyl" : shape), pos: [r3(mid[0]), 0, r3(mid[1])], size: [...shapeInfo(shape).size],
    color: [0.3, 0.3, 0.3], block: true, ...(shape !== "box" ? { shape } : {}),
  });
  const addBox = () => addShape("box");
  const addLight = () => add("light", { pos: [r3(mid[0]), r3((spec.wall_h ?? 3) - 0.4), r3(mid[1])], color: [1, 0.9, 0.8], power: 300, energy: 1, range: 8 });
  const addCam = () => add("camera", { id: nextCam(), pos: [r3(mid[0] - 2), 2.6, r3(mid[1] + 2)], look: [r3(mid[0]), 0.6, r3(mid[1])], fov: 55, zone: square(1.5), aim_zone: true });
  const addDoor = () => add("door", { id: `door${(spec.doors?.length ?? 0) + 1}`, zone: square(0.5), to: rooms.find((r) => r !== id) ?? id, spawn: "start" });
  const freeId = (base: string, taken: (string | undefined)[]) => {
    let n = 1;
    while (taken.includes(`${base}${n}`)) n++;
    return `${base}${n}`;
  };
  const addEnemy = () => add("enemy", { kind: Object.keys(lib.enemies)[0] ?? "zombie", pos: [r3(mid[0]), r3(mid[1])], yaw: 0 });
  const addArea = () => add("area", { id: freeId("area", (spec.areas ?? []).map((a) => a.id)), poly: square(1) });
  const addItem = () => add("item", { kind: Object.keys(lib.items)[0] ?? "blodex", pos: [r3(mid[0]), 0, r3(mid[1])], yaw: 0 });
  const addTablet = (surf?: { pos: Vec3; normal: Vec3 } | null) => {
    const s = clone(spec);
    const meshes = s.meshes ??= [];
    const key = freeId("tablet", meshes.map(m => m.id));
    const [x, y, z] = surf && surf.normal[1] > .95 ? surf.pos : [mid[0], 0, mid[1]];
    meshes.push({ id: key, type: "glass_phone", pos: [r3(x), r3(y + .007), r3(z)], scale: [.2, .2, .2] });
    (s.events ??= []).push({ name: "Read " + key, when: { on: "interact", what: "mesh", id: key },
      do: [{ do: "read", text: "Write the message here.", note: true, sender: "STAFF", subject: "New message", summary: "Internal notice" }] });
    commit(s);
    setSel({ k: "mesh", i: meshes.length - 1 });
    setStatus("Edit the message in Events → Read " + key);
  };
  const addMesh = () => {
    const type = Object.keys(lib.meshes)[0];
    if (!type) return setStatus("The Library has no mesh types yet: add one there first.");
    add("mesh", { id: freeId(type.slice(0, 28), (spec.meshes ?? []).map((m) => m.id)), type, pos: [r3(mid[0]), 0, r3(mid[1])], yaw: 0 });
  };
  const addGlass = () => add("glass", { pos: [r3(mid[0]), 0, r3(mid[1])], size: [1, 1, 0.1] });
  /** A particle emitter (D-202): on the surface clicked, else on the floor in the middle of the view. */
  const addEmitter = (surf?: { pos: Vec3; normal: Vec3 } | null) => {
    const preset = lib.particles.smoke ? "smoke" : Object.keys(lib.particles)[0];
    if (!preset) return setStatus("The Library has no particle presets yet: add one there first.");
    add("emitter", { id: freeId("fx", (spec.emitters ?? []).map((e) => e.id)), preset, pos: surf?.pos ?? [r3(mid[0]), 0, r3(mid[1])], normal: surf?.normal ?? [0, 1, 0] });
  };


  /** What can be added (D-192); with a floor point, it goes there (D-193). */
  const addItems = (at: [number, number] | null, surf?: { pos: Vec3; normal: Vec3 } | null): MenuItem[] => [
          { heading: "Shapes" },
          ...SHAPE_INFO.map((x) => ({ icon: x.icon, label: x.label, tip: `Add ${x.label.toLowerCase()}`, onClick: addAt(at, () => addShape(x.v)) })),
          { icon: Package, label: "3D model (.glb)", tip: "Add a 3D model (upload a .glb)", onClick: () => modelInput.current?.click() },
          { heading: "Scene" },
          { icon: Lightbulb, label: "Light", tip: "Add light", onClick: addAt(at, addLight) },
          { icon: CamIcon, label: "Camera", tip: "Add camera", onClick: addAt(at, addCam) },
          { icon: DoorOpen, label: "Door", tip: "Add door", onClick: addAt(at, addDoor) },
          { icon: Square, label: "See-through area", tip: "Add see-through area", onClick: addAt(at, addGlass) },
          { icon: Flame, label: "Particle emitter", tip: "Add a particle emitter (smoke, gas, fire) on the surface clicked: drag it over floor, walls, ceiling and props", onClick: addAt(at, () => addEmitter(surf)) },
          { heading: "Gameplay" },
          { icon: Footprints, label: "Spawn point", tip: "Add spawn point", onClick: addAt(at, () => add("spawn", null)) },
          { icon: Skull, label: "Enemy spawn", tip: "Add enemy spawn", onClick: addAt(at, addEnemy) },
          { icon: Gem, label: "Item", tip: "Add item (to pick up)", onClick: addAt(at, addItem) },
          ...(lib.meshes.glass_phone ? [{ icon: Square, label: "Message tablet", tip: "Place a tablet with its own editable read event", onClick: addAt(at, () => addTablet(surf)) }] : []),
          { icon: Boxes, label: "3D mesh", tip: "Add 3D mesh (a model that stays: a container, a machine, a screen)", onClick: addAt(at, addMesh) },
          { icon: Grid2x2, label: "Area (events)", tip: "Add area (walking in or out sets off events)", onClick: addAt(at, addArea) },
        ];

  /** The right-click menu's lines (D-193): what to add with nothing selected; else what to do with the selection. */
  const contextItems = (floor: [number, number] | null, surf?: { pos: Vec3; normal: Vec3 } | null): MenuItem[] => {
    if (!sel) return [{ heading: floor && inside(spec.floor, floor[0], floor[1]) ? "Add here" : "Add" }, ...addItems(floor, surf).filter((x) => !("heading" in x) || x.heading !== "Shapes")];
    const lockable = selected.every((x) => x && (LOCKABLE as readonly string[]).includes(x.k));
    const lockedAll = lockable && selected.every((x) => isLocked(spec, x));
    const bounds = selected.map((x) => boundsOf(spec, x)).filter((b): b is NonNullable<typeof b> => !!b);
    const frame: MenuItem = { icon: Scan, label: "Frame in view", onClick: () => {
      if (!bounds.length) return;
      const lo = [0, 1, 2].map((k) => Math.min(...bounds.map((b) => b.min[k]))), hi = [0, 1, 2].map((k) => Math.max(...bounds.map((b) => b.max[k])));
      focusRef.current?.([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2]);
    } };
    const common: MenuItem[] = [
      frame,
      { icon: CopyPlus, label: "Duplicate", keys: "Ctrl+D", onClick: dupSelected },
      { icon: Trash2, label: "Delete", keys: "Del", danger: true, disabled: extra.length === 0 && isLocked(spec, sel), onClick: delSelected },
      ...(lockable ? [{ icon: lockedAll ? LockOpen : Lock, label: lockedAll ? "Unlock" : "Lock", tip: "Locked things stay where the backdrops were painted with them",
        onClick: () => { for (const k of LOCKABLE) { const idx = selected.filter((x) => x?.k === k).map((x) => (x as { i: number }).i); if (idx.length) setLocked(k, idx, !lockedAll); } } }] : []),
    ];
    const addHere: MenuItem = { icon: Plus, label: "Add here", sub: addItems(floor, surf), cols: 2 };
    const none: MenuItem = { icon: X, label: "Select none", keys: "Esc", onClick: () => setSel(null) };
    if (extra.length) {
      const props = selected.every((x) => x?.k === "prop") ? selected.map((x) => (x as { i: number }).i) : null;
      const why = props ? props.map((j) => joinRefusal(spec, props[0], j === props[0] ? props[1] : j)).find(Boolean) : null;
      const A = (how: Align) => () => commit(alignMany(spec, selected, how));
      return [
        { heading: `${selected.length} selected` },
        ...common,
        { icon: AlignCenter, label: "Align", sub: [
          { heading: "Across (x)" },
          { icon: AlignStartVertical, label: "Left sides", onClick: A("x-min") },
          { icon: AlignCenterVertical, label: "Middles", onClick: A("x-mid") },
          { icon: AlignEndVertical, label: "Right sides", onClick: A("x-max") },
          { heading: "In depth (z)" },
          { icon: AlignStartHorizontal, label: "Backs", onClick: A("z-min") },
          { icon: AlignCenterHorizontal, label: "Middles", tip: "Their middles in depth", onClick: A("z-mid") },
          { icon: AlignEndHorizontal, label: "Fronts", onClick: A("z-max") },
          { heading: "Height" },
          { icon: ArrowDownToLine, label: "Bases level", tip: "Their bases at the lowest one's", onClick: A("y-min") },
          { icon: ArrowDownToLine, label: "On the floor", onClick: A("floor") },
          { heading: "Spread evenly" },
          { icon: AlignHorizontalSpaceAround, label: "Across (x)", disabled: selected.length < 3, tip: "Needs 3 or more", onClick: A("x-spread") },
          { icon: AlignVerticalSpaceAround, label: "In depth (z)", disabled: selected.length < 3, tip: "Needs 3 or more", onClick: A("z-spread") },
        ] },
        ...(props ? [{ icon: Combine, label: "Join into one prop", disabled: !!why, tip: why ?? `Into ${spec.props![props[0]].name} (D-188)`, onClick: () => {
          const [s2, at] = joinMany(spec, props[0], props.slice(1));
          commit(s2);
          setSel({ k: "prop", i: at });
        } }] : []),
        addHere,
        none,
      ];
    }
    // One thing: its own actions too.
    const own: MenuItem[] = [];
    const edit = (f: (s: RoomSpec) => void) => () => { const s2 = clone(spec); f(s2); commit(s2); };
    if (sel.k === "prop") {
      const p = spec.props![sel.i];
      const i = sel.i;
      if (!p.model && !p.parts && !p.locked)
        own.push({ icon: shapeInfo(p.shape).icon, label: "Shape", sub: SHAPE_INFO.map((x) => ({ icon: x.icon, label: x.label + (x.v === (p.shape ?? "box") ? " ✓" : ""), onClick: edit((s2) => {
          const q = s2.props![i];
          if (x.v === "box") delete q.shape; else q.shape = x.v;
          if (isRound(x.v)) { q.size = [q.size[0], q.size[1], q.size[0]]; delete q.rot; }
        }) })) });
      if (!p.model && !p.locked)
        own.push({ icon: Plus, label: "Add a part", sub: SHAPE_INFO.map((x) => ({ icon: x.icon, label: x.label, onClick: edit((s2) => {
          const q = s2.props![i];
          toParts(q);
          q.parts!.push({ ...(x.v !== "box" ? { shape: x.v } : {}), pos: [0, r3(q.size[1]), 0], size: x.size.map((n) => n / 2) as Vec3 });
          fitParts(q);
        }) })) });
      if (p.parts && !p.locked) own.push({ icon: Ungroup, label: "Split into separate props", onClick: () => commit(splitProp(spec, i)) });
    }
    if (sel.k === "camera") {
      const c = spec.cameras[sel.i];
      const i = sel.i;
      own.push({ icon: Video, label: "Look through it", onClick: () => { setCamIndex(i); setView("cam"); } });
      if (!c.locked) own.push({ icon: Crosshair, label: c.aim_zone ? "Stop aiming at its zone's middle" : "Aim at its zone's middle", onClick: edit((s2) => {
        if (c.aim_zone) delete s2.cameras[i].aim_zone; else s2.cameras[i].aim_zone = true;
      }) });
    }
    if (["prop", "item", "mesh", "glass"].includes(sel.k) && !isLocked(spec, sel) && (boundsOf(spec, sel)?.min[1] ?? 0) > 1e-6)
      own.push({ icon: ArrowDownToLine, label: "Put on the floor", onClick: () => commit(alignMany(spec, [sel], "floor")) });
    return [{ heading: label(spec, sel) }, ...common, ...(own.length ? [{ heading: "This one" } as MenuItem, ...own] : []), addHere, none];
  };

  const visibility: { k: ShowKind; icon: Icon; tip: string }[] = [
    { k: "props", icon: Box, tip: "props (shapes, joined props, models)" },
    { k: "cameras", icon: CamIcon, tip: "cameras" },
    { k: "camZones", icon: Scan, tip: "camera zones" },
    { k: "lights", icon: Lightbulb, tip: "lights" },
    { k: "doors", icon: DoorOpen, tip: "doors" },
    { k: "spawns", icon: Footprints, tip: "spawn points" },
    { k: "figure", icon: PersonStanding, tip: "the character on the spawn points (game scale, for framing cameras)" },
    { k: "enemies", icon: Skull, tip: "enemies" },
    { k: "areas", icon: Grid2x2, tip: "areas (events) and patrol areas" },
    { k: "items", icon: Gem, tip: "items" },
    { k: "meshes", icon: Boxes, tip: "3D meshes" },
    { k: "emitters", icon: Flame, tip: "particle emitters" },
    { k: "glass", icon: Square, tip: "see-through areas" },
  ];
  const allShown = SHOW_KINDS.every((k) => show[k]);

  /** Locks or unlocks props (D-068), cameras or lights (D-077); one undo step. */
  const lockList = (s: RoomSpec, k: Lockable): { locked?: boolean }[] => (k === "prop" ? s.props : k === "camera" ? s.cameras : s.lights) ?? [];
  const setLocked = (k: Lockable, idx: number[], on: boolean) => {
    const s2 = clone(spec);
    const l = lockList(s2, k);
    for (const i of idx) {
      if (on) l[i].locked = true;
      else delete l[i].locked;
    }
    commit(s2);
  };
  const LOCK_WHY: Record<Lockable, string> = {
    prop: "painted into the backdrops: keep them where they are",
    camera: "their backdrops are painted: keep their framing; zones stay editable",
    light: "the paintings are lit by them: keep them; in-game energy and range stay editable",
  };

  type Row = { label: string; sel: Sel; icon: Icon };
  const triggers=spatialTriggers(spec);
  const selectStep=(i:number)=>{setRawSel(null);setExtra([]);setStepIndex(i)};
  const groups: { title: string; icon: Icon; add?: () => void; addTip?: string; lockAll?: Lockable; rows: Row[] }[] = [
    { title: "Props", icon: Box, add: addBox, addTip: "Add box", lockAll: "prop", rows: (spec.props ?? []).map((p, i) => ({ label: p.name, sel: { k: "prop", i }, icon: propIcon(p) })) },
    { title: "Cameras", icon: CamIcon, add: addCam, addTip: "Add camera", lockAll: "camera", rows: spec.cameras.map((c, i) => ({ label: `camera ${c.id}`, sel: { k: "camera", i, part: "pos" }, icon: CamIcon })) },
    { title: "Lights", icon: Lightbulb, add: addLight, addTip: "Add light", lockAll: "light", rows: (spec.lights ?? []).map((l, i) => ({ label: l.name ?? `light ${i + 1}`, sel: { k: "light", i }, icon: Lightbulb })) },
    { title: "Doors", icon: DoorOpen, add: addDoor, addTip: "Add door", rows: (spec.doors ?? []).map((d, i) => ({ label: `${d.id} → ${d.to}`, sel: { k: "door", i }, icon: DoorOpen })) },
    { title: "Spawns", icon: Footprints, add: () => add("spawn", null), addTip: "Add spawn point", rows: Object.keys(spec.spawns ?? {}).map((key) => ({ label: key, sel: { k: "spawn", key }, icon: Footprints })) },
    { title: "Enemy spawns", icon: Skull, add: addEnemy, addTip: "Add enemy spawn", rows: (spec.enemies ?? []).map((e, i) => ({ label: `${e.id ?? `${e.kind} ${i + 1}`}${e.patrol ? " · patrols" : ""}${e.off ? " · off" : ""}`, sel: { k: "enemy", i }, icon: Skull })) },
    { title: "Items", icon: Gem, add: addItem, addTip: "Add item (to pick up)", rows: (spec.items ?? []).map((it, i) => ({ label: it.id ? `${it.id} (${it.kind})` : it.kind, sel: { k: "item", i }, icon: Gem })) },
    { title: "3D meshes", icon: Boxes, add: addMesh, addTip: "Add 3D mesh (a model that stays: a container, a machine, a screen)", rows: (spec.meshes ?? []).map((m, i) => ({ label: m.id === m.type ? m.id : `${m.id} (${m.type})`, sel: { k: "mesh", i }, icon: Boxes })) },
    { title: "Particle emitters", icon: Flame, add: () => addEmitter(), addTip: "Add a particle emitter", rows: (spec.emitters ?? []).map((em, i) => ({ label: `${em.id ?? `emitter ${i + 1}`} (${em.preset})${em.off ? " · off" : ""}`, sel: { k: "emitter", i }, icon: Flame })) },
    { title: "Areas", icon: Grid2x2, add: addArea, addTip: "Add area (walking in or out sets off events)", rows: (spec.areas ?? []).map((ar, i) => ({ label: ar.id, sel: { k: "area", i }, icon: Grid2x2 })) },
    { title: "See-through areas", icon: Square, add: addGlass, addTip: "Add see-through area", rows: (spec.glass_areas ?? []).map((_, i) => ({ label: `area ${i + 1}`, sel: { k: "glass", i }, icon: Square })) },
  ];
  const same = (a: Sel, b: Sel) => JSON.stringify(a && { ...a, v: undefined, e: undefined }) === JSON.stringify(b && { ...b, v: undefined, e: undefined });
  const fileState = (name: string, need = false) =>
    files[name] ? <CheckCircle2 size={13} className="text-emerald-400" /> : <CircleDashed size={13} className={need ? "text-rose-400" : "text-zinc-600"} />;

  return (
    <div className="h-full flex flex-col">
      {/* Toolbar: file · add · transform · view */}
      <div className="flex items-center gap-0.5 px-2 h-10 border-b border-zinc-800 bg-zinc-900 shrink-0 overflow-x-auto">
        <ToolButton icon={Save} label="Save" tip="Save (Ctrl+S)" on={!!dirty} disabled={!dirty || busy} onClick={save} />
        <ToolButton icon={Undo2} tip="Undo (Ctrl+Z)" disabled={!undo.length} onClick={doUndo} />
        <ToolButton icon={Redo2} tip="Redo (Ctrl+Y)" disabled={!redo.length} onClick={doRedo} />
        <Divider />
        <ToolMenu icon={Plus} label="Add" tip="Add" items={addItems(null)} />
        <Divider />
        <Segmented value={gizmo} onChange={setGizmo} options={[
          { v: "translate", icon: Move, tip: "Move (W)" }, { v: "rotate", icon: RotateCw, tip: "Turn (E)" }, { v: "scale", icon: Scaling, tip: "Resize (R)" },
        ]} />
        <ToolButton icon={Grid3x3} tip={`Snap to grid ${snap ? "on" : "off"}: 5 cm, 15°`} on={snap} onClick={() => setSnap(!snap)} />
        <ToolButton icon={Magnet} tip={`Snap to objects ${snapObjects ? "on" : "off"}: edges catch on props and walls, and things sit on the floor or on top of props`} on={snapObjects} onClick={() => setSnapObjects(!snapObjects)} />
        <Divider />
        <Segmented value={view} onChange={setView} options={[
          { v: "persp", icon: Rotate3d, label: "3D", tip: "Orbit view" }, { v: "top", icon: MapIcon, label: "Top", tip: "Top view" }, { v: "cam", icon: Video, label: "Camera", tip: "Through a game camera" },
        ]} />
        {view === "cam" && (
          <select className="field !w-20 ml-1" value={camIndex} onChange={(e) => setCamIndex(Number(e.target.value))} title="Which camera">
            {spec.cameras.map((c, i) => <option key={c.id} value={i}>cam {c.id}</option>)}
          </select>
        )}
        <span className="w-1" />
        <Segmented value={shading} onChange={setShading} options={[
          { v: "clay", icon: Circle, tip: "Clay: shaded grey light" }, { v: "flat", icon: Square, tip: "Flat: the prompt colours" }, { v: "lit", icon: Sun, tip: "Lit: the room's lights" },
        ]} />
        <Divider />
        <span ref={backdropsButton} className="inline-flex">
          <ToolButton icon={ImageIcon} label="Backdrops" tip="Backdrops: export the greybox and depth, upload paintings" on={!!backdrops} onClick={toggleBackdrops} />
        </span>
      </div>
      <div className="flex-1 flex min-h-0">
        <div className="flex flex-col shrink-0">
      <nav className="grid grid-cols-2 gap-1 p-1 bg-zinc-950 text-xs border-b border-zinc-800">
        {["All","Architecture","Modelling","Dressing","Gameplay","Cameras"].map(name=><button key={name}
          aria-pressed={workspace===name} className={"px-1 py-1 rounded "+(workspace===name?"bg-cyan-900 text-white":"text-zinc-400 hover:bg-zinc-800")}
          onClick={()=>{setWorkspace(name);setStepIndex(-1);if(name==="Architecture")setSel({k:"floor"});if(name==="Modelling"){setSel(null);if(view==="cam")setView("persp")}}}>{name}</button>)}
      </nav>
        {/* Outliner */}
        {(workspace==="Architecture"||workspace==="Modelling") && <aside className="w-72 overflow-auto min-h-0 flex-1 border-r border-zinc-800 bg-zinc-900">
          <Sketch index={stepIndex} select={selectStep} key={id+workspace} plan={workspace==="Architecture"} spec={spec} commit={commit}/>
        </aside>}
        <aside className={(workspace==="Architecture"||workspace==="Modelling"?"hidden ":"")+"w-56 border-r border-zinc-800 bg-zinc-900 text-xs overflow-auto min-h-0 flex-1"}>
          <div className="flex items-center gap-1.5 h-7 px-2 bg-zinc-850 border-b border-zinc-800 text-[11px] font-semibold uppercase tracking-wider text-zinc-300">
            <Layers size={13} className="text-cyan-400" /> Outliner
          </div>
          <button className={`w-full flex items-center gap-1.5 px-3 h-6 text-left ${sel?.k === "floor" ? "bg-cyan-900/70 text-white" : "hover:bg-zinc-800 text-zinc-300"}`} onClick={() => setSel({ k: "floor" })}>
            <Pentagon size={12} className="text-zinc-400" /> Floor
          </button>
          {workspace==="Gameplay"&&<Section title="Spatial triggers" icon={Grid2x2} open count={triggers.length}>
            <div className="flex gap-1"><button className="btn" onClick={()=>addArea()}>+ Area</button><button className="btn" onClick={()=>addDoor()}>+ Door</button></div>
            {triggers.map(t=><button key={t.kind+t.id} className="block text-left py-1 w-full hover:bg-zinc-800" onClick={()=>setSel({k:t.kind,i:t.i})}>
              <span className="text-cyan-400">{t.kind==="door"?"Door":"Area"}</span> {t.id} · {t.events.length} events
              {t.destination&&<span className="block text-zinc-400">→ {t.destination}</span>}</button>)}
          </Section>}
          {groups.filter(g=>workspace==="All" || (workspace==="Cameras"?g.title==="Cameras":workspace==="Dressing"?["Props","Lights","3D meshes","Particle emitters","See-through areas"].includes(g.title):!["Areas","Doors","Props","Lights","Cameras","3D meshes","Particle emitters","See-through areas"].includes(g.title))).map((g) => (
            <Section key={g.title} icon={g.icon} title={g.title} count={g.rows.length} open={g.rows.length > 0}
              actions={<>
                {g.lockAll && g.rows.length > 0 && (() => {
                  const k = g.lockAll;
                  const l = lockList(spec, k);
                  const all = l.every((x) => x.locked);
                  const what = g.title.toLowerCase();
                  return (
                    <button title={all ? `Unlock all ${what}` : `Lock all ${what} (${LOCK_WHY[k]})`} aria-label={all ? `Unlock all ${what}` : `Lock all ${what}`}
                      className={`mr-1 ${all ? "text-amber-400" : "text-zinc-400"} hover:text-amber-300`} onClick={() => setLocked(k, l.map((_, i) => i), !all)}>
                      {all ? <Lock size={13} /> : <LockOpen size={13} />}
                    </button>
                  );
                })()}
                {g.add && <button title={g.addTip} aria-label={g.addTip} className="text-zinc-400 hover:text-cyan-300" onClick={g.add}><Plus size={13} /></button>}
              </>}>
              <div className="-mx-2 -my-1">
                {g.rows.length === 0 && <div className="text-zinc-600 px-3 h-6 leading-6">none</div>}
                {g.rows.map((it, j) => {
                  const I = it.icon;
                  return (
                    <div key={j} className={`group flex items-center pr-1 ${same(sel, it.sel) ? "bg-cyan-900/70 text-white" : extra.some((x) => sameItem(x, it.sel)) ? "bg-cyan-950/80 text-cyan-100" : "hover:bg-zinc-800 text-zinc-300"}`}>
                      <button className="flex-1 min-w-0 flex items-center gap-1.5 pl-3 h-6 text-left" aria-selected={selected.some((x) => sameItem(x, it.sel))}
                        onClick={(e) => setSel(it.sel, e.shiftKey || e.ctrlKey || e.metaKey)}>
                        <I size={12} className="text-zinc-500 shrink-0" /> <span className="truncate">{it.label}</span>
                      </button>
                      {it.sel && (LOCKABLE as readonly string[]).includes(it.sel.k) && (() => {
                        const k = it.sel!.k as Lockable;
                        const i = (it.sel as { i: number }).i;
                        const on = isLocked(spec, it.sel);
                        return (
                          <button title={on ? `Unlock ${it.label}` : `Lock ${it.label} (${LOCK_WHY[k].split(":")[0]})`} aria-label={`${on ? "Unlock" : "Lock"} ${it.label}`}
                            className={`p-0.5 ${on ? "text-amber-400" : "opacity-0 group-hover:opacity-100 focus:opacity-100 text-zinc-500 hover:text-amber-300"}`}
                            onClick={() => setLocked(k, [i], !on)}>
                            {on ? <Lock size={12} /> : <LockOpen size={12} />}
                          </button>
                        );
                      })()}
                      <button title={`Duplicate ${it.label}`} aria-label={`Duplicate ${it.label}`} className="opacity-0 group-hover:opacity-100 focus:opacity-100 text-zinc-400 hover:text-cyan-300 p-0.5"
                        onClick={() => {
                          const [s2, n] = duplicate(spec, it.sel);
                          commit(s2);
                          setSel(n);
                        }}><CopyPlus size={12} /></button>
                    </div>
                  );
                })}
              </div>
            </Section>
          ))}
          <Section icon={DoorOpen} title="Doors lead to" open>
            <div className="flex flex-wrap gap-1">
              {(spec.doors ?? []).map((d, i) => (
                <button key={i} className="btn" onClick={() => onOpenRoom(d.to)}>{d.to}</button>
              ))}
            </div>
          </Section>
        </aside>
        </div>
        {/* View */}
        <section className="flex-1 min-w-0 relative">
          <Viewport stepIndex={stepIndex} selectStep={selectStep} modelling={workspace==="Modelling"} spec={spec} sel={sel} extra={extra} setSel={setSel} focusRef={focusRef} dropRef={dropRef} footRef={footRef}
            onContext={({ x, y, picked, floor, surface }) => {
              // A camera's zone covers floor: unless that camera is selected, it counts as the floor here.
              const zone = !!picked && "part" in picked && picked.part === "zone";
              const it = asItem(picked);
              if (it && !selected.some((q) => sameItem(q, it))) {
                if (!zone) setSel(it);   // a thing not selected yet: just it
              }
              setCtx({ x, y, floor, surface });
            }} commit={commit} view={view} camIndex={camIndex} shading={shading}
            gizmo={gizmo} snap={snap} snapObjects={snapObjects} gradient={gradient} show={show} backdrop={backdrop} backdropOpacity={opacity} />
          <div className="absolute left-2 top-2 text-[11px] text-zinc-300 bg-zinc-950/80 rounded px-2 py-1 pointer-events-none">
            {sel ? label(spec, sel) : "nothing selected"}
          </div>
          {/* What the view shows (D-064): one switch per kind; the selected thing always shows. */}
          <div className="absolute right-2 top-2 flex items-center gap-0.5 rounded bg-zinc-950/85 border border-zinc-800 px-1 py-0.5" role="toolbar" aria-label="Show in the view">
            {visibility.map(({ k, icon: I, tip }) => (
              <button key={k} title={`${show[k] ? "Hide" : "Show"} ${tip}`} aria-label={tip} aria-pressed={show[k]} onClick={() => setShow({ ...show, [k]: !show[k] })}
                className={`relative w-7 h-7 flex items-center justify-center rounded ${show[k] ? "text-cyan-300 hover:bg-zinc-800" : "text-zinc-600 hover:bg-zinc-800 hover:text-zinc-400"}`}>
                <I size={15} />
                {!show[k] && <span className="absolute w-5 h-[1.5px] bg-zinc-500 rotate-45" />}
              </button>
            ))}
            <span className="w-px h-5 bg-zinc-700 mx-0.5" />
            <button title={allShown ? "Hide everything but the room" : "Show everything"} aria-label="Show all" onClick={() => setShow(Object.fromEntries(SHOW_KINDS.map((k) => [k, !allShown])) as Show)}
              className="w-7 h-7 flex items-center justify-center rounded text-zinc-300 hover:bg-zinc-800">
              {allShown ? <EyeOff size={15} /> : <Eye size={15} />}
            </button>
          </div>
          {view === "cam" && (
            <div className="absolute right-2 top-12 w-56 text-[11px] bg-zinc-950/85 rounded px-2 py-1.5">
              {backdrop ? <Slider icon={Paintbrush} label="Picture over the view" min={0} max={1} step={0.05} value={opacity} onChange={setOpacity} onPreview={setOpacity} lo="3D" hi="picture" /> : "No picture yet: export the backdrops."}
              <div className="mt-1 text-zinc-500">Click a thing to move it over the picture: drag its arrows, or nudge with the arrow keys (1 cm, Shift 10 cm; Page Up/Down for height).</div>
            </div>
          )}
        </section>
        {/* Properties */}
        <aside className="w-72 border-l border-zinc-800 bg-zinc-900 text-xs overflow-auto shrink-0">
          <div className="flex items-center gap-1 h-7 px-2 bg-zinc-850 border-b border-zinc-800">
            <span className="flex items-center gap-1.5 text-[11px] font-semibold uppercase tracking-wider text-zinc-300 flex-1">
              <Scan size={13} className="text-cyan-400" /> Properties
            </span>
            {sel && polyOf(spec, sel) && (
              <button className="btn !h-5 !py-0" title="Add a point after this one" onClick={() => {
                const [s, n] = insertPoint(spec, sel);
                commit(s);
                setSel(n);
              }}><Plus size={12} /> point</button>
            )}
            {sel && sel.k !== "floor" && <button className="btn !h-5 !py-0" title="Duplicate (Ctrl+D)" aria-label="Duplicate" onClick={dupSelected}><CopyPlus size={12} /> Duplicate</button>}
            {sel && (extra.length > 0 || !isLocked(spec, sel)) && <button className="text-zinc-400 hover:text-rose-400 p-0.5" title="Delete (Del)" aria-label="Delete" onClick={delSelected}><Trash2 size={13} /></button>}
          </div>
          {extra.length > 0 && (() => {
            const props = selected.every((x) => x?.k === "prop") ? selected.map((x) => (x as { i: number }).i) : null;
            const why = props ? props.map((j) => joinRefusal(spec, props[0], j === props[0] ? props[1] : j)).find(Boolean) : null;
            return (
              <div className="m-2 rounded border border-cyan-800/70 bg-cyan-950/40 px-2 py-1.5 text-[11px] text-cyan-100 flex flex-col gap-1.5" aria-label="Several selected">
                <div className="flex items-center gap-1.5">
                  <Layers size={13} className="text-cyan-400 shrink-0" />
                  <span className="flex-1"><b>{selected.length} selected.</b> Moving it moves them all; Duplicate and Delete take them all. Below: {label(spec, sel)}.</span>
                  <button className="text-zinc-400 hover:text-white p-0.5" title="Select only this one" aria-label="Clear the others" onClick={() => setExtra([])}><X size={12} /></button>
                </div>
                {props && (
                  <button className="btn" disabled={!!why} title={why ?? `Joins them all into ${spec.props![props[0]].name}: one prop, with its name, look and behaviour (D-188)`}
                    onClick={() => {
                      const [s2, at] = joinMany(spec, props[0], props.slice(1));
                      commit(s2);
                      setSel({ k: "prop", i: at });
                      setStatus(`${props.length} props joined into ${spec.props![props[0]].name}.`);
                    }}><Combine size={12} /> Join into one prop</button>
                )}
              </div>
            );
          })()}
          <Inspector stale={stale} spec={spec} sel={sel} commit={commit} preview={preview} rooms={rooms} models={models} files={files} setFiles={setFiles} onStatus={setStatus}
            lib={lib} refs={refsFor(lib, media, rooms, spec)} setSel={setSel} dropMesh={(i) => dropRef.current?.(i) ?? null} footOf={(i) => footRef.current?.(i) ?? null} />
        </aside>
      </div>
      {ctx && <MenuPanel items={contextItems(ctx.floor, ctx.surface)} at={ctx} onClose={() => setCtx(null)} label="Context menu" cols={sel ? 1 : 2} />}
      {/* Backdrops (D-076): a floating window under its toolbar button. */}
      {alignCamera && <AlignPainting key={id + "/" + alignCamera} camera={alignCamera}
        greybox={assetUrl(`assets/rooms/${id}/cam_${alignCamera}.png`, files[`cam_${alignCamera}.png`])}
        onClose={() => setAlignCamera("")}
        onConfirm={async file => !!(await uploadPaint(file, "paint", alignCamera))} />}
      {backdrops && (
        <div ref={backdropsPanel} className="fixed z-40 w-[34rem] max-w-[95vw] max-h-[85vh] overflow-auto rounded-md border border-zinc-700 bg-zinc-900 shadow-2xl shadow-black/60 text-xs"
          style={{ top: backdrops.top, left: backdrops.left }} role="dialog" aria-label="Backdrops">
          <div className="flex items-center gap-1.5 h-8 px-2 border-b border-zinc-800 bg-zinc-850 text-[11px] font-semibold uppercase tracking-wider text-zinc-300">
            <ImageIcon size={13} className="text-cyan-400" /> Backdrops <span className="normal-case font-normal tracking-normal text-zinc-500">· import / export</span>
            <button className="ml-auto text-zinc-400 hover:text-white p-1" title="Close (Esc)" aria-label="Close backdrops" onClick={() => setBackdrops(null)}><X size={13} /></button>
          </div>
          <div className="p-2 flex flex-col gap-2">
            <RoomArt onInstall={result => { setFiles(result); onSaved(); }} key={id} id={id} cameras={spec.cameras} disabled={dirty || busy} files={files} />
            <Toggle icon={Blend} label="Gradient shading" tip="Surfaces darken with distance from the camera and a lamp at the camera falls off, so walls and floors shade from near to far: depth cues for the AI painter. Previewed in the Camera view."
              value={gradient} onChange={setGradient} />
            <button className="btn btn-on w-full justify-center h-7" disabled={busy} onClick={exportAll}><ImageIcon size={13} /> Export greybox + depth ({shading}{gradient ? ", gradient" : ""})</button>
            <Hint>Renders every camera's cam_&lt;id&gt;.png (to paint over), its depth and glass images. Saves the room first.</Hint>
            <table className="w-full text-[11px]">
              <thead><tr className="text-zinc-500 text-[10px]"><th className="text-left font-normal">camera</th><th className="font-normal">grey</th><th className="font-normal">depth</th><th className="font-normal">painted</th><th className="font-normal">glass</th><th className="font-normal">reflect</th><th /></tr></thead>
              <tbody>
                {spec.cameras.map((c) => (
                  <tr key={c.id}>
                    <td className="py-0.5"><span className="inline-flex items-center gap-1"><CamIcon size={11} className="text-zinc-500" /> {c.id}</span></td>
                    <td><span className="flex justify-center">{fileState(`cam_${c.id}.png`)}</span></td>
                    <td><span className="flex justify-center">{fileState(`cam_${c.id}_depth.png`, true)}</span></td>
                    <td><span className="flex justify-center">{fileState(`cam_${c.id}_paint.png`)}</span></td>
                    <td><span className="flex justify-center">{fileState(`cam_${c.id}_glassmask.png`)}</span></td>
                    <td><span className="flex justify-center">{fileState(`cam_${c.id}_reflect.png`)}</span></td>
                    <td className="text-right">
                      <button className="btn h-6 px-1.5" disabled={busy} title={`Upload the painting for camera ${c.id} (or drop an image here, or point at this button and press Ctrl+V)`} data-paint-cam={c.id}
                        onMouseEnter={() => (hoverPaint.current = c.id)} onMouseLeave={() => { if (hoverPaint.current === c.id) hoverPaint.current = ""; }}
                        onDragOver={(e) => e.preventDefault()} onDrop={(e) => {
                          const f = Array.from(e.dataTransfer.files).find((x) => x.type.startsWith("image/"));
                          if (!f) return;
                          e.preventDefault();
                          paintFor.current = c.id;
                          uploadPaint(f);
                        }} aria-label={`Upload painting for camera ${c.id}`}
                        onClick={() => { paintFor.current = c.id; paintKind.current = "paint"; paintInput.current?.click(); }}><Upload size={12} /> Paint</button>
                      <button className="btn h-6 px-1.5 ml-1" disabled={busy || !(`cam_${c.id}.png` in files)}
                        aria-label={`Align painting for camera ${c.id}`}
                        title="Match an AI painting to this camera's exported greybox"
                        onClick={() => { setBackdrops(null); setAlignCamera(c.id); }}>Align</button>
                      {/* The director's own masks: glass (D-100) and reflections (D-101), greyscale pictures over the painting. */}
                      {masks.map((k) => (
                        <span key={k.kind}>
                          <button className="btn h-6 px-1.5 ml-1" disabled={busy} title={`Upload a hand-painted ${k.name} for camera ${c.id} (or drop an image here): ${k.tip}`}
                            onDragOver={(e) => e.preventDefault()} onDrop={(e) => {
                              const f = Array.from(e.dataTransfer.files).find((x) => x.type.startsWith("image/"));
                              if (!f) return;
                              e.preventDefault();
                              paintFor.current = c.id;
                              uploadPaint(f, k.kind);
                            }} aria-label={`Upload ${k.name} for camera ${c.id}`}
                            onClick={() => { paintFor.current = c.id; paintKind.current = k.kind; paintInput.current?.click(); }}><Upload size={12} /> {k.label}</button>
                          {files[`cam_${c.id}_${k.kind}.png`] && (
                            <button className="text-zinc-400 hover:text-rose-300 p-1 align-middle" disabled={busy} title={`Remove camera ${c.id}'s ${k.name}`} aria-label={`Remove ${k.name} for camera ${c.id}`}
                              onClick={async () => { setFiles((await api.deleteFile(id, `cam_${c.id}_${k.kind}.png`)).files); setStatus(`${k.name[0].toUpperCase()}${k.name.slice(1)} for camera ${c.id} removed.`); onSaved(); }}><X size={12} /></button>
                          )}
                        </span>
                      ))}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
            <Hint>Use a 2560×1440 PNG or JPG with the greybox framing. Larger paintings scale to 1440p. Existing 1080p paintings and masks stay at 1080p.</Hint>
            <Hint>Glass: a greyscale picture over the painting. Black is solid; the lighter, the more a character behind that spot shows through. It adds to the glass props and see-through areas.</Hint>
            <Hint>Reflect: a greyscale picture over the painting. Black is matt; the lighter, the more that spot mirrors the characters. It works on flat surfaces: the floor, walls, tabletops. Its sliders, and more surfaces with their own look, are in the room's panel (click empty space).</Hint>
            {exported && (
              <div className="rounded border border-emerald-800/60 bg-emerald-950/30 p-2 flex flex-col gap-1" aria-label="Exported files">
                <div className="flex items-center gap-1.5 text-[11px] text-emerald-300">
                  <FolderOpen size={13} className="shrink-0" /> Saved {exported.names.length} images to:
                </div>
                <div className="flex items-start gap-1">
                  <code className="flex-1 break-all text-[10px] text-zinc-200 bg-zinc-950 rounded px-1.5 py-1 select-all">{folder}</code>
                  <button className="text-zinc-400 hover:text-cyan-300 p-1" title="Copy the folder path" aria-label="Copy the folder path"
                    onClick={() => navigator.clipboard?.writeText(folder).then(() => setStatus("Folder path copied."))}><ClipboardCopy size={13} /></button>
                </div>
                <ul className="text-[10px] leading-relaxed">
                  {exported.names.map((n) => (
                    <li key={n}>
                      <a className="text-cyan-300 hover:underline" href={assetUrl(`assets/rooms/${id}/${n}`, exported.at)} target="_blank" rel="noreferrer" title="Open the image">{n}</a>
                      {/^cam_[a-z0-9]+\.png$/.test(n) && <span className="text-zinc-500"> · paint over this</span>}
                    </li>
                  ))}
                </ul>
              </div>
            )}
          </div>
        </div>
      )}
      {/* Status bar */}
      <div className="flex items-center gap-3 h-6 px-2 border-t border-zinc-800 bg-zinc-900 text-[11px] text-zinc-400 shrink-0">
        <span className={dirty ? "text-amber-400" : "text-emerald-400"}>{dirty ? "● unsaved" : "✓ saved"}</span>
        <span className="truncate flex-1">{status}</span>
        <span className="text-zinc-600 hidden xl:inline">W move · E turn · R resize · Ctrl+D duplicate · Del delete · drag a number sideways to change it</span>
      </div>
      <input ref={paintInput} type="file" accept="image/png,image/jpeg,.jpg,.jpeg" className="hidden" onChange={(e) => { const f = e.target.files?.[0]; if (f) uploadPaint(f, paintKind.current); e.target.value = ""; }} />
      <input ref={modelInput} type="file" accept=".glb" className="hidden" onChange={(e) => e.target.files?.[0] && uploadModel(e.target.files[0])} />
    </div>
  );
}
