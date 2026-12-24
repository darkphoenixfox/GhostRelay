import test from "node:test";
import assert from "node:assert/strict";
import { projectDoor, projection, WIDTH, type Quad } from "../shared/doorProjection.ts";

test("oblique door corners map in order and the centre follows the diagonals", () => {
  const map = projection([[0,0],[6,0],[4,4],[0,4]]);
  assert.deepEqual(map(0,0),[0,0]);
  assert.deepEqual(map(1,0),[6,0]);
  assert.deepEqual(map(1,1),[4,4]);
  assert.deepEqual(map(0,1),[0,4]);
  assert.deepEqual(map(.5,.5),[2.4,2.4]);
});

test("fixed and swinging layers separate at the mirrored hinges", () => {
  const q: Quad = [[0,0],[3,0],[3,3],[0,3]];
  const p = {leaf:q,left:q,right:q,lamp:q};
  const source = new Uint8Array(64).fill(255);
  const {door,frame} = projectDoor(source,4,4,p);
  for (const x of [65,655,360]) {
    const index = 4*(WIDTH*600+x)+3;
    assert.equal(door[index],x === 360 ? 255 : 0);
    assert.equal(frame[index],x === 360 ? 0 : 255);
  }
  assert.throws(() => projectDoor(source,4,4,{...p,leaf:[q[0],q[2],q[1],q[3]]}));
});
