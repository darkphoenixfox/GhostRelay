// A particle preset as the game draws it (D-202), in the Library: an emitter on
// a dark floor, a wall or the ceiling of a little room, a 1.8 m figure for
// scale. Drag to look around it; the preset's changes show at once.
import { useEffect, useRef, useState } from "react";
import * as THREE from "three";
import type { Library } from "../../shared/library.ts";
import { particleEmitter } from "./particles";

const W = 420, H = 300;
const PLACES = { floor: { pos: [0, 0, 0], normal: [0, 1, 0] }, wall: { pos: [0, 1.2, -1.5], normal: [0, 0, 1] }, ceiling: { pos: [0, 2.8, 0], normal: [0, -1, 0] } } as const;
type Place = keyof typeof PLACES;

export default function ParticlePreview({ lib, preset }: { lib: Library; preset: string }) {
  const host = useRef<HTMLDivElement>(null);
  const [place, setPlace] = useState<Place>("floor");
  const [from0, setFrom0] = useState(0);   // "Switch on": built up from nothing, as an event switches it on
  const from0Ref = useRef(false);
  const placeRef = useRef(place);
  placeRef.current = place;
  const libRef = useRef(lib);
  libRef.current = lib;
  const key = JSON.stringify([lib.particles[preset], lib.particles[lib.particles[preset]?.with ?? ""]]);
  const rebuild = useRef<() => void>(() => {});

  useEffect(() => {
    const el = host.current!;
    const renderer = new THREE.WebGLRenderer({ antialias: true });
    renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
    renderer.setSize(W, H);
    el.appendChild(renderer.domElement);
    const scene = new THREE.Scene();
    scene.background = new THREE.Color(0x0b0c10);
    const cam = new THREE.PerspectiveCamera(45, W / H, 0.05, 50);
    const room = new THREE.Group();
    const mat = new THREE.MeshBasicMaterial({ color: 0x1b1d24, side: THREE.DoubleSide });
    const floor = new THREE.Mesh(new THREE.PlaneGeometry(4, 3).rotateX(-Math.PI / 2), mat);
    const wall = new THREE.Mesh(new THREE.PlaneGeometry(4, 3).translate(0, 1.5, -1.5), new THREE.MeshBasicMaterial({ color: 0x15171d }));
    const grid = new THREE.GridHelper(4, 8, 0x2a2d38, 0x22252e);
    grid.position.y = 0.002;
    // Her size, for scale: a plain 1.8 m silhouette.
    const fig = new THREE.Mesh(new THREE.CapsuleGeometry(0.22, 1.36, 4, 12).translate(1.1, 0.9, -0.4), new THREE.MeshBasicMaterial({ color: 0x2c3040 }));
    room.add(floor, wall, grid, fig);
    scene.add(room);
    let fx: THREE.Group | null = null;
    rebuild.current = () => {
      if (fx) {
        scene.remove(fx);
        (fx.userData.dispose as () => void)?.();
      }
      const p = PLACES[placeRef.current];
      fx = particleEmitter(libRef.current, preset, [...p.normal] as [number, number, number], { warm: !from0Ref.current });
      from0Ref.current = false;
      fx.position.set(...(p.pos as unknown as [number, number, number]));
      scene.add(fx);
    };
    rebuild.current();
    const look = { yaw: 0.5, pitch: 0.28, dist: 4.2 };
    let raf = 0, last = performance.now();
    const loop = () => {
      raf = requestAnimationFrame(loop);
      const now = performance.now();
      const dt = (now - last) / 1000;
      last = now;
      (fx?.userData.tick as ((dt: number) => void) | undefined)?.(dt);
      const target = new THREE.Vector3(0, 1.1, 0);
      cam.position.set(Math.sin(look.yaw) * Math.cos(look.pitch), Math.sin(look.pitch), Math.cos(look.yaw) * Math.cos(look.pitch)).multiplyScalar(look.dist).add(target);
      cam.lookAt(target);
      renderer.render(scene, cam);
    };
    loop();
    let drag: { x: number; y: number } | null = null;
    const c = renderer.domElement;
    c.addEventListener("pointerdown", (e) => { drag = { x: e.clientX, y: e.clientY }; c.setPointerCapture(e.pointerId); });
    c.addEventListener("pointermove", (e) => {
      if (!drag) return;
      look.yaw -= (e.clientX - drag.x) * 0.01;
      look.pitch = Math.max(-0.2, Math.min(1.3, look.pitch + (e.clientY - drag.y) * 0.01));
      drag = { x: e.clientX, y: e.clientY };
    });
    c.addEventListener("pointerup", () => (drag = null));
    c.addEventListener("wheel", (e) => { e.preventDefault(); look.dist = Math.max(1.5, Math.min(10, look.dist * (e.deltaY > 0 ? 1.1 : 0.9))); }, { passive: false });
    return () => {
      cancelAnimationFrame(raf);
      (fx?.userData.dispose as () => void)?.();
      renderer.dispose();
      el.removeChild(c);
    };
  }, [preset]);
  useEffect(() => rebuild.current(), [key, place, from0]);

  return (
    <div className="flex flex-col gap-1">
      <div className="flex items-center gap-1 text-[11px] text-zinc-400">
        <span className="flex-1">As the game draws it · drag to look around, wheel to zoom</span>
        <button className="btn !h-5 !py-0" title="Starts it from nothing, as an event switching it on does" onClick={() => { from0Ref.current = true; setFrom0((n) => n + 1); }}>Switch on</button>
        {(Object.keys(PLACES) as Place[]).map((p) => (
          <button key={p} className={`btn !h-5 !py-0 ${place === p ? "!bg-cyan-800" : ""}`} aria-pressed={place === p} onClick={() => setPlace(p)}>On the {p}</button>
        ))}
      </div>
      <div ref={host} aria-label="Particle preview" className="rounded border border-zinc-800 cursor-grab" style={{ width: W, height: H }} />
    </div>
  );
}
