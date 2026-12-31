import path from "node:path";
import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // The repo has a root lockfile for tooling; pin the workspace root to web/.
  turbopack: {
    root: path.resolve(process.cwd()),
  },
  // Allow the dev HMR websocket when the app is opened via 127.0.0.1 or the LAN IP.
  allowedDevOrigins: ["127.0.0.1", "localhost"],
  // Static export for production builds/static hosting (no runtime backend).
  // In `next dev` run the normal server: output:"export" makes dev enforce
  // generateStaticParams and 500 on removed/unknown dynamic URLs, whereas the
  // normal dev server renders the page's notFound() boundary (clean 404).
  output: process.env.NODE_ENV === "production" ? "export" : undefined,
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
