import cad from "@jscad/modeling";
import {arr, obj, num, str, poly, vec, fail, ID_RE, type Vec2, type Vec3, type Poly} from "./check.ts";

export type Wall = {height?:number; color?:Vec3};
export type Feature = {
  id:string; points:Poly; offset:number; depth:number; block:boolean;
  // A floor sketch uses x,z. A side sketch uses distance along the edge and height.
  frame?:[Vec3,Vec3,Vec3,Vec3]; edge?:[Vec2,Vec2]; cut?:string; join?:string; color:Vec3; faces:Record<string,Vec3>;
};
export type Architecture = { walls:Wall[]; sky?:string; steps:Feature[] };
export type Bake = { surfaces:{id:string; color:Vec3; vertices:Vec3[]}[]; blocks:Poly[] };
const area=(p:Poly)=>p.reduce((s,[x,z],i)=>{const [a,b]=p[(i+1)%p.length];return s+x*b-a*z},0);
export function validateProfile(p:Poly){
  if(p.length<3 || p.length>128 || Math.abs(area(p))<0.0001) fail("Sketch","Draw a closed profile with nonzero area");
  const side=(a:Vec2,b:Vec2,c:Vec2)=>Math.sign((b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0]));
  p.forEach((a,i)=>{
    const b=p[(i+1)%p.length];
    if(Math.hypot(a[0]-b[0],a[1]-b[1])<.001) fail("Sketch","Coincident vertices");
    for(let j=i+2;j<p.length;j++){
      if(!i && j===p.length-1)continue;
      const c=p[j],d=p[(j+1)%p.length];
      if([0,1].some(k=>Math.max(a[k],b[k])<Math.min(c[k],d[k])||Math.min(a[k],b[k])>Math.max(c[k],d[k])))continue;
      if(side(a,b,c)*side(a,b,d)<=0 && side(c,d,a)*side(c,d,b)<=0)fail("Sketch","Edges cross");
    }
  });
  return p;
}
export function readArchitecture(raw:unknown):Architecture{
  const a=obj(raw,"architecture");
  const walls=arr(a.walls,"walls").map(w=>{
    const v=obj(w,"wall");
    return {...(v.height!=null?{height:num(v.height,"wall height",0,100)}:{}),...(v.color?{color:vec(v.color,3,"wall colour",0,1)}:{})};
  });
  const ids=new Set(["floor"]), names=new Set(["floor"]);
  const steps=arr(a.steps,"history").map((value):Feature=>{
    const v=obj(value,"step"),id=str(v.id,"step name",ID_RE);
    if(names.has(id))fail(id,"Duplicate step");
    names.add(id);
    const f:Feature={id,points:validateProfile(poly(v.points,id)),depth:num(v.depth,"depth",.001,100),offset:num(v.offset,"offset",-100,100),block:v.block===true,color:vec(v.color,3,id,0,1),faces:{}};
    if(v.frame){
      const frame=arr(v.frame,"sketch plane");
      const [o,u,w,n]=[0,1,2,3].map(i=>vec(frame[i],3,id));
      const dot=(a:Vec3,b:Vec3)=>a.reduce((s,x,i)=>s+x*b[i],0);
      if([u,w,n].some(a=>Math.abs(dot(a,a)-1)>.0001)||[dot(u,w),dot(w,n),dot(u,n)].some(t=>Math.abs(t)>.0001))fail(id,"Invalid plane");
      f.frame=[o,u,w,n];
    }
    if(v.edge){
      const e=arr(v.edge,"edge");
      f.edge=[vec(e[0],2,id),vec(e[1],2,id)];
      if(Math.hypot(f.edge[1][0]-f.edge[0][0],f.edge[1][1]-f.edge[0][1])<.001)fail(id,"Invalid edge");
    }
    if(v.join){
      f.join=str(v.join,"join",ID_RE);
      if(!ids.has(f.join)||f.join==="floor"||v.cut)fail(id,"Choose an earlier body to join");
    } else if(v.cut){
      f.cut=str(v.cut,"cut",ID_RE);
      if(!ids.has(f.cut))fail(id,"Choose an earlier solid to cut");
      if(f.cut==="floor" && (f.frame || f.edge || f.offset>=0 || f.offset+f.depth<0))fail(id,"Floor opening must cross zero");
    } else ids.add(id);
    for(const [k,c] of Object.entries(obj(v.faces??{},"faces")))f.faces[str(k,"face",/^(base|cap|side\d+)$/)]=vec(c,3,k,0,1);
    return f;
  });
  if(steps.length>128)fail("history","Maximum 128 operations");
  const out:Architecture={walls,steps};
  if(a.sky)out.sky=str(a.sky,"sky",/^assets\/[a-zA-Z0-9_/-]+\.(png|jpg|webp)$/);
  return out;
}

