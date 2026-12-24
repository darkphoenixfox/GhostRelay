import * as THREE from "three";
import { H, W, type Camera, type RoomSpec } from "../../../shared/schema.ts";
import gates from "../../../shared/subwayGates.json";

// D-516. The same registered surfaces drive camera preview and exported depth.
// Leave the source meshes intact for modelling and restore them between cameras.
export function subwayDepth(spec: RoomSpec, c: Camera, root: THREE.Object3D, cam: THREE.PerspectiveCamera) {
  if (spec.id !== "lt_subway" || (c.id !== "a" && c.id !== "b")) return;
  const view = gates.views[c.id];
  if (JSON.stringify([c.pos, c.look, c.fov]) !== JSON.stringify(view.pose)) return;
  const prefixes = [...gates.prefix, ...view.extra];
  const matches = (name: string) => prefixes.some(prefix => name.startsWith(prefix));
  const signature = (items: object[]) => items.map(item =>
    JSON.stringify(item, (k,v) => ["color","faces","block"].includes(k) ? undefined : v)
  ).sort().join("|");
  if (signature(spec.architecture?.steps.filter(t => matches(t.id)) ?? []) !== signature(gates.steps.filter(t => matches(t.id)))
      || signature(spec.props?.filter(t => matches(t.name ?? "")) ?? []) !== signature(gates.props.filter(t => matches(t.name)))) return;
  const hidden: THREE.Object3D[] = [];
  root.traverse(obj => {
    const sel = obj.userData.sel;
    const name = sel?.k === "prop" ? spec.props?.[sel.i]?.name : obj.userData.body;
    if (name && matches(name) && obj.visible) {
      hidden.push(obj);
      obj.visible = false;
    }
  });
  const f = H / (2 * Math.tan(THREE.MathUtils.degToRad(cam.fov / 2)));
  const vertices = view.points.flatMap(([x,y,d]) => [(x-W/2)*d/f, (H/2-y)*d/f, -d]);
  const proxies = new THREE.Group();
  for (const [label,start,count] of view.groups) {
    const geometry = new THREE.BufferGeometry();
    geometry.setAttribute("position", new THREE.Float32BufferAttribute(vertices, 3));
    geometry.setIndex(view.faces.slice(Number(start),Number(start)+Number(count)).flat());
    geometry.applyMatrix4(cam.matrixWorld);
    geometry.computeVertexNormals();
    const color = spec.architecture?.steps.find(t => t.id === label)?.color
      ?? spec.props?.find(t => t.name === label)?.color ?? [.3,.3,.3];
    const proxy = new THREE.Mesh(geometry, new THREE.MeshStandardMaterial({
      color: new THREE.Color(color[0],color[1],color[2]), side: THREE.DoubleSide, flatShading:true
    }));
    proxy.userData.body = label;
    proxies.add(proxy);
  }
  root.add(proxies);
  return () => {
    root.remove(proxies);
    for (const child of proxies.children) {
      const mesh = child as THREE.Mesh<THREE.BufferGeometry, THREE.MeshStandardMaterial>;
      mesh.geometry.dispose();
      mesh.material.dispose();
    }
    for (const obj of hidden) obj.visible = true;
  };
}
