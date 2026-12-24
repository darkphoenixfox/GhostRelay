import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

// BASE: where the editor is served ("/" locally, "/gr-editor/" on the NAS).
const base = (process.env.BASE ?? "/").replace(/\/?$/, "/");

export default defineConfig({
  base,
  plugins: [react()],
  server: {
    port: 5173,
    // Preserve the browser Host so the room-art POST origin check also works in dev.
    proxy: { [`${base}api`]: { target: "http://localhost:8090", changeOrigin: false } },
  },
  build: { chunkSizeWarningLimit: 2000 },
});
