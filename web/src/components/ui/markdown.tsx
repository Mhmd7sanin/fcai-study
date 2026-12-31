import ReactMarkdown from "react-markdown";
import remarkGfm from "remark-gfm";
import { cn } from "@/lib/utils";
import { MarkdownPre } from "./diagram/fence";

/** Renders model answers and explanations (GitHub-flavoured markdown + diagram fences). */
export function Markdown({
  text,
  className,
}: {
  text: string;
  className?: string;
}) {
  return (
    <div className={cn("prose-answer", className)}>
      <ReactMarkdown remarkPlugins={[remarkGfm]} components={{ pre: MarkdownPre }}>
        {text}
      </ReactMarkdown>
    </div>
  );
}
