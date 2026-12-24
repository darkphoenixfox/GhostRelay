import type { Vec2 } from "./schema.ts";

export const WIDTH = 720, HEIGHT = 1200;
export type Quad = [Vec2, Vec2, Vec2, Vec2]; // clockwise from top left
export type DoorProjection = { leaf: Quad; left: Quad; right: Quad; lamp: Quad };

// Project the unit square onto a planar surface in the camera painting.
// The perspective divide keeps straight lines straight even on oblique shots.
export function projection([a,b,c,d]: Quad) {
  const x = b[0]-c[0], y = b[1]-c[1], u = d[0]-c[0], v = d[1]-c[1];
  const det = x*v-y*u;
  const dx = a[0]-b[0]+c[0]-d[0], dy = a[1]-b[1]+c[1]-d[1];
  const g = (dx*v-dy*u)/det, h = (dy*x-dx*y)/det;
  if (!det || Math.min(1+g,1+h,1+g+h) <= 0) throw new Error("Check corner order and spacing.");
  return (s: number, t: number): Vec2 => {
    const k = 1+g*s+h*t;
    return [(a[0]*(1-s-t)+b[0]*(1+g)*s+d[0]*(1+h)*t)/k,
            (a[1]*(1-s-t)+b[1]*(1+g)*s+d[1]*(1+h)*t)/k];
  };
}

export function projectDoor(data: Uint8Array | Uint8ClampedArray, w: number, h: number, q: DoorProjection) {
  if (data.length !== w*h*4 || w < 2 || h < 2) throw new Error("Cannot read this painting.");
  const door = new Uint8ClampedArray(WIDTH*HEIGHT*4), frame = new Uint8ClampedArray(door.length);
  function paint(out: Uint8ClampedArray, corners: Quad, left: number, top: number, right: number, bottom: number) {
    for (const [i,[x,y]] of corners.entries()) {
      const [x1,y1] = corners[(i+1)%4], [x2,y2] = corners[(i+2)%4];
      if (!(x >= 0 && x < w && y >= 0 && y < h && (x1-x)*(y2-y1) > (y1-y)*(x2-x1)))
        throw new Error("Pick four corners clockwise from the top left inside the painting.");
    }
    const uv = projection(corners);
    for (let j=top; j<bottom; j++) for (let i=left; i<right; i++) {
      const [x,y] = uv((i-left+.5)/(right-left), (j-top+.5)/(bottom-top));
      const a = Math.max(0,Math.min(w-2,Math.floor(x))), b = Math.max(0,Math.min(h-2,Math.floor(y)));
      const s = x-a, t = y-b, dest = 4*(j*WIDTH+i);
      for (let channel=0; channel<3; channel++) {
        const p = 4*(b*w+a)+channel;
        out[dest+channel] = (1-t)*((1-s)*data[p]+s*data[p+4]) + t*((1-s)*data[p+w*4]+s*data[p+w*4+4]);
      }
      out[dest+3] = 255;
    }
  }
  // Two pixels of overlap cover the seams when minified. The two leaves
  // mirror exactly at the existing 95 and 625 pixel pivots.
  paint(door,q.leaf,93,104,627,1180);
  paint(frame,q.left,42,102,95,1180);
  paint(frame,q.right,625,102,678,1180);
  paint(frame,q.lamp,22,25,698,106);
  return {door,frame};
}
