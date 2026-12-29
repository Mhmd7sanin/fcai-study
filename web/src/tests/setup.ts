import "@testing-library/jest-dom/vitest";
import "fake-indexeddb/auto";

// jsdom does not expose structuredClone; Dexie needs it to store records.
if (typeof globalThis.structuredClone !== "function") {
  globalThis.structuredClone = <T>(value: T): T => JSON.parse(JSON.stringify(value)) as T;
}
