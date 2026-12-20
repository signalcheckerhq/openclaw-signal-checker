// The L7 part of the OpenShell policy, pinned. openshell-prover doesn't model MCP rules yet, so this check
// catches the edits it can't see (an extra tool, a wider method, a bigger body limit, dropping protocol: mcp).
export function l7Problems(yaml) {
  const p = [], has = (re, msg) => { if (!re.test(yaml)) p.push(msg); };
  has(/^\s*protocol: mcp\s*$/m, "protocol: mcp is missing");
  has(/^\s*enforcement: enforce\s*$/m, "enforcement: enforce is missing");
  has(/^\s*path: \/mcp\s*$/m, "path must be /mcp");
  has(/^\s*method: tools\/call\s*$/m, "the only allowed method must be tools/call");
  has(/max_body_bytes: 8192\s*$/m, "max_body_bytes must be 8192");
  has(/compatibility: hard_requirement/, "landlock must be hard_requirement");
  const tools = (yaml.match(/any: \[([^\]]*)\]/) || [, ""])[1].split(",").map((s) => s.trim()).filter(Boolean).sort().join(",");
  if (tools !== "check_signal_call,leverage_survival,liquidation_price,position_size") p.push("tool list changed: " + tools);
  const hosts = [...yaml.matchAll(/^\s*- host: (\S+)/gm)].map((m) => m[1]);
  if (hosts.join() !== "signalcheckerhq.org") p.push("hosts changed: " + hosts.join());
  const bins = [...yaml.matchAll(/path: (\/[^\s}]+)\s*}/g)].map((m) => m[1]);
  if (bins.join() !== "/usr/local/bin/node") p.push("binaries changed: " + bins.join());
  if (/^\s*-\s*name:/m.test(yaml.split("binaries:")[1] || "")) p.push("block-form binaries are not allowed");
  return p;
}

// Exact pin: the policy with comments and blank lines removed must match this fingerprint. Any edit (a second allow
// rule, a value hidden behind a comment, root user, a wider path, another binary or host) fails until a person
// reviews it and updates the fingerprint here on purpose.
import { createHash } from "node:crypto";
export const normalized = (yaml) => yaml.split("\n").map((l) => l.replace(/\s+#.*$/, "").replace(/^\s*#.*$/, "").trimEnd()).filter(Boolean).join("\n");
export const fingerprint = (yaml) => createHash("sha256").update(normalized(yaml)).digest("hex");
