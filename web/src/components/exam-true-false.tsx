"use client";

import { cn } from "@/lib/utils";

interface TrueFalseProps {
  selectedOptionId: string | null;
  onSelect: (optionId: string) => void;
  disabled: boolean;
  revealed: boolean;
  correctAnswer?: boolean;
}

export function TrueFalseQuestion({
  selectedOptionId,
  onSelect,
  disabled,
  revealed,
  correctAnswer,
}: TrueFalseProps) {
  const correctId = correctAnswer ? "true" : "false";

  const options = [
    { id: "true", label: "True" },
    { id: "false", label: "False" },
  ];

  return (
    <div className="space-y-3">
      {options.map((opt) => {
        const isSelected = selectedOptionId === opt.id;
        const isCorrect = revealed && opt.id === correctId;
        const isWrong = revealed && isSelected && opt.id !== correctId;
        return (
          <button
            key={opt.id}
            onClick={() => onSelect(opt.id)}
            disabled={disabled}
            className={cn(
              "w-full text-left rounded-lg border px-4 py-3 transition-colors",
              isSelected
                ? "bg-primary/10 border-primary text-primary"
                : isCorrect
                  ? "bg-green-50/50 border-green-500/50 text-green-800"
                  : isWrong
                    ? "bg-red-50/50 border-red-500/50 text-red-800"
                    : "border-border text-foreground hover:bg-accent",
            )}
          >
            {opt.label}
            {revealed && isCorrect && <span className="ml-2 text-xs">✓</span>}
            {revealed && isWrong && <span className="ml-2 text-xs">✗</span>}
          </button>
        );
      })}
    </div>
  );
}
