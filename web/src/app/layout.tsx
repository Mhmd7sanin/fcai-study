import type { Metadata, Viewport } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: {
    default: "Q-Bank — Exam preparation built from your professor's papers",
    template: "%s · Q-Bank",
  },
  description:
    "Static study platform: original materials, visual study guides, past papers and seeded mock exams. No accounts; all progress stays in your browser.",
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  themeColor: "#f4f0e6",
};

export default function RootLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <html lang="en">
      <body className="min-h-dvh">{children}</body>
    </html>
  );
}
