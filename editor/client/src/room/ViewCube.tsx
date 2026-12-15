// The view cube (D-190): a small cube in the 3D view's corner that turns with
// the view. Click a face, edge or corner to look at the room from that side;
// drag it to orbit; the house goes back to the first framing. Its own little
// renderer, so the room's render loop doesn't change.
import { useEffect, useRef, useState } from "react";
import * as THREE from "three";
import type { OrbitControls } from "three/examples/jsm/controls/OrbitControls.js";
import { Home } from "lucide-react";

export interface CubeRig {
  cam: THREE.PerspectiveCamera;
  orbit: OrbitControls;
  /** The first framing: where the house button goes. */
  home: { pos: THREE.Vector3; target: THREE.Vector3 } | null;
}

const SIZE = 110;          // CSS px
const EDGE = 0.17;         // how far in from a side a click counts as its edge or corner
const LABELS: [string, THREE.Vector3][] = [   // three.js box face order: +x, -x, +y, -y, +z, -z
  ["RIGHT", new THREE.Vector3(1, 0, 0)], ["LEFT", new THREE.Vector3(-1, 0, 0)],
  ["TOP", new THREE.Vector3(0, 1, 0)], ["BOTTOM", new THREE.Vector3(0, -1, 0)],
  ["FRONT", new THREE.Vector3(0, 0, 1)], ["BACK", new THREE.Vector3(0, 0, -1)],
];

function faceTexture(text: string): THREE.CanvasTexture {
  const c = document.createElement("canvas");
  c.width = c.height = 128;
  const g = c.getContext("2d")!;
  g.fillStyle = "#3f3f46";
  g.fillRect(0, 0, 128, 128);
  g.strokeStyle = "#71717a";
  g.lineWidth = 4;
  g.strokeRect(2, 2, 124, 124);
  g.fillStyle = "#e4e4e7";
  g.font = "bold 24px ui-sans-serif, system-ui, sans-serif";
  g.textAlign = "center";
  g.textBaseline = "middle";
  g.fillText(text, 64, 66);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 4;
  return t;
}

function letter(text: string, color: string): THREE.Sprite {
  const c = document.createElement("canvas");
  c.width = c.height = 64;
  const g = c.getContext("2d")!;
  g.fillStyle = color;
  g.font = "bold 44px ui-sans-serif, system-ui, sans-serif";
  g.textAlign = "center";
  g.textBaseline = "middle";
  g.fillText(text, 32, 34);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: t, depthTest: false }));
  s.scale.setScalar(0.38);
  s.renderOrder = 3;
  return s;
}

/** The side a point on the cube's surface (in -0.5…0.5) stands for: a face, edge or corner direction. */
function regionOf(p: THREE.Vector3): THREE.Vector3 {
  const r = (v: number) => (v > 0.5 - EDGE ? 1 : v < -0.5 + EDGE ? -1 : 0);
  return new THREE.Vector3(r(p.x), r(p.y), r(p.z));
}

