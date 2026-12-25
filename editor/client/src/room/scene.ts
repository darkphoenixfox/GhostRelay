// The room in three.js (D-058), in Godot's coordinates (three.js is also
// right-handed, y up). Two builders: the room itself (floor, walls, ceiling,
// props: what the backdrop shows, used by the views and the export) and the
// editing helpers (cameras, zones, spawns, enemies, items, lights, handles).
import { lightEnergy } from "../../../shared/roomArt";
import { bakeArchitecture, type Wall } from "../../../shared/architecture";
import * as THREE from "three";
import { libraryStore } from "../lib";
import { particleEmitter } from "../particles";
import { GLTFLoader } from "three/examples/jsm/loaders/GLTFLoader.js";
import { assetFileUrl, assetUrl } from "../api";
import { clone as cloneSkinned } from "three/examples/jsm/utils/SkeletonUtils.js";
import type { Poly, Prop, RoomSpec, Shape, Vec3 } from "../../../shared/schema.ts";
import { centroid, type Sel } from "./model";

export type Shading = "clay" | "lit" | "flat";
const DEG = Math.PI / 180;

export function linearColor(c: Vec3 | undefined, fallback: Vec3): THREE.Color {
  const v = c ?? fallback;
  return new THREE.Color().setRGB(v[0], v[1], v[2], THREE.LinearSRGBColorSpace);
}

function material(color: THREE.Color, shading: Shading, opts: { emit?: number; rough?: number; side?: THREE.Side } = {}): THREE.Material {
  const side = opts.side ?? THREE.FrontSide;
  if (shading === "flat") return new THREE.MeshBasicMaterial({ color, side });
  if (shading === "clay") return new THREE.MeshLambertMaterial({ color, side, emissive: opts.emit ? color : undefined, emissiveIntensity: Math.min(opts.emit ?? 0, 1.5) });
  return new THREE.MeshStandardMaterial({
    color, side, roughness: opts.rough ?? 0.6, metalness: 0,
    emissive: opts.emit ? color : new THREE.Color(0), emissiveIntensity: opts.emit ?? 0,
  });
}

/** A floor polygon (x, z) as a flat mesh at height y, facing up. */
export function polyMesh(poly: Poly, y: number, mat: THREE.Material): THREE.Mesh {
  const shape = new THREE.Shape(poly.map(([x, z]) => new THREE.Vector2(x, -z)));
  const g = new THREE.ShapeGeometry(shape);
  g.rotateX(-Math.PI / 2);   // (x, y) -> (x, 0, -y): shape y = -z
  const m = new THREE.Mesh(g, mat);
  m.position.y = y;
  return m;
}


/** Wall faces along each floor edge, wound to face into the room: one mesh a
 *  wall, each knowing its edge (userData.edge: a point and the outward normal,
 *  in x, z), so a camera behind it can leave it out (D-313). */
function walls(floor: Poly, height: number, mat: THREE.Material, overrides: Wall[] = []): THREE.Group {
  let area = 0;
  for (let i = 0; i < floor.length; i++) {
    const a = floor[i];
    const b = floor[(i + 1) % floor.length];
    area += a[0] * b[1] - b[0] * a[1];
  }
  const group = new THREE.Group();
  for (let i = 0; i < floor.length; i++) {
    const h = overrides[i]?.height ?? height;
    if (!h) continue;
    const pos: number[] = [];
    const [ax, az] = floor[i];
    const [bx, bz] = floor[(i + 1) % floor.length];
    const p0 = [ax, 0, az], p1 = [bx, 0, bz], p2 = [bx, h, bz], p3 = [ax, h, az];
    // Inward normal of the edge in (x, z); flip the winding to match it.
    const ex = bx - ax, ez = bz - az;
    const nx = area > 0 ? -ez : ez, nz = area > 0 ? ex : -ex;
    const tri = (A: number[], B: number[], C: number[]) => {
      const u = [B[0] - A[0], B[1] - A[1], B[2] - A[2]];
      const v = [C[0] - A[0], C[1] - A[1], C[2] - A[2]];
      const cx = u[1] * v[2] - u[2] * v[1], cz = u[0] * v[1] - u[1] * v[0];
      if (cx * nx + cz * nz >= 0) pos.push(...A, ...B, ...C);
      else pos.push(...A, ...C, ...B);
    };
    tri(p0, p1, p2);
    tri(p0, p2, p3);
    const g = new THREE.BufferGeometry();
    g.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3));
    g.computeVertexNormals();
    const tint = overrides[i]?.color;
    const paint = tint ? mat.clone() : mat;
    if(tint && "color" in paint) (paint.color as THREE.Color).setRGB(...tint);
    const m = new THREE.Mesh(g, paint);
    m.userData.edge = [ax, az, -nx, -nz];
    group.add(m);
  }
  return group;
}

