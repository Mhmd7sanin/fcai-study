import Link from "next/link";
import { buttonVariants } from "@/components/ui/button";

export default function NotFound() {
  return (
    <div className="flex min-h-dvh flex-col items-center justify-center px-6 text-center">
      <p className="eyebrow">404</p>
      <h1 className="mt-2 font-serif text-3xl text-ink">Page not found</h1>
      <p className="mt-2 max-w-md text-sm leading-relaxed text-ink-soft">
        The page you were looking for does not exist or has moved. Pick a subject from the home
        page to continue studying.
      </p>
      <Link href="/" className={buttonVariants({ className: "mt-5" })}>
        All subjects
      </Link>
    </div>
  );
}
