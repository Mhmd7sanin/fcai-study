"use client";

import { cn } from "@/lib/utils";

interface McqProps {
  options: { id: string; text: string }[];
  selectedOptionId: string | null;
  onSelect: (optionId: string) => void;
  disabled: boolean;
  revealed: boolean;
  correctOptionId?: string;
}

export function McqQuestion({
  options,
  selectedOptionId,
  onSelect,
  disabled,
  revealed,
  correctOptionId,
}: McqProps) {
  return (
    <div className="space-y-3">
      {options.map((opt) => {
        const isSelected = selectedOptionId === opt.id;
        const isCorrect = revealed && opt.id === correctOptionId;
        const isWrong = revealed && isSelected && opt.id !== (correctOptionId ?? "");
        return (
          <button
            key={opt.id}
            onClick={() => onSelect(opt.id)}
            disabled={disabled}
            className={cn(
              "w-full text-left rounded-lg border px-4 py-3 text-left transition-colors",
              isSelected
                ? "bg-primary/10 border-primary text-primary"
                : isCorrect
                  ? "bg-green-50/50 border-green-500/50 text-green-800"
                  : isWrong
                    ? "bg-red-50/50 border-red-500/50 text-red-800"
                    : "border-border text-foreground hover:bg-accent",
            )}
          >
            <span className="font-medium">{opt.id.toUpperCase()}.</span>{" "}
            {opt.text}
            {revealed && isCorrect && <span className="ml-2 text-xs">✓</span>}
            {revealed && isWrong && <span className="ml-2 text-xs">✗</span>}
          </button>
        );
      })}
    </div>
  );
}
