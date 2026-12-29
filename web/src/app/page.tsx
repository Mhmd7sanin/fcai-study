import { getSubjects } from "@/lib/content";
import { SubjectCard } from "@/features/home/subject-card";
import { BackupDialog } from "@/features/portability/backup-dialog";

export default function HomePage() {
  const subjects = getSubjects();
  const semester = subjects[0]?.semester ?? "";
  const year = subjects[0]?.academicYear ?? "";

  return (
    <div className="flex min-h-dvh flex-col">
      <a href="#main" className="skip-link">
        Skip to content
      </a>
      <header className="border-b border-border bg-card">
        <div className="mx-auto w-full max-w-5xl px-6 pb-10 pt-12 sm:pt-14">
          <p className="eyebrow">
            Faculty of Computers &amp; Artificial Intelligence · Year {year}
          </p>
          <h1 className="mt-2 text-5xl font-semibold leading-none tracking-tight text-foreground">
            Q-Bank
          </h1>
          <p className="mt-4 max-w-xl text-[15px] leading-relaxed text-muted-foreground">
            Study from your professor&rsquo;s own material — untouched papers, original study
            guides, and timed mocks built from the real exam structure.
          </p>
        </div>
      </header>

      <main id="main" className="mx-auto w-full max-w-5xl flex-1 px-6 py-10">
        <div className="flex flex-wrap items-baseline justify-between gap-2 border-b border-border pb-3">
          <h2 className="text-2xl font-semibold tracking-tight text-foreground">Subjects</h2>
          <p className="text-[11px] uppercase tracking-[0.14em] text-muted-foreground">
            {semester} · Cairo time
          </p>
        </div>

        <div className="mt-6 grid gap-5 md:grid-cols-2">
          {subjects.map((subject) => (
            <SubjectCard key={subject.id} subject={subject} />
          ))}
        </div>

        <section
          aria-label="How this works"
          className="mt-12 grid gap-6 border-t border-rule pt-6 text-[13px] leading-relaxed text-ink-soft sm:grid-cols-3"
        >
          <div>
            <h3 className="font-serif text-base text-ink">Built from the source</h3>
            <p className="mt-1">
              Papers, lectures, labs and the textbook stay exactly as distributed — kept
              apart from the original study guides.
            </p>
          </div>
          <div>
            <h3 className="font-serif text-base text-ink">Exams that feel real</h3>
            <p className="mt-1">
              Past papers run as timed simulations with per-question timing. Mocks are
              generated from the exam blueprint with a fixed seed.
            </p>
          </div>
          <div>
            <h3 className="font-serif text-base text-ink">Private by design</h3>
            <p className="mt-1">
              No accounts, no analytics. Attempts live in this browser only and can be
              exported as a backup file.
            </p>
          </div>
        </section>
      </main>

      <footer className="border-t border-rule">
        <div className="mx-auto flex w-full max-w-5xl flex-wrap items-center justify-between gap-3 px-6 py-4 text-xs text-muted-foreground">
          <p>Q-Bank · FCAI Year {year} · {semester}</p>
          <BackupDialog label="Backup & restore progress" />
        </div>
      </footer>
    </div>
  );
}
