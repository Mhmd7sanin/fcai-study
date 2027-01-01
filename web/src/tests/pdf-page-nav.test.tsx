import { fireEvent, render, screen } from "@testing-library/react";
import { describe, expect, it, vi } from "vitest";
import type { PluginRegistry } from "@embedpdf/react-pdf-viewer";
import { PdfPageNav } from "@/features/viewer/pdf-page-nav";

function fakeRegistry(initialPage = 3, total = 1024) {
  const state = { page: initialPage, total, pageCb: null as null | (() => void) };
  const scope = {
    getCurrentPage: () => state.page,
    getTotalPages: () => state.total,
    scrollToPage: vi.fn(({ pageNumber }: { pageNumber: number }) => {
      state.page = pageNumber;
      state.pageCb?.();
    }),
    scrollToNextPage: vi.fn(() => {
      state.page = Math.min(state.total, state.page + 1);
      state.pageCb?.();
    }),
    scrollToPreviousPage: vi.fn(() => {
      state.page = Math.max(1, state.page - 1);
      state.pageCb?.();
    }),
    onPageChange: (cb: () => void) => {
      state.pageCb = cb;
      return () => { state.pageCb = null; };
    },
    onLayoutReady: () => () => {},
  };
  const capability = {
    ...scope,
    forDocument: () => scope,
  };
  const registry = {
    getPlugin: () => ({ provides: () => capability }),
  } as unknown as PluginRegistry;
  return { registry, scope, state };
}

describe("PdfPageNav (viewer header control)", () => {
  it("shows current/total and navigates prev/next via the scroll plugin", () => {
    const { registry, scope } = fakeRegistry(3, 1024);
    render(<PdfPageNav registry={registry} documentId="doc-1" />);

    const input = screen.getByLabelText("Page number");
    expect(input).toHaveValue("3");
    expect(screen.getByText("/ 1024")).toBeInTheDocument();

    fireEvent.click(screen.getByRole("button", { name: "Next page" }));
    expect(scope.scrollToNextPage).toHaveBeenCalledTimes(1);
    expect(input).toHaveValue("4");

    fireEvent.click(screen.getByRole("button", { name: "Previous page" }));
    expect(scope.scrollToPreviousPage).toHaveBeenCalledTimes(1);
    expect(input).toHaveValue("3");
  });

  it("jumps to a typed page on Enter and clamps to the document bounds", () => {
    const { registry, scope } = fakeRegistry(1, 10);
    render(<PdfPageNav registry={registry} documentId="doc-1" />);
    const input = screen.getByLabelText("Page number");

    fireEvent.change(input, { target: { value: "7" } });
    fireEvent.keyDown(input, { key: "Enter" });
    expect(scope.scrollToPage).toHaveBeenCalledWith({ pageNumber: 7, behavior: "smooth" });

    fireEvent.change(input, { target: { value: "9999" } });
    fireEvent.keyDown(input, { key: "Enter" });
    expect(scope.scrollToPage).toHaveBeenCalledWith({ pageNumber: 10, behavior: "smooth" });
  });

  it("disables prev at first page and next at last page", () => {
    const first = fakeRegistry(1, 5);
    const { rerender } = render(<PdfPageNav registry={first.registry} documentId="d" />);
    expect(screen.getByRole("button", { name: "Previous page" })).toBeDisabled();
    expect(screen.getByRole("button", { name: "Next page" })).toBeEnabled();

    const last = fakeRegistry(5, 5);
    rerender(<PdfPageNav registry={last.registry} documentId="d" />);
    expect(screen.getByRole("button", { name: "Next page" })).toBeDisabled();
  });

  it("renders disabled placeholders before the document loads", () => {
    render(<PdfPageNav registry={null} documentId={null} />);
    expect(screen.getByText("/ —")).toBeInTheDocument();
    expect(screen.getByRole("button", { name: "Next page" })).toBeDisabled();
  });
});
