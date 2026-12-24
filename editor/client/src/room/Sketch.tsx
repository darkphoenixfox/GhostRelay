import {useState} from "react";
import {bakeArchitecture,readArchitecture,validateProfile,type Feature} from "../../../shared/architecture";
import type {RoomSpec,Poly,Vec2,Vec3} from "../../../shared/schema";

const input="bg-zinc-950 text-zinc-100 border border-zinc-700 rounded px-1 py-1 min-w-0";
const hex=(c:Vec3)=>"#"+c.map(v=>Math.round(Math.min(1,v)*255).toString(16).padStart(2,"0")).join("");
const rgb=(s:string)=>[1,3,5].map(i=>parseInt(s.slice(i,i+2),16)/255) as Vec3;
const round=(x:number)=>+x.toFixed(4);
const points=(p:Poly)=>p.map(v=>v.join(",")).join(" ");
function NumberField({label,value,set}:{label:string;value:number;set:(v:number)=>void}){
 return <label className="flex items-center justify-between gap-1">{label}
 <input className={input+" w-20"} type="number" step=".05" key={value} defaultValue={value}
 onKeyDown={e=>{if(e.key==="Enter")e.currentTarget.blur()}}
 onBlur={e=>{const n=e.target.valueAsNumber;if(Number.isFinite(n)&&n!==value)set(n);e.target.value=String(value)}}/></label>
}
export default function Sketch({spec,commit,plan,index,select}:{index:number;select:(i:number)=>void;spec:RoomSpec;commit:(s:RoomSpec)=>void;plan:boolean}){
 const arch=spec.architecture??{steps:[],walls:[]};
 const [vertex,pick]=useState(0),[error,warn]=useState("");
 const [drawing,draw]=useState<Feature|null>(null),[drag,setDrag]=useState<Poly|null>(null);
 const [grid,snap]=useState(.1), [face,setFace]=useState("cap");
 const f=plan?undefined:arch.steps[index], active=drawing??f;
 const outline=active?.points??spec.floor, p=drag??outline;
 const i=vertex<p.length?vertex:0, v=p[i], next=p[(i+1)%p.length];
 const wall=arch.walls[i]??{};
 const base=active?.edge;
 const length=base?Math.hypot(base[1][0]-base[0][0],base[1][1]-base[0][1]):0;
 const ref:Poly=active?.frame?[[0,0],[1,1]]:base?[[0,0],[length,0],[length,spec.wall_h??3.2],[0,spec.wall_h??3.2]]:spec.floor;
 const all=ref.concat(drawing?[]:outline);
 const xs=all.map(q=>q[0]),ys=all.map(q=>q[1]);
 const x=Math.min(...xs),y=Math.min(...ys),width=Math.max(...xs)-x,height=Math.max(...ys)-y;
 const span=Math.max(width,height,2)*1.24, left=x+(width-span)/2,top=y+(height-span)/2;
 const update=(change:(s:RoomSpec,a:typeof arch)=>void)=>{
   try{
     const s=structuredClone(spec);
     const a=s.architecture??={steps:[],walls:[]};
     change(s,a);
     validateProfile(s.floor);
     s.architecture=readArchitecture(a);
     s.baked=bakeArchitecture(s.floor,s.architecture,s.colors?.floor);
     commit(s);warn("");return true;
   }catch(e){warn(String(e));return false}
 };
 const patch=(changes:Partial<Feature>)=>{
   if(drawing){draw({...drawing,...changes});return}
   if(f)update((_,a)=>Object.assign(a.steps[index],changes));
 };
 function reshape(q:Poly,split=0){
   if(drawing)return draw({...drawing,points:q});
   if(f)return patch({points:q});
   update((s,a)=>{
     const sides=s.floor.map((_,j)=>a.walls[j]??{});
     if(split===1)sides.splice(i+1,0,{...wall});
     if(split===-1)sides.splice(i,1);
     a.walls=sides;s.floor=q;
   });
 }
 function start(edge?:[Vec2,Vec2],offset=0,cut?:string){
   let n=arch.steps.length+1;
   while(arch.steps.some(s=>s.id==="sketch_"+n))n++;
   draw({id:"sketch_"+n,points:[],offset,depth:cut==="floor"?.25:1,edge,cut,block:!edge&&!cut&&offset===0,color:[.35,.35,.35],faces:{}});
   pick(0);warn("");
 }
 const setWall=(h:typeof wall)=>update((s,a)=>{a.walls=s.floor.map((_,j)=>j===i?h:a.walls[j]??{})});
 const pos=(e:React.PointerEvent<SVGSVGElement>):Vec2=>{
   const point=new DOMPoint(e.clientX,e.clientY).matrixTransform(e.currentTarget.getScreenCTM()!.inverse());
   const raw:Vec2=[point.x,base?2*top+span-point.y:point.y];
   const q=raw.map(val=>round(Math.round(val/grid)*grid)) as Vec2;
   if(e.shiftKey && drawing && p.length){const a=p[p.length-1];const k=Math.abs(a[0]-q[0])<Math.abs(a[1]-q[1])?0:1;q[k]=a[k]}
   return q;
 };
 return <div className="p-3 space-y-3 text-xs text-zinc-300">
 <div className="font-semibold uppercase tracking-wide text-cyan-300">{plan?"Room outline":drawing?"New sketch":"Construction history"}</div>
 {!plan&&!drawing&&<>
 <select className={input+" w-full"} value={f?index:-1} onChange={e=>{select(+e.target.value);pick(0);setFace("cap")}}>
 <option value={-1}>Floor plane</option>{arch.steps.map((s,j)=><option key={s.id} value={j}>{j+1}. {s.cut?"Cut ":s.join?"Join ":""}{s.id}</option>)}</select>
 <div className="flex flex-wrap gap-1">
 <button className="btn" onClick={()=>start()}>Floor sketch</button>
 <button className="btn" onClick={()=>start(undefined,-.15,"floor")}>Floor opening</button>
 {f&&!f.cut&&!f.join&&!f.frame&&!f.edge&&<>
 <button className="btn" onClick={()=>start(undefined,f.offset+f.depth)}>Sketch on top</button>
 <button className="btn" onClick={()=>start([v,next])}>On edge {i+1}</button>
 <button className="btn" onClick={()=>start(undefined,f.offset-.05,f.id)}>Cut from top</button>
 <button className="btn" onClick={()=>start([v,next],-1,f.id)}>Cut from side</button>
 </>}
 </div></>}
 <svg className="w-full aspect-square bg-zinc-950 rounded border border-zinc-700 touch-none cursor-crosshair" viewBox={[left,top,span,span].join(" ")}
 onPointerDown={e=>{if(drawing){const q=pos(e);reshape([...p,q]);pick(p.length)}}}
 onPointerMove={e=>{if(drag){const q=drag.slice();q[i]=pos(e);setDrag(q)}}}
 onPointerCancel={()=>setDrag(null)} onPointerUp={()=>{if(drag){reshape(drag);setDrag(null)}}}>
 <defs><pattern id="metres" width="1" height="1" patternUnits="userSpaceOnUse"><path d="M1 0H0V1" fill="none" stroke="#334155" strokeWidth={span/300}/></pattern></defs>
 <g transform={base?"translate(0 "+(2*top+span)+") scale(1 -1)":undefined}>
 <rect x={left} y={top} width={span} height={span} fill="url(#metres)"/>
 <polygon points={points(ref)} stroke="#94a3b8" fill="#33415555" strokeWidth={span/180}/>
 {!base&&arch.steps.map(s=>!s.edge&&!s.frame&&<polygon key={s.id} points={points(s.points)} fill={s.cut?"#09090b":hex(s.color)} opacity=".45" stroke="#999" strokeWidth={span/300}/>)}
 <polygon points={points(p)} fill="#0891b233" stroke="#22d3ee" strokeWidth={span/180}/>
 {v&&<line x1={v[0]} y1={v[1]} x2={next[0]} y2={next[1]} stroke="#fbbf24" strokeWidth={span/90}/>}
 {p.map(([x,y],j)=><circle key={j} cx={x} cy={y} r={span/55} fill={j===i?"#fbbf24":"white"} className="cursor-move"
 onPointerDown={e=>{e.stopPropagation();if(!active&&!plan)return;pick(j);setDrag(p.slice());e.currentTarget.ownerSVGElement!.setPointerCapture(e.pointerId)}}/>)}
 </g></svg>
 <div className="flex justify-between"><span>{base?"Face · height ↑":"Plan · 1 m grid"}</span><select className={input} value={grid} onChange={e=>snap(+e.target.value)}>{[.01,.05,.1,.25,.5,1].map(n=><option key={n} value={n}>{n} m snap</option>)}</select></div>
 {error&&<div role="alert" className="text-amber-300">{error}</div>}
 {drawing&&<><p>Click corners. Shift locks an axis. Drag a point to adjust.</p>
 <button className="btn" disabled={p.length<3} onClick={()=>{if(update((_,a)=>{a.steps.push(drawing)})){select(arch.steps.length);draw(null);pick(0);setFace("cap")}}}>{drawing.cut?"Subtract":"Extrude"}</button>
 <button className="btn" onClick={()=>{draw(null);pick(0);warn("")}}>Cancel</button></>}
 {v&&(active||plan)&&<>
 <div className="flex justify-between"><span>Edge {i+1} · {Math.hypot(v[0]-next[0],v[1]-next[1]).toFixed(2)} m</span>
 <button className="btn" onClick={()=>{const q=p.slice();q.splice(i+1,0,[round((v[0]+next[0])/2),round((v[1]+next[1])/2)]);reshape(q,1);pick(i+1)}}>+ point</button>
 <button className="btn" disabled={p.length<=3&&!drawing} onClick={()=>{reshape(p.filter((_,j)=>j!==i),-1);pick(0)}}>Remove</button></div>
 {[0,1].map(k=><NumberField key={k} label={(base?["Along","Height"]:["X","Z"])[k]+" (m)"} value={v[k]} set={n=>{const q=structuredClone(p);q[i][k]=n;reshape(q)}}/>)}</>}
 {plan&&<>
 <NumberField label="Roof height (m)" value={spec.wall_h??3.2} set={n=>update(s=>{s.wall_h=Math.max(.5,Math.min(50,n))})}/>
 <label className="block"><input type="checkbox" checked={!!spec.outdoor} onChange={e=>update(s=>{s.outdoor=e.target.checked})}/> Open sky</label>
 {spec.outdoor&&<input className={input+" w-full"} placeholder="assets/source/lowtide/sky.png" defaultValue={arch.sky} onBlur={e=>update((_,a)=>{a.sky=e.target.value})}/>}
 <NumberField label={"Wall "+(i+1)+" (0 hides)"} value={wall.height??spec.wall_h??3.2} set={height=>setWall({...wall,height})}/>
 <label className="flex justify-between">Wall colour<input type="color" value={hex(wall.color??spec.colors?.wall??[.18,.17,.22])} onChange={e=>setWall({...wall,color:rgb(e.target.value)})}/></label>
 <button className="btn" onClick={()=>setWall({})}>Inherit wall</button>
 <button className="btn" onClick={()=>update((s,a)=>{a.walls=s.floor.map(()=>({height:0}))})}>Hide perimeter</button>
 </>}
 {active&&<>
 <input className={input+" w-full"} aria-label="Operation name" key={active.id} defaultValue={active.id} onBlur={e=>{const id=e.target.value;if(drawing)patch({id});else if(id!==active.id)update((_,a)=>{a.steps[index].id=id;for(const q of a.steps)if(q.cut===active.id)q.cut=id;else if(q.join===active.id)q.join=id})}}/>
 <NumberField label="Plane offset (m)" value={active.offset} set={offset=>patch({offset})}/>
 <NumberField label="Depth (m)" value={active.depth} set={depth=>patch({depth})}/>
 {!active.cut&&<>
 <label className="block"><input type="checkbox" checked={active.block} onChange={e=>patch({block:e.target.checked})}/> Block movement</label>
 <div className="flex gap-2"><select className={input+" flex-1"} value={face} onChange={e=>setFace(e.target.value)}>
 <option value="all">Body</option><option value="cap">End face</option><option value="base">Base</option>
 {p.map((_,j)=><option key={j} value={"side"+j}>Side {j+1}</option>)}</select>
 <input type="color" value={hex(active.faces[face]??active.color)} onChange={e=>{const color=rgb(e.target.value);patch(face==="all"?{color}:{faces:{...active.faces,[face]:color}})}}/></div></>}
 {!drawing&&<button className="btn text-rose-300" onClick={()=>{if(update((_,a)=>{a.steps.splice(index,1)}))select(-1)}}>Delete operation</button>}
 </>}
 </div>
}
