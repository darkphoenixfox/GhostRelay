import { useState } from "react";
import { assetUrl, type Files } from "../api";
import type { Door } from "../../../shared/schema.ts";
import { doorImages } from "../../../shared/schema.ts";

export function missingTransitions(room: string, doors: Door[], files: Files) {
  return doors.filter((d, i) => {
    if (d.passage) return false;
    const names = doorImages(d.id);
    if (d.look?.type === "video") return !(names.video in files);
    const old = room + "_door_" + (i + 1);
    return !(names.door in files && names.frame in files) && !(old + ".png" in files && old + "_frame.png" in files);
  });
}

export default function PassagePreview({ door }: { door: Door }) {
  const [tick, setTick] = useState(78);
  const ladder = door.passage?.startsWith("ladder");
  const lift = door.passage?.startsWith("lift");
  const up = door.passage?.endsWith("up");
  const ease = (a: number, b: number) => {
    const u = Math.max(0, Math.min(1, (tick-a)/(b-a)));
    return u*u*(3-2*u);
  };
  const open = lift ? ease(105,166) : ease(52,140);
  const sheet = "url(" + assetUrl("assets/scenes/threshold.png") + ")";
  return <div className="rounded border border-zinc-700 bg-black p-2">
    <div className="relative mx-auto h-40 overflow-hidden">
      {ladder ? <div className="mx-auto h-full w-16 border-x-4 border-zinc-500"
        style={{background:"repeating-linear-gradient(#a0a9ad 0 4px,transparent 4px 23px)", backgroundPositionY:138*ease(33,183)*(up?1:-1)}}/> :
      <div className="absolute inset-0 m-auto h-32 w-20" style={{backgroundImage:sheet, backgroundSize:"200% 200%",backgroundPosition:"right top",filter:door.violet?"hue-rotate(70deg)":"none"}}>
        {lift && <div className="absolute -top-4 w-full text-center text-xs text-cyan-300">{up ? "↑" : "↓"} {"●".repeat(1+Math.round(4*ease(40,103)))}</div>}
        <div className="absolute inset-x-[11%] top-[10%] bottom-[5%] overflow-hidden bg-black">
          {[-1,1].map(side => <div key={side} className="absolute h-full w-1/2 overflow-hidden"
            style={{left:side===1?"50%":0,transform:"translateX("+side*100*open+"%)"}}>
            <div className="absolute h-full w-[200%]" style={{left:side===1?"-100%":0, background:lift?"linear-gradient(90deg,#334155,#94a3b8,#334155)":sheet+" 90.5% 6% / 256% 235%"}}>
              <div className="mt-11 text-center text-[6px] text-black">{door.sign}</div>
              {door.bolt === "release" && <div className="h-1 bg-amber-600"/>}
            </div>
          </div>)}
        </div>
      </div>}
    </div>
    <input type="range" min="32" max="182" value={tick} onChange={e=>setTick(Number(e.target.value))} aria-label="Preview travel" className="w-full"/>
  </div>;
}
