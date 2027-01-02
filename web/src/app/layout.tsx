import type { Metadata, Viewport } from "next";
import { Suspense } from "react";
import { Bricolage_Grotesque } from "next/font/google";
import { SubjectActivityTracker } from "@/features/shell/subject-activity-tracker";
import "./globals.css";

const bricolageGrotesque = Bricolage_Grotesque({
  variable: "--font-bricolage-grotesque",
  subsets: ["latin"],
});

export const metadata: Metadata = {
  title: {
    default: "FCAI Study — Exam preparation built from your professor's papers",
    template: "%s · FCAI Study",
  },
  description:
    "Static study platform: original materials, visual study guides, past papers and seeded mock exams. No accounts; all progress stays in your browser.",
};

export const viewport: Viewport = {
  width: "device-width",
  initialScale: 1,
  themeColor: "#f9f9f9",
};

export default function RootLayout({
  children,
}: Readonly<{ children: React.ReactNode }>) {
  return (
    <html
      lang="en"
      data-scroll-behavior="smooth"
      className={`${bricolageGrotesque.variable} antialiased`}
    >
      <body className="min-h-dvh font-sans">
        <Suspense fallback={null}>
          <SubjectActivityTracker />
        </Suspense>
        {children}
      </body>
    </html>
  );
}
