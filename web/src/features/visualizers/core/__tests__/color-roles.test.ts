import { describe, expect, it } from "vitest";
import { TONE_ORDER, toneFor } from "../color-roles";

describe("visualizer process colors", () => {
  it("gives all six supported processes distinct tones before wrapping", () => {
    const tones = Array.from({ length: 6 }, (_, index) => toneFor(index));
    expect(tones).toEqual(TONE_ORDER);
    expect(new Set(tones).size).toBe(6);
    expect(toneFor(6)).toBe(tones[0]);
  });
});