/** Leaves out the walls a camera at `cam` stands behind (on the far side of
 *  their floor edge), as Blender's renders do (D-313); the others show. */
export function cutWalls(root: THREE.Object3D, cam: readonly number[]): void {
  root.traverse((n) => {
    const e = n.userData.edge as number[] | undefined;
    if (e) n.visible = (cam[0] - e[0]) * e[2] + (cam[2] - e[1]) * e[3] <= 0;
  });
}

const loader = new GLTFLoader();
const models = new Map<string, THREE.Group | "loading" | "failed">();

/** A state the view shows the selected mesh in ("" = the state it starts in): only for looking, never saved. */
export const previewState: { value: string } = { value: "" };

/** A .glb under assets/, or null while it loads (`onLoad` fires when ready). */
export function model(path: string, onLoad: () => void): THREE.Object3D | null {
  const m = models.get(path);
  if (m instanceof THREE.Group) return m.clone(true);
  if (!m) {
    models.set(path, "loading");
    loader.load(assetUrl(path), (g) => {
      models.set(path, g.scene);
      onLoad();
    }, undefined, () => models.set(path, "failed"));
  }
  return null;
}

// --- the character, for framing (D-067) --------------------------------------

const FIGURE = "assets/models/characters/kunoichi/full.gltf";   // the game's body, 1:1 (body.gd)
const FIGURE_ANIMS = "assets/models/anims/fighter.glb";
let figureSrc: THREE.Object3D | "loading" | "failed" | null = null;

/** The game's character at game scale, in her idle pose, facing +z like in
 *  the game; null until loaded (onLoad redraws). */
export function figure(onLoad: () => void): THREE.Object3D | null {
  if (figureSrc instanceof THREE.Object3D) {
    const f = cloneSkinned(figureSrc);
    f.userData.shared = true;
    return f;
  }
  if (figureSrc === null) {
    figureSrc = "loading";
    loader.load(assetFileUrl(FIGURE), (g) => {
      const body = g.scene;
      body.traverse((o) => {
        if ((o as THREE.Mesh).isMesh) o.castShadow = true;
      });
      // Her idle0 pose (the director's pick), frozen at its first frame (the T-pose if it doesn't fit).
      loader.load(assetUrl(FIGURE_ANIMS), (a) => {
        const clip = a.animations.find((c) => c.name === "idle0");
        if (clip) {
          const mixer = new THREE.AnimationMixer(body);
          mixer.clipAction(clip).play();
          mixer.update(0);
        }
        figureSrc = body;
        onLoad();
      }, undefined, () => {
        figureSrc = body;
        onLoad();
      });
    }, undefined, () => (figureSrc = "failed"));
  }
  return null;
}

/** A prop's mesh, its origin at the middle of its base, turned by its yaw. */
export function propObject(p: Prop, shading: Shading, onLoad: () => void, forExport = false): THREE.Object3D {
  const g = new THREE.Group();
  g.position.set(p.pos[0], p.pos[1], p.pos[2]);
  g.rotation.y = (p.rot ?? 0) * DEG;
  if (p.model) {
    const m = model(p.model, onLoad);
    if (m && !forExport) g.add(m);
    if (!forExport) {   // its blocking box, as a faint outline
      const box = new THREE.LineSegments(new THREE.EdgesGeometry(new THREE.BoxGeometry(...p.size)),
        new THREE.LineBasicMaterial({ color: 0x22d3ee, transparent: true, opacity: 0.4 }));
      box.position.y = p.size[1] / 2;
      g.add(box);
    }
    return g;
  }
  const color = linearColor(p.color, [0.3, 0.3, 0.3]);
  const mat = p.glass && !forExport && shading !== "lit"
    ? new THREE.MeshLambertMaterial({ color, transparent: true, opacity: 0.45 })
    : material(color, shading, { emit: p.emit, rough: p.rough });
  // Its primitives (D-188): itself, or each joined part where it sits in the prop.
  for (const q of p.parts ?? [{ shape: p.shape, pos: [0, 0, 0] as Vec3, size: p.size }]) {
    const mesh = new THREE.Mesh(primGeometry(q.shape, q.size), mat);
    mesh.position.set(q.pos[0], q.pos[1] + q.size[1] / 2, q.pos[2]);
    mesh.rotation.y = ("rot" in q ? q.rot ?? 0 : 0) * DEG;
    mesh.castShadow = mesh.receiveShadow = true;
    mesh.userData.glass = !!p.glass;
    g.add(mesh);
  }
  return g;
}

