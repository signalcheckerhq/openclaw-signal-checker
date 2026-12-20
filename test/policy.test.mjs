import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { createHash } from "node:crypto";
import { l7Problems, fingerprint } from "./policy.mjs";

// Change these only after reviewing a policy change on purpose.
// RAW pins the exact file bytes, so hidden line breaks (U+0085, U+2028, lone CR) or a
// no-break space before "#" can't sneak an endpoint past the semantic checks.
const PINNED = "4e0f44e8bbd2c9152ae486e392cadbc5141f0edfe8c6601a37479439a84f96b9";
const RAW = "13e962f82366667de3f6a29d561e3b7dac3b90949040d85ff685dbe1c6ba9e32";
const rawHash = (b) => createHash("sha256").update(b).digest("hex");
const plainAscii = (b) => [...b].every((x) => x === 0x0a || (x >= 0x20 && x <= 0x7e));

test("the OpenShell policy is exactly the reviewed one", () => {
  const b = readFileSync("openshell/policy.yaml"), y = b.toString("utf8");
  assert.ok(plainAscii(b), "policy must be printable ASCII and \\n only");
  assert.equal(rawHash(b), RAW);
  assert.deepEqual(l7Problems(y), []);
  assert.equal(fingerprint(y), PINNED);
});

for (const f of readdirSync("openshell/l7-attacks")) {
  test(`policy attack edit is caught: ${f}`, () => {
    const b = readFileSync("openshell/l7-attacks/" + f), y = b.toString("utf8");
    assert.notEqual(rawHash(b), RAW);
    assert.ok(!plainAscii(b) || l7Problems(y).length > 0 || fingerprint(y) !== PINNED);
  });
}
