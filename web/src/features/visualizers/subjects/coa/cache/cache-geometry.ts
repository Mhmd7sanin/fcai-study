/**
 * Cache geometry: address splitting + validation (pure arithmetic).
 * Kept separate so cache-machine.ts stays focused on the step machine.
 */
import type { CacheConfig } from "./cache-machine";

export const MEMORY_BYTES = 1024;

export function numSets(config: CacheConfig): number {
  return config.sizeBytes / (config.blockSize * config.ways);
}

export function splitCacheAddress(address: number, config: CacheConfig) {
  const offsetBits = Math.log2(config.blockSize);
  const indexBits = Math.log2(numSets(config));
  const offset = address % config.blockSize;
  const blockNumber = Math.floor(address / config.blockSize);
  const index = numSets(config) === 1 ? 0 : blockNumber % numSets(config);
  const tag = Math.floor(blockNumber / numSets(config));
  return { tag, index, offset, blockNumber, offsetBits, indexBits };
}

export function validateCacheAddress(address: number): string | null {
  if (!Number.isInteger(address) || address < 0) return "Address must be a whole number ≥ 0.";
  if (address >= MEMORY_BYTES) return `Address must be below ${MEMORY_BYTES} (the visualized memory size).`;
  return null;
}

export function validateCacheConfig(config: CacheConfig): string | null {
  if (config.blockSize * config.ways > config.sizeBytes) return "One set cannot be larger than the whole cache.";
  const sets = numSets(config);
  if (!Number.isInteger(sets) || sets < 1) return "Size must divide evenly into block size × ways.";
  return null;
}

