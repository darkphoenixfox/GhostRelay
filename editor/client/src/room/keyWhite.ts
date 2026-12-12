// Photoshop on Windows puts only a flattened, 24-bit bitmap on the clipboard:
// transparent pixels arrive white (D-079). For door paintings, a fully opaque
// image gets its white background back as see-through: white connected to the
// image's border (and, for a frame, to its middle: the opening) is cleared, and
// the one-pixel rim next to it is un-blended from white so edges don't halo.

const WHITE = 248;   // every channel at least this: background white

export interface Keyed { blob: Blob; keyed: boolean; w: number; h: number }

export async function keyWhite(f: Blob, opening: boolean): Promise<Keyed> {
  const img = await createImageBitmap(f);
  const w = img.width, h = img.height;
  const c = document.createElement("canvas");
  c.width = w;
  c.height = h;
  const g = c.getContext("2d", { willReadFrequently: true })!;
  g.drawImage(img, 0, 0);
  img.close();
  const data = g.getImageData(0, 0, w, h);
  const px = data.data;
  const white = (i: number) => px[i * 4] >= WHITE && px[i * 4 + 1] >= WHITE && px[i * 4 + 2] >= WHITE;
  // Only images with no transparency at all, whose border is mostly white.
  let opaque = true;
  for (let i = 3; i < px.length; i += 4) if (px[i] < 255) { opaque = false; break; }
  let edge = 0, edgeWhite = 0;
  for (let x = 0; x < w; x++) for (const y of [0, h - 1]) { edge++; if (white(y * w + x)) edgeWhite++; }
  for (let y = 0; y < h; y++) for (const x of [0, w - 1]) { edge++; if (white(y * w + x)) edgeWhite++; }
  if (!opaque || edgeWhite < edge * 0.5) return { blob: await toPng(c), keyed: false, w, h };

  // Flood the white from the border (and the middle, for a frame's opening).
  const gone = new Uint8Array(w * h);
  const stack: number[] = [];
  const seed = (i: number) => { if (!gone[i] && white(i)) { gone[i] = 1; stack.push(i); } };
  for (let x = 0; x < w; x++) { seed(x); seed((h - 1) * w + x); }
  for (let y = 0; y < h; y++) { seed(y * w); seed(y * w + w - 1); }
  if (opening) seed(Math.floor(h / 2) * w + Math.floor(w / 2));
  while (stack.length) {
    const i = stack.pop()!;
    const x = i % w, y = (i - x) / w;
    if (x > 0) seed(i - 1);
    if (x < w - 1) seed(i + 1);
    if (y > 0) seed(i - w);
    if (y < h - 1) seed(i + w);
  }
  for (let i = 0; i < w * h; i++) {
    if (gone[i]) { px[i * 4 + 3] = 0; continue; }
    const x = i % w, y = (i - x) / w;
    const rim = (x > 0 && gone[i - 1]) || (x < w - 1 && gone[i + 1]) || (y > 0 && gone[i - w]) || (y < h - 1 && gone[i + w]);
    if (!rim) continue;
    // Un-blend from white: the most alpha that explains this colour over white.
    const k = i * 4;
    const a = Math.max(255 - px[k], 255 - px[k + 1], 255 - px[k + 2]) / 255;
    const alpha = Math.max(a, 0.02);
    for (let ch = 0; ch < 3; ch++) px[k + ch] = Math.round(Math.min(255, Math.max(0, (px[k + ch] - 255 * (1 - alpha)) / alpha)));
    px[k + 3] = Math.round(alpha * 255);
  }
  g.putImageData(data, 0, 0);
  return { blob: await toPng(c), keyed: true, w, h };
}

const toPng = (c: HTMLCanvasElement) => new Promise<Blob>((ok, bad) => c.toBlob((b) => (b ? ok(b) : bad(new Error("PNG failed"))), "image/png"));
