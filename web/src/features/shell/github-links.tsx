"use client";

/**
 * GitHub credit links (sidebar + site footer).
 *
 * FCAI Study was inspired by and modelled on Yehia's web-study project.
 * Sidebar: only this project's repository + the author's profile, each
 * with a hover explanation; below them an "Inspired by Yehia" line linking
 * to his live site (webtech.yehia.dev). Footer: "Made by @Mhmd7sanin" with
 * the repo icon beside it, inspired-by credit at the far right.
 * Tooltips render through a portal (see portal-tooltip.tsx) so the
 * scrolling sidebar never clips them.
 */
import type { ReactNode } from "react";
import { cn } from "@/lib/utils";
import { Tooltip } from "./portal-tooltip";

export const FCAI_STUDY_REPO_URL = "https://github.com/Mhmd7sanin/fcai-study";
export const MY_PROFILE_URL = "https://github.com/Mhmd7sanin";
export const REFERENCE_SITE_URL = "https://webtech.yehia.dev";

/** GitHub mark (lucide-react no longer ships brand icons). */
function Github({ className }: { className?: string }) {
  return (
    <svg viewBox="0 0 24 24" fill="currentColor" className={className} aria-hidden="true">
      <path d="M12 .297c-6.63 0-12 5.373-12 12 0 5.303 3.438 9.8 8.205 11.385.6.113.82-.258.82-.577 0-.285-.01-1.04-.015-2.04-3.338.724-4.042-1.61-4.042-1.61C4.422 18.07 3.633 17.7 3.633 17.7c-1.087-.744.084-.729.084-.729 1.205.084 1.838 1.236 1.838 1.236 1.07 1.835 2.809 1.305 3.495.998.108-.776.417-1.305.76-1.605-2.665-.3-5.466-1.332-5.466-5.93 0-1.31.465-2.38 1.235-3.22-.135-.303-.54-1.523.105-3.176 0 0 1.005-.322 3.3 1.23.96-.267 1.98-.399 3-.405 1.02.006 2.04.138 3 .405 2.28-1.552 3.285-1.23 3.285-1.23.645 1.653.24 2.873.12 3.176.765.84 1.23 1.91 1.23 3.22 0 4.61-2.805 5.625-5.475 5.92.42.36.81 1.096.81 2.22 0 1.606-.015 2.896-.015 3.286 0 .315.21.69.825.57C20.565 22.092 24 17.592 24 12.297c0-6.627-5.373-12-12-12" />
    </svg>
  );
}

function CreditLink({
  href,
  label,
  tooltip,
  variant,
  children,
}: {
  href: string;
  label: string;
  tooltip: string;
  variant: "row" | "icon";
  children: ReactNode;
}) {
  return (
    <Tooltip label={tooltip} side="top" className={variant === "row" ? "block" : "inline-block"}>
      <a
        href={href}
        target="_blank"
        rel="noreferrer"
        aria-label={tooltip}
        className={cn(
          "inline-flex items-center text-sidebar-foreground transition-colors hover:bg-sidebar-accent hover:text-sidebar-accent-foreground focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-navy/40",
          variant === "row" && "w-full gap-2 rounded-md px-2 py-1.5 text-sm",
          variant === "icon" &&
            "size-8 justify-center rounded-lg border border-border bg-card text-muted-foreground shadow-sm hover:text-foreground",
        )}
      >
        {children}
        <span className="sr-only">{label}</span>
      </a>
    </Tooltip>
  );
}

/** Sidebar "GitHub Links" section, modelled on the reference site's sidebar. */
export function GithubLinks() {
  return (
    <div>
      <p className="px-2 text-[11px] font-semibold tracking-wide text-muted-foreground">
        GitHub Links
      </p>
      <nav aria-label="GitHub links" className="mt-1.5 flex flex-col gap-0.5">
        <CreditLink
          href={FCAI_STUDY_REPO_URL}
          label="GitHub repository"
          tooltip="FCAI Study — this project's source code on GitHub."
          variant="row"
        >
          <Github className="size-4 shrink-0" />
          <span>GitHub repository</span>
        </CreditLink>
        <CreditLink
          href={MY_PROFILE_URL}
          label="@Mhmd7sanin"
          tooltip="Follow @Mhmd7sanin on GitHub for more projects like this."
          variant="row"
        >
          <Github className="size-4 shrink-0" />
          <span>@Mhmd7sanin</span>
        </CreditLink>
      </nav>
      <p className="mt-2 px-2 text-[11px] leading-relaxed text-muted-foreground">
        Inspired by{" "}
        <a
          href={REFERENCE_SITE_URL}
          target="_blank"
          rel="noreferrer"
          title="web-study — the original site FCAI Study was inspired by. Visit Yehia's site."
          className="font-medium text-ink-soft underline-offset-2 hover:underline"
        >
          Yehia (@zzokm)
        </a>
      </p>
    </div>
  );
}

/**
 * Home-footer credits: "Made by @Mhmd7sanin" (clickable profile) with the
 * repository icon beside it on the left; the inspired-by credit at the
 * far right. Rendered as fragments so the footer's flex row places them.
 */
export function FooterCredits() {
  return (
    <>
      <span className="inline-flex flex-wrap items-center gap-2">
        <CreditLink
          href={FCAI_STUDY_REPO_URL}
          label="FCAI Study repository"
          tooltip="FCAI Study on GitHub — star or fork this project."
          variant="icon"
        >
          <Github className="size-4" />
        </CreditLink>
        <p className="text-xs text-muted-foreground">
          Made by{" "}
          <a
            href={MY_PROFILE_URL}
            target="_blank"
            rel="noreferrer"
            title="Follow @Mhmd7sanin on GitHub for more projects like this."
            className="font-medium text-ink-soft underline-offset-2 hover:underline"
          >
            @Mhmd7sanin
          </a>
        </p>
      </span>
      <p className="ml-auto text-xs text-muted-foreground">
        Inspired by{" "}
        <a
          href={REFERENCE_SITE_URL}
          target="_blank"
          rel="noreferrer"
          title="web-study — the original site FCAI Study was inspired by. Visit Yehia's site."
          className="font-medium text-ink-soft underline-offset-2 hover:underline"
        >
          Yehia&rsquo;s web-study
        </a>
      </p>
    </>
  );
}
