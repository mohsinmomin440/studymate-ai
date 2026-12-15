import { HttpError } from "./errors.ts";

export function assertNonEmptyString(
  val: unknown,
  field: string,
  maxLen = 4000,
): string {
  if (typeof val !== "string" || val.trim().length === 0) {
    throw new HttpError(400, "validation_error", `${field} is required.`);
  }
  const trimmed = val.trim();
  if (trimmed.length > maxLen) {
    throw new HttpError(
      400,
      "validation_error",
      `${field} exceeds maximum length of ${maxLen} characters.`,
    );
  }
  return trimmed;
}

export function assertOptionalString(
  val: unknown,
  maxLen = 1000,
): string | undefined {
  if (val === undefined || val === null) return undefined;
  if (typeof val !== "string") {
    throw new HttpError(400, "validation_error", "Expected string value.");
  }
  const trimmed = val.trim();
  return trimmed.length === 0 ? undefined : trimmed.slice(0, maxLen);
}

export function assertNumberInRange(
  val: unknown,
  field: string,
  min: number,
  max: number,
  fallback?: number,
): number {
  if (val === undefined || val === null) {
    if (fallback !== undefined) return fallback;
    throw new HttpError(400, "validation_error", `${field} is required.`);
  }
  const num = Number(val);
  if (!Number.isFinite(num) || num < min || num > max) {
    throw new HttpError(
      400,
      "validation_error",
      `${field} must be between ${min} and ${max}.`,
    );
  }
  return num;
}

export function assertStringArray(
  val: unknown,
  maxItems = 25,
  itemMaxLen = 120,
): string[] {
  if (!Array.isArray(val)) return [];
  return val
    .filter((v): v is string => typeof v === "string" && v.trim().length > 0)
    .slice(0, maxItems)
    .map((v) => v.trim().slice(0, itemMaxLen));
}

export function chunkText(text: string, chunkChars = 1100, overlap = 150): string[] {
  const normalized = text.replace(/\s+/g, " ").trim();
  if (!normalized) return [];
  const chunks: string[] = [];
  let start = 0;
  while (start < normalized.length) {
    const end = Math.min(normalized.length, start + chunkChars);
    chunks.push(normalized.slice(start, end));
    if (end >= normalized.length) break;
    start = Math.max(0, end - overlap);
  }
  return chunks.slice(0, 60);
}
