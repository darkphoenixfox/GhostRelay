const fs = require('fs'), { execFileSync } = require('child_process');
const root = 'assets/models/characters/', src = root + 'kunoichi_blue/', dest = root + 'kunoichi_white/', dir = process.argv[2] + '/';
const read = p => JSON.parse(fs.readFileSync(src + p + '.gltf'));
if (!process.argv[2])
    throw Error('Usage: node scripts/tools/bake_alter_ego.cjs <directory containing base_color.png, normal.jpg and metallic_roughness.png>');
// Repack the head on its own UV sheet. Keep all other skinned meshes shared.
let head = read('head'), buf = fs.readFileSync(src + head.buffers[0].uri);
function data(i, T) { let v = head.bufferViews[i]; return new T(buf.buffer, buf.byteOffset + v.byteOffset, v.byteLength / T.BYTES_PER_ELEMENT); }
// The existing rig uses separate, tightly packed vertex streams.
if (head.meshes[0].primitives[0].attributes.TEXCOORD_0 !== 2 || head.accessors[5].componentType !== 5123 || head.accessors[2].count !== 5437)
    throw Error('Check the rig UV layout before baking');
let uv = data(2, Float32Array), idx = data(5, Uint16Array), parent = Array.from({ length: uv.length / 2 }, (_, i) => i);
function find(i) { while (parent[i] != i)
    i = parent[i]; return i; }
for (let i = 0; i < idx.length; i += 3) {
    let a = find(idx[i]);
    parent[find(idx[i + 1])] = a;
    parent[find(idx[i + 2])] = a;
}
let groups = {};
for (let i = 0; i < parent.length; i++) {
    let t = groups[find(i)] ??= { x: 8192, y: 8192, r: 0, b: 0, verts: [] };
    let x = uv[i * 2] * 8192, y = uv[i * 2 + 1] * 8192;
    t.x = Math.min(t.x, Math.floor(x));
    t.y = Math.min(t.y, Math.floor(y));
    t.r = Math.max(t.r, Math.ceil(x));
    t.b = Math.max(t.b, Math.ceil(y));
    t.verts.push(i);
}
let islands = Object.values(groups).sort((a, b) => b.b - b.y - a.b + a.y);
// Landmarks inside the eye, respirator and forehead islands on the 8192px source.
const face = [[3757, 632], [6609, 5972], [6813, 883], [735, 410], [7585, 3751], [4263, 3293], [2245, 8125], [3982, 3176], [2600, 8049], [7876, 3066]];
for (let t of islands)
    t.face = face.some(([x, y]) => t.x <= x && t.r >= x && t.y <= y && t.b >= y);
// Keep the face at source density where possible. Scale other islands to 25% with four texels of padding.
function pack(s) {
    for (let t of islands) {
        t.scale = t.face ? s : .25;
        t.w = Math.ceil((t.r - t.x) * t.scale) + 8;
        t.h = Math.ceil((t.b - t.y) * t.scale) + 8;
    }
    islands.sort((a, b) => b.h - a.h);
    let x = 0, y = 0, h = 0;
    for (let t of islands) {
        if (x + t.w > 2048) {
            y += h;
            x = h = 0;
        }
        t.u = x;
        t.v = y;
        x += t.w;
        h = Math.max(h, t.h);
    }
    return y + h <= 2048;
}
let scale = 1;
while (scale > .25 && !pack(scale))
    scale -= .025;
if (scale <= .25)
    throw Error('packing failed');
fs.mkdirSync(dest + 'textures', { recursive: true });
const ff = (args, input) => execFileSync('ffmpeg', ['-v', 'error', '-y', ...args], { input, maxBuffer: 256 * 1024 * 1024 });
const tex = dest + 'textures/';
let maps = [dir + 'normal.jpg', dir + 'base_color.png', dir + 'metallic_roughness.png', src + 'textures/eyes_glow.png'];
let names = ['normal', 'texture', 'metallic_roughness', 'eyes'];
for (let [m, file] of maps.entries()) {
    let path = tex + names[m] + '.png';
    if (m !== 3)
        ff(['-i', file, '-vf', 'scale=2048:2048:flags=lanczos', path]);
    let small = ff(['-i', m === 3 ? file : path, '-vf', 'scale=2048:2048', '-pix_fmt', 'rgb24', '-f', 'rawvideo', '-']);
    let full = ff(['-i', file, '-vf', 'scale=8192:8192:flags=bicubic', '-pix_fmt', 'rgb24', '-f', 'rawvideo', '-']);
    let out = Buffer.alloc(2048 * 2048 * 3);
    for (let t of islands) {
        let size = t.face ? 8192 : 2048, source = t.face ? full : small;
        for (let y = 0; y < t.h; y++)
            for (let x = 0; x < t.w; x++) {
                let X = Math.max(0, Math.min(size - 1, Math.floor((t.x + (x - 3.5) / t.scale) * size / 8192)));
                let Y = Math.max(0, Math.min(size - 1, Math.floor((t.y + (y - 3.5) / t.scale) * size / 8192)));
                let a = (Y * size + X) * 3, b = ((t.v + y) * 2048 + t.u + x) * 3;
                out[b] = source[a];
                out[b + 1] = source[a + 1];
                out[b + 2] = source[a + 2];
            }
    }
    ff(['-s', '2048x2048', '-pix_fmt', 'rgb24', '-f', 'rawvideo', '-i', '-', tex + 'head_' + names[m] + '.png'], out);
}
for (let t of islands)
    for (let k of t.verts) {
        uv[2 * k] = (t.u + 4 + (uv[2 * k] * 8192 - t.x) * t.scale) / 2048;
        uv[2 * k + 1] = (t.v + 4 + (uv[2 * k + 1] * 8192 - t.y) * t.scale) / 2048;
    }
fs.writeFileSync(dest + 'head.bin', buf);
head.buffers[0].uri = 'head.bin';
for (let part of ['head', 'torso', 'arm_l', 'arm_r', 'leg_l', 'leg_r']) {
    let g = part == 'head' ? head : read(part);
    g.materials[0].pbrMetallicRoughness.metallicFactor = .54;
    g.images.forEach((v, i) => {
        v.mimeType = 'image/png';
        v.uri = 'textures/' + (part == 'head' ? 'head_' : '') + names[i] + '.png';
    });
    if (part != 'head') {
        g.images.pop();
        g.textures.pop();
        let mat = g.materials[0];
        delete mat.emissiveTexture;
        delete mat.emissiveFactor;
        delete mat.extensions;
        delete g.extensionsUsed;
    }
    fs.writeFileSync(dest + part + '.gltf', JSON.stringify(g) + '\n');
}
