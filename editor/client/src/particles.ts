// A particle emitter as the game draws it (D-202), for the editor: the
// Library's preview and the room view. It follows the game's CPUParticles3D
// (game/view/emitter_view.gd): particles leave a disc on the surface, out along
// its normal within the spread; rise is gravity, drag a steady slowing (as
// Godot's damping), size goes from start to end and the colour through its
// stops over a particle's life. Drawn as camera-facing sprites in one
// instanced mesh, each one of the sheet's four variants. A preset with a burst
// (sparks, D-205) throws out a group at once, a random gap apart.
import * as THREE from "three";
import { assetUrl } from "./api";
import type { Library, ParticleDef } from "../../shared/library.ts";

const textures = new Map<string, THREE.Texture>();
function sprite(name: string): THREE.Texture {
  let t = textures.get(name);
  if (!t) {
    t = new THREE.TextureLoader().load(assetUrl(`assets/textures/fx/${name}.png`));
    t.colorSpace = THREE.NoColorSpace;   // the preset's colours are what shows (the game: vertex colours as sRGB)
    textures.set(name, t);
  }
  return t;
}

const VERT = /* glsl */ `
attribute vec3 iPos; attribute vec4 iColor; attribute float iSize; attribute float iRot; attribute float iFrame;
varying vec2 vUv; varying vec4 vColor;
void main() {
  vec4 mv = modelViewMatrix * vec4(iPos, 1.0);
  float c = cos(iRot), s = sin(iRot);
  mv.xy += vec2(position.x * c - position.y * s, position.x * s + position.y * c) * iSize;
  gl_Position = projectionMatrix * mv;
  float fx = mod(iFrame, 2.0), fy = floor(iFrame / 2.0);
  vUv = vec2((uv.x + fx) * 0.5, (uv.y + 1.0 - fy) * 0.5);
  vColor = iColor;
}`;
const FRAG = /* glsl */ `
uniform sampler2D map; varying vec2 vUv; varying vec4 vColor;
void main() {
  vec4 t = texture2D(map, vUv);
  gl_FragColor = vec4(t.rgb * vColor.rgb, t.a * vColor.a);
  if (gl_FragColor.a < 0.002) discard;
}`;

interface P { pos: THREE.Vector3; vel: THREE.Vector3; age: number; life: number; rot: number; spin: number; frame: number; k: number }

/** One preset's particles. `tick(dt)` moves them; the object draws them. */
class System {
  readonly mesh: THREE.InstancedMesh;
  private ps: P[] = [];
  private due = 0;
  private wait = 0;   // s to the next burst
  private iPos: THREE.InstancedBufferAttribute;
  private iColor: THREE.InstancedBufferAttribute;
  private iSize: THREE.InstancedBufferAttribute;
  private iRot: THREE.InstancedBufferAttribute;
  private iFrame: THREE.InstancedBufferAttribute;
  private basis: THREE.Matrix4;
  constructor(readonly d: ParticleDef, private normal: THREE.Vector3, private rate: number, private size: number) {
    // A burst preset: room for 4 bursts in the air at once (the game's pool).
    const max = d.burst ? d.burst[1] * 4 : Math.max(1, Math.round(d.amount * rate));
    const geo = new THREE.InstancedBufferGeometry();
    geo.copy(new THREE.PlaneGeometry(1, 1) as unknown as THREE.InstancedBufferGeometry);
    const at = (n: number) => new THREE.InstancedBufferAttribute(new Float32Array(max * n), n).setUsage(THREE.DynamicDrawUsage);
    geo.setAttribute("iPos", (this.iPos = at(3)));
    geo.setAttribute("iColor", (this.iColor = at(4)));
    geo.setAttribute("iSize", (this.iSize = at(1)));
    geo.setAttribute("iRot", (this.iRot = at(1)));
    geo.setAttribute("iFrame", (this.iFrame = at(1)));
    const mat = new THREE.ShaderMaterial({
      vertexShader: VERT, fragmentShader: FRAG, uniforms: { map: { value: sprite(d.sprite) } },
      transparent: true, depthWrite: false, blending: d.blend === "add" ? THREE.AdditiveBlending : THREE.NormalBlending,
    });
    this.mesh = new THREE.InstancedMesh(geo, mat, max);
    this.mesh.count = 0;
    this.mesh.frustumCulled = false;
    // Directions about the normal: z along it.
    const z = normal.clone().normalize();
    const x = Math.abs(z.y) < 0.9 ? new THREE.Vector3(0, 1, 0).cross(z).normalize() : new THREE.Vector3(1, 0, 0).cross(z).normalize();
    const y = z.clone().cross(x);
    this.basis = new THREE.Matrix4().makeBasis(x, y, z);
  }

