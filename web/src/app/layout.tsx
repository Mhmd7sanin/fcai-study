import type { Metadata } from "next";
import "./globals.css";

export const metadata: Metadata = {
  title: "Study Platform — Professor-Based Exam Preparation",
  description: "Prepare for university examinations with professor-specific practice and visual study guides.",
};

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html lang="en" suppressHydrationWarning>
      <body>{children}</body>
    </html>
  );
}
