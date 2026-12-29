import * as React from "react";
import type { LucideIcon } from "lucide-react";

export function EmptyState({
  icon: Icon,
  title,
  children,
  action,
}: {
  icon: LucideIcon;
  title: string;
  children?: React.ReactNode;
  action?: React.ReactNode;
}) {
  return (
    <div className="rounded-lg border border-dashed border-rule-strong bg-surface/60 px-6 py-10 text-center">
      <Icon className="mx-auto h-6 w-6 text-muted-foreground" aria-hidden="true" />
      <h3 className="mt-3 text-lg text-ink">{title}</h3>
      {children && (
        <div className="mx-auto mt-1.5 max-w-md text-sm leading-relaxed text-ink-soft">
          {children}
        </div>
      )}
      {action && <div className="mt-4 flex justify-center">{action}</div>}
    </div>
  );
}
