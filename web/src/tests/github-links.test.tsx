import { fireEvent, render, screen } from "@testing-library/react";
import { describe, expect, it } from "vitest";
import {
  FCAI_STUDY_REPO_URL,
  FooterCredits,
  GithubLinks,
  MY_PROFILE_URL,
  REFERENCE_SITE_URL,
} from "@/features/shell/github-links";

describe("GitHub credit links", () => {
  it("sidebar lists only my repo + my profile, with Yehia credited below via his site", () => {
    const { container } = render(<GithubLinks />);
    const hrefs = [...container.querySelectorAll("a")].map((a) => a.getAttribute("href"));
    expect(hrefs).toContain(FCAI_STUDY_REPO_URL);
    expect(hrefs).toContain(MY_PROFILE_URL);
    expect(hrefs).toContain(REFERENCE_SITE_URL);
    expect(hrefs).not.toContain("https://github.com/zzokm/web-study");
    expect(screen.getByText("GitHub Links")).toBeInTheDocument();
    expect(screen.getAllByText("@Mhmd7sanin").length).toBeGreaterThan(0);
    // Hover/focus reveals the portal tooltip (never clipped by the sidebar).
    fireEvent.focus(screen.getByRole("link", { name: /Follow @Mhmd7sanin/ }));
    expect(screen.getByRole("tooltip")).toHaveTextContent(
      "Follow @Mhmd7sanin on GitHub for more projects like this.",
    );
    expect(screen.getByText(/Inspired by/)).toBeInTheDocument();
    expect(screen.getAllByText(/Yehia/).length).toBeGreaterThan(0);
  });

  it("footer credits my repo icon plus the inspired-by site link", () => {
    const { container } = render(<FooterCredits />);
    const hrefs = [...container.querySelectorAll("a")].map((a) => a.getAttribute("href"));
    expect(hrefs).toContain(FCAI_STUDY_REPO_URL);
    expect(hrefs).toContain(MY_PROFILE_URL);
    expect(hrefs).toContain(REFERENCE_SITE_URL);
    expect(hrefs).not.toContain("https://github.com/zzokm/web-study");
    expect(screen.getAllByText(/web-study/).length).toBeGreaterThan(0);
    expect(screen.getByText(/Made by/)).toBeInTheDocument();
    fireEvent.focus(screen.getByRole("link", { name: /FCAI Study on GitHub/ }));
    expect(screen.getByRole("tooltip")).toHaveTextContent(
      "FCAI Study on GitHub — star or fork this project.",
    );
  });

});
