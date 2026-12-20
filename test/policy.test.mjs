import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { l7Problems } from "./policy.mjs";

test("the OpenShell policy's L7 rules are exactly the pinned ones", () => {
  assert.deepEqual(l7Problems(readFileSync("openshell/policy.yaml", "utf8")), []);
});

for (const f of readdirSync("openshell/l7-attacks")) {
  test(`L7 attack edit is caught: ${f}`, () => {
    assert.ok(l7Problems(readFileSync("openshell/l7-attacks/" + f, "utf8")).length > 0);
  });
}
