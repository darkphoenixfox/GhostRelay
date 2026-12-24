import {useLayoutEffect,useEffect,useRef,useState} from "react";
import * as T from "three";
import {bakeArchitecture,readArchitecture,validateProfile,type Feature} from "../../../shared/architecture";
import type {Poly,RoomSpec,Vec2,Vec3} from "../../../shared/schema";

type Plane={o:T.Vector3;u:T.Vector3;v:T.Vector3;n:T.Vector3;body?:string;triangles:T.Vector3[][]};
type Drag={type:"point"|"edge"|"depth"|"rect";start:Vec2;before:Poly;i:number;depth:number};
type Props={spec:RoomSpec;commit:(s:RoomSpec)=>void;rig:()=>{camera:T.Camera;root:T.Object3D}|null};
const V=T.Vector3;
const snap=(x:number)=>Math.round(x*100)/100;
const coords=(p:Poly)=>p.map(q=>q.join(",")).join(" ");
const distance=(a:Vec2,b:Vec2)=>Math.hypot(a[0]-b[0],a[1]-b[1]);
const rect=(a:Vec2,b:Vec2):Poly=>[a,[b[0],a[1]],b,[a[0],b[1]]];

function pickPlane(ray:T.Raycaster,root:T.Object3D):Plane|null{
 const hit=ray.intersectObject(root,true).find(h=>h.face&&h.object.visible&&h.object instanceof T.Mesh);
 if(!hit?.face)return null;
 const mesh=hit.object as T.Mesh;
 const n=hit.face.normal.clone().applyNormalMatrix(new T.Matrix3().getNormalMatrix(mesh.matrixWorld));
 if(n.dot(ray.ray.direction)>0)n.negate();
 const floor=mesh.name==="floor" && Math.abs(hit.point.y)<.0001 && n.y>.999;
 const u=Math.abs(n.y)>.99999?new V(1,0,0):new V(0,1,0).cross(n).normalize();
 u.addScaledVector(n,-n.dot(u)).normalize();
 const v=Math.abs(n.y)>.99999?u.clone().cross(n):n.clone().cross(u);
 const o=n.clone().multiplyScalar(n.dot(hit.point));
 const triangles:T.Vector3[][]=[];
 const g=mesh.geometry, pos=g.attributes.position;
 for(let i=0;i<(g.index?.count??pos.count);i+=3){
   const pts=[0,1,2].map(j=>new V().fromBufferAttribute(pos,g.index?.getX(i+j)??i+j).applyMatrix4(mesh.matrixWorld));
   if(pts.every(p=>Math.abs(p.clone().sub(o).dot(n))<.0001))triangles.push(pts);
 }
 return {o,u,v,n,body:floor?"floor":mesh.userData.body==="floor"?undefined:mesh.userData.body,triangles};
}

