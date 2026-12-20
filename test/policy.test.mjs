import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { l7Problems, fingerprint } from "./policy.mjs";

// Change this only after reviewing a policy change on purpose.
const PINNED = "4e0f44e8bbd2c9152ae486e392cadbc5141f0edfe8c6601a37479439a84f96b9";

test("the OpenShell policy is exactly the reviewed one", () => {
  const y = readFileSync("openshell/policy.yaml", "utf8");
  assert.deepEqual(l7Problems(y), []);
  assert.equal(fingerprint(y), PINNED);
});

for (const f of readdirSync("openshell/l7-attacks")) {
  test(`policy attack edit is caught: ${f}`, () => {
    const y = readFileSync("openshell/l7-attacks/" + f, "utf8");
    assert.ok(l7Problems(y).length > 0 || fingerprint(y) !== PINNED);
  });
}
