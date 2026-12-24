// Renders each camera's backdrop images in the browser (D-058), the files
// build_room.py makes with Blender:
//   cam_<c>.png         the greybox to paint over (flat colours, clay or lit)
//   cam_<c>_depth.png   planar depth along the camera's axis, packed 24-bit in
//                       RGB (R high byte), DEPTH_FAR = 64 m: what hides the
//                       characters behind the furniture, never repainted
//   cam_<c>_glass.png   where the view shows glass (white), soft-edged
//   cam_<c>_behind.png  the depth behind the glass (packed like _depth)
import * as THREE from "three";
import { DEPTH_FAR, H, W, type Camera, type RoomSpec } from "../../../shared/schema.ts";
import { buildLights, buildRoom, cutWalls, dispose, gradientRig, type Shading } from "./scene";
import { subwayDepth } from "./subwayDepth";

const depthMaterial = new THREE.ShaderMaterial({
  side: THREE.DoubleSide,
  uniforms: { far: { value: DEPTH_FAR } },
  vertexShader: /* glsl */ `
    varying float vDepth;
    void main() {
      vec4 v = modelViewMatrix * vec4(position, 1.0);
      vDepth = -v.z;
      gl_Position = projectionMatrix * v;
    }`,
  fragmentShader: /* glsl */ `
    precision highp float;
    uniform float far;
    varying float vDepth;
    void main() {
      float v = floor(clamp(vDepth / far, 0.0, 1.0) * 16777215.0 + 0.5);
      float r = floor(v / 65536.0);
      float g = floor((v - r * 65536.0) / 256.0);
      float b = v - r * 65536.0 - g * 256.0;
      gl_FragColor = vec4(r / 255.0, g / 255.0, b / 255.0, 1.0);
    }`,
});

function camera(c: Camera): THREE.PerspectiveCamera {
  const cam = new THREE.PerspectiveCamera(c.fov ?? 50, W / H, 0.05, 200);
  cam.position.set(...c.pos);
  cam.lookAt(...c.look);
  cam.updateMatrixWorld();
  return cam;
}

/** Renders into an exact-bytes target; returns the pixels top row first. */
function readExact(renderer: THREE.WebGLRenderer, scene: THREE.Scene, cam: THREE.Camera, w: number, h: number): Uint8ClampedArray<ArrayBuffer> {
  const rt = new THREE.WebGLRenderTarget(w, h, { type: THREE.UnsignedByteType, depthBuffer: true });
  renderer.setRenderTarget(rt);
  renderer.render(scene, cam);
  const buf = new Uint8Array(w * h * 4);
  renderer.readRenderTargetPixels(rt, 0, 0, w, h, buf);
  renderer.setRenderTarget(null);
  rt.dispose();
  const out = new Uint8ClampedArray(w * h * 4);
  for (let y = 0; y < h; y++) out.set(buf.subarray((h - 1 - y) * w * 4, (h - y) * w * 4), y * w * 4);
  return out;
}

function toPng(px: Uint8ClampedArray<ArrayBuffer>, w: number, h: number): Promise<Blob> {
  const c = document.createElement("canvas");
  c.width = w;
  c.height = h;
  c.getContext("2d")!.putImageData(new ImageData(px, w, h), 0, 0);
  return new Promise((ok, bad) => c.toBlob((b) => (b ? ok(b) : bad(new Error("PNG encoding failed"))), "image/png"));
}

export interface Exported { name: string; blob: Blob }

