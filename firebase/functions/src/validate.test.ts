import { test } from "node:test";
import assert from "node:assert";
import { parseReview } from "./validate";

test("drops swaps to ids that are not allowed alternatives", () => {
  const allowed = new Map([["db_row", new Set(["cable_row"])]]);
  const r = parseReview('prefix {"headline":"h","insights":["a"],"swaps":[{"exerciseId":"db_row","replacementId":"cable_row","reason":"x"},{"exerciseId":"db_row","replacementId":"evil","reason":"y"}]} suffix', allowed);
  assert.equal(r.swaps.length, 1);
  assert.equal(r.swaps[0].replacementId, "cable_row");
});

test("throws on non-json", () => {
  assert.throws(() => parseReview("no json here", new Map()));
});
