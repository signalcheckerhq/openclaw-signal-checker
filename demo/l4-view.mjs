// Prints an L4 view of an OpenShell policy for openshell-prover: same files,
// Landlock, process and binaries, but each endpoint reduced to host + port.
// (The prover does not model MCP tool rules; it reports "unsupported" for them.)
import fs from "node:fs";
const src = fs.readFileSync(process.argv[2], "utf8").split("\n");
const out = []; let skip = false, skipIndent = 0;
for (const line of src) {
  const ind = line.length - line.trimStart().length;
  if (skip && line.trim() && ind <= skipIndent) skip = false;
  if (skip) continue;
  const m = line.match(/^(\s*)(path|protocol|enforcement|access|mcp|rules|deny_rules|allow_encoded_slash):/);
  if (m && !/^\s*- \{ path:/.test(line)) { skip = /:\s*$/.test(line); skipIndent = m[1].length; continue; }
  out.push(line);
}
process.stdout.write(out.join("\n"));
