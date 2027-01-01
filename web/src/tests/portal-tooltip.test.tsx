import { fireEvent, render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import { Tooltip } from "@/features/shell/portal-tooltip";

describe("portal Tooltip", () => {
  it("shows on focus and hides on scroll (sidebar scroll containers)", () => {
    render(
      <Tooltip label="Collapse sidebar (Ctrl+B)" side="right">
        <button type="button">toggle</button>
      </Tooltip>,
    );
    expect(screen.queryByRole("tooltip")).toBeNull();

    fireEvent.focus(screen.getByRole("button", { name: "toggle" }));
    expect(screen.getByRole("tooltip")).toHaveTextContent("Collapse sidebar (Ctrl+B)");

    fireEvent.scroll(window);
    expect(screen.queryByRole("tooltip")).toBeNull();
  });

  it("shows on hover and hides on leave", () => {
    render(
      <Tooltip label="Above the link" side="top">
        <a href="https://example.com">link</a>
      </Tooltip>,
    );
    fireEvent.mouseEnter(screen.getByRole("link", { name: "link" }));
    expect(screen.getByRole("tooltip")).toHaveTextContent("Above the link");
    fireEvent.mouseLeave(screen.getByRole("link", { name: "link" }).parentElement!);
    expect(screen.queryByRole("tooltip")).toBeNull();
  });
});
