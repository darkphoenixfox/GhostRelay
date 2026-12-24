import { useCallback, useEffect, useRef, useState } from "react";
import * as THREE from "three";
import { LineSegments2 } from "three/examples/jsm/lines/LineSegments2.js";
import { LineSegmentsGeometry } from "three/examples/jsm/lines/LineSegmentsGeometry.js";
import { LineMaterial } from "three/examples/jsm/lines/LineMaterial.js";
import { OrbitControls } from "three/examples/jsm/controls/OrbitControls.js";
import { TransformControls } from "three/examples/jsm/controls/TransformControls.js";
import { clampDoorPoint, constrainDoorZone, isRound, type RoomSpec, type Vec2, type Vec3, type MeshShape } from "../../../shared/schema.ts";
import { buildHelpers, buildLights, buildRoom, dispose, gradientRig, selOf, zoneOverlay, type Shading, type Show } from "./scene";
import { asItem, clone, moveBy, polyOf, r3, resizeProp, sameItem, type Sel } from "./model";
import { subwayDepth } from "./subwayDepth";
import FaceSketch from "./FaceSketch";
import ViewCube, { type CubeRig } from "./ViewCube";
import { snapToObjects, type Guide, type Moving } from "../../../shared/snapping.ts";

/** What a selection snaps as (D-066), or null if it doesn't snap to objects. */
function movingOf(sel: Sel): Moving | null {
  if (!sel) return null;
  if (sel.k === "prop" && sel.v === undefined) return { k: "prop", i: sel.i };
  if (sel.k === "glass") return { k: "glass", i: sel.i };
  if (sel.k === "item" || sel.k === "mesh") return { k: "point", ground: true };
  if ((sel.k === "enemy" && sel.part !== "zone") || sel.k === "spawn" || sel.k === "light") return { k: "point", ground: false };
  if ((sel.k === "floor" || sel.k === "door" || sel.k === "area" || ((sel.k === "camera" || sel.k === "enemy") && sel.part === "zone")) && sel.v !== undefined)
    return { k: "point", ground: false };
  return null;
}

export type ViewMode = "persp" | "top" | "cam";

/** Selections the same thing (a point or side of it counts as the thing). */
const sameThing = (a: Sel, b: Sel) => !!a && !!b && JSON.stringify({ ...a, v: undefined, e: undefined, part: undefined }) === JSON.stringify({ ...b, v: undefined, e: undefined, part: undefined });
export type Gizmo = "translate" | "rotate" | "scale";
const DEG = Math.PI / 180;

/** The small view through the selected camera, in the 3D view's lower right corner (D-185): its size and margin in CSS pixels. */
const PIP_MARGIN = 12;
const pipSize = (w: number): [number, number] => {
  const pw = Math.round(Math.min(360, w * 0.3));
  return [pw, Math.round((pw * 9) / 16)];
};

/** The unit normal of a polygon's side e. */
function edgeNormal(poly: Vec2[], e: number): [number, number] {
  const a = poly[e], b = poly[(e + 1) % poly.length];
  const len = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1;
  return [-(b[1] - a[1]) / len, (b[0] - a[0]) / len];
}

/** Writes a gizmo's move back into the spec. */
function applyHandle(spec: RoomSpec, sel: Sel, o: THREE.Object3D, start: THREE.Vector3, both = false): RoomSpec {
  if (!sel) return spec;
  const s = clone(spec);
  const p: Vec3 = [r3(o.position.x), r3(o.position.y), r3(o.position.z)];
  // Its turn about the vertical, read from the way it faces (D-267): rotation.y
  // alone is wrong past ±90°, where three.js gives the same turn as x and z at
  // 180° and y = 180° − the turn, so a release put it at another angle.
  const ahead = new THREE.Vector3(0, 0, 1).applyQuaternion(o.quaternion);
  const yaw = r3(((((Math.atan2(ahead.x, ahead.z) / DEG) % 360) + 540) % 360) - 180);
  const poly = polyOf(s, sel);
  if (poly) {
    if ("e" in sel && sel.e !== undefined) {
      // A side: both its corners move along the side's normal (D-066).
      const [a, b] = [sel.e, (sel.e + 1) % poly.length];
      const [nx, nz] = edgeNormal(poly, sel.e);
      const d = (o.position.x - start.x) * nx + (o.position.z - start.z) * nz;
      if (both) {
        // With Alt (D-187): the far side moves as much the other way. The shape is
        // stretched across this side, about its middle, so a rectangle grows from its centre.
        const along = poly.map((q) => q[0] * nx + q[1] * nz);
        const mid = (Math.min(...along) + Math.max(...along)) / 2;
        const half = along[a] - mid;
        if (Math.abs(half) > 1e-6 && (half + d) * Math.sign(half) > 0.02)   // (never through its own middle)
          poly.forEach((q, k) => (poly[k] = [r3(q[0] + nx * d * ((along[k] - mid) / half)), r3(q[1] + nz * d * ((along[k] - mid) / half))]));
      } else
      for (const k of [a, b]) poly[k] = [r3(poly[k][0] + nx * d), r3(poly[k][1] + nz * d)];
    } else if ("v" in sel && sel.v !== undefined) poly[sel.v] = [p[0], p[2]];
    else {
      const dx = o.position.x - start.x;
      const dz = o.position.z - start.z;
      for (let k = 0; k < poly.length; k++) poly[k] = [r3(poly[k][0] + dx), r3(poly[k][1] + dz)];
    }
    return s;
  }
  switch (sel.k) {
    case "prop": {
      const pr = s.props![sel.i];
      pr.pos = p;
      if (Math.abs(yaw) > 1e-6 || pr.rot !== undefined) pr.rot = !pr.parts && isRound(pr.shape) ? undefined : yaw;
      if (pr.rot === 0 || pr.rot === undefined) delete pr.rot;
      const k = o.scale;
      if (k.x !== 1 || k.y !== 1 || k.z !== 1) resizeProp(pr, [r3(pr.size[0] * k.x), r3(pr.size[1] * k.y), r3(pr.size[2] * k.z)]);
      break;
    }
    case "glass": {
      const g = s.glass_areas![sel.i];
      g.pos = p;
      if (Math.abs(yaw) > 1e-6) g.rot = yaw;
      else delete g.rot;
      const k = o.scale;
      if (k.x !== 1 || k.y !== 1 || k.z !== 1) g.size = [r3(g.size[0] * k.x), r3(g.size[1] * k.y), r3(g.size[2] * k.z)];
      break;
    }
    case "light": s.lights![sel.i].pos = p; break;
    case "emitter": s.emitters![sel.i].pos = p; break;   // the gizmo moves it, facing the same way (D-206)
    case "camera":
      if (sel.part === "pos") s.cameras[sel.i].pos = p;
      if (sel.part === "look") s.cameras[sel.i].look = p;
      break;
    case "enemy": s.enemies![sel.i].pos = [p[0], p[2]] as Vec2; s.enemies![sel.i].yaw = Math.round(yaw); break;
    case "item": s.items![sel.i].pos = p; s.items![sel.i].yaw = Math.round(yaw); break;
    case "mesh": {
      const ms = s.meshes![sel.i];
      ms.pos = p;
      ms.yaw = Math.round(yaw);
      const k = o.scale;   // the scale gizmo (D-195)
      if (k.x !== 1 || k.y !== 1 || k.z !== 1) {
        const c = ms.scale ?? [1, 1, 1];
        const sc = (v: number) => Math.min(20, Math.max(0.05, r3(v)));
        ms.scale = [sc(c[0] * k.x), sc(c[1] * k.y), sc(c[2] * k.z)];
        if (ms.scale.every((v) => v === 1)) delete ms.scale;
      }
      break;
    }
    case "spawn": s.spawns![sel.key] = [p[0], p[2], Math.round(yaw)]; break;
  }
  return s;
}

