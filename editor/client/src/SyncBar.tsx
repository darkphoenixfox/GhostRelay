import { useEffect, useState } from "react";
import { Download, RefreshCw, Upload } from "lucide-react";
import { api, type GitStatus } from "./api";

/** Sync with the repo: what the editor changed, pull, commit and push. */
export default function SyncBar({ tick }: { tick: number }) {
  const [st, setSt] = useState<GitStatus | null>(null);
  const [busy, setBusy] = useState(false);
  const [msg, setMsg] = useState("");
  const [failed, setFailed] = useState(false);
  const [open, setOpen] = useState(false);
  const [note, setNote] = useState("");

  const refresh = () => api.gitStatus().then(setSt).catch((e: Error) => setNote(e.message));
  useEffect(() => {
    refresh();
  }, [tick]);

  const act = async (f: () => Promise<{ out: string }>) => {
    setBusy(true);
    setNote("");
    setFailed(false);
    try {
      const r = await f();
      setNote(r.out.split("\n").slice(-1)[0] || "done");
      setOpen(false);
      setMsg("");
    } catch (e) {
      setNote((e as Error).message);
      setFailed(true);
    }
    setBusy(false);
    refresh();
  };

  if (!st) return note ? <span className="text-xs text-zinc-600" title={note}>repo sync unavailable</span> : null;
  return (
    <div className="flex items-center gap-2 text-xs relative">
      <span className="text-zinc-500" title={st.changed.join("\n")}>
        {st.branch} · {st.changed.length} changed{st.ahead ? ` · ${st.ahead} to push` : ""}
        {st.behind ? <b className="text-amber-400"> · {st.behind} to pull</b> : ""}
      </span>
      <button className="btn" disabled={busy} onClick={refresh} title="Refresh"><RefreshCw size={13} /></button>
      <button className="btn" disabled={busy} onClick={() => act(api.pull)} title="Pull the latest from the repo">
        <Download size={13} /> Pull
      </button>
      <button className="btn" disabled={busy || st.changed.length === 0} onClick={() => setOpen(!open)}>
        <Upload size={13} /> Commit &amp; push
      </button>
      {open && (
        <div className="absolute right-0 top-8 z-20 w-80 p-2 rounded bg-zinc-900 border border-zinc-700 shadow-xl">
          <div className="text-zinc-400 mb-1">Changes:</div>
          <pre className="max-h-40 overflow-auto text-[10px] text-zinc-500 mb-2">{st.changed.join("\n")}</pre>
          <input className="field mb-2" placeholder="What changed?" value={msg} onChange={(e) => setMsg(e.target.value)} autoFocus />
          <button className="btn btn-on" disabled={busy} onClick={() => act(() => api.push(msg))}>Commit &amp; push</button>
        </div>
      )}
      {note && (failed
        ? <span className="text-rose-300 max-w-[40rem] text-[11px] leading-tight line-clamp-2 select-text" title={note}>{note}</span>
        : <span className="text-zinc-400 max-w-64 truncate" title={note}>{note}</span>)}
    </div>
  );
}
