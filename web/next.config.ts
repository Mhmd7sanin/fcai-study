import path from "node:path";
import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // The repo has a root lockfile for tooling; pin the workspace root to web/.
  turbopack: {
    root: path.resolve(process.cwd()),
  },
  // Allow the dev HMR websocket when the app is opened via 127.0.0.1 or the LAN IP.
  allowedDevOrigins: ["127.0.0.1", "localhost"],
  // Static export for static hosting (no runtime backend)
  output: "export",
  // Emit folder/index.html URLs so static hosts and relative links behave predictably
  trailingSlash: true,
  // Disable image optimization for static export
  images: {
    unoptimized: true,
  },
  // Strict TypeScript
  typescript: {
    ignoreBuildErrors: false,
  },
};

export default nextConfig;