interface Props {
  modelling?: boolean;
  stepIndex:number;
  selectStep:(i:number)=>void;
  spec: RoomSpec;
  sel: Sel;
  setSel: (s: Sel, add?: boolean) => void;
  /** The other selected things (D-191): outlined, and moved along with the gizmo. */
  extra: Sel[];
  /** A right click that didn't drag (D-193): where, what is under it, and the floor point there. */
  onContext?: (c: { x: number; y: number; picked: Sel; floor: [number, number] | null; surface: { pos: Vec3; normal: Vec3 } | null }) => void;
  /** Set by the view: centres the view on a point (the menu's "Frame in view"). */
  focusRef?: { current: ((p: Vec3) => void) | null };
  /** Set by the view (D-266): the height that puts mesh i's model, as loaded, on the surface under it; null before it has loaded. */
  dropRef?: { current: ((i: number) => number | null) | null };
  /** Set by the view (D-270, D-271): mesh i's model's own footprint [across, along] and its bottom and top over its origin, in m (unturned, unscaled); null before it has loaded. */
  footRef?: { current: ((i: number) => { foot: [number, number]; rise: [number, number]; shape: MeshShape } | null) | null };
  commit: (s: RoomSpec) => void;
  view: ViewMode;
  camIndex: number;
  shading: Shading;
  gizmo: Gizmo;
  snap: boolean;
  snapObjects: boolean;
  gradient: boolean;
  show: Show;
  backdrop: string | null;       // the camera view's picture, overlaid
  backdropOpacity: number;
}

