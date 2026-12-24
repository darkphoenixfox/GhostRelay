// Run after review_act1.gd. Depth stores three big-endian bytes per pixel.
import fs from 'node:fs';
import { PNG } from '../editor/tests/png.mjs';

const dir = 'temp/room-art/act1/';
const data = JSON.parse(fs.readFileSync(dir + 'review.json'));
for (const row of data) {
  const { data: pixels, channels, width, height } = PNG.read(fs.readFileSync(row.depth.slice(6)));
  const room = JSON.parse(fs.readFileSync('assets/rooms/' + row.room + '/room.json'));
  let near = 0, empty = 0, count = 0;
  for (let y = 3; y < height; y += 6) {
    for (let x = 3; x < width; x += 6) {
      const i = channels * (y * width + x);
      const depth = (pixels[i] * 65536 + pixels[i+1] * 256 + pixels[i+2]) / 16777215;
      if (depth * (room.depth_far ?? 64) < 1) near++;
      if (depth > .999) empty++;
      count++;
    }
  }
  row.near = +(100 * near / count).toFixed(1);
  row.empty = +(100 * empty / count).toFixed(1);
  if (row.near >= 8 || row.empty >= 1 || row.hidden || row.cropped || !row.samples) {
    console.log(row.file, { near: row.near, empty: row.empty, hidden: row.hidden, cropped: row.cropped, samples: row.samples });
  }
}
fs.writeFileSync(dir + 'coverage.json', JSON.stringify(data, null, 2));