/** A primitive's geometry, centred on its middle (D-188). Round shapes: w is the diameter. */
export function primGeometry(shape: Shape | undefined, size: Vec3): THREE.BufferGeometry {
  const [w, h, d] = size;
  switch (shape) {
    case "cylinder": return new THREE.CylinderGeometry(w / 2, w / 2, h, 24);
    case "cone": return new THREE.ConeGeometry(w / 2, h, 24);
    case "sphere": return new THREE.SphereGeometry(w / 2, 24, 16).scale(1, w > 1e-6 ? h / w : 1, 1);
    case "wedge": {
      // A ramp: full height at its back (-z), down to nothing at its front (+z).
      const [x, y, z] = [w / 2, h / 2, d / 2];
      const v = [[-x, -y, -z], [x, -y, -z], [x, -y, z], [-x, -y, z], [-x, y, -z], [x, y, -z]];
      const tris = [[0, 2, 1], [0, 3, 2], [0, 1, 5], [0, 5, 4], [3, 4, 5], [3, 5, 2], [0, 4, 3], [1, 2, 5]];
      const pos: number[] = [];
      for (const t of tris) {
        // Wound to face out, whichever way the list runs.
        const [a, b, c] = t.map((k) => new THREE.Vector3(...v[k]));
        const n = new THREE.Vector3().subVectors(b, a).cross(new THREE.Vector3().subVectors(c, a));
        const out = new THREE.Vector3().add(a).add(b).add(c).divideScalar(3).sub(new THREE.Vector3(0, -y / 3, -z / 3));
        for (const q of n.dot(out) < 0 ? [a, c, b] : [a, b, c]) pos.push(q.x, q.y, q.z);
      }
      const geo = new THREE.BufferGeometry();
      geo.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3));
      geo.computeVertexNormals();
      return geo;
    }
    default: return new THREE.BoxGeometry(w, h, d);
  }
}

export interface RoomOptions {
  shading: Shading;
  ceiling: boolean;
  forExport?: boolean;
  onLoad: () => void;
}

/** The room as the backdrop shows it: floor, walls, ceiling, props. */
const skylines = new Map<string, THREE.Texture>();
export function buildRoom(spec: RoomSpec, o: RoomOptions): THREE.Group {
  const root = new THREE.Group();
  const cols = spec.colors ?? {};
  const h = spec.wall_h ?? 3.2;
  const floorMat = material(linearColor(cols.floor, [0.12, 0.12, 0.15]), o.shading, { rough: 0.35, side: THREE.DoubleSide });
  // A plain colour, like the boxes (D-071): tiles in the greybox made the AI painter tile every floor.
  const floor = polyMesh(spec.floor, 0, floorMat);
  floor.receiveShadow = true;
  floor.name = "floor";
  const arch = spec.architecture;
  if (!arch?.steps.some(f=>f.cut==="floor")) root.add(floor);
  if (arch) {
    for (const surface of bakeArchitecture(spec.floor,arch,cols.floor).surfaces) {
      const geo=new THREE.BufferGeometry();
      geo.setAttribute("position",new THREE.Float32BufferAttribute(surface.vertices.flat(),3));
      geo.computeVertexNormals();
      const mesh=new THREE.Mesh(geo,material(new THREE.Color(...surface.color),o.shading,{side:THREE.DoubleSide}));
      mesh.name=surface.id;
      mesh.userData.body=surface.id;
      mesh.castShadow=mesh.receiveShadow=true;
      root.add(mesh);
    }
  }
  const side = o.forExport ? THREE.DoubleSide : THREE.FrontSide;
  const w = walls(spec.floor, h, material(linearColor(cols.wall, [0.18, 0.17, 0.22]), o.shading, { rough: 0.8, side }), arch?.walls);
  w.traverse((n) => (n.receiveShadow = true));
  w.name = "walls";
  root.add(w);
  if (spec.outdoor && !o.forExport && o.shading === "lit") {
    const path = arch?.sky ?? "assets/source/lowtide/sky.png";
    let skyline=skylines.get(path);
    if (!skyline) {
      skyline = new THREE.TextureLoader().load(assetUrl(path), o.onLoad);
      skylines.set(path,skyline);
      skyline.colorSpace = THREE.SRGBColorSpace;
    }
    const sky = new THREE.Mesh(new THREE.SphereGeometry(48, 64, 32),
      new THREE.MeshBasicMaterial({ map: skyline, side: THREE.BackSide, depthWrite: false }));
    sky.scale.x = -1;
    sky.raycast = () => {};
    sky.name = "skyline";
    root.add(sky);
  }
  if (o.ceiling && !spec.outdoor) {
    const c = polyMesh(spec.floor, h, material(linearColor(cols.ceiling, [0.05, 0.05, 0.06]), o.shading, { side: THREE.DoubleSide }));
    c.name = "ceiling";
    root.add(c);
  }
  (spec.props ?? []).forEach((p, i) => {
    const obj = propObject(p, o.shading, o.onLoad, o.forExport);
    obj.userData.sel = { k: "prop", i } satisfies Sel;
    root.add(obj);
  });
  return root;
}