/** The 3D view: orbit, top-down, or through one of the room's cameras. */
export default function Viewport(p: Props) {
  const host = useRef<HTMLDivElement>(null);
  const [frame, setFrame] = useState({ x: 0, y: 0, w: 1, h: 1 });
  const [, bump] = useState(0);
  const st = useRef<{
    edges: THREE.Scene; renderer: THREE.WebGLRenderer; scene: THREE.Scene; persp: THREE.PerspectiveCamera; top: THREE.OrthographicCamera;
    cam: THREE.PerspectiveCamera; orbit: OrbitControls; tc: TransformControls; content: THREE.Group; lights: THREE.Group;
    clay: THREE.Group; picks: THREE.Object3D[]; dragging: boolean; start: THREE.Vector3; guides: THREE.Group;
    pip: THREE.PerspectiveCamera; pipSrc: THREE.PerspectiveCamera | null; pipZone: THREE.Group | null; helpers: THREE.Group | null;
    gizmos: THREE.Scene; paint: THREE.Mesh<THREE.PlaneGeometry, THREE.MeshBasicMaterial>; paintCam: THREE.OrthographicCamera;
  } | null>(null);
  const props = useRef(p);
  props.current = p;

  // One renderer for the life of the view.
  useEffect(() => {
    const el = host.current!;
    const renderer = new THREE.WebGLRenderer({ antialias: true });
    renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
    renderer.shadowMap.enabled = true;
    renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    el.appendChild(renderer.domElement);
    const scene = new THREE.Scene();
    scene.background = new THREE.Color(0x09090b);
    const persp = new THREE.PerspectiveCamera(50, 1, 0.05, 500);
    persp.position.set(6, 9, 10);
    const top = new THREE.OrthographicCamera(-10, 10, 10, -10, 0.1, 200);
    top.position.set(0, 50, 0);
    top.up.set(0, 0, -1);
    top.lookAt(0, 0, 0);
    const cam = new THREE.PerspectiveCamera(50, 16 / 9, 0.05, 200);
    const orbit = new OrbitControls(persp, renderer.domElement);
    orbit.enableDamping = false;
    const tc = new TransformControls(persp, renderer.domElement);
    tc.setSize(0.8);
    // The gizmo draws last, over the painting too (D-092): it's how things are moved in the camera view.
    const gizmos = new THREE.Scene();
    gizmos.add(tc.getHelper());
    // Through a camera, the pointer is read inside the letterboxed 16:9 frame, as clicks are.
    (tc as unknown as { _getPointer: (e: PointerEvent) => { x: number; y: number; button: number } })._getPointer = (e) => {
      const r = renderer.domElement.getBoundingClientRect();
      const f = props.current.view === "cam" ? frameRef.current : { x: 0, y: 0, w: r.width, h: r.height };
      return { x: ((e.clientX - r.left - f.x) / f.w) * 2 - 1, y: -((e.clientY - r.top - f.y) / f.h) * 2 + 1, button: e.button };
    };
    // The camera's picture, drawn over the 3D and under the gizmo.
    const paint = new THREE.Mesh(new THREE.PlaneGeometry(2, 2),
      new THREE.MeshBasicMaterial({ transparent: true, depthTest: false, depthWrite: false, toneMapped: false }));
    const paintCam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
    paint.position.z = -0.5;
    const content = new THREE.Group();
    const lights = new THREE.Group();
    const clay = new THREE.Group();
    clay.add(new THREE.HemisphereLight(0xffffff, 0x404048, 1.6));
    const key = new THREE.DirectionalLight(0xffffff, 1.4);
    key.position.set(3, 8, 5);
    clay.add(key);
    const guides = new THREE.Group();   // the lines a snap caught on (D-066)
    scene.add(content, lights, clay, guides);
    const s = { edges:new THREE.Scene(), renderer, scene, persp, top, cam, orbit, tc, content, lights, clay, guides, gizmos, paint, paintCam, pip: new THREE.PerspectiveCamera(50, 16 / 9, 0.05, 200), pipSrc: null as THREE.PerspectiveCamera | null, pipZone: null as THREE.Group | null, helpers: null as THREE.Group | null, picks: [] as THREE.Object3D[], dragging: false, start: new THREE.Vector3() };
    const showGuides = (gs: Guide[], at: THREE.Vector3) => {
      for (const c of [...guides.children]) {
        guides.remove(c);
        dispose(c);
      }
      const L = 40;
      for (const g of gs) {
        const a = new THREE.Vector3(), b = new THREE.Vector3();
        if (g.axis === "x") { a.set(g.at, at.y + 0.01, at.z - L); b.set(g.at, at.y + 0.01, at.z + L); }
        else if (g.axis === "z") { a.set(at.x - L, at.y + 0.01, g.at); b.set(at.x + L, at.y + 0.01, g.at); }
        else { a.set(at.x - 0.6, g.at, at.z); b.set(at.x + 0.6, g.at, at.z); }
        guides.add(new THREE.Line(new THREE.BufferGeometry().setFromPoints([a, b]),
          new THREE.LineBasicMaterial({ color: 0xf0abfc, depthTest: false, transparent: true })));
      }
    };

    // A side handle only slides across its side (D-066).
    tc.addEventListener("objectChange", () => {
      const q = props.current;
      const obj = tc.object;
      if (obj && q.sel?.k === "camera" && q.sel.part === "look" && q.spec.cameras[q.sel.i]?.aim_zone) {
        obj.position.x = s.start.x;   // aimed at its zone (D-069): only its height moves
        obj.position.z = s.start.z;
      }
      const poly = polyOf(q.spec, q.sel);
      if (!obj || !poly || !q.sel || !("e" in q.sel) || q.sel.e === undefined) return;
      const [nx, nz] = edgeNormal(poly, q.sel.e);
      const d = (obj.position.x - s.start.x) * nx + (obj.position.z - s.start.z) * nz;
      obj.position.set(s.start.x + nx * d, s.start.y, s.start.z + nz * d);
    });

    // Snap to objects (D-066): edges catch on props, walls, the floor and prop tops.
    tc.addEventListener("objectChange", () => {
      const q = props.current;
      const obj = tc.object;
      const m = movingOf(q.sel);
      if (!obj || !m || !q.snapObjects || tc.mode !== "translate") return showGuides([], new THREE.Vector3());
      const r = snapToObjects(q.spec, m, [obj.position.x, obj.position.y, obj.position.z]);
      obj.position.set(r.pos[0], r.pos[1], r.pos[2]);
      showGuides(r.guides, obj.position);
    });
    st.current = s;
    // A camera's marker (its frame, its line to the look-at dot) follows its handle as it moves (D-184).
    // (Added after the listeners above, so it draws where they let the handle go.)
    tc.addEventListener("objectChange", () => (tc.object?.userData.live as (() => void) | undefined)?.());

    // Doors can't be dragged out of the room (D-059): the handle stops at the
    // floor's edge plus half a wall.
    tc.addEventListener("objectChange", () => {
      const q = props.current;
      const obj = tc.object;
      if (!obj || !q.sel || q.sel.k !== "door" || q.sel.e !== undefined) return;   // a side: its corners are kept in on commit
      const door = q.spec.doors?.[q.sel.i];
      if (!door) return;
      if (q.sel.v !== undefined) {
        const [x, z] = clampDoorPoint(q.spec.floor, obj.position.x, obj.position.z);
        obj.position.x = x;
        obj.position.z = z;
      } else {
        const dx = obj.position.x - s.start.x;
        const dz = obj.position.z - s.start.z;
        const moved = door.zone.map(([x, z]) => [x + dx, z + dz] as [number, number]);
        const ok = constrainDoorZone(q.spec.floor, door.zone, moved);
        obj.position.x = s.start.x + (ok[0][0] - door.zone[0][0]);
        obj.position.z = s.start.z + (ok[0][1] - door.zone[0][1]);
      }
    });
    // The other selected things (D-191): their drawn objects, and where they started.
    let riders: { o: THREE.Object3D; at: THREE.Vector3 }[] = [];
    const ridersOf = (extra: Sel[]) => {
      const out: { o: THREE.Object3D; at: THREE.Vector3 }[] = [];
      const mine = (o: THREE.Object3D) => { const v = o.userData.sel as Sel | undefined; return !!v && extra.some((x) => sameItem(v, x)); };
      const walk = (o: THREE.Object3D) => {
        if (mine(o)) return out.push({ o, at: o.position.clone() });   // (its children ride along)
        o.children.forEach(walk);
      };
      walk(content);
      return out;
    };
    tc.addEventListener("objectChange", () => {
      const obj = tc.object;
      if (!obj || !s.dragging || tc.mode !== "translate") return;
      const d = obj.position.clone().sub(s.start);
      for (const r of riders) r.o.position.copy(r.at).add(d);
    });
    tc.addEventListener("dragging-changed", (e) => {
      const on = (e as unknown as { value: boolean }).value;
      orbit.enabled = !on;
      s.dragging = on;
      const obj = tc.object;
      if (on && obj) {
        s.start.copy(obj.position);
        riders = tc.mode === "translate" ? ridersOf(props.current.extra) : [];
      }
      if (!on) for (const c of [...guides.children]) { guides.remove(c); dispose(c); }
      if (!on && obj) {
        const q = props.current;
        let next = applyHandle(q.spec, q.sel, obj, s.start, alt);
        // Moved: the others go as far (D-191). (Turning and resizing are the selected one's own.)
        const d = obj.position.clone().sub(s.start);
        if (tc.mode === "translate" && q.extra.length && d.lengthSq() > 1e-12) {
          next = next === q.spec ? clone(next) : next;
          for (const x of q.extra) moveBy(next, x, [d.x, d.y, d.z]);
        }
        riders = [];
        q.commit(next);
      }
    });
    // Alt, as last seen on a key or the pointer: a side drag then moves both sides (D-187).
    let alt = false;
    const seeAlt = (e: KeyboardEvent | PointerEvent) => {
      alt = e.altKey;
      if (s.dragging && (e as KeyboardEvent).key === "Alt") e.preventDefault();   // (or letting Alt go opens the browser's menu)
    };
    for (const t of ["keydown", "keyup", "pointermove", "pointerdown"] as const) window.addEventListener(t, seeAlt as EventListener, true);

    // Click to select (a click, not the end of an orbit drag or a gizmo drag).
    let downAt: [number, number] | null = null;
    const ray = new THREE.Raycaster();
    /** Aims the ray through the pointer, as the view in use sees it. */
    const aim = (e: PointerEvent) => {
      const r = renderer.domElement.getBoundingClientRect();
      const q = props.current;
      const camera = q.view === "top" ? top : q.view === "cam" ? cam : persp;
      let nx = ((e.clientX - r.left) / r.width) * 2 - 1;
      let ny = -((e.clientY - r.top) / r.height) * 2 + 1;
      if (q.view === "cam") {   // the letterboxed 16:9 frame
        const f = frameRef.current;
        nx = ((e.clientX - r.left - f.x) / f.w) * 2 - 1;
        ny = -((e.clientY - r.top - f.y) / f.h) * 2 + 1;
      }
      ray.setFromCamera(new THREE.Vector2(nx, ny), camera);
    };
    const pickAt = (e: PointerEvent) => {
      aim(e);
      s.scene.updateMatrixWorld();   // a click before the first frame after a rebuild (an undo) still finds what was just built
      return ray.intersectObjects(s.picks, true).find((h) => (h.object as THREE.Mesh).isMesh && h.object.visible) ?? null;
    };

    // The surface under the pointer (D-202): the floor, a wall, a prop's face, or
    // (looking up from inside) the ceiling; its point and the way it faces.
    const surfaceAt = (e: PointerEvent | MouseEvent): { pos: Vec3; normal: Vec3 } | null => {
      aim(e as PointerEvent);
      s.scene.updateMatrixWorld();
      const room = s.content.children.filter((c) => c.userData.surfaces);   // the room itself: floor, walls, ceiling, props
      const hit = ray.intersectObjects(room, true).find((h) => (h.object as THREE.Mesh).isMesh && h.object.visible && !!h.face);
      const top = props.current.spec.wall_h ?? 3.2;
      const d = ray.ray.direction;
      let best = hit ? { t: hit.distance, p: hit.point.clone(), n: hit.face!.normal.clone().transformDirection(hit.object.matrixWorld) } : null;
      if (d.y > 1e-4) {   // the ceiling, seen from below
        const t = (top - ray.ray.origin.y) / d.y;
        if (t > 0 && (!best || t < best.t)) best = { t, p: ray.ray.at(t, new THREE.Vector3()), n: new THREE.Vector3(0, -1, 0) };
      }
      if (!best) return null;
      if (best.n.dot(d) > 0) best.n.negate();   // the side facing the viewer (walls are two-sided)
      best.n.normalize();
      const r2 = (x: number) => Math.round(x * 100) / 100;
      return { pos: [r2(best.p.x), r2(best.p.y), r2(best.p.z)], normal: [best.n.x, best.n.y, best.n.z].map((x) => Math.round(x * 1e4) / 1e4) as Vec3 };
    };
    let emDrag: { i: number; group: THREE.Object3D | null; n0: THREE.Vector3; at: { pos: Vec3; normal: Vec3 } | null } | null = null;
    const onEmMove = (e: PointerEvent) => {
      if (!emDrag) return;
      const at = surfaceAt(e);
      if (!at) return;
      emDrag.at = at;
      if (emDrag.group) {   // it follows live, turned to face out of the new surface
        emDrag.group.position.set(...at.pos);
        emDrag.group.quaternion.setFromUnitVectors(emDrag.n0, new THREE.Vector3(...at.normal));
      }
    };
    const onEmUp = () => {
      window.removeEventListener("pointermove", onEmMove);
      window.removeEventListener("pointerup", onEmUp);
      const d = emDrag;
      emDrag = null;
      orbit.enabled = props.current.view !== "cam";
      setTimeout(() => (s.dragging = false), 0);
      if (!d?.at) return;
      const q = props.current;
      const next = clone(q.spec);
      const em = next.emitters?.[d.i];
      if (!em) return;
      em.pos = d.at.pos;
      em.normal = d.at.normal;
      q.commit(next);
    };
    renderer.domElement.addEventListener("pointerdown", (e) => {
      if (e.button !== 0 || s.dragging || e.shiftKey || e.ctrlKey || e.metaKey) return;
      // Over the gizmo's arrows or planes, the gizmo moves it; its middle still drags it over the surfaces (D-206).
      if (tc.axis && tc.axis !== "XYZ") return;
      const hit = pickAt(e);
      const sel = hit ? selOf(hit.object) : null;
      if (!sel || sel.k !== "emitter") return;
      const em = props.current.spec.emitters?.[sel.i];
      if (!em) return;
      let group: THREE.Object3D | null = hit!.object;
      while (group && !(group.userData.sel?.k === "emitter" && group.parent === s.helpers)) group = group.parent;
      emDrag = { i: sel.i, group, n0: new THREE.Vector3(...em.normal).normalize(), at: null };
      e.stopImmediatePropagation();
      orbit.enabled = false;
      s.dragging = true;
      props.current.setSel(sel);
      window.addEventListener("pointermove", onEmMove);
      window.addEventListener("pointerup", onEmUp);
    }, { capture: true });

    // A zone's corner dots and side bars are dragged straight off (D-183): press
    // one and move, no selecting it first and then reaching for the gizmo's arrow.
    // It slides over the floor under the pointer, with the snaps and limits a
    // gizmo move has; the zone's new outline shows while it moves, and letting
    // go writes it.
    let grab: { sel: Sel; start: THREE.Vector3; at: THREE.Object3D; off: THREE.Vector3; moved: boolean; both: boolean } | null = null;
    const preview = new THREE.Group();
    scene.add(preview);
    const clearPreview = () => { for (const c of [...preview.children]) { preview.remove(c); dispose(c); } };
    // A zone moved with the gizmo (an area, a door, a camera's or patrol's zone, the floor) shows
    // its new shape as it goes, filled and outlined, as a dragged camera does (D-199).
    const drawZone = (poly: Vec2[], y: number) => {
      const shape = new THREE.Shape(poly.map(([x, z]) => new THREE.Vector2(x, -z)));
      const fill = new THREE.Mesh(new THREE.ShapeGeometry(shape).rotateX(-Math.PI / 2).translate(0, y + 0.015, 0),
        new THREE.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: 0.18, depthTest: false, side: THREE.DoubleSide }));
      const line = new THREE.LineLoop(new THREE.BufferGeometry().setFromPoints(poly.map(([x, z]) => new THREE.Vector3(x, y + 0.02, z))),
        new THREE.LineBasicMaterial({ color: 0xffffff, depthTest: false, transparent: true }));
      fill.renderOrder = line.renderOrder = 10;
      preview.add(fill, line);
    };
    tc.addEventListener("objectChange", () => {
      const q = props.current;
      const obj = tc.object;
      if (!s.dragging || !obj || !polyOf(q.spec, q.sel)) return;
      clearPreview();
      const next = polyOf(applyHandle(q.spec, q.sel, obj, s.start, alt), q.sel);
      if (next) drawZone(next, s.start.y);
    });
    tc.addEventListener("dragging-changed", (e) => { if (!(e as unknown as { value: boolean }).value) clearPreview(); });
    const floorPoint = (e: PointerEvent, y: number) => {
      aim(e);
      return ray.ray.intersectPlane(new THREE.Plane(new THREE.Vector3(0, 1, 0), -y), new THREE.Vector3());
    };
    const onGrabMove = (e: PointerEvent) => {
      if (!grab || !grab.sel) return;
      if (!grab.moved && downAt && Math.hypot(e.clientX - downAt[0], e.clientY - downAt[1]) <= 4) return;
      const q = props.current;
      const poly = polyOf(q.spec, grab.sel);
      const hit = floorPoint(e, grab.start.y);
      if (!poly || !hit) return;
      grab.moved = true;
      const o = grab.at;
      o.position.copy(hit).sub(grab.off);
      o.position.y = grab.start.y;
      const grid = (v: number) => (q.snap ? Math.round(v / 0.05) * 0.05 : v);
      const side = "e" in grab.sel && grab.sel.e !== undefined;
      if (side) {   // a side only slides across itself
        const [nx, nz] = edgeNormal(poly, (grab.sel as { e: number }).e);
        const d = grid((o.position.x - grab.start.x) * nx + (o.position.z - grab.start.z) * nz);
        o.position.set(grab.start.x + nx * d, grab.start.y, grab.start.z + nz * d);
      } else {
        o.position.x = grid(o.position.x);
        o.position.z = grid(o.position.z);
        const m = movingOf(grab.sel);
        if (m && q.snapObjects) {
          const r = snapToObjects(q.spec, m, [o.position.x, o.position.y, o.position.z]);
          o.position.set(r.pos[0], grab.start.y, r.pos[2]);
          showGuides(r.guides, o.position);
        }
        if (grab.sel.k === "door") {   // a door's corner stays in the room (D-059)
          const [x, z] = clampDoorPoint(q.spec.floor, o.position.x, o.position.z);
          o.position.x = x;
          o.position.z = z;
        }
      }
      // The zone as it would be.
      clearPreview();
      grab.both = e.altKey;
      const next = polyOf(applyHandle(q.spec, grab.sel, o, grab.start, grab.both), grab.sel);
      if (next) {
        const line = new THREE.LineLoop(new THREE.BufferGeometry().setFromPoints(next.map(([x, z]) => new THREE.Vector3(x, grab!.start.y + 0.02, z))),
          new THREE.LineBasicMaterial({ color: 0xffffff, depthTest: false, transparent: true }));
        line.renderOrder = 10;
        const dot = new THREE.Mesh(new THREE.SphereGeometry(0.08, 12, 8), new THREE.MeshBasicMaterial({ color: 0xffffff, depthTest: false, transparent: true }));
        dot.position.copy(o.position);
        dot.renderOrder = 10;
        preview.add(line, dot);
      }
    };
    const onGrabUp = () => {
      window.removeEventListener("pointermove", onGrabMove);
      window.removeEventListener("pointerup", onGrabUp);
      const g = grab;
      grab = null;
      clearPreview();
      for (const c of [...guides.children]) { guides.remove(c); dispose(c); }
      orbit.enabled = props.current.view !== "cam";
      if (!g) return;
      if (g.moved) {
        const q = props.current;
        q.commit(applyHandle(q.spec, g.sel, g.at, g.start, g.both));
      }
      setTimeout(() => (s.dragging = false), 0);   // (after this press's own click has been looked at)
    };
    renderer.domElement.addEventListener("pointerdown", (e) => {
      downAt = [e.clientX, e.clientY];
      if (e.button !== 0 || s.dragging || e.shiftKey || e.ctrlKey || e.metaKey) return;   // (with Shift or Ctrl a click adds to the selection)
      const hit = pickAt(e);
      const sel = hit ? selOf(hit.object) : null;
      if (!hit || !sel || !(("v" in sel && sel.v !== undefined) || ("e" in sel && sel.e !== undefined)) || !polyOf(props.current.spec, sel)) return;
      const start = hit.object.getWorldPosition(new THREE.Vector3());
      const at = new THREE.Object3D();
      at.position.copy(start);
      const under = floorPoint(e, start.y) ?? start.clone();
      grab = { sel, start, at, off: under.sub(start), moved: false, both: false };
      e.stopImmediatePropagation();   // a dot or bar under the pointer wins over the gizmo's arrows and the orbit
      orbit.enabled = false;
      s.dragging = true;
      props.current.setSel(sel);
      window.addEventListener("pointermove", onGrabMove);
      window.addEventListener("pointerup", onGrabUp);
    }, { capture: true });   // (before the gizmo's and the orbit's own listeners on the canvas)
    renderer.domElement.addEventListener("pointerup", (e) => {
      if (e.button !== 0) return;   // (a right click opens the menu instead, D-193)
      if (!downAt || Math.hypot(e.clientX - downAt[0], e.clientY - downAt[1]) > 4 || (s.dragging && !grab) || tc.axis) return;
      if (grab) return;   // a press on a dot or bar has selected it already
      const q = props.current;
      const hit = pickAt(e);
      const add = e.shiftKey || e.ctrlKey || e.metaKey;
      if(q.modelling&&!add){
        const room=s.content.children.find(o=>o.userData.surfaces);
        const first=room&&ray.intersectObject(room,true).find(h=>h.object.visible&&(h.object as THREE.Mesh).isMesh);
        const index=q.spec.architecture?.steps.findIndex(f=>f.id===first?.object.userData.body)??-1;
        if(index>=0&&first&&(!hit||first.distance<=hit.distance+.001)){q.selectStep(index);return}
      }
      const picked = hit ? selOf(hit.object) : null;
      if (add && !picked) return;   // Shift or Ctrl on empty space keeps the selection
      q.setSel(add ? asItem(picked) : picked, add);
    });

    // Right click (D-193): a menu, unless it was a drag (which pans).
    renderer.domElement.addEventListener("contextmenu", (e) => {
      e.preventDefault();
      if (!downAt || Math.hypot(e.clientX - downAt[0], e.clientY - downAt[1]) > 4 || s.dragging) return;
      const hit = pickAt(e as PointerEvent);
      const f = floorPoint(e as PointerEvent, 0);
      props.current.onContext?.({ x: e.clientX, y: e.clientY, picked: hit ? selOf(hit.object) : null, floor: f ? [r3(f.x), r3(f.z)] : null, surface: surfaceAt(e) });
    });

    const resize = () => {
      const w = el.clientWidth;
      const h = el.clientHeight;
      renderer.setSize(w, h);
      persp.aspect = w / h;
      persp.updateProjectionMatrix();
      const fw = Math.min(w, (h * 16) / 9);
      const fh = (fw * 9) / 16;
      const f = { x: (w - fw) / 2, y: (h - fh) / 2, w: fw, h: fh };
      frameRef.current = f;
      setFrame(f);
    };
    const ro = new ResizeObserver(resize);
    ro.observe(el);
    resize();

    let raf = 0;
    let last = performance.now();
    const loop = () => {
      raf = requestAnimationFrame(loop);
      const q = props.current;
      const now = performance.now();
      const dt = (now - last) / 1000;
      last = now;
      s.content.traverse((o) => (o.userData.tick as ((dt: number) => void) | undefined)?.(dt));   // particle emitters (D-202)
      const w = el.clientWidth;
      const h = el.clientHeight;
      if (q.view === "cam") {
        const f = frameRef.current;
        renderer.setScissorTest(true);
        renderer.setViewport(0, 0, w, h);
        renderer.setScissor(0, 0, w, h);
        renderer.setClearColor(0x000000);
        renderer.clear();
        renderer.setViewport(f.x, h - f.y - f.h, f.w, f.h);
        renderer.setScissor(f.x, h - f.y - f.h, f.w, f.h);
        renderer.render(scene, cam);
        renderer.autoClear = false;
        if (q.backdrop && paint.material.map && q.backdropOpacity > 0) {
          paint.material.opacity = q.backdropOpacity;
          renderer.render(paint, paintCam);
        }
        renderer.render(s.edges,cam);
        renderer.clearDepth();
        renderer.render(gizmos, cam);
        renderer.autoClear = true;
        renderer.setScissorTest(false);
      } else {
        renderer.setViewport(0, 0, w, h);
        if (q.view === "top") {
          const k = w / h;
          const half = (top.userData.half as number) ?? 8;
          top.left = -half * k;
          top.right = half * k;
          top.top = half;
          top.bottom = -half;
          top.updateProjectionMatrix();
        }
        renderer.render(scene, q.view === "top" ? top : persp);
        renderer.autoClear = false;
        renderer.render(s.edges,q.view==="top"?top:persp);
        renderer.clearDepth();
        renderer.render(gizmos, q.view === "top" ? top : persp);
        renderer.autoClear = true;
        // The selected camera's own view, small, in the corner (D-185). It follows a drag of its body or look-at dot.
        if (q.view === "persp" && s.pipSrc) {
          const [pw, ph] = pipSize(w);
          s.pip.fov = s.pipSrc.fov;
          s.pip.position.copy(s.pipSrc.position);
          s.pip.quaternion.copy(s.pipSrc.quaternion);
          s.pip.updateProjectionMatrix();
          const hid = s.helpers?.visible;
          if (s.helpers) s.helpers.visible = false;   // the room as the camera sees it: no zones or markers
          preview.visible = false;
          if (s.pipZone) s.pipZone.visible = true;   // its floor zone, in blue (D-317)
          renderer.setScissorTest(true);
          renderer.setViewport(w - pw - PIP_MARGIN, PIP_MARGIN, pw, ph);
          renderer.setScissor(w - pw - PIP_MARGIN, PIP_MARGIN, pw, ph);
          renderer.render(scene, s.pip);
          renderer.setScissorTest(false);
          renderer.setViewport(0, 0, w, h);
          if (s.helpers) s.helpers.visible = !!hid;
          if (s.pipZone) s.pipZone.visible = false;
          preview.visible = true;
        }
      }
    };
    loop();
    // Zoom the top view with the wheel.
    renderer.domElement.addEventListener("wheel", (e) => {
      if (props.current.view !== "top") return;
      top.userData.half = Math.min(60, Math.max(1.5, ((top.userData.half as number) ?? 8) * (e.deltaY > 0 ? 1.1 : 1 / 1.1)));
    }, { passive: true });
    // Arrow keys nudge the selection 1 cm (Shift: 10 cm) across the screen, as
    // seen from the view; Page Up / Page Down raise and lower it (D-092).
    const onKey = (e: KeyboardEvent) => {
      const t = e.target as HTMLElement;
      if (["INPUT", "SELECT", "TEXTAREA"].includes(t.tagName) || ["spinbutton", "slider"].includes(t.getAttribute("role") ?? "") || e.ctrlKey || e.metaKey || e.altKey) return;
      const moves: Record<string, [number, number, number]> = { ArrowUp: [0, 0, 1], ArrowDown: [0, 0, -1], ArrowLeft: [-1, 0, 0], ArrowRight: [1, 0, 0], PageUp: [0, 1, 0], PageDown: [0, -1, 0] };
      const m = moves[e.key];
      const obj = tc.object;
      const q = props.current;
      if (!m || !obj || !q.sel || s.dragging) return;
      e.preventDefault();
      if (m[1] !== 0 && !tc.showY) return;   // flat things stay on the floor
      if (m[1] === 0 && !tc.showX) return;   // a camera aimed at its zone only goes up and down
      const camera = q.view === "top" ? top : q.view === "cam" ? cam : persp;
      const fwd = camera.getWorldDirection(new THREE.Vector3()).setY(0);
      if (fwd.lengthSq() < 0.01) fwd.copy(camera.up).applyQuaternion(camera.quaternion).setY(0);
      fwd.normalize();
      const right = new THREE.Vector3(-fwd.z, 0, fwd.x);
      const step = e.shiftKey ? 0.1 : 0.01;
      const start = obj.position.clone();
      obj.position.addScaledVector(right, m[0] * step).addScaledVector(fwd, m[2] * step);
      obj.position.y += m[1] * step;
      q.commit(applyHandle(q.spec, q.sel, obj, start));
    };
    window.addEventListener("keydown", onKey);
    return () => {
      window.removeEventListener("keydown", onKey);
      for (const t of ["keydown", "keyup", "pointermove", "pointerdown"] as const) window.removeEventListener(t, seeAlt as EventListener, true);
      cancelAnimationFrame(raf);
      ro.disconnect();
      tc.detach();
      tc.disconnect();   // not dispose(): in three r169 it still calls Object3D.traverse and throws
      scene.remove(tc.getHelper());
      orbit.dispose();
      dispose(s.edges);
      renderer.dispose();
      el.removeChild(renderer.domElement);
    };
  }, []);
  const frameRef = useRef(frame);

  // The camera's picture, as a texture under the gizmo.
  useEffect(() => {
    const s = st.current;
    if (!s) return;
    const mat = s.paint.material;
    if (!p.backdrop) {
      mat.map?.dispose();
      mat.map = null;
      return;
    }
    let live = true;
    new THREE.TextureLoader().load(p.backdrop, (t) => {
      if (!live) return t.dispose();
      t.colorSpace = THREE.SRGBColorSpace;
      mat.map?.dispose();
      mat.map = t;
      mat.needsUpdate = true;
    });
    return () => { live = false; };
  }, [p.backdrop]);

  // Frame the room once, when it first arrives. That framing is the view cube's home (D-190).
  const framed = useRef(false);
  const home = useRef<CubeRig["home"]>(null);
  const cubeRig = useCallback((): CubeRig | null => (st.current ? { cam: st.current.persp, orbit: st.current.orbit, home: home.current } : null), []);
  useEffect(() => {
    const s = st.current;
    if (!s || framed.current) return;
    framed.current = true;
    const xs = p.spec.floor.map((q) => q[0]);
    const zs = p.spec.floor.map((q) => q[1]);
    const cx = (Math.min(...xs) + Math.max(...xs)) / 2;
    const cz = (Math.min(...zs) + Math.max(...zs)) / 2;
    const size = Math.max(Math.max(...xs) - Math.min(...xs), Math.max(...zs) - Math.min(...zs));
    s.orbit.target.set(cx, 0.5, cz);
    s.persp.position.set(cx + size * 0.6, size * 1.1, cz + size * 1.0);
    s.persp.lookAt(cx, 0.5, cz);
    home.current = { pos: s.persp.position.clone(), target: s.orbit.target.clone() };
    s.top.position.set(cx, 50, cz);
    s.top.userData.half = size * 0.65;
    s.orbit.update();
  }, [p.spec]);

  useEffect(() => {
    if (!p.focusRef) return;
    p.focusRef.current = (at) => {
      const s = st.current;
      if (!s) return;
      const d = new THREE.Vector3(...at).sub(s.orbit.target);
      s.orbit.target.add(d);
      s.persp.position.add(d);
      s.top.position.x = at[0];
      s.top.position.z = at[2];
      s.orbit.update();
    };
  }, [p.focusRef]);

  // Drop a mesh onto what is under it (D-266): its model's lowest point on the
  // highest surface below its footprint (the floor, a prop, another mesh).
  useEffect(() => {
    if (!p.dropRef) return;
    p.dropRef.current = (i) => {
      const s = st.current;
      if (!s?.helpers) return null;
      s.scene.updateMatrixWorld(true);
      const isMesh = (o: THREE.Object3D, j?: number) => (o.userData.sel as Sel | undefined)?.k === "mesh" && (j === undefined || (o.userData.sel as { i: number }).i === j);
      const g = s.helpers.children.find((o) => isMesh(o, i));
      const body = g?.children.find((c) => c.userData.model);
      if (!g || !body) return null;
      const box = new THREE.Box3().setFromObject(body, true);
      if (box.isEmpty()) return null;
      // What it can rest on: the room's own surfaces, and the models of the other meshes.
      const under: THREE.Object3D[] = [...s.content.children.filter((c) => c.userData.surfaces)];
      for (const o of s.helpers.children) {
        if (o === g || !isMesh(o)) continue;
        const m = o.children.find((c) => c.userData.model);
        if (m) under.push(m);
      }
      const rc = new THREE.Raycaster();
      const down = new THREE.Vector3(0, -1, 0);
      let rest = 0;   // the floor, if nothing else is under it
      const n = 4;
      for (let a = 0; a <= n; a++) {
        for (let b = 0; b <= n; b++) {   // a grid of rays over its footprint, from its top down
          const x = THREE.MathUtils.lerp(box.min.x, box.max.x, 0.05 + 0.9 * (a / n));
          const z = THREE.MathUtils.lerp(box.min.z, box.max.z, 0.05 + 0.9 * (b / n));
          rc.set(new THREE.Vector3(x, box.max.y, z), down);
          const hit = rc.intersectObjects(under, true).find((h) => (h.object as THREE.Mesh).isMesh && h.object.visible);
          if (hit) rest = Math.max(rest, hit.point.y);
        }
      }
      return Math.round((g.position.y + rest - box.min.y) * 1000) / 1000;
    };
  }, [p.dropRef]);

  useEffect(() => {
    if (!p.footRef) return;
    p.footRef.current = (i) => {
      const s = st.current;
      const g = s?.helpers?.children.find((o) => (o.userData.sel as Sel | undefined)?.k === "mesh" && (o.userData.sel as { i: number }).i === i);
      const body = g?.children.find((c) => c.userData.model);
      if (!g || !body || body.children.length === 0) return null;
      // Measured in its own frame: unturned and at its own size, then put back.
      const turn = g.rotation.y, sc = body.scale.clone();
      g.rotation.y = 0;
      body.scale.set(1, 1, 1);
      g.updateMatrixWorld(true);
      const box = new THREE.Box3().setFromObject(body, true);
      const shape = box.isEmpty() ? "box" : guessShape(body, box);
      g.rotation.y = turn;
      body.scale.copy(sc);
      g.updateMatrixWorld(true);
      if (box.isEmpty()) return null;
      const r = (v: number) => Math.round(v * 1000) / 1000;
      return { foot: [r(box.max.x - box.min.x), r(box.max.z - box.min.z)], rise: [r(box.min.y - g.position.y), r(box.max.y - g.position.y)], shape };
    };
  }, [p.footRef]);

  // Rebuild the scene from the spec.
  useEffect(() => {
    const s = st.current!;
    for (const g of [s.content, s.lights, s.edges]) {
      for (const c of [...g.children]) {
        g.remove(c);
        dispose(c);
      }
    }
    const room = buildRoom(p.spec, { shading: p.shading, ceiling: p.view === "cam", onLoad: () => bump((n) => n + 1) });
    if (p.view === "cam" && p.spec.id === "lt_subway") {
      const c = p.spec.cameras[p.camIndex] ?? p.spec.cameras[0];
      s.cam.fov = c.fov ?? 50;
      s.cam.position.set(...c.pos);
      s.cam.lookAt(...c.look);
      s.cam.updateMatrixWorld();
      subwayDepth(p.spec, c, room, s.cam);
    }
    room.userData.surfaces = true;   // what emitters are placed on (D-202)
    s.content.add(room);
    // Hidden props (D-064): not drawn and not clickable, unless selected. Lights still light the room.
    for (const c of room.children) {
      const sel = c.userData.sel as Sel | undefined;
      if (sel && !p.show.props && !(p.sel?.k === "prop" && "i" in p.sel && "i" in sel && p.sel.i === sel.i)) c.visible = false;
    }
    const roomPicks = room.children.filter((c) => c.userData.sel && c.visible);
    const helpers = buildHelpers(p.spec, p.sel, p.show, () => bump((n) => n + 1), roomPicks);
    if (p.view !== "cam") s.content.add(helpers.group);
    else {
      // Through a camera (D-092): the game's live items and the selected thing
      // show, to line them up with the painting; zones and markers stay hidden.
      for (const c of [...helpers.group.children]) {
        const cs = c.userData.sel as Sel | undefined;
        if (cs && cs.k !== "camera" && (cs.k === "item" || cs.k === "mesh" || cs.k === "emitter" || sameThing(cs, p.sel))) s.content.add(c);
      }
    }
    s.helpers = helpers.group;
    const selCam = p.sel?.k === "camera" ? p.sel.i : -1;
    s.pipZone = selCam >= 0 && p.spec.cameras[selCam]?.zone ? zoneOverlay(p.spec.cameras[selCam].zone) : null;
    if (s.pipZone) {
      s.pipZone.visible = false;   // only in the camera's preview
      s.content.add(s.pipZone);
    }
    s.pipSrc = (helpers.picks.find((o) => { const c = o.userData.sel as { k?: string; i?: number; part?: string } | undefined; return c?.k === "camera" && c.i === selCam && c.part === "pos"; })?.userData.cam as THREE.PerspectiveCamera | undefined) ?? null;
    s.content.add(helpers.figures);   // her figure frames shots in the camera view too
    const inScene = (o: THREE.Object3D | null): boolean => !!o && (o === s.scene || inScene(o.parent));
    s.picks = helpers.picks.filter((o) => p.view !== "cam" || inScene(o));
    if (p.shading === "lit") s.lights.add(buildLights(p.spec, true));
    s.lights.add(new THREE.AmbientLight(0xffffff, p.shading === "lit" ? 0.04 : 0));
    s.clay.visible = p.shading !== "lit";
    s.renderer.toneMapping = p.shading === "lit" ? THREE.AgXToneMapping : THREE.NoToneMapping;
    // The gizmo on the selection's handle.
    s.tc.detach();
    const h = helpers.handle;
    if (h && !(p.view === "cam" && p.sel?.k === "camera")) {   // not the camera you look through
      if (!h.parent || !inScene(h)) s.content.add(h);
      s.tc.camera = p.view === "top" ? s.top : p.view === "cam" ? s.cam : s.persp;
      const rotatable = p.sel && ["prop", "glass", "enemy", "item", "mesh", "spawn"].includes(p.sel.k) && !(p.sel.k === "prop" && !p.spec.props?.[p.sel.i]?.parts && isRound(p.spec.props?.[p.sel.i]?.shape));
      const scalable = p.sel && (p.sel.k === "prop" || p.sel.k === "glass" || p.sel.k === "mesh");
      const mode = p.gizmo === "rotate" && rotatable ? "rotate" : p.gizmo === "scale" && scalable ? "scale" : "translate";
      s.tc.setMode(mode);
      // A camera aimed at its zone (D-069): its look-at dot only goes up and down.
      const aimed = p.sel?.k === "camera" && p.sel.part === "look" && !!p.spec.cameras[p.sel.i]?.aim_zone;
      s.tc.showX = mode !== "rotate" && !aimed;
      s.tc.showZ = mode !== "rotate" && !aimed;
      const flatOnly = p.sel && (polyOf(p.spec, p.sel) !== null || p.sel.k === "spawn" || p.sel.k === "enemy");
      s.tc.showY = mode === "rotate" || !flatOnly;
      s.tc.setTranslationSnap(p.snap ? 0.05 : null);
      s.tc.setRotationSnap(p.snap ? 15 * DEG : null);
      s.tc.setScaleSnap(p.snap ? 0.05 : null);
      s.tc.attach(h);
    }
    // Independent pass above the painting, before the gizmo. Share the source
    // transform so edges follow dragging without modifying cached GLB objects.
    const step=p.modelling?p.spec.architecture?.steps[p.stepIndex]:undefined;
    const body=step?.cut??step?.join??step?.id;
    const selected=[p.sel,...p.extra].filter(Boolean);
    if(body||selected.length)s.content.traverseVisible(o=>{
      if(!(o instanceof THREE.Mesh)||!o.geometry.attributes.position)return;
      const owner=selOf(o);
      const sketch=body&&o.userData.body===body;
      if(!sketch&&(!owner||!selected.some(v=>sameItem(owner,v))))return;
      if(owner?.k==="floor"||owner?.k==="camera")return;
      const edges=new THREE.EdgesGeometry(o.geometry,22);
      if(!edges.attributes.position.count){edges.dispose();return}
      const geometry=new LineSegmentsGeometry().fromEdgesGeometry(edges);
      edges.dispose();
      const mat=new LineMaterial({color:sketch||sameItem(owner,p.sel)?0x22e6ff:0xffc15c,
        linewidth:2.25,depthWrite:false,toneMapped:false});
      mat.onBeforeCompile=shader=>{
        shader.vertexShader=shader.vertexShader.replace("gl_Position = clip;", "gl_Position = clip; gl_Position.z -= 0.00006 * clip.w;");
      };
      const line=new LineSegments2(geometry,mat);
      line.matrixAutoUpdate=false;
      line.matrixWorldAutoUpdate=false;
      line.matrixWorld=o.matrixWorld;
      s.edges.add(line);
    });
    // The camera view looks through the chosen camera.
    const c = p.spec.cameras[p.camIndex] ?? p.spec.cameras[0];
    // Through a camera, gradient shading previews as the export will render it (D-072).
    s.scene.fog = null;
    if (p.gradient && p.view === "cam") {
      const rig = gradientRig(p.spec, c.pos, p.shading);
      s.scene.fog = rig.fog;
      if (rig.lamp) s.lights.add(rig.lamp);
    }
    s.cam.fov = c.fov ?? 50;
    s.cam.position.set(...c.pos);
    s.cam.lookAt(...c.look);
    s.cam.updateProjectionMatrix();
    s.orbit.enabled = p.view !== "cam";
    s.orbit.enableRotate = p.view === "persp";
    s.orbit.object = p.view === "top" ? s.top : s.persp;
  });

  return (
    <div className="relative w-full h-full overflow-hidden">
      <div ref={host} className="absolute inset-0" />
      {p.modelling && p.view!=="cam" && <FaceSketch key={p.spec.id+p.view} spec={p.spec} commit={p.commit} rig={()=>{
        const s=st.current,root=s?.content.children.find(c=>c.userData.surfaces);
        return s&&root?{camera:p.view==="top"?s.top:s.persp,root}:null;
      }}/> }
      {p.view === "persp" && <ViewCube rig={cubeRig} />}
      {p.view === "persp" && p.sel?.k === "camera" && p.spec.cameras[p.sel.i] && (
        <div className="absolute pointer-events-none border border-sky-400/80 rounded-sm shadow-lg" aria-label="Camera view"
          style={{ right: PIP_MARGIN - 1, bottom: PIP_MARGIN - 1, width: pipSize(host.current?.clientWidth ?? 1200)[0] + 2, height: pipSize(host.current?.clientWidth ?? 1200)[1] + 2 }}>
          <span className="absolute left-1.5 top-1 text-[10px] text-sky-200 bg-black/60 px-1 rounded-sm">camera {p.spec.cameras[p.sel.i].id}</span>
        </div>
      )}
    </div>
  );
}

