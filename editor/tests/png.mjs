// A minimal PNG reader for the checks (8-bit grey, RGB or RGBA, not interlaced).
import zlib from "node:zlib";

export const PNG = {
  read(buf) {
    let p = 8;
    let width = 0, height = 0, type = 0, depth = 0;
    const idat = [];
    while (p < buf.length) {
      const len = buf.readUInt32BE(p);
      const kind = buf.toString("latin1", p + 4, p + 8);
      const body = buf.subarray(p + 8, p + 8 + len);
      if (kind === "IHDR") {
        width = body.readUInt32BE(0);
        height = body.readUInt32BE(4);
        depth = body[8];
        type = body[9];
        if (body[12] !== 0) throw new Error("interlaced PNGs not supported");
      } else if (kind === "IDAT") idat.push(body);
      else if (kind === "IEND") break;
      p += 12 + len;
    }
    if (depth !== 8) throw new Error(`bit depth ${depth} not supported`);
    const channels = { 0: 1, 2: 3, 6: 4, 4: 2 }[type];
    if (!channels) throw new Error(`colour type ${type} not supported`);
    const raw = zlib.inflateSync(Buffer.concat(idat));
    const stride = width * channels;
    const data = new Uint8Array(height * stride);
    for (let y = 0; y < height; y++) {
      const f = raw[y * (stride + 1)];
      const src = raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1));
      for (let x = 0; x < stride; x++) {
        const a = x >= channels ? data[y * stride + x - channels] : 0;
        const b = y > 0 ? data[(y - 1) * stride + x] : 0;
        const c = x >= channels && y > 0 ? data[(y - 1) * stride + x - channels] : 0;
        let v = src[x];
        if (f === 1) v += a;
        else if (f === 2) v += b;
        else if (f === 3) v += (a + b) >> 1;
        else if (f === 4) {
          const pp = a + b - c;
          const pa = Math.abs(pp - a), pb = Math.abs(pp - b), pc = Math.abs(pp - c);
          v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
        }
        data[y * stride + x] = v & 255;
      }
    }
    return { width, height, channels, data };
  },
};
