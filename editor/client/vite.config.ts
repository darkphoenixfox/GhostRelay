import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";

// BASE: where the editor is served ("/" locally, "/gr-editor/" on the NAS).
const base = (process.env.BASE ?? "/").replace(/\/?$/, "/");

export default defineConfig({
  base,
  plugins: [react()],
  server: { port: 5173, proxy: { [`${base}api`]: "http://localhost:8090" } },
  build: { chunkSizeWarningLimit: 2000 },
});