/** A guess at a model's body (D-341) from its points, as they stand in the
 *  world just now: seen from above and from two sides, an outline that is a
 *  circle makes it a cylinder (upright, or lying along x or z); a circle all
 *  three ways, a ball; anything else a box. */
function guessShape(body: THREE.Object3D, box: THREE.Box3): MeshShape {
  const pts: THREE.Vector3[] = [];
  body.traverse((o) => {
    const pos = (o as THREE.Mesh).isMesh ? ((o as THREE.Mesh).geometry?.attributes.position as THREE.BufferAttribute | undefined) : undefined;
    if (!pos) return;
    const every = Math.max(1, Math.floor(pos.count / 2000));
    for (let k = 0; k < pos.count; k += every) pts.push(new THREE.Vector3().fromBufferAttribute(pos, k).applyMatrix4(o.matrixWorld));
  });
  if (pts.length < 12) return "box";
  const size = box.getSize(new THREE.Vector3());
  // Whether the outline over axes a and b is a circle: as wide as it is long, filling its box as a circle does, with no long straight side.
  const circle = (a: "x" | "y" | "z", b: "x" | "y" | "z") => {
    if (Math.abs(size[a] - size[b]) > 0.15 * Math.max(size[a], size[b])) return false;
    const p = pts.map((v) => [v[a], v[b]] as [number, number]).sort((m, n) => m[0] - n[0] || m[1] - n[1]);
    const cross = (o: number[], m: number[], n: number[]) => (m[0] - o[0]) * (n[1] - o[1]) - (m[1] - o[1]) * (n[0] - o[0]);
    const hull: [number, number][] = [];
    for (const q of p) { while (hull.length >= 2 && cross(hull[hull.length - 2], hull[hull.length - 1], q) <= 0) hull.pop(); hull.push(q); }
    const low = hull.length + 1;
    for (const q of [...p].reverse()) { while (hull.length >= low && cross(hull[hull.length - 2], hull[hull.length - 1], q) <= 0) hull.pop(); hull.push(q); }
    hull.pop();
    let area = 0, around = 0, longest = 0;
    for (let k = 0; k < hull.length; k++) {
      const m = hull[k], n = hull[(k + 1) % hull.length];
      area += m[0] * n[1] - n[0] * m[1];
      const d = Math.hypot(n[0] - m[0], n[1] - m[1]);
      around += d;
      longest = Math.max(longest, d);
    }
    const fill = Math.abs(area) / 2 / (size[a] * size[b]);
    return fill > 0.7 && fill < 0.84 && longest < 0.12 * around;
  };
  const top = circle("x", "z"), alongX = circle("y", "z"), alongZ = circle("x", "y");
  if (top && alongX && alongZ) return "ball";
  return top || alongX || alongZ ? "cylinder" : "box";
}