  private spawn(): void {
    const d = this.d;
    const r = (d.area ?? 0.1) * this.size * Math.sqrt(Math.random()), a = Math.random() * Math.PI * 2;
    const pos = new THREE.Vector3(Math.cos(a) * r, Math.sin(a) * r, 0).applyMatrix4(this.basis);
    const cone = THREE.MathUtils.degToRad(d.spread ?? 15);
    const ct = 1 - Math.random() * (1 - Math.cos(cone)), st = Math.sqrt(1 - ct * ct), ph = Math.random() * Math.PI * 2;
    const speed = (d.speed ?? 0.3) * Math.sqrt(this.size) * (0.6 + 0.4 * Math.random());
    const vel = new THREE.Vector3(Math.cos(ph) * st, Math.sin(ph) * st, ct).applyMatrix4(this.basis).multiplyScalar(speed);
    const turn = THREE.MathUtils.degToRad(d.turn ?? 0);
    const life = d.burst ? d.lifetime * (1 - 0.5 * Math.random()) : d.lifetime;   // the game's lifetime_randomness
    this.ps.push({ pos, vel, age: 0, life, rot: Math.random() * Math.PI * 2, spin: (Math.random() * 2 - 1) * turn, frame: Math.floor(Math.random() * 4), k: 0.8 + 0.2 * Math.random() });
  }

  tick(dt: number, on: boolean): void {
    const d = this.d, life = d.lifetime, max = this.mesh.instanceMatrix.count;
    if (on && d.burst) {
      this.wait -= dt;
      if (this.wait <= 0) {
        const [g0, g1] = d.gap ?? [0.5, 2], [b0, b1] = d.burst;
        this.wait = (g0 + Math.random() * (g1 - g0)) / Math.max(this.rate, 0.05);
        for (let n = b0 + Math.floor(Math.random() * (b1 - b0 + 1)); n > 0 && this.ps.length < max; n--) this.spawn();
      }
    } else if (on) {
      this.due += (dt * max) / life;
      while (this.due >= 1) {
        this.due -= 1;
        if (this.ps.length < max) this.spawn();
      }
    }
    const rise = d.rise ?? 0, drag = d.drag ?? 0;
    this.ps = this.ps.filter((p) => (p.age += dt) < p.life);
    for (const p of this.ps) {
      p.vel.y += rise * dt;
      if (drag > 0) {
        const v = p.vel.length() - drag * dt;
        if (v <= 0) p.vel.set(0, 0, 0);
        else p.vel.setLength(v);
      }
      p.pos.addScaledVector(p.vel, dt);
      p.rot += p.spin * dt;
    }
    const [s0, s1] = d.size, cols = d.colors;
    this.ps.forEach((p, i) => {
      const t = p.age / p.life;
      this.iPos.setXYZ(i, p.pos.x, p.pos.y, p.pos.z);
      this.iSize.setX(i, (s0 + (s1 - s0) * t) * this.size * p.k);
      this.iRot.setX(i, p.rot);
      this.iFrame.setX(i, p.frame);
      const f = t * (cols.length - 1), j = Math.min(Math.floor(f), cols.length - 2), u = f - j;
      const a = cols[j], b = cols[j + 1];
      this.iColor.setXYZW(i, a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u);
    });
    this.mesh.count = this.ps.length;
    for (const at of [this.iPos, this.iColor, this.iSize, this.iRot, this.iFrame]) at.needsUpdate = true;
  }

  dispose(): void {
    this.mesh.geometry.dispose();
    (this.mesh.material as THREE.Material).dispose();
  }
}

/** An emitter: its preset, and the preset's "with" at the same spot. Call `userData.tick(dt)` each frame. */
export function particleEmitter(lib: Library, preset: string, normal: [number, number, number], opts: { rate?: number; size?: number; on?: boolean; warm?: boolean } = {}): THREE.Group {
  const g = new THREE.Group();
  const defs = [lib.particles[preset], lib.particles[lib.particles[preset]?.with ?? ""]].filter(Boolean) as ParticleDef[];
  const n = new THREE.Vector3(...normal);
  const systems = defs.map((d) => new System(d, n, opts.rate ?? 1, opts.size ?? 1));
  for (const s of systems) g.add(s.mesh);
  let warm = false;
  g.userData.tick = (dt: number) => {
    if (!warm) {   // already going, as the game's preprocess (unless it starts from nothing)
      warm = true;
      if (opts.on !== false && opts.warm !== false) for (const s of systems) for (let t = 0; t < s.d.lifetime; t += 1 / 30) s.tick(1 / 30, true);
    }
    for (const s of systems) s.tick(Math.min(dt, 0.1), opts.on !== false);
  };
  g.userData.dispose = () => systems.forEach((s) => s.dispose());
  return g;
}
