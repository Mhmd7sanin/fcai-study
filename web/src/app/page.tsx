import Link from "next/link";
import { BookOpen, GraduationCap, ShieldCheck, Clock } from "lucide-react";
import { cn } from "@/lib/utils";

const SUBJECTS = [
  {
    id: "computer-architecture",
    name: "Computer Architecture and Organization",
    shortName: "CAO",
    description:
      "Computer organization, MIPS assembly, processor design, pipelining, and hazards.",
    icon: <GraduationCap className="w-8 h-8" />,
    status: "available" as const,
    examDate: "2027-01-15T10:00:00+02:00",
  },
  {
    id: "operating-systems",
    name: "Operating Systems",
    shortName: "OS",
    description:
      "Processes, threads, memory management, concurrency, and file systems.",
    icon: <ShieldCheck className="w-8 h-8" />,
    status: "coming-soon" as const,
    examDate: null,
  },
] as const;

export default function HomePage() {
  return (
    <div className="min-h-screen bg-background">
      <nav className="border-b border-border px-4 py-4">
        <div className="container flex items-center justify-between">
          <div className="flex items-center gap-2">
            <BookOpen className="w-5 h-5 text-muted-foreground" />
            <span className="text-sm font-medium tracking-tight uppercase letter-spacing-tight">
              Study Platform
            </span>
          </div>
        </div>
      </nav>

      <main className="container py-12">
        <div className="text-center mb-12">
          <h1 className="text-4xl font-serif font-bold text-foreground tracking-tight mb-4">
            Select your subject
          </h1>
          <p className="text-muted-foreground text-lg">
            Prepare for your professor&apos;s examinations with visual study guides
            and realistic exam practice.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 gap-6 max-w-4xl mx-auto">
          {SUBJECTS.map((subject) => {
            const disabled = subject.status !== "available";
            return (
              <Link
                key={subject.id}
                href={disabled ? "#" : `/subjects/${subject.id}`}
                className={cn(
                  "group relative flex flex-col rounded-lg border border-border bg-card p-6 hover:border-primary/50 transition-colors",
                  disabled && "opacity-60 pointer-events-none",
                )}
              >
                <div className="flex items-center gap-3 mb-4">
                  <div
                    className={cn(
                      "flex-shrink-0 w-10 h-10 rounded-lg flex items-center justify-center border border-border",
                      disabled ? "border-muted" : "border-primary bg-primary/10",
                    )}
                  >
                    {subject.icon}
                  </div>
                  {disabled && (
                    <div className="ml-2 flex h-8 w-8 items-center justify-center rounded-full bg-muted">
                      <Clock className="w-3.5 h-3.5 text-muted-foreground" />
                    </div>
                  )}
                </div>
                <h2 className="text-xl font-serif font-semibold text-foreground group-hover:text-primary transition-colors">
                  {subject.name}
                </h2>
                <p className="text-sm text-muted-foreground mt-2 line-clamp-2">
                  {subject.description}
                </p>

                <div className="mt-auto flex items-center justify-between pt-4 border-t border-border">
                  <span className="text-xs font-medium uppercase tracking-wider">
                    {disabled
                      ? "Coming soon"
                      : subject.examDate
                        ? "Final exam · Jan 15, 2027"
                        : "Final exam"}
                  </span>
                  {!disabled && (
                    <span className="text-xs font-medium text-primary">
                      Open subject &rarr;
                    </span>
                  )}
                </div>

                {disabled && (
                  <div className="absolute inset-0 bg-background/80 backdrop-blur-sm flex items-center justify-center rounded-lg pointer-events-none">
                    <span className="text-xs font-medium text-muted-foreground uppercase tracking-wider">
                      Coming soon
                    </span>
                  </div>
                )}
              </Link>
            );
          })}
        </div>

        <div className="mt-16 border-t border-border pt-8 text-center">
          <p className="text-xs text-muted-foreground uppercase tracking-widest">
            No accounts &bull; No tracking &bull; Local progress only
          </p>
        </div>
      </main>
    </div>
  );
}
