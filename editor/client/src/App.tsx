import { useCallback, useEffect, useState } from "react";
import { LogOut, Map as MapIcon } from "lucide-react";
import { api, type Me } from "./api";
import Login from "./Login";
import WorldMapView from "./WorldMap";
import RoomEditor from "./room/RoomEditor";
import SyncBar from "./SyncBar";

/** The page: sign-in gate, then the world map or one room's editor. The room
 *  open is in the URL hash (#room=office) so a reload stays put. */
export default function App() {
  const [me, setMe] = useState<Me | null>(null);
  const [room, setRoom] = useState<string | null>(() => new URLSearchParams(location.hash.slice(1)).get("room"));
  const [syncTick, setSyncTick] = useState(0);

  useEffect(() => {
    api.me().then(setMe).catch(() => setMe({ user: null, local: false, clientId: "" }));
  }, []);

  useEffect(() => {
    const onHash = () => setRoom(new URLSearchParams(location.hash.slice(1)).get("room"));
    window.addEventListener("hashchange", onHash);
    return () => window.removeEventListener("hashchange", onHash);
  }, []);

  useEffect(() => {
    const h = room ? `#room=${room}` : "";
    if (location.hash !== h) history.replaceState(null, "", h || location.pathname);
  }, [room]);

  const changed = useCallback(() => setSyncTick((t) => t + 1), []);

  if (!me) return <div className="p-6 text-sm text-zinc-500">Loading…</div>;
  if (!me.user) return <Login clientId={me.clientId} onIn={(user) => setMe({ ...me, user })} />;

  return (
    <div className="h-full flex flex-col">
      <header className="flex items-center gap-3 px-3 h-10 border-b border-zinc-800 bg-zinc-900 shrink-0">
        <span className="font-bold tracking-widest text-cyan-400 text-sm">GHOST RELAY</span>
        <span className="text-xs text-zinc-500">design editor</span>
        <button className={`btn ${room ? "" : "btn-on"}`} onClick={() => setRoom(null)}>
          <MapIcon size={14} /> Map
        </button>
        {room && <span className="text-xs text-zinc-300">Room: <b>{room}</b></span>}
        <div className="flex-1" />
        <SyncBar tick={syncTick} />
        <span className="text-xs text-zinc-500">{me.user === "local" ? "this PC" : me.user}</span>
        {me.user !== "local" && (
          <button className="btn" title="Sign out" onClick={() => api.logout().then(() => setMe({ ...me, user: null }))}>
            <LogOut size={14} />
          </button>
        )}
      </header>
      <main className="flex-1 min-h-0">
        {room ? (
          <RoomEditor key={room} id={room} onSaved={changed} onOpenRoom={setRoom} />
        ) : (
          <WorldMapView onOpen={setRoom} onChanged={changed} />
        )}
      </main>
    </div>
  );
}
