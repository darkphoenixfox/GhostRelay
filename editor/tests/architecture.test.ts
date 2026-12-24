import {test} from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import os from "node:os";
import {Store} from "../server/src/store.ts";
import {cameraLayout,deriveRoom,sanitizeSpec,type RoomSpec} from "../shared/schema.ts";
import {localStairs,spatialTriggers} from "../shared/triggers.ts";
import {validateProfile} from "../shared/architecture.ts";

const source=new Store(path.resolve(import.meta.dirname,"../.."),"");
test("all Act I spatial triggers round trip without changing any camera or event order",()=>{
 const tmp=fs.mkdtempSync(path.join(os.tmpdir(),"act-one-"));
 try{
  const copy=new Store(tmp,path.join(tmp,"backup"));
  const ids=source.listRooms().filter(id=>id.startsWith("lz_"));
  assert.equal(ids.length,29);
  for(const id of ids){
    const s=source.readSpec(id);
    copy.writeSpec(id,s);
    const reloaded=copy.readSpec(id);
    assert.deepEqual(spatialTriggers(reloaded),spatialTriggers(s),id);
    assert.deepEqual(reloaded.events,s.events,id);
    for(const c of s.cameras)assert.equal(cameraLayout(s,c.id),cameraLayout(reloaded,c.id),id);
    assert.deepEqual(deriveRoom(reloaded),deriveRoom(s),id);
  }
 }finally{fs.rmSync(tmp,{recursive:true,force:true})}
});
test("cuts, faces and overhead collision in the station",()=>{
 const spec=source.readSpec("lt_subway");
 const s=sanitizeSpec({...spec,baked:{blocks:[]}});
 assert.deepEqual(s.baked,spec.baked);
 assert.ok(s.baked?.blocks.some(p=>JSON.stringify(p)===JSON.stringify(s.architecture!.steps.find(f=>f.id==="counter")?.points)));
 assert.ok(s.props?.filter(p=>p.name.startsWith("locked_arm_")).every(p=>p.block&&p.pos[1]>.6));
 const counter=s.baked!.surfaces.filter(v=>v.id==="counter");
 assert.equal(counter.length,3);
 assert.equal(counter.filter(face=>face.vertices.every(v=>v[1]===1.04)).length,1);
 assert.ok(s.baked?.surfaces.some(v=>v.id==="floor"&&v.vertices.some(p=>p[1]<0)));
 assert.throws(()=>validateProfile([[0,0],[1,1],[0,1],[1,0]]));
 const changed=structuredClone(s);
 changed.architecture!.walls[0]={height:0};
 assert.notEqual(cameraLayout(s,"a"),cameraLayout(changed,"a"));
});
test("a local stair transfers after its own cinematic and does not reload the room",()=>{
 const s:RoomSpec={...source.readSpec("lt_subway"),areas:[{id:"steps",poly:[[0,0],[1,0],[1,1]]}]};
 s.events=localStairs(s,"steps","act2","arrival");
 const [start,end]=sanitizeSpec(s).events!;
 assert.equal(start.when.on,"enter_area");
 assert.equal(end.when.on,"cinematic_end");
 assert.equal(start.do[0].var,end.if![0].var);
 assert.equal(end.do[1].do,"place_player");
});
