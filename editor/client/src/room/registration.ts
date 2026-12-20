/** Fractional source x/y followed by the corresponding greybox x/y. */
export type Pin = [number, number, number, number];

/** One displacement for the whole frame. Local pin warps can bow a straight
 * cabinet or a wall seam. Median offsets reject isolated bad landmarks. */
export function paintingOffset(pins: Pin[]): [number, number] {
  function median(values: number[]) {
    if (!values.length) return 0;
    values.sort((a, b) => a - b);
    const i = Math.floor(values.length / 2);
    return values.length % 2 ? values[i] : (values[i - 1] + values[i]) / 2;
  }
  return [median(pins.map(([x, , u]) => u - x)), median(pins.map(([, y, , v]) => v - y))];
}

export async function registerPainting(source: ImageBitmap, pins: Pin[]): Promise<Blob> {
  const canvas = document.createElement("canvas");
  const w = canvas.width = 2560, h = canvas.height = 1440;
  const g = canvas.getContext("2d")!;
  g.imageSmoothingQuality = "high";
  const [dx, dy] = paintingOffset(pins);
  const x = Math.round(dx * w), y = Math.round(dy * h);
  if (Math.abs(x) > w * .025 || Math.abs(y) > h * .025)
    throw new Error("The shift exceeds 2.5% of the frame. Check your points or regenerate with the original framing.");
  g.drawImage(source, x, y, w, h);
  // Extend the outermost pixels into small uncovered edge strips, corners last.
  if (x) g.drawImage(canvas, x > 0 ? x : w + x - 1, 0, 1, h, x > 0 ? 0 : w + x, 0, Math.abs(x), h);
  if (y) g.drawImage(canvas, 0, y > 0 ? y : h + y - 1, w, 1, 0, y > 0 ? 0 : h + y, w, Math.abs(y));
  return new Promise((ok, fail) => canvas.toBlob(b => b ? ok(b) : fail(new Error("PNG export failed")), "image/png"));
}