/** Every camera's images, `shading` for the greybox. */
export async function renderBackdrops(spec: RoomSpec, shading: Shading, onProgress: (msg: string) => void, gradient = false): Promise<Exported[]> {
  const out: Exported[] = [];
  const renderer = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true });
  renderer.setPixelRatio(1);
  renderer.setSize(W, H, false);
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  renderer.toneMapping = shading === "lit" ? THREE.AgXToneMapping : THREE.NoToneMapping;
  const exact = new THREE.WebGLRenderer({ antialias: false });
  exact.setPixelRatio(1);
  exact.outputColorSpace = THREE.LinearSRGBColorSpace;

  const noop = () => {};
  const look = new THREE.Scene();
  look.background = new THREE.Color(0x010102);
  const room = buildRoom(spec, { shading, ceiling: true, forExport: true, onLoad: noop });
  look.add(room);
  if (shading === "lit") {
    look.add(buildLights(spec, true));
    look.add(new THREE.AmbientLight(0xffffff, 0.04));
  }
  // Clay: soft sky light plus a lamp beside the camera, so every face reads.
  const headlamp = new THREE.DirectionalLight(0xffffff, 1.2);
  if (shading === "clay") look.add(new THREE.HemisphereLight(0xffffff, 0x404048, 1.4), headlamp, headlamp.target);

  // Depth: the whole room; and the room without its glass, for behind it.
  const depth = new THREE.Scene();
  depth.background = new THREE.Color(1, 1, 1);   // nothing hit: DEPTH_FAR
  depth.overrideMaterial = depthMaterial;
  depth.add(room.clone());
  const behind = depth.clone();
  behind.traverse((n) => {
    if (n.userData.glass) n.visible = false;
  });
  // Glass: white where glass shows, black elsewhere, rendered at twice the
  // size and averaged down (four samples a pixel, like build_room.py).
  const glassProps = (spec.props ?? []).some((p) => p.glass) || (spec.glass_areas ?? []).length > 0;
  const mask = new THREE.Scene();
  mask.background = new THREE.Color(0, 0, 0);
  const black = new THREE.MeshBasicMaterial({ color: 0x000000, side: THREE.DoubleSide });
  const white = new THREE.MeshBasicMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  const maskRoom = room.clone();
  maskRoom.traverse((n) => {
    const m = n as THREE.Mesh;
    if (m.isMesh) m.material = n.userData.glass ? white : black;
  });
  mask.add(maskRoom);
  for (const g of spec.glass_areas ?? []) {
    const b = new THREE.Mesh(new THREE.BoxGeometry(...g.size), white);
    b.position.set(g.pos[0], g.pos[1] + g.size[1] / 2, g.pos[2]);
    b.rotation.y = ((g.rot ?? 0) * Math.PI) / 180;
    mask.add(b);
  }

  for (const c of spec.cameras) {
    const cam = camera(c);
    for (const sc of [look, depth, behind, mask]) cutWalls(sc, c.pos);   // the walls it stands behind are left out (D-313)
    onProgress(`camera ${c.id}: greybox`);
    headlamp.position.set(c.pos[0] + 1, c.pos[1] + 2, c.pos[2]);
    headlamp.target.position.set(...c.look);
    // Gradient shading (D-072): fades with distance, plus a lamp at the camera.
    const rig = gradient ? gradientRig(spec, c.pos, shading) : null;
    look.fog = rig?.fog ?? null;
    if (rig?.lamp) look.add(rig.lamp);
    const restoreLook = subwayDepth(spec, c, room, cam);
    renderer.render(look, cam);
    restoreLook?.();
    if (rig?.lamp) look.remove(rig.lamp);
    look.fog = null;
    const colour = await new Promise<Blob>((ok, bad) => renderer.domElement.toBlob((b) => (b ? ok(b) : bad(new Error("PNG failed"))), "image/png"));
    out.push({ name: `cam_${c.id}.png`, blob: colour });
    onProgress(`camera ${c.id}: depth`);
    exact.setSize(W, H, false);
    const restore = subwayDepth(spec, c, depth, cam);
    out.push({ name: `cam_${c.id}_depth.png`, blob: await toPng(readExact(exact, depth, cam, W, H), W, H) });
    restore?.();
    if (glassProps) {
      onProgress(`camera ${c.id}: glass`);
      exact.setSize(W * 2, H * 2, false);
      const big = readExact(exact, mask, cam, W * 2, H * 2);
      const m = new Uint8ClampedArray(W * H * 4);
      let any = false;
      for (let y = 0; y < H; y++) {
        for (let x = 0; x < W; x++) {
          let s = 0;
          for (const [dx, dy] of [[0, 0], [1, 0], [0, 1], [1, 1]]) s += big[((y * 2 + dy) * W * 2 + x * 2 + dx) * 4];
          const v = Math.round(s / 4);
          const k = (y * W + x) * 4;
          m[k] = m[k + 1] = m[k + 2] = v;
          m[k + 3] = 255;
          if (v) any = true;
        }
      }
      if (any) {
        exact.setSize(W, H, false);
        const back = readExact(exact, behind, cam, W, H);
        for (let k = 0; k < back.length; k += 4) {
          if (m[k] === 0) back[k] = back[k + 1] = back[k + 2] = 0;   // only behind glass
        }
        out.push({ name: `cam_${c.id}_glass.png`, blob: await toPng(m, W, H) });
        out.push({ name: `cam_${c.id}_behind.png`, blob: await toPng(back, W, H) });
      }
    }
  }
  dispose(look);
  renderer.dispose();
  exact.dispose();
  return out;
}

/** The depth (metres) a packed depth pixel stands for. */
export function unpack(r: number, g: number, b: number): number {
  return ((r * 65536 + g * 256 + b) / 16777215) * DEPTH_FAR;
}
