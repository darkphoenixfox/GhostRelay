import type {RoomSpec} from "./schema.ts";
import {isAbout,type GameEvent} from "./events.ts";

// Project both generations of spatial records into one authoring model. Keep the
// ordered event list intact because saves identify once-only events by index.
export function spatialTriggers(s:RoomSpec){
  const events=s.events??[];
  return [
    ...(s.doors??[]).map((d,i)=>({kind:"door" as const,i,id:d.id,zone:d.zone,events:events.filter(e=>isAbout(e,"door",d.id)),destination:d.to})),
    ...(s.areas??[]).map((a,i)=>({kind:"area" as const,i,id:a.id,zone:a.poly,events:events.filter(e=>isAbout(e,"area",a.id)),destination:""}))
  ];
}

export function localStairs(s:RoomSpec,area:string,spawn:string,cinematic:string):GameEvent[]{
  if(!s.spawns?.[spawn]||!s.areas?.some(a=>a.id===area))throw Error("Select the stair area and landing");
  const when={on:"enter_area",area};
  const move={do:"place_player",spawn};
  const name="Stairs "+area;
  if(!cinematic)return [{name,when,do:[move]}];
  // Guard a shared clip so a second staircase cannot steal the landing.
  const key=s.id+"/"+area;
  let hash=0;
  for(const c of key)hash=(Math.imul(hash,31)+c.charCodeAt(0))>>>0;
  const flag="stairs_"+hash.toString(36);
  return [
    {name,when,do:[{do:"set",var:flag,value:1},{do:"cinematic",cinematic,default_only:false}]},
    {name:name+" landing",when:{on:"cinematic_end",cinematic},if:[{is:"var",var:flag,op:"==",value:1}],do:[{do:"set",var:flag,value:0},move]}
  ];
}
