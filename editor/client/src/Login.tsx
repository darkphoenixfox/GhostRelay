import { useEffect, useRef, useState } from "react";
import { api } from "./api";

declare global {
  interface Window {
    google?: {
      accounts: {
        id: {
          initialize(o: { client_id: string; callback: (r: { credential: string }) => void }): void;
          renderButton(el: HTMLElement, o: Record<string, unknown>): void;
        };
      };
    };
  }
}

/** Google sign-in (Google Identity Services). The server checks the token
 *  and the email against its allow-list. */
export default function Login({ clientId, onIn }: { clientId: string; onIn: (user: string) => void }) {
  const box = useRef<HTMLDivElement>(null);
  const [error, setError] = useState("");

  useEffect(() => {
    if (!clientId) return;
    const s = document.createElement("script");
    s.src = "https://accounts.google.com/gsi/client";
    s.async = true;
    s.onload = () => {
      window.google!.accounts.id.initialize({
        client_id: clientId,
        callback: (r) => {
          api.login(r.credential).then((x) => onIn(x.user)).catch((e: Error) => setError(e.message));
        },
      });
      if (box.current) window.google!.accounts.id.renderButton(box.current, { theme: "filled_black", size: "large" });
    };
    document.head.appendChild(s);
    return () => s.remove();
  }, [clientId, onIn]);

  return (
    <div className="h-full flex flex-col items-center justify-center gap-4">
      <div className="text-2xl font-bold tracking-[0.3em] text-cyan-400">GHOST RELAY</div>
      <div className="text-sm text-zinc-400">Design editor: sign in to continue</div>
      {clientId ? <div ref={box} /> : <div className="text-sm text-rose-400">Google sign-in isn't set up on this server (GOOGLE_CLIENT_ID).</div>}
      {error && <div className="text-sm text-rose-400">{error}</div>}
    </div>
  );
}
