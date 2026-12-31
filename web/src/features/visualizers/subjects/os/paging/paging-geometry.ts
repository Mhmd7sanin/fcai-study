/**
 * Paging geometry: address splitting + validation (pure arithmetic).
 * Kept separate so paging-machine.ts stays focused on the step machine.
 */
import type { PagingConfig } from "./paging-machine";

export const DEFAULT_CONFIG: PagingConfig = {
  pageSize: 32,
  numPages: 8,
  numFrames: 4,
  pageTable: [1, null, 3, 0, null, 2, null, null],
};

export function offsetBits(pageSize: number): number {
  return Math.log2(pageSize);
}

export function splitAddress(address: number, pageSize: number): { page: number; offset: number } {
  return { page: Math.floor(address / pageSize), offset: address % pageSize };
}

export function physicalAddress(address: number, config: PagingConfig): number | null {
  const { page, offset } = splitAddress(address, config.pageSize);
  const frame = config.pageTable[page];
  return frame === null || frame === undefined ? null : frame * config.pageSize + offset;
}

