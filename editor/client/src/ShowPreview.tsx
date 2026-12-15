// A model as the game shows it in one of its windows (D-196): the pickup,
// examine and read window ("dialog", pickup_window.gd) or the inventory's
// icon ("inventory", terminal_screen.gd _set_model). The same fit, the same
// camera, and the Library's own framing on top. Drag to turn it for a look
// (only the look: nothing is saved); Spin turns it as the game does.
import { useEffect, useRef, useState } from "react";
import * as THREE from "three";
import { model } from "./room/scene";
import type { ShowSet } from "../../shared/library.ts";

const W = 260, H = 170;

/** The Library's framing over the fitted model: tilt about x, turn about y, roll about z (Godot's YXZ order), zoomed. */
export function showMatrix(s: ShowSet | undefined): THREE.Matrix4 {
  const d = THREE.MathUtils.degToRad;
  const e = new THREE.Euler(d(s?.tilt ?? 0), d(s?.turn ?? 0), d(s?.roll ?? 0), "YXZ");
  return new THREE.Matrix4().makeRotationFromEuler(e).scale(new THREE.Vector3().setScalar(s?.zoom ?? 1));
}

/** The model fitted as the game fits it: its matrix in the turning pivot, and the pivot's starting turn. */
function fit(m: THREE.Object3D, where: "dialog" | "inventory", s: ShowSet | undefined): { matrix: THREE.Matrix4; yaw: number } {
  m.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(m);
  const size = box.getSize(new THREE.Vector3()), c = box.getCenter(new THREE.Vector3());
  const flat = s?.flat ?? "auto";
  let k: number, yaw: number, up = new THREE.Matrix4();
  let stand = false;
  if (where === "dialog") {
    k = 1.0 / Math.max(size.x, size.y, size.z, 0.001);   // VIEW / longest
    yaw = size.z > size.x ? Math.PI / 2 : 0;
    stand = flat === "stand" || (flat === "auto" && size.y < 0.5 * Math.min(size.x, size.z));
    if (stand) {
      up = new THREE.Matrix4().makeRotationX(Math.PI / 2).multiply(new THREE.Matrix4().makeRotationY(yaw));
      yaw = 0;
    }
  } else {
    k = 0.8 / Math.max(size.length(), 0.001);   // FIT / corner to corner
    yaw = 0.6;
    stand = flat === "stand";
    if (stand) up = new THREE.Matrix4().makeRotationX(Math.PI / 2);
  }
  // Transform3D(up * k, -(up * centre) * k), then the Library's framing over it.
  const centre = c.clone().applyMatrix4(up).multiplyScalar(-k);
  const fitted = up.clone().scale(new THREE.Vector3().setScalar(k)).setPosition(centre);
  return { matrix: showMatrix(s).multiply(fitted), yaw };
}

