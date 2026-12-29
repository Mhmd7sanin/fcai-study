import { cn } from "@/lib/utils";

export function LoadingBlock({
  label = "Loading…",
  className,
}: {
  label?: string;
  className?: string;
}) {
  return (
    <div
      role="status"
      aria-live="polite"
      className={cn("animate-pulse py-10 text-center", className)}
    >
      <div className="mx-auto h-3 w-40 rounded-md bg-rule" />
      <div className="mx-auto mt-3 h-3 w-64 rounded-md bg-rule/70" />
      <span className="mt-4 block text-xs tracking-wide text-muted-foreground">{label}</span>
    </div>
  );
}

export function ErrorState({
  title,
  children,
  action,
}: {
  title: string;
  children?: React.ReactNode;
  action?: React.ReactNode;
}) {
  return (
    <div className="mx-auto max-w-md py-16 text-center">
      <p className="eyebrow">Something went wrong</p>
      <h1 className="mt-2 text-2xl text-ink">{title}</h1>
      {children && (
        <div className="mt-3 text-sm leading-relaxed text-ink-soft">{children}</div>
      )}
      {action && <div className="mt-5 flex justify-center gap-2">{action}</div>}
    </div>
  );
}
