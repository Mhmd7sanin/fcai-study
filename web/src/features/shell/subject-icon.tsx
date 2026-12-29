import {
  BookOpen,
  Cpu,
  Database,
  Layers,
  Network,
  Terminal,
  type LucideIcon,
} from "lucide-react";
import type { Subject } from "@/lib/types";

const ICONS: Record<NonNullable<Subject["icon"]>, LucideIcon> = {
  cpu: Cpu,
  layers: Layers,
  book: BookOpen,
  terminal: Terminal,
  database: Database,
  network: Network,
};

export interface Accent {
  text: string;
  wash: string;
  border: string;
  solid: string;
}

const ACCENTS: Record<NonNullable<Subject["accent"]>, Accent> = {
  navy: { text: "text-navy", wash: "bg-navy-wash", border: "border-navy/25", solid: "bg-navy" },
  rust: { text: "text-rust", wash: "bg-rust-wash", border: "border-rust/25", solid: "bg-rust" },
  moss: { text: "text-moss", wash: "bg-moss-wash", border: "border-moss/25", solid: "bg-moss" },
  gold: { text: "text-gold", wash: "bg-gold-wash", border: "border-gold/25", solid: "bg-gold" },
};

export function SubjectIcon({
  subject,
  className,
}: {
  subject: Subject;
  className?: string;
}) {
  const Icon = ICONS[subject.icon ?? "book"] ?? BookOpen;
  return <Icon className={className} aria-hidden="true" />;
}

export function subjectAccent(subject: Subject): Accent {
  return ACCENTS[subject.accent ?? "navy"] ?? ACCENTS.navy;
}
