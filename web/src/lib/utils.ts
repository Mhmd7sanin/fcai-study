import { clsx, type ClassValue } from "clsx";
import { twMerge } from "tailwind-merge";

export function cn(...inputs: ClassValue[]): string {
  return twMerge(clsx(inputs));
}

/** Strip trailing slashes so route comparisons are stable under `trailingSlash: true`. */
export function normalizePath(pathname: string): string {
  if (!pathname || pathname === "/") return "/";
  return pathname.replace(/\/+$/, "");
}

export function pad2(n: number): string {
  return String(n).padStart(2, "0");
}

/** "1h 02m 03s" / "2m 05s" / "45s" */
export function formatDuration(ms: number): string {
  const total = Math.max(0, Math.floor(ms / 1000));
  const h = Math.floor(total / 3600);
  const m = Math.floor((total % 3600) / 60);
  const s = total % 60;
  if (h > 0) return `${h}h ${pad2(m)}m ${pad2(s)}s`;
  if (m > 0) return `${m}m ${pad2(s)}s`;
  return `${s}s`;
}

/** "02:05" or "1:02:05" */
export function formatClock(ms: number): string {
  const total = Math.max(0, Math.floor(ms / 1000));
  const h = Math.floor(total / 3600);
  const m = Math.floor((total % 3600) / 60);
  const s = total % 60;
  return h > 0 ? `${h}:${pad2(m)}:${pad2(s)}` : `${pad2(m)}:${pad2(s)}`;
}

export function formatCountdown(ms: number): string {
  const total = Math.max(0, Math.floor(ms / 1000));
  const days = Math.floor(total / 86400);
  const h = Math.floor((total % 86400) / 3600);
  const m = Math.floor((total % 3600) / 60);
  const s = total % 60;
  return days > 0
    ? `${days}d ${pad2(h)}:${pad2(m)}:${pad2(s)}`
    : `${pad2(h)}:${pad2(m)}:${pad2(s)}`;
}

const DATE_FMT = (timezone: string) =>
  new Intl.DateTimeFormat("en-GB", {
    timeZone: timezone || "Africa/Cairo",
    weekday: "short",
    day: "numeric",
    month: "short",
    year: "numeric",
  });

const TIME_FMT = (timezone: string) =>
  new Intl.DateTimeFormat("en-GB", {
    timeZone: timezone || "Africa/Cairo",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  });

export function formatExamDate(iso: string | null | undefined, timezone: string): string {
  if (!iso) return "Date not announced";
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return "Date not announced";
  return `${DATE_FMT(timezone).format(d)} · ${TIME_FMT(timezone).format(d)}`;
}

export function formatDateTime(ms: number, timezone = "Africa/Cairo"): string {
  const d = new Date(ms);
  return `${DATE_FMT(timezone).format(d)} ${TIME_FMT(timezone).format(d)}`;
}

export function formatShortDate(ms: number, timezone = "Africa/Cairo"): string {
  return DATE_FMT(timezone).format(new Date(ms));
}

export function pluralize(count: number, singular: string, plural?: string): string {
  return `${count} ${count === 1 ? singular : (plural ?? singular + "s")}`;
}

export function percent(part: number, whole: number): number {
  if (!whole) return 0;
  return Math.round((part / whole) * 1000) / 10;
}
