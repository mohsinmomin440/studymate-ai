import {
  assertNonEmptyString,
  assertNumberInRange,
  assertStringArray,
  chunkText,
} from "../_shared/validation.ts";

function assert(condition: boolean, message: string) {
  if (!condition) throw new Error(message);
}

// Validation tests runnable under Deno (`deno test`) or Node TS runner.
export function runValidationTests() {
  assert(assertNonEmptyString("  hello  ", "q") === "hello", "trims string");

  let threw = false;
  try {
    assertNonEmptyString("   ", "q");
  } catch {
    threw = true;
  }
  assert(threw, "rejects blank string");

  assert(assertNumberInRange(5, "count", 1, 10) === 5, "accepts in range");

  let outOfRange = false;
  try {
    assertNumberInRange(99, "count", 1, 10);
  } catch {
    outOfRange = true;
  }
  assert(outOfRange, "rejects out of range number");

  const chunks = chunkText("a ".repeat(1500), 1000, 100);
  assert(chunks.length >= 2, "chunks long document text cleanly");

  const arr = assertStringArray([" DBMS ", "", 42, "OS"]);
  assert(arr.length === 2 && arr[0] === "DBMS", "filters string arrays safely");
}

// Works under both Deno (`deno run`/`deno test`) and Node 24 TS execution.
runValidationTests();
console.log("Edge validation unit tests passed.");