/** The room's lights as three.js point lights (the "lit" view). */
export function buildLights(spec: RoomSpec, shadows: boolean): THREE.Group {
  const g = new THREE.Group();
  const sync = spec.environment?.lights === "sync";
  for (const [i,l] of (spec.lights ?? []).entries()) {
    const range = l.range ?? 8;
    const colour = linearColor(l.color,[1,1,1]);
    if (sync) colour.convertSRGBToLinear();
    const strength = sync
      ? lightEnergy(spec.environment,l.energy) * 2.2 * (0.5 + 0.053 * range) * (i < 4 ? 1 : 0.55)
      : (l.power ?? 300) * LIGHT_SCALE;
    const p = new THREE.PointLight(colour, strength, range, sync ? 0.7 : 2);
    p.position.set(...l.pos);
    p.castShadow = shadows && (!sync || i < 4);
    p.shadow.mapSize.set(1024, 1024);
    p.shadow.bias = -0.002;
    g.add(p);
  }
  return g;
}
export const LIGHT_SCALE = 0.06;   // Blender watts to three.js candela, by eye

// --- helpers ---------------------------------------------------------------

const HELPER = {
  zone: 0x38bdf8, door: 0x22c55e, area: 0xa855f7, patrol: 0xef4444, mesh: 0xfb923c, floorEdge: 0xa1a1aa, spawn: 0xfacc15, enemy: 0xdc2626,
  item: 0xf472b6, light: 0xfde68a, camera: 0x38bdf8, sel: 0xffffff, glass: 0x67e8f9, emitter: 0xf97316,
};

function flat(color: number, opacity = 1): THREE.MeshBasicMaterial {
  return new THREE.MeshBasicMaterial({ color, transparent: opacity < 1, opacity, depthWrite: opacity >= 1, side: THREE.DoubleSide });
}

function outline(poly: Poly, y: number, color: number): THREE.LineLoop {
  const g = new THREE.BufferGeometry().setFromPoints(poly.map(([x, z]) => new THREE.Vector3(x, y, z)));
  return new THREE.LineLoop(g, new THREE.LineBasicMaterial({ color }));
}

/** A camera's floor zone as the editor shows it, the blue fill and its outline,
 *  for the camera's own preview (D-317): nothing to click. */
export function zoneOverlay(poly: Poly): THREE.Group {
  const g = new THREE.Group();
  const m = polyMesh(poly, 0.012, flat(HELPER.zone, 0.15));
  m.renderOrder = 2;
  g.add(m, outline(poly, 0.014, HELPER.zone));
  return g;
}

function zone(poly: Poly, y: number, color: number, sel: Sel, active: boolean, picks: Pick[], out: THREE.Group) {
  const m = polyMesh(poly, y, flat(color, active ? 0.35 : 0.15));
  m.renderOrder = 2;
  m.userData.sel = sel;
  out.add(m);
  out.add(outline(poly, y + 0.002, color));
  picks.push(m);
  if (active) {
    poly.forEach(([x, z], v) => {
      const dot = new THREE.Mesh(new THREE.SphereGeometry(0.07, 12, 8), flat(color));
      dot.position.set(x, y, z);
      dot.userData.sel = { ...(sel as object), v, e: undefined } as Sel;
      out.add(dot);
      picks.push(dot);
      // A side handle at each edge's middle (D-066): drag it to move the whole side in or out.
      const [bx, bz] = poly[(v + 1) % poly.length];
      const len = Math.hypot(bx - x, bz - z);
      if (len < 0.15) return;
      const bar = new THREE.Mesh(new THREE.BoxGeometry(Math.min(0.4, len * 0.4), 0.05, 0.09), flat(color));
      bar.position.set((x + bx) / 2, y, (z + bz) / 2);
      bar.rotation.y = -Math.atan2(bz - z, bx - x);
      bar.userData.sel = { ...(sel as object), e: v, v: undefined } as Sel;
      out.add(bar);
      picks.push(bar);
    });
  }
}

function arrow(color: number, len = 0.6): THREE.Group {
  const g = new THREE.Group();
  const body = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.03, len, 8), flat(color));
  body.rotation.x = Math.PI / 2;
  body.position.set(0, 0.05, len / 2);
  const tip = new THREE.Mesh(new THREE.ConeGeometry(0.1, 0.22, 12), flat(color));
  tip.rotation.x = Math.PI / 2;
  tip.position.set(0, 0.05, len + 0.1);
  g.add(body, tip);
  return g;
}