export default function FaceSketch({spec,commit,rig}:Props){
 const [mode,set]=useState<"off"|"pick"|"draw"|"edit"|"pull">("off");
 const [plane,choose]=useState<Plane|null>(null), [hover,highlight]=useState<Plane|null>(null);
 const [tool,change]=useState<"Rectangle"|"Polygon">("Rectangle");
 const [p,points]=useState<Poly>([]),[pointer,preview]=useState<Vec2|null>(null);
 const [i,select]=useState(0),[depth,pull]=useState(.5),[offset,lift]=useState(0);
 const [op,operation]=useState("New body"),[block,solid]=useState(false),[error,warn]=useState("");
 const drag=useRef<Drag|null>(null),svg=useRef<SVGSVGElement>(null);
 const [,refresh]=useState(0);
 useEffect(()=>{
   if(mode==="off")return;
   const esc=(e:KeyboardEvent)=>{
     if(e.target instanceof HTMLInputElement||e.target instanceof HTMLSelectElement)return;
     if(e.key==="Delete"||e.key==="Backspace"||((e.ctrlKey||e.metaKey)&&["s","z","y","d"].includes(e.key.toLowerCase()))){
       e.preventDefault();e.stopImmediatePropagation();
       if(mode==="draw"&&tool==="Polygon"&&(e.key==="Backspace"||e.key.toLowerCase()==="z"))points(a=>a.slice(0,-1));
       return;
     }
     if(e.key==="Escape"){e.preventDefault();e.stopImmediatePropagation();reset("off")}};
   window.addEventListener("keydown",esc,true);
   const observer=new ResizeObserver(()=>refresh(n=>n+1));
   if(svg.current)observer.observe(svg.current);
   return ()=>{observer.disconnect();window.removeEventListener("keydown",esc,true)};
 },[mode,tool]);
 function reset(m:"off"|"pick"){
   set(m);drag.current=null;choose(null);highlight(null);points([]);preview(null);operation("New body");warn("");pull(.5);lift(0);select(0);
 }
 useLayoutEffect(()=>{if(mode==="pick")refresh(n=>n+1)},[mode]);
 const r=rig();
 const box=svg.current?.getBoundingClientRect();
 function screen(a:T.Vector3):Vec2{
   if(!r||!box)return [0,0];
   const q=a.clone().project(r.camera);
   return [(q.x+1)*box.width/2,(1-q.y)*box.height/2];
 }
 function ray(e:React.PointerEvent){
   const caster=new T.Raycaster();
   caster.setFromCamera(new T.Vector2((e.clientX-box!.left)/box!.width*2-1,1-(e.clientY-box!.top)/box!.height*2),r!.camera);
   return caster;
 }
 function local(e:React.PointerEvent):Vec2|null{
   if(!plane||!r||!box)return null;
   const q=ray(e).ray.intersectPlane(new T.Plane().setFromNormalAndCoplanarPoint(plane.n,plane.o),new V());
   if(!q)return null;
   q.sub(plane.o);
   const result:Vec2=[snap(q.dot(plane.u)),snap(q.dot(plane.v))];
   if(e.shiftKey && mode==="draw"&&p.length){
     const a=p[p.length-1],k=Math.abs(result[0]-a[0])<Math.abs(result[1]-a[1])?0:1;result[k]=a[k];
   }
   return result;
 }
 const world=([x,y]:Vec2,d=0)=>plane!.o.clone().addScaledVector(plane!.u,x).addScaledVector(plane!.v,y).addScaledVector(plane!.n,d);
 const project=(pt:Vec2,d=0)=>screen(world(pt,d));
 const mid:Vec2=p.reduce<Vec2>((a,b)=>[a[0]+b[0]/p.length,a[1]+b[1]/p.length],[0,0]);
 const from=op==="Cut"?offset-depth:offset,to=op==="Cut"?offset:offset+depth;
 const base=p.map(q=>project(q,mode==="pull"?from:0)),cap=p.map(q=>project(q,to));
 const anchor=plane?project(mid,offset):[0,0], tip=plane?project(mid,op==="Cut"?from:to):[0,0];
 const axis=plane?project(mid,offset+(op==="Cut"?-1:1)):[0,0];
 const dx=axis[0]-anchor[0],dy=axis[1]-anchor[1],len=Math.hypot(dx,dy);
 const ax=len<12?0:dx/len,ay=len<12?-1:dy/len;
 const hx=tip[0]+ax*42,hy=tip[1]+ay*42;
 const pos=(e:React.PointerEvent):Vec2=>[e.clientX-box!.left,e.clientY-box!.top];
 function begin(e:React.PointerEvent,type:Drag["type"],j:number){
   e.stopPropagation();
   const start=type==="depth"?pos(e):local(e);
   if(!start)return;
   svg.current!.setPointerCapture(e.pointerId);
   drag.current={type,i:j,start,before:p,depth};select(j);
 }
 function move(e:React.PointerEvent<SVGSVGElement>){
   if(!r||!box)return;
   if(mode==="pick"){
     const current=rig();
     if(current)highlight(pickPlane(ray(e),current.root));
     return;
   }
   const d=drag.current;
   if(d?.type==="depth"){
     const q=pos(e);
     pull(Math.max(.01,Math.min(100,snap(d.depth+((q[0]-d.start[0])*ax+(q[1]-d.start[1])*ay)/(len<12?100:len)))));
     return;
   }
   const q=local(e);if(!q)return;
   if(!d){if(mode==="draw")preview(q);return}
   if(d.type==="rect"){points(rect(d.start,q));return}
   const a=d.before[d.i],b=d.before[(d.i+1)%d.before.length];
   const u=b[1]-a[1],v=a[0]-b[0],scale=((q[0]-d.start[0])*u+(q[1]-d.start[1])*v)/(u*u+v*v||1);
   points(d.before.map((pt,j)=>{
    if(d.type==="point")return j===d.i?q:pt;
    return j===d.i||j===(d.i+1)%d.before.length?[snap(pt[0]+scale*u),snap(pt[1]+scale*v)]:pt;
   }));
 }
 function down(e:React.PointerEvent<SVGSVGElement>){
   if(!r||!box||e.button!==0)return;
   if(mode==="pick"){
     const current=rig();if(!current)return;
     const f=pickPlane(ray(e),current.root);if(!f)return;
     choose(f);highlight(null);set("draw");solid(f.body==="floor");return;
   }
   if(mode!=="draw")return;
   const q=local(e);if(!q)return;
   if(tool==="Rectangle"){
     if(p.length===1){points(rect(p[0],q));set("edit");return}
     begin(e,"rect",0);points([q]);return;
   }
   if(p.length>=3&&distance(pos(e),base[0])<12){set("edit");return}
   if(!p.length||distance(q,p[p.length-1])>.001)points([...p,q]);
 }
 function finish(){
   try{
    validateProfile(p);
    if(!plane)return;
    const s=structuredClone(spec),a=s.architecture??={steps:[],walls:[]};
    let k=a.steps.length+1;
    while(a.steps.some(t=>t.id==="sketch_"+k))k++;
    const f:Feature={id:"sketch_"+k,points:p,offset:from,depth,block:op==="New body"&&block,color:[.35,.35,.35],faces:{}};
    if(plane.body!=="floor")f.frame=[plane.o,plane.u,plane.v,plane.n].map(x=>x.toArray()) as [Vec3,Vec3,Vec3,Vec3];
    if(op==="Cut")f.cut=plane.body;
    if(op==="Join")f.join=plane.body;
    a.steps.push(f);
    s.architecture=readArchitecture(a);
    s.baked=bakeArchitecture(s.floor,s.architecture,s.colors?.floor);
    commit(s);reset("off");
   }catch(e){warn(String(e))}
 }
 if(mode==="off")return <button className="btn absolute left-3 top-10 z-10 bg-cyan-900" onClick={()=>reset("pick")}>Create sketch</button>;
 const face=plane??hover;
 const shown=mode==="draw"&&pointer&&p.length===1&&tool==="Rectangle"?rect(p[0],pointer).map(q=>project(q)):base;
 const number=(label:string,value:number,apply:(n:number)=>void)=><label className="flex items-center justify-between gap-2">{label}
 <input aria-label={label} type="number" step=".01" className="w-24 rounded bg-zinc-950 p-1" key={value} defaultValue={value}
 onKeyDown={e=>{if(e.key==="Enter")e.currentTarget.blur()}} onBlur={e=>{if(Number.isFinite(e.target.valueAsNumber))apply(e.target.valueAsNumber)}}/></label>;
 return <div className="absolute inset-0 z-20 text-xs text-white">
 <svg className="w-full h-full touch-none cursor-crosshair" ref={svg} aria-label="Sketch viewport"
 onPointerMove={move} onPointerDown={down} onPointerCancel={()=>{drag.current=null}}
 onPointerUp={()=>{if(drag.current?.type==="rect"&&p.length===4){if(distance(base[0],base[2])>4)set("edit");else points([p[0]])}drag.current=null}}>
 {face?.triangles.map((tri,j)=><polygon key={j} points={coords(tri.map(screen))} fill="#62ceff" opacity={plane?.body==="floor"?.07:.23}/>)}
 {mode==="pull"&&base.map((v,j)=><polygon key={j} points={coords([v,base[(j+1)%p.length],cap[(j+1)%p.length],cap[j]])} stroke="#bce6fa" fill="#489adb55"/>)}
 <polygon points={coords(shown)} stroke="#22d3ee" strokeWidth="2" fill="#008cff47"/>
 {mode==="draw"&&pointer&&p.length>0&&tool==="Polygon"&&<polyline points={coords([base.at(-1)!,project(pointer),base[0]])} stroke="#7dd3fc" fill="none" strokeDasharray="5 3"/>}
 {mode==="pull"&&<>
 <polygon points={coords(cap)} stroke="#fff" strokeWidth="2" fill={op==="Cut"?"#f43f5e55":"#7dd3fc55"}/>
 <g aria-label="Pull extrusion" className="cursor-grab" onPointerDown={e=>begin(e,"depth",0)}>
 <line x1={anchor[0]} y1={anchor[1]} x2={hx} y2={hy} stroke="white" strokeWidth="3"/>
 <path transform={"translate("+hx+","+hy+") rotate("+Math.atan2(ay,ax)*180/Math.PI+")"} d="M14 0L-7 -10V-4H-18V4H-7V10Z" fill="#0284c7" stroke="white" strokeWidth="2"/>
 <circle cx={hx} cy={hy} r="18" fill="transparent"/>
 <text x={hx+18} y={hy} fill="white" stroke="#18181b" strokeWidth="3" paintOrder="stroke">{depth.toFixed(2)} m</text>
 </g></>}
 {mode==="edit"&&base.map(([x,y],j)=>{
  const [a,b]=base[(j+1)%p.length];
  return <g key={j}><line x1={x} y1={y} x2={a} y2={b} stroke="transparent" strokeWidth="10" className="cursor-move hover:stroke-cyan-300/50" onPointerDown={e=>begin(e,"edge",j)}/>
  <text x={(a+x)/2} y={(b+y)/2-8} fill="white" stroke="#18181b" strokeWidth="3" paintOrder="stroke" pointerEvents="none">{distance(p[j],p[(j+1)%p.length]).toFixed(2)} m</text></g>
 })}
 {mode!=="pull"&&base.map(([x,y],j)=><circle key={j} cx={x} cy={y} r={5} fill={j===i?"#fbbf24":"white"} stroke="#0369a1" className="cursor-move" onPointerDown={e=>{if(mode==="edit")begin(e,"point",j)}}/>)}
 </svg>
 <div className="absolute top-10 left-3 flex flex-wrap items-center gap-1 bg-zinc-900/95 rounded border border-zinc-600 p-2">
 {mode==="pick"?<span>Select a starting face</span>:<>
 {(["Rectangle","Polygon"] as const).map(t=><button key={t} className={"btn "+(tool===t?"text-cyan-300":"")} onClick={()=>{change(t);points([]);select(0);set("draw");warn("")}}>{t}</button>)}
 {mode==="draw"&&tool==="Polygon"&&<button className="btn" disabled={p.length<3} onClick={()=>set("edit")}>Close polygon</button>}
 {mode==="edit"&&<button className="btn text-cyan-300" onClick={()=>{try{validateProfile(p);warn("");set("pull")}catch(e){warn(String(e))}}}>Extrude</button>}
 {mode==="pull"&&<button className="btn" onClick={()=>set("edit")}>Edit profile</button>}
 </>}
 <button className="btn" onClick={()=>reset("off")}>Cancel</button></div>
 {plane&&<div className="absolute right-3 bottom-4 w-52 space-y-2 bg-zinc-900/95 border border-zinc-600 rounded p-3">
 <div className="text-zinc-300">{plane.body??"Face plane"}</div>
 <strong className="text-cyan-300">{mode==="pull"?"Extrusion":"Sketch"} · metres</strong>
 {mode==="draw"&&<p>{tool==="Polygon"?"Click points, then close the polygon. Shift locks an axis.":"Drag opposite corners or click twice."}</p>}
 {mode==="edit"&&p[i]&&<>
 <p>Drag any edge or vertex.</p>
 <button className="btn" onClick={()=>{const q=p.slice(),a=p[i],b=p[(i+1)%p.length];q.splice(i+1,0,[snap((a[0]+b[0])/2),snap((a[1]+b[1])/2)]);points(q);select(i+1);change("Polygon")}}>Split next edge</button>
 {[0,1].map(k=><div key={k}>{number(k?"V":"U",p[i][k],n=>{const q=structuredClone(p);q[i][k]=n;points(q)})}</div>)}
 {tool==="Rectangle"&&[0,1].map(k=><div key={k}>{number(k?"Height":"Width",Math.abs(p[2][k]-p[0][k]),n=>{const b:Vec2=[...p[2]];b[k]=p[0][k]+Math.sign(b[k]-p[0][k]||1)*Math.abs(n);points(rect(p[0],b))})}</div>)}
 {tool==="Polygon"&&<button className="btn" disabled={p.length<=3} onClick={()=>{points(p.filter((_,j)=>j!==i));select(0)}}>Remove vertex</button>}
 </>}
 {mode==="pull"&&<>
 <p>Drag the blue arrow or type a distance.</p>
 {number("Offset",offset,lift)}{number("Distance",depth,n=>pull(Math.max(.01,n)))}
 <select className="w-full bg-zinc-950 rounded p-1" aria-label="Operation" value={op} onChange={e=>operation(e.target.value)}>
 <option>New body</option>{plane.body&&plane.body!=="floor"&&<option>Join</option>}{plane.body&&<option>Cut</option>}</select>
 {op==="New body"&&<label className="block"><input type="checkbox" checked={block} onChange={e=>solid(e.target.checked)}/> Block movement</label>}
 <button className="btn text-cyan-300" onClick={finish}>Apply extrusion</button></>}
 {error&&<p role="alert" className="text-amber-300">{error}</p>}
 </div>}
 </div>
}