export default function ViewCube({ rig }: { rig: () => CubeRig | null }) {
  const host = useRef<HTMLDivElement>(null);
  const [hover, setHover] = useState(false);

  useEffect(() => {
    const el = host.current!;
    const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
    renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
    renderer.setSize(SIZE, SIZE);
    el.appendChild(renderer.domElement);
    renderer.domElement.style.cursor = "pointer";
    const scene = new THREE.Scene();
    const cam = new THREE.PerspectiveCamera(30, 1, 0.1, 20);
    const cube = new THREE.Mesh(new THREE.BoxGeometry(1, 1, 1), LABELS.map(([t]) => new THREE.MeshBasicMaterial({ map: faceTexture(t) })));
    scene.add(cube);
    // Axes from the middle, out past the faces: x red, y green, z blue, as the move gizmo.
    for (const [axis, color, css] of [["X", 0xf43f5e, "#f43f5e"], ["Y", 0x84cc16, "#84cc16"], ["Z", 0x0ea5e9, "#0ea5e9"]] as const) {
      const d = new THREE.Vector3(axis === "X" ? 1 : 0, axis === "Y" ? 1 : 0, axis === "Z" ? 1 : 0);
      const line = new THREE.Line(new THREE.BufferGeometry().setFromPoints([d.clone().multiplyScalar(0.5), d.clone().multiplyScalar(0.85)]),
        new THREE.LineBasicMaterial({ color }));
      const tag = letter(axis, css);
      tag.position.copy(d.clone().multiplyScalar(1.02));
      scene.add(line, tag);
    }
    // The side under the pointer, lit.
    const lit = new THREE.Mesh(new THREE.BoxGeometry(1, 1, 1), new THREE.MeshBasicMaterial({ color: 0x22d3ee, transparent: true, opacity: 0.55, depthTest: false }));
    lit.renderOrder = 2;
    lit.visible = false;
    scene.add(lit);

    const ray = new THREE.Raycaster();
    const regionAt = (e: PointerEvent): THREE.Vector3 | null => {
      const r = renderer.domElement.getBoundingClientRect();
      ray.setFromCamera(new THREE.Vector2(((e.clientX - r.left) / r.width) * 2 - 1, -((e.clientY - r.top) / r.height) * 2 + 1), cam);
      const hit = ray.intersectObject(cube)[0];
      return hit ? regionOf(hit.point) : null;
    };
    const showRegion = (d: THREE.Vector3 | null) => {
      lit.visible = !!d;
      if (!d) return;
      // Each axis: the thin strip at that side if the region leans that way, else the face's middle.
      const size = [d.x, d.y, d.z].map((v) => (v ? EDGE : 1 - 2 * EDGE));
      lit.scale.set(size[0] + 0.02 * Math.abs(d.x), size[1] + 0.02 * Math.abs(d.y), size[2] + 0.02 * Math.abs(d.z));
      lit.position.set(d.x * (0.5 - EDGE / 2 + 0.01), d.y * (0.5 - EDGE / 2 + 0.01), d.z * (0.5 - EDGE / 2 + 0.01));
    };

    // Turning the view: to a direction, eased.
    let anim: { from: THREE.Spherical; to: THREE.Spherical; fromTarget: THREE.Vector3; toTarget: THREE.Vector3; t0: number } | null = null;
    const turnTo = (dir: THREE.Vector3, target?: THREE.Vector3, radius?: number) => {
      const r = rig();
      if (!r) return;
      const from = new THREE.Spherical().setFromVector3(r.cam.position.clone().sub(r.orbit.target));
      const d = dir.clone().normalize();
      if (Math.abs(d.y) > 0.999) d.z += 0.002;   // straight up or down: a hair off, or "up" is lost
      const to = new THREE.Spherical().setFromVector3(d.normalize().multiplyScalar(radius ?? from.radius));
      // The short way round.
      while (to.theta - from.theta > Math.PI) to.theta -= 2 * Math.PI;
      while (to.theta - from.theta < -Math.PI) to.theta += 2 * Math.PI;
      anim = { from, to, fromTarget: r.orbit.target.clone(), toTarget: (target ?? r.orbit.target).clone(), t0: performance.now() };
    };
    const place = (sph: THREE.Spherical, target: THREE.Vector3) => {
      const r = rig();
      if (!r) return;
      r.orbit.target.copy(target);
      r.cam.position.copy(target).add(new THREE.Vector3().setFromSpherical(sph));
      r.cam.lookAt(target);
      r.orbit.update();
    };
    (el as HTMLDivElement & { goHome?: () => void }).goHome = () => {
      const r = rig();
      if (!r?.home) return;
      const off = r.home.pos.clone().sub(r.home.target);
      turnTo(off, r.home.target, off.length());
    };

    // Press: a click picks a side; a drag orbits.
    let down: { x: number; y: number; moved: boolean } | null = null;
    const onMove = (e: PointerEvent) => {
      if (!down) {
        showRegion(regionAt(e));
        return;
      }
      const dx = e.clientX - down.x, dy = e.clientY - down.y;
      if (!down.moved && Math.hypot(dx, dy) < 3) return;
      down.moved = true;
      down.x = e.clientX;
      down.y = e.clientY;
      anim = null;
      showRegion(null);
      const r = rig();
      if (!r) return;
      const sph = new THREE.Spherical().setFromVector3(r.cam.position.clone().sub(r.orbit.target));
      sph.theta -= dx * 0.012;
      sph.phi = Math.min(Math.PI - 0.01, Math.max(0.01, sph.phi - dy * 0.012));
      place(sph, r.orbit.target.clone());
    };
    const onDown = (e: PointerEvent) => {
      if (e.button !== 0) return;
      e.preventDefault();
      renderer.domElement.setPointerCapture(e.pointerId);
      down = { x: e.clientX, y: e.clientY, moved: false };
    };
    const onUp = (e: PointerEvent) => {
      if (!down) return;
      const click = !down.moved;
      down = null;
      if (renderer.domElement.hasPointerCapture(e.pointerId)) renderer.domElement.releasePointerCapture(e.pointerId);
      if (!click) return;
      const d = regionAt(e);
      if (d && d.lengthSq() > 0) turnTo(d);
      showRegion(regionAt(e));
    };
    const onLeave = () => { if (!down) showRegion(null); };
    renderer.domElement.addEventListener("pointermove", onMove);
    renderer.domElement.addEventListener("pointerdown", onDown);
    renderer.domElement.addEventListener("pointerup", onUp);
    renderer.domElement.addEventListener("pointerleave", onLeave);

    let raf = 0;
    const loop = () => {
      raf = requestAnimationFrame(loop);
      const r = rig();
      if (!r) return;
      if (anim) {
        const k = Math.min(1, (performance.now() - anim.t0) / 350);
        const e = k * k * (3 - 2 * k);
        const sph = new THREE.Spherical(
          anim.from.radius + (anim.to.radius - anim.from.radius) * e,
          anim.from.phi + (anim.to.phi - anim.from.phi) * e,
          anim.from.theta + (anim.to.theta - anim.from.theta) * e,
        );
        place(sph, anim.fromTarget.clone().lerp(anim.toTarget, e));
        if (k >= 1) anim = null;
      }
      // The cube seen as the room is: the view's turn, from a fixed distance.
      const back = new THREE.Vector3(0, 0, 1).applyQuaternion(r.cam.quaternion);
      cam.position.copy(back.multiplyScalar(3.7));
      cam.quaternion.copy(r.cam.quaternion);
      renderer.render(scene, cam);
      // The view's turn, for the tests: azimuth and elevation in degrees.
      const sph = new THREE.Spherical().setFromVector3(r.cam.position.clone().sub(r.orbit.target));
      const turn = `${Math.round(THREE.MathUtils.radToDeg(sph.theta))},${Math.round(90 - THREE.MathUtils.radToDeg(sph.phi))}`;
      if (el.dataset.turn !== turn) el.dataset.turn = turn;
    };
    loop();
    return () => {
      cancelAnimationFrame(raf);
      renderer.dispose();
      el.removeChild(renderer.domElement);
    };
  }, [rig]);

  return (
    <div className="absolute left-2 bottom-2 select-none" style={{ width: SIZE, height: SIZE + 4 }}
      onPointerEnter={() => setHover(true)} onPointerLeave={() => setHover(false)}>
      <div ref={host} aria-label="View cube" title="Click a side to look from there; drag to orbit" style={{ width: SIZE, height: SIZE }} />
      <button aria-label="Home view" title="Back to the first view of the room"
        className={`absolute left-0 top-0 w-6 h-6 inline-flex items-center justify-center rounded text-zinc-300 hover:bg-zinc-800 hover:text-white ${hover ? "opacity-100" : "opacity-60"}`}
        onClick={() => (host.current as (HTMLDivElement & { goHome?: () => void }) | null)?.goHome?.()}>
        <Home size={15} />
      </button>
    </div>
  );
}