type Pick = THREE.Object3D;

export interface Helpers {
  group: THREE.Group;
  figures: THREE.Group;   // the character on each spawn, shown in every view, camera views too (D-067)
  picks: Pick[];
  handle: THREE.Object3D | null;   // what the gizmo moves for the selection
}

/** Which kinds of things the views show (D-064). The selected thing is always shown. */
export const SHOW_KINDS = ["props", "cameras", "camZones", "lights", "doors", "spawns", "figure", "enemies", "areas", "items", "meshes", "emitters", "glass"] as const;
export type ShowKind = (typeof SHOW_KINDS)[number];
export type Show = Record<ShowKind, boolean>;
export const SHOW_ALL: Show = Object.fromEntries(SHOW_KINDS.map((k) => [k, true])) as Show;

/** Everything that is edited but not painted: zones, markers, cameras… */
export function buildHelpers(spec: RoomSpec, sel: Sel, show: Show, onLoad: () => void, roomPicks: THREE.Object3D[]): Helpers {
  const group = new THREE.Group();
  const figures = new THREE.Group();
  const picks: Pick[] = [...roomPicks];
  let handle: THREE.Object3D | null = null;
  const is = (k: string, i?: number) => sel !== null && sel.k === k && (i === undefined || ("i" in sel && sel.i === i));
  const vertexHandle = (poly: Poly, y: number) => {
    if (sel && "e" in sel && sel.e !== undefined && sel.e < poly.length) {
      const a = poly[sel.e], b = poly[(sel.e + 1) % poly.length];
      const o = new THREE.Object3D();
      o.position.set((a[0] + b[0]) / 2, y, (a[1] + b[1]) / 2);
      o.userData.edge = true;
      return o;
    }
    if (!sel || !("v" in sel) || sel.v === undefined) {
      const c = centroid(poly);
      const o = new THREE.Object3D();
      o.position.set(c[0], y, c[1]);
      o.userData.centroid = true;
      return o;
    }
    const o = new THREE.Object3D();
    o.position.set(poly[sel.v][0], y, poly[sel.v][1]);
    return o;
  };

  // A selected prop moves by its own mesh, unless it is locked (D-068).
  if (sel && sel.k === "prop" && !spec.props?.[sel.i]?.locked) {
    handle = roomPicks.find((o) => (o.userData.sel as { i?: number }).i === sel.i) ?? null;
  }

  // The floor outline (its points when the floor is selected).
  group.add(outline(spec.floor, 0.004, HELPER.floorEdge));
  if (is("floor")) {
    zone(spec.floor, 0.006, HELPER.sel, { k: "floor" }, true, picks, group);
    handle = vertexHandle(spec.floor, 0.006);
  } else {
    // Each wall has its bar at all times (D-186): drag it to move the wall in or out, no selecting the floor first.
    spec.floor.forEach(([x, z], v) => {
      const [bx, bz] = spec.floor[(v + 1) % spec.floor.length];
      const len = Math.hypot(bx - x, bz - z);
      if (len < 0.3) return;
      const bar = new THREE.Mesh(new THREE.BoxGeometry(Math.min(0.6, len * 0.4), 0.06, 0.12), flat(HELPER.floorEdge));
      bar.position.set((x + bx) / 2, 0.03, (z + bz) / 2);
      bar.rotation.y = -Math.atan2(bz - z, bx - x);
      bar.userData.sel = { k: "floor", e: v } as Sel;
      group.add(bar);
      picks.push(bar);
    });
  }

  spec.cameras.forEach((c, i) => {
    const active = is("camera", i);
    if (show.camZones || active) zone(c.zone, 0.012, HELPER.zone, { k: "camera", i, part: "zone" }, !!(active && sel && "part" in sel && sel.part === "zone"), picks, group);
    if (!show.cameras && !active) return;
    const cam = new THREE.PerspectiveCamera(c.fov ?? 50, 16 / 9, 0.3, 1.2);
    cam.position.set(...c.pos);
    cam.lookAt(...c.look);
    cam.updateMatrixWorld();
    const helper = new THREE.CameraHelper(cam);
    group.add(helper);
    const body = new THREE.Mesh(new THREE.BoxGeometry(0.25, 0.18, 0.3), flat(active ? HELPER.sel : HELPER.camera));
    body.position.set(...c.pos);
    body.quaternion.copy(cam.quaternion);
    body.userData.sel = { k: "camera", i, part: "pos" };
    group.add(body);
    picks.push(body);
    const look = new THREE.Mesh(new THREE.SphereGeometry(0.08, 12, 8), flat(HELPER.camera));
    look.position.set(...c.look);
    look.userData.sel = { k: "camera", i, part: "look" };
    group.add(look);
    picks.push(look);
    const line = new THREE.Line(new THREE.BufferGeometry().setFromPoints([new THREE.Vector3(...c.pos), new THREE.Vector3(...c.look)]),
      new THREE.LineDashedMaterial({ color: HELPER.camera, dashSize: 0.1, gapSize: 0.08 }));
    line.computeLineDistances();
    group.add(line);
    // While its body or look-at dot is dragged, the whole marker follows (D-184).
    const live = () => {
      cam.position.copy(body.position);
      cam.lookAt(look.position);
      cam.updateMatrixWorld();
      helper.update();
      body.quaternion.copy(cam.quaternion);
      line.geometry.setFromPoints([body.position, look.position]);
      line.computeLineDistances();
    };
    body.userData.live = live;
    body.userData.cam = cam;   // its pose, for the small view through it (D-185)
    look.userData.live = live;
    if (active && sel && "part" in sel) {
      // Locked (D-077): only its zone still changes.
      if (sel.part === "pos" && !c.locked) handle = body;
      else if (sel.part === "look" && !c.locked) handle = look;
      else if (sel.part === "zone") handle = vertexHandle(c.zone, 0.012);
    }
  });

  (spec.doors ?? []).forEach((d, i) => {
    if (!show.doors && !is("door", i)) return;
    zone(d.zone, 0.018, HELPER.door, { k: "door", i }, is("door", i), picks, group);
    if (is("door", i)) handle = vertexHandle(d.zone, 0.018);
  });
  (spec.areas ?? []).forEach((a, i) => {
    if (!show.areas && !is("area", i)) return;
    zone(a.poly, 0.024, HELPER.area, { k: "area", i }, is("area", i), picks, group);
    if (is("area", i)) handle = vertexHandle(a.poly, 0.024);
  });

  for (const [key, s] of Object.entries(spec.spawns ?? {})) {
    if (show.figure) {
      const f = figure(onLoad);
      if (f) {
        f.position.set(s[0], 0, s[1]);
        f.rotation.y = s[2] * DEG;
        f.userData.sel = { k: "spawn", key };
        figures.add(f);
        picks.push(f);
      }
    }
    if (!show.spawns && !(sel && sel.k === "spawn" && sel.key === key)) continue;
    const a = arrow(is("spawn") && sel && "key" in sel && sel.key === key ? HELPER.sel : HELPER.spawn);
    a.position.set(s[0], 0, s[1]);
    a.rotation.y = s[2] * DEG;
    const disc = new THREE.Mesh(new THREE.CylinderGeometry(0.28, 0.28, 0.04, 20), flat(HELPER.spawn, 0.5));
    disc.position.y = 0.02;
    a.add(disc);
    a.userData.sel = { k: "spawn", key };
    group.add(a);
    picks.push(a);
    if (sel && sel.k === "spawn" && sel.key === key) handle = a;
  }

  (spec.enemies ?? []).forEach((e, i) => {
    if (!show.enemies && !is("enemy", i)) return;
    const g = new THREE.Group();
    g.position.set(e.pos[0], 0, e.pos[1]);
    g.rotation.y = (e.yaw ?? 0) * DEG;
    const body = new THREE.Mesh(new THREE.CapsuleGeometry(0.28, 1.0, 4, 12), flat(is("enemy", i) ? HELPER.sel : HELPER.enemy, 0.8));
    body.position.y = 0.78;
    g.add(body, arrow(HELPER.enemy, 0.4));
    const c = spec.containment;
    const pair = c && [c, ...c.linked ?? []].find(p => p.enemy === e.id);
    if (pair && e.off) {
      const vessel = spec.props?.find(p => p.vessel && p.name === pair.subject);
      if (vessel) {
        const start = new THREE.Vector3(...vessel.pos);
        start.y += vessel.size[1] + 1.5;
        const delta = g.position.clone().sub(start);
        const length = delta.length();
        if (length > 0.01) group.add(new THREE.ArrowHelper(delta.normalize(), start, length, 0x5eead4, 0.3, 0.14));
      }
    }
    g.userData.sel = { k: "enemy", i };
    group.add(g);
    picks.push(g);
    const onZone = is("enemy", i) && sel !== null && "part" in sel && sel.part === "zone";
    if (e.patrol) {   // where it walks about until it sees her (D-152)
      zone(e.patrol, 0.026, HELPER.patrol, { k: "enemy", i, part: "zone" }, onZone, picks, group);
      if (onZone) handle = vertexHandle(e.patrol, 0.026);
    }
    if (is("enemy", i) && !onZone) handle = g;
  });

  (spec.meshes ?? []).forEach((ms, i) => {
    if (!show.meshes && !is("mesh", i)) return;
    const def = libraryStore.value.meshes[ms.type];
    const g = new THREE.Group();
    g.position.set(...ms.pos);
    g.rotation.y = (ms.yaw ?? 0) * DEG;
    // Its look in the state on show, as the game draws it.
    const states = def?.states ?? [];
    const stId = is("mesh", i) && previewState.value ? previewState.value : (ms.state ?? states[0]?.id);
    const look = states.find((q) => q.id === stId)?.look ?? "same";
    const other = !["same", "dark_glass", "hidden"].includes(look);
    const path = other ? libraryStore.value.meshes[look]?.model : def?.model;
    const m = look === "hidden" || !path ? null : model(path, onLoad);
    if (m) {
      if (look === "dark_glass") {
        m.traverse((o) => {
          if (o instanceof THREE.Mesh && /^glass/i.test(o.name)) o.material = new THREE.MeshStandardMaterial({ color: 0x030508, transparent: true, opacity: 0.97, roughness: 0.1, metalness: 0.3 });
        });
      }
      if (def?.lay) m.rotation.z = Math.PI / 2;
      const body = new THREE.Group();   // its size (D-195)
      body.userData.model = true;   // the model itself, apart from its marker and outline (dropping it, D-266)
      body.scale.set(...(ms.scale ?? [1, 1, 1]));
      body.add(m);
      g.add(body);
    }
    if (def?.block && (ms.dynamic || !states.find((q) => q.id === stId)?.passable)) {   // the floor it blocks
      const side = Math.abs(Math.round(ms.yaw ?? 0)) % 180 === 90;
      const [sx, , sz] = ms.scale ?? [1, 1, 1];
      // The game's block follows quarter turns only, sized with the mesh (D-195): shown as the game has it.
      const ex = side ? def.block[1] * sz : def.block[0] * sx, ez = side ? def.block[0] * sx : def.block[1] * sz;
      const box = new THREE.LineSegments(new THREE.EdgesGeometry(new THREE.BoxGeometry(ex, 0.02, ez)), new THREE.LineBasicMaterial({ color: HELPER.mesh }));
      box.position.y = 0.01;
      box.rotation.y = -(ms.yaw ?? 0) * DEG;
      g.add(box);
    }
    const marker = new THREE.Mesh(new THREE.OctahedronGeometry(0.08), flat(is("mesh", i) ? HELPER.sel : HELPER.mesh, 0.6));
    marker.position.y = m ? 0.15 : 0.4;
    g.add(marker);
    g.userData.sel = { k: "mesh", i };
    group.add(g);
    picks.push(g);
    if (is("mesh", i)) handle = g;
  });

  // Particle emitters (D-202): a disc on the surface and an arrow out along its
  // normal, with the particles themselves, live (switched-off ones faint).
  (spec.emitters ?? []).forEach((em, i) => {
    if (!show.emitters && !is("emitter", i)) return;
    const g = new THREE.Group();
    g.position.set(...em.pos);
    const n = new THREE.Vector3(...em.normal).normalize();
    const turn = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), n);
    const col = is("emitter", i) ? HELPER.sel : HELPER.emitter;
    const r = Math.max(0.06, (libraryStore.value.particles[em.preset]?.area ?? 0.1) * (em.size ?? 1));
    const disc = new THREE.Mesh(new THREE.CircleGeometry(r, 24).rotateX(-Math.PI / 2), flat(col, 0.45));
    disc.position.copy(n.clone().multiplyScalar(0.012));
    disc.quaternion.copy(turn);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(r, 0.012, 6, 32).rotateX(Math.PI / 2), flat(col));
    ring.position.copy(disc.position);
    ring.quaternion.copy(turn);
    const stick = new THREE.Mesh(new THREE.CylinderGeometry(0.012, 0.012, 0.3, 6).translate(0, 0.15, 0), flat(col));
    stick.quaternion.copy(turn);
    const tip = new THREE.Mesh(new THREE.ConeGeometry(0.04, 0.09, 10).translate(0, 0.34, 0), flat(col));
    tip.quaternion.copy(turn);
    g.add(disc, ring, stick, tip);
    if (libraryStore.value.particles[em.preset] && !em.off) g.add(particleEmitter(libraryStore.value, em.preset, em.normal, { rate: em.rate, size: em.size, warm: !em.cold }));
    g.userData.sel = { k: "emitter", i };
    group.add(g);
    picks.push(disc, ring, stick, tip);
    for (const o of [disc, ring, stick, tip]) o.userData.sel = { k: "emitter", i };
    // Dragged over the surfaces (D-202), or moved freely with the gizmo (D-206).
    if (is("emitter", i)) handle = g;
  });

  (spec.items ?? []).forEach((it, i) => {
    if (!show.items && !is("item", i)) return;
    const g = new THREE.Group();
    g.position.set(...it.pos);
    g.rotation.y = (it.yaw ?? 0) * DEG;
    const def = libraryStore.value.items[it.kind];
    const m = def?.model ? model(def.model, onLoad) : null;
    if (m) {
      if (def?.lay) {   // on its side, as the game lays it (D-141)
        m.rotation.z = Math.PI / 2;
        m.position.y = 0.018;
      }
      const placed = new THREE.Group();
      if (it.scale) placed.scale.set(...it.scale);
      placed.add(m);
      g.add(placed);
    }
    const marker = new THREE.Mesh(new THREE.OctahedronGeometry(0.08), flat(is("item", i) ? HELPER.sel : HELPER.item, 0.6));
    marker.position.y = 0.15;
    g.add(marker);
    g.userData.sel = { k: "item", i };
    group.add(g);
    picks.push(g);
    if (is("item", i)) handle = g;
  });

  (spec.lights ?? []).forEach((l, i) => {
    if (!show.lights && !is("light", i)) return;
    const bulb = new THREE.Mesh(new THREE.SphereGeometry(0.12, 16, 10), flat(is("light", i) ? HELPER.sel : HELPER.light));
    bulb.position.set(...l.pos);
    bulb.userData.sel = { k: "light", i };
    group.add(bulb);
    picks.push(bulb);
    if (is("light", i)) {
      if (!l.locked) handle = bulb;   // locked (D-077): stays put
      const ring = new THREE.LineLoop(new THREE.BufferGeometry().setFromPoints(
        Array.from({ length: 48 }, (_, k) => new THREE.Vector3(Math.cos((k / 48) * Math.PI * 2) * (l.range ?? 8), 0, Math.sin((k / 48) * Math.PI * 2) * (l.range ?? 8)))),
      new THREE.LineBasicMaterial({ color: HELPER.light, transparent: true, opacity: 0.4 }));
      ring.position.set(l.pos[0], 0.03, l.pos[2]);
      group.add(ring);
    }
  });

  (spec.glass_areas ?? []).forEach((ga, i) => {
    if (!show.glass && !is("glass", i)) return;
    const g = new THREE.Group();
    g.position.set(...ga.pos);
    g.rotation.y = (ga.rot ?? 0) * DEG;
    const m = new THREE.Mesh(new THREE.BoxGeometry(...ga.size), flat(is("glass", i) ? HELPER.sel : HELPER.glass, 0.25));
    m.position.y = ga.size[1] / 2;
    g.add(m);
    g.userData.sel = { k: "glass", i };
    group.add(g);
    picks.push(g);
    if (is("glass", i)) handle = g;
  });

  return { group, figures, picks, handle };
}