export default function ShowPreview({ path, where, show, label }: { path: string; where: "dialog" | "inventory"; show: ShowSet | undefined; label: string }) {
  const host = useRef<HTMLDivElement>(null);
  const showRef = useRef(show);
  showRef.current = show;
  const [spin, setSpin] = useState(false);
  const spinRef = useRef(spin);
  spinRef.current = spin;
  const look = useRef({ yaw: 0, pitch: 0, t: 0 });   // the drag's own turn and the spin, on top

  useEffect(() => {
    const el = host.current!;
    const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
    renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
    renderer.setSize(W, H);
    renderer.toneMapping = THREE.AgXToneMapping;
    el.appendChild(renderer.domElement);
    const scene = new THREE.Scene();
    // The game's cameras: the window's (fov 40 from 1.6 m) and the icon's (fov 30 from 1.75 m, tipped 0.65 rad).
    const cam = new THREE.PerspectiveCamera(where === "dialog" ? 40 : 30, W / H, 0.05, 20);
    cam.position.set(0, 0, where === "dialog" ? 1.6 : 1.75);
    scene.add(new THREE.HemisphereLight(0xdde8ff, 0x202028, where === "dialog" ? 1.4 : 1.0));
    for (const [x, y, z, e] of [[-1, 1.5, 2, 2.2], [1.5, 0.5, -1, 1.0]]) {
      const l = new THREE.DirectionalLight(0xffffff, e);
      l.position.set(x, y, z);
      scene.add(l);
    }
    const tilt = new THREE.Group();
    if (where === "inventory") tilt.rotation.x = 0.65;
    const pivot = new THREE.Group();
    tilt.add(pivot);
    scene.add(tilt);
    let holder: THREE.Group | null = null;
    let base = { yaw: 0 };
    let shown = "";
    let last = performance.now();
    let raf = 0;
    const loop = () => {
      raf = requestAnimationFrame(loop);
      const now = performance.now();
      const dt = (now - last) / 1000;
      last = now;
      // (Re)fit when the model arrives or the framing changes.
      const key = JSON.stringify(showRef.current ?? {});
      if (!holder || key !== shown) {
        const m = model(path, () => {});
        if (m) {
          if (holder) pivot.remove(holder);
          holder = new THREE.Group();
          const f = fit(m, where, showRef.current);
          holder.matrixAutoUpdate = false;
          holder.matrix.copy(f.matrix);
          if (where === "inventory") {   // the icon is a blueprint drawing (D-155): lines on dark
            m.traverse((o) => {
              if (o instanceof THREE.Mesh) {
                o.material = new THREE.MeshBasicMaterial({ color: 0x06121a });
                const lines = new THREE.LineSegments(new THREE.EdgesGeometry(o.geometry, 25), new THREE.LineBasicMaterial({ color: 0x3ef0ff }));
                o.add(lines);
              }
            });
          }
          holder.add(m);
          pivot.add(holder);
          base = { yaw: f.yaw };
          shown = key;
        }
      }
      if (spinRef.current) look.current.t += dt * (where === "dialog" ? 0.35 : 1.2);
      pivot.rotation.set(look.current.pitch, base.yaw + look.current.t + look.current.yaw, 0, "YXZ");
      renderer.render(scene, cam);
    };
    loop();
    // Drag: a look around, never saved.
    let drag: { x: number; y: number } | null = null;
    const down = (e: PointerEvent) => { drag = { x: e.clientX, y: e.clientY }; renderer.domElement.setPointerCapture(e.pointerId); };
    const move = (e: PointerEvent) => {
      if (!drag) return;
      look.current.yaw += (e.clientX - drag.x) * 0.012;
      look.current.pitch = Math.max(-1.4, Math.min(1.4, look.current.pitch + (e.clientY - drag.y) * 0.012));
      drag = { x: e.clientX, y: e.clientY };
    };
    const up = () => (drag = null);
    renderer.domElement.addEventListener("pointerdown", down);
    renderer.domElement.addEventListener("pointermove", move);
    renderer.domElement.addEventListener("pointerup", up);
    return () => {
      cancelAnimationFrame(raf);
      renderer.dispose();
      el.removeChild(renderer.domElement);
    };
  }, [path, where]);

  return (
    <div className="flex flex-col gap-1">
      <div className="flex items-center gap-2 text-[11px] text-zinc-400">
        <span className="flex-1">{label}</span>
        <button className={`btn !h-5 !py-0 ${spin ? "!bg-cyan-800" : ""}`} aria-pressed={spin} title="Turn it as the game does" onClick={() => setSpin(!spin)}>Spin</button>
        <button className="btn !h-5 !py-0" title="Back to how the window opens on it" onClick={() => { look.current = { yaw: 0, pitch: 0, t: 0 }; setSpin(false); }}>Reset view</button>
      </div>
      <div ref={host} aria-label={`${label} preview`} title="Drag to look around it (only the look: nothing is saved)"
        className={`rounded border border-cyan-900/60 cursor-grab ${where === "dialog" ? "bg-gradient-to-b from-zinc-800 to-zinc-950" : "bg-[#041016]"}`} style={{ width: W, height: H }} />
    </div>
  );
}
