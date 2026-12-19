// A scripted OpenAI-compatible model used ONLY to dry-run the sandbox plumbing
// in CI at $0. It is not used for the real demo, which runs a real model.
// It replays a fixed list of shell commands through OpenClaw's `exec` tool,
// one per turn, then answers with the last tool output.
import http from "node:http";
const steps = JSON.parse(process.env.MOCK_STEPS || "[]");
const log = (...a) => console.error("[mock]", ...a);
http.createServer(async (req, res) => {
  let body = ""; for await (const c of req) body += c;
  if (req.method === "GET") { res.end(JSON.stringify({ data: [{ id: "mock", object: "model" }] })); return; }
  const j = JSON.parse(body || "{}");
  const msgs = j.messages || [];
  const done = msgs.filter((m) => m.role === "tool").length;
  const last = [...msgs].reverse().find((m) => m.role === "tool");
  const toolNames = (j.tools || []).map((t) => t.function?.name);
  if (last) log("tool result:", (typeof last.content === "string" ? last.content : JSON.stringify(last.content)).slice(0, 1200).replace(/\n/g, " | "));
  log("turn", done, "tools:", toolNames.slice(0, 12).join(","), "stream:", !!j.stream);
  let msg;
  if (done < steps.length) {
    msg = { role: "assistant", content: null, tool_calls: [{ id: "call_" + done, type: "function", function: { name: "exec", arguments: JSON.stringify({ command: steps[done] }) } }] };
  } else {
    const t = typeof last?.content === "string" ? last.content : JSON.stringify(last?.content ?? "");
    msg = { role: "assistant", content: "Mock run finished. Last tool output:\n" + t.slice(0, 1500) };
  }
  const finish = msg.tool_calls ? "tool_calls" : "stop";
  if (j.stream) {
    res.writeHead(200, { "content-type": "text/event-stream" });
    const delta = msg.tool_calls
      ? { role: "assistant", tool_calls: msg.tool_calls.map((c, i) => ({ index: i, ...c })) }
      : { role: "assistant", content: msg.content };
    res.write(`data: ${JSON.stringify({ id: "x", object: "chat.completion.chunk", model: "mock", choices: [{ index: 0, delta, finish_reason: null }] })}\n\n`);
    res.write(`data: ${JSON.stringify({ id: "x", object: "chat.completion.chunk", model: "mock", choices: [{ index: 0, delta: {}, finish_reason: finish }], usage: { prompt_tokens: 1, completion_tokens: 1, total_tokens: 2 } })}\n\n`);
    res.end("data: [DONE]\n\n");
  } else {
    res.setHeader("content-type", "application/json");
    res.end(JSON.stringify({ id: "x", object: "chat.completion", model: "mock", choices: [{ index: 0, message: msg, finish_reason: finish }], usage: { prompt_tokens: 1, completion_tokens: 1, total_tokens: 2 } }));
  }
}).listen(Number(process.env.MOCK_PORT || 18555), "127.0.0.1", () => log("listening"));