/** The selection a picked object (or one of its parents) stands for. */
export function selOf(o: THREE.Object3D | null): Sel {
  while (o) {
    if (o.userData.sel) return o.userData.sel as Sel;
    o = o.parent;
  }
  return null;
}

export function dispose(o: THREE.Object3D): void {
  if (o.userData.shared) return;   // shares its meshes with a cached model (the figure): keep them
  const m = o as THREE.Mesh;
  m.geometry?.dispose();
  const mats = Array.isArray(m.material) ? m.material : m.material ? [m.material] : [];
  for (const x of mats) x.dispose();
  for (const c of o.children) dispose(c);
}

// --- gradient shading (D-072) ---------------------------------------------------

/** Gradient shading for a camera's greybox: surfaces darken with distance from
 *  the camera (fog towards near-black) and a lamp at the camera falls off, so
 *  every wall and floor shades smoothly from near to far. Helps an AI painter
 *  read depth. Returns what to add to the scene, and the fog to set. */
export function gradientRig(spec: RoomSpec, camPos: Vec3, shading: Shading): { fog: THREE.Fog; lamp: THREE.PointLight | null } {
  const h = spec.wall_h ?? 3.2;
  let far = 0;
  for (const [x, z] of spec.floor) {
    for (const y of [0, h]) far = Math.max(far, Math.hypot(x - camPos[0], y - camPos[1], z - camPos[2]));
  }
  // The farthest corner ends about 60% darker; nothing within 1 m is touched.
  const fog = new THREE.Fog(0x050507, 1.0, Math.max(4, far * 1.6));
  const lamp = shading === "flat" ? null : new THREE.PointLight(0xffffff, shading === "lit" ? 6 : 14, far * 1.5, 1.2);
  lamp?.position.set(...camPos);
  return { fog, lamp };
}
