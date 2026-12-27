"use client";

import { cn } from "@/lib/utils";

interface MsqOption {
  id: string;
  text: string;
}

interface MsqProps {
  options: MsqOption[];
  selectedOptionIds: string[];
  onToggle: (optionId: string) => void;
  disabled: boolean;
  revealed: boolean;
  correctOptionIds?: string[];
}

export function MsqQuestion({
  options,
  selectedOptionIds,
  onToggle,
  disabled,
  revealed,
  correctOptionIds = [],
}: MsqProps) {
  const correctSet = new Set(correctOptionIds);

  return (
    <div className="space-y-3">
      {options.map((opt) => {
        const isSelected = selectedOptionIds.includes(opt.id);
        const isCorrect = correctSet.has(opt.id);
        const isWrong = revealed && isSelected && !isCorrect;
        const missed = revealed && !isSelected && isCorrect;

        return (
          <label
            key={opt.id}
            className={cn(
              "flex items-center gap-3 rounded-lg border px-4 py-3 transition-colors",
              isSelected
                ? "bg-primary/10 border-primary text-primary"
                : revealed && isCorrect
                  ? "bg-green-50/50 border-green-500/50"
                  : revealed && isWrong
                    ? "bg-red-50/50 border-red-500/50"
                    : revealed && missed
                      ? "bg-amber-50/50 border-amber-500/50"
                      : "border-border hover:bg-accent",
            )}
          >
            <input
              type="checkbox"
              checked={isSelected}
              onChange={() => onToggle(opt.id)}
              disabled={disabled}
              className="rounded text-primary focus:ring-primary"
            />
            <span className="text-left">{opt.text}</span>
            {revealed && isCorrect && <span className="ml-auto text-xs">✓</span>}
            {revealed && isWrong && <span className="ml-auto text-xs">✗</span>}
            {revealed && missed && <span className="ml-auto text-xs">?</span>}
          </label>
        );
      })}
    </div>
  );
}