// JSCAD works in x,z,height. Flip winding once on the way to Godot.
function body(p:Poly,offset:number,depth:number,edge?:[Vec2,Vec2],frame?:Feature["frame"]){
  const base=cad.primitives.polygon({points:area(p)>0?p:p.slice().reverse()});
  const solid=cad.extrusions.extrudeLinear({height:depth},base);
  if(frame){
    const [o,u,v,n]=frame;
    return cad.transforms.transform([u[0],u[2],u[1],0, v[0],v[2],v[1],0, n[0],n[2],n[1],0,
      o[0]+offset*n[0],o[2]+offset*n[2],o[1]+offset*n[1],1],solid);
  }
  if(!edge)return cad.transforms.translateZ(offset,solid);
  const [[x,z],[a,b]]=edge,len=Math.hypot(a-x,b-z),u=(a-x)/len,v=(b-z)/len;
  return cad.transforms.transform([u,v,0,0, 0,0,1,0, v,-u,0,0, x+offset*v,z-offset*u,0,1],solid);
}
function faceKey(f:Feature,points:Vec3[]){
  const [[x,z],[a,b]]=f.edge??[[0,0],[1,0]];
  const len=Math.hypot(a-x,b-z),u=(a-x)/len,v=(b-z)/len;
  const local=f.frame?points.map(([X,Z,Y])=>{
    const [o,...axes]=f.frame!;
    return axes.map(a=>(X-o[0])*a[0]+(Y-o[1])*a[1]+(Z-o[2])*a[2]);
  }):points.map(([X,Z,Y])=>f.edge?[(X-x)*u+(Z-z)*v,Y,(X-x)*v-(Z-z)*u]:[X,Z,Y]);
  if(local.every(p=>Math.abs(p[2]-f.offset)<.0001))return "base";
  if(local.every(p=>Math.abs(p[2]-f.offset-f.depth)<.0001))return "cap";
  const i=f.points.findIndex(([X,Z],i)=>{
    const [A,B]=f.points[(i+1)%f.points.length];
    return local.every(([s,t])=>Math.abs((s-X)*(B-Z)-(t-Z)*(A-X))<.00001);
  });
  return "side"+i;
}
export function bakeArchitecture(floor:Poly,a:Architecture,floorColor:Vec3=[.12,.12,.15]):Bake{
  const result:Bake={surfaces:[],blocks:[]};
  const solids=new Map<string,ReturnType<typeof body>>();
  const groups=new Map<string,Vec3[]>();
  for(const f of a.steps){
    const tool=body(f.points,f.offset,f.depth,f.edge,f.frame);
    if(f.join){
      solids.set(f.join,cad.booleans.union(solids.get(f.join)!,tool));
      continue;
    }
    if(!f.cut){solids.set(f.id,tool);continue}
    if(f.cut==="floor"){
      if(!solids.has("floor"))solids.set("floor",body(validateProfile(floor),-.08,.08));
      result.blocks.push(f.points);
    }
    const target=solids.get(f.cut);
    if(!target)fail(f.id,"Missing cut target");
    solids.set(f.cut,cad.booleans.subtract(target,tool));
  }
  for(const [id,solid] of solids){
    const f=a.steps.find(s=>s.id===id);
    const simple=f?.block && !f.edge && !f.frame && !a.steps.some(s=>s.cut===id||s.join===id);
    if(simple)result.blocks.push(f.points);
    for(const poly of cad.geometries.geom3.toPolygons(solid)){
      const pts=poly.vertices as Vec3[];
      const color=f?(f.faces[faceKey(f,pts)]??f.color):floorColor;
      const key=id+":"+color.join(",");
      let vertices=groups.get(key);
      if(!vertices){vertices=[];groups.set(key,vertices);result.surfaces.push({id,color,vertices})}
      for(let i=2;i<pts.length;i++){
        for(const [x,z,y] of [pts[0],pts[i],pts[i-1]])vertices.push([x,y,z].map(n=>+n.toFixed(6)) as Vec3);
      }
      if(f?.block && !simple){
        const footprint:Poly=pts.map(([x,z])=>[x,z]);
        if(area(footprint)>.00001)result.blocks.push(footprint);
      }
    }
  }
  return result;
}
