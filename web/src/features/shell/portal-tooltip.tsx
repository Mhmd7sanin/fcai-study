"use client";

/**
 * Viewport-fixed tooltip rendered through a portal, so it is never clipped
 * by scrolling ancestors (the sidebar scroll container clips plain CSS
 * tooltips). Shows on hover/focus, hides on leave/blur/scroll/resize.
 */
import { useCallback, useEffect, useRef, useState, type CSSProperties, type ReactNode } from "react";
import { createPortal } from "react-dom";
import { cn } from "@/lib/utils";

type TooltipSide = "top" | "right";

interface TooltipProps {
  label: string;
  side?: TooltipSide;
  className?: string;
  children: ReactNode;
}

export function Tooltip({ label, side = "top", className, children }: TooltipProps) {
  const wrapRef = useRef<HTMLSpanElement>(null);
  const [style, setStyle] = useState<CSSProperties | null>(null);

  const open = useCallback(() => {
    const anchor = wrapRef.current?.firstElementChild as HTMLElement | null;
    const rect = (anchor ?? wrapRef.current)?.getBoundingClientRect();
    if (!rect) return;
    const vw = window.innerWidth;
    const vh = window.innerHeight;
    if (side === "right") {
      const top = Math.min(Math.max(rect.top + rect.height / 2, 24), vh - 24);
      setStyle({ left: rect.right + 10, top, transform: "translateY(-50%)" });
    } else {
      const center = Math.min(Math.max(rect.left + rect.width / 2, 110), Math.max(vw - 110, 110));
      setStyle({ left: center, bottom: vh - rect.top + 8, transform: "translateX(-50%)" });
    }
  }, [side]);

  const close = useCallback(() => setStyle(null), []);

  useEffect(() => {
    if (!style) return;
    const onGone = () => setStyle(null);
    window.addEventListener("scroll", onGone, true);
    window.addEventListener("resize", onGone);
    return () => {
      window.removeEventListener("scroll", onGone, true);
      window.removeEventListener("resize", onGone);
    };
  }, [style !== null]);

  return (
    <span
      ref={wrapRef}
      className={cn("contents", className)}
      onMouseEnter={open}
      onMouseLeave={close}
      onFocus={open}
      onBlur={(e) => {
        if (!e.currentTarget.contains(e.relatedTarget as Node | null)) close();
      }}
    >
      {children}
      {style
        ? createPortal(
            <span
              role="tooltip"
              style={style}
              className="pointer-events-none fixed z-[100] max-w-[calc(100vw-16px)] rounded-lg bg-ink px-2.5 py-1.5 text-[11px] font-medium whitespace-nowrap text-white shadow-lg"
            >
              {label}
            </span>,
            document.body,
          )
        : null}
    </span>
  );
}
