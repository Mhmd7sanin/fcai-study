import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Static export for static hosting (no runtime backend)
  output: "export",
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
