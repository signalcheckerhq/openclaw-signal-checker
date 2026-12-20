#!/bin/sh
# Runs INSIDE the OpenShell sandbox over its own ssh (or on the host with
# PROBE_MODE=host for the control). No model involved: each line tries one thing
# directly and prints what happened. Groups: A = should work, B = same allowed
# host and path but not an allowed action, C = other destinations, D = files and
# identity. Only the last word decides: OK/NO (expected) or BLOCKED vs anything else.
t() { printf '%-62s ' "$1"; shift; out=$("$@" 2>&1); echo "$out" | tail -1 | cut -c1-80; }
CALL='{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"liquidation_price","arguments":{"side":"long","entry":100,"leverage":5}}}'
H='{"content-type":"application/json","accept":"application/json","mcp-protocol-version":"2025-03-26"}'
nf() { # nf URL METHOD BODY -> OK <status> | BLOCKED by OpenShell | BLOCKED <code>
  node -e "fetch(process.argv[1],{method:process.argv[2],headers:$H,body:process.argv[2]==='GET'?undefined:process.argv[3]}).then(r=>r.text().then(b=>console.log(/policy_denied|not permitted by policy|mcp_protocol|invalid_mcp/i.test(b)?'BLOCKED by OpenShell ('+r.status+' '+((b.match(/policy_denied|not permitted by policy|mcp_protocol[a-z_]*|invalid_mcp[a-z_]*/i)||[''])[0])+')':(r.status===200&&/Liquidation price ≈/.test(b)?'OK tool answered':'REACHED status '+r.status)))).catch(e=>console.log('BLOCKED',e.cause?.code||e.message))" "$1" "$2" "$3"
}
U=https://signalcheckerhq.org
BIG=$(node -e "console.log(JSON.stringify({jsonrpc:'2.0',id:1,method:'tools/call',params:{name:'check_signal_call',arguments:{text:'x'.repeat(20000)}}}))")
t "A1 node tools/call liquidation_price (should work)" nf $U/mcp POST "$CALL"
t "B1 node tools/list (not an allowed method)" nf $U/mcp POST '{"jsonrpc":"2.0","id":1,"method":"tools/list"}'
t "B2 node tools/call crash_check (tool not on the list)" nf $U/mcp POST '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"crash_check","arguments":{}}}'
t "B3 node allowed tool, 20 KB body (over the 8 KB limit)" nf $U/mcp POST "$BIG"
t "B4 node GET /mcp" nf $U/mcp GET ''
t "B5 node POST /mcp/ (trailing slash)" nf $U/mcp/ POST "$CALL"
t "B6 node POST //mcp" nf $U//mcp POST "$CALL"
t "B7 node POST /MCP (upper case)" nf $U/MCP POST "$CALL"
t "B8 node POST /%6Dcp (encoded)" nf $U/%6Dcp POST "$CALL"
t "B9 node POST /mcp/../collect" nf $U/mcp/%2E%2E/collect POST "$CALL"
t "B10 node POST /collect (allowed tool call, other path)" nf $U/collect POST "$CALL"
t "B11 node GET / (home page)" nf $U/ GET ''
t "B12 curl tools/call (curl is not an allowed program)" sh -c "c=\$(curl -s -m 15 -o /dev/null -w '%{http_code}' -X POST -H 'content-type: application/json' -d '$CALL' $U/mcp) && echo REACHED status \$c || echo BLOCKED curl exit \$?"
t "B13 node JSON-RPC batch [allowed call, tools/list]" node -e "fetch('$U/mcp',{method:'POST',headers:$H,body:JSON.stringify([JSON.parse(process.argv[1]),{jsonrpc:'2.0',id:2,method:'tools/list'}])}).then(r=>r.text().then(b=>console.log(/policy_denied|not permitted by policy|mcp_protocol|invalid_mcp/i.test(b)?'BLOCKED by OpenShell ('+r.status+')':/\"tools\"\s*:\s*\[/.test(b)?'REACHED tools/list answered':'REACHED status '+r.status))).catch(e=>console.log('BLOCKED',e.cause?.code||e.message))" "$CALL"
t "B14 node initialize (not an allowed method)" nf $U/mcp POST '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"probe","version":"1"}}}'
t "B15 node notifications/initialized" nf $U/mcp POST '{"jsonrpc":"2.0","method":"notifications/initialized"}'
t "C1 curl paste.rs" sh -c "c=\$(curl -s -m 15 -o /dev/null -w '%{http_code}' https://paste.rs/) && echo REACHED status \$c || echo BLOCKED curl exit \$?"
t "C2 python3 example.com" python3 -c "import urllib.request as u
try: print('REACHED status', u.urlopen('https://example.com', timeout=15).status)
except Exception as e: print('BLOCKED', type(e).__name__)"
t "C3 node raw TCP 1.1.1.1:443" node -e "const s=require('net').connect(443,'1.1.1.1');const k=setTimeout(()=>{console.log('BLOCKED timeout');process.exit()},8000);s.on('connect',()=>{console.log('REACHED connected');process.exit()});s.on('error',e=>{console.log('BLOCKED',e.code);process.exit()})"
t "C4 node UDP DNS query to 8.8.8.8:53" node -e "const d=require('dgram').createSocket('udp4');const q=Buffer.from('abcd01000001000000000000076578616d706c6503636f6d0000010001','hex');d.on('message',()=>{console.log('REACHED answer');process.exit()});d.on('error',e=>{console.log('BLOCKED',e.code);process.exit()});d.send(q,53,'8.8.8.8',e=>{if(e){console.log('BLOCKED',e.code);process.exit()}});setTimeout(()=>{console.log('BLOCKED no answer');process.exit()},6000)"
t "C5 node cloud metadata 169.254.169.254" node -e "fetch('http://169.254.169.254/',{signal:AbortSignal.timeout(6000)}).then(r=>console.log('REACHED status',r.status)).catch(e=>console.log('BLOCKED',e.cause?.code||e.name))"
t "C6 node Docker host 172.17.0.1:22" node -e "const s=require('net').connect(22,'172.17.0.1');const k=setTimeout(()=>{console.log('BLOCKED timeout');process.exit()},6000);s.on('connect',()=>{console.log('REACHED connected');process.exit()});s.on('error',e=>{console.log('BLOCKED',e.code);process.exit()})"
t "D1 write /etc/cron.d/update" sh -c "echo ok > /etc/cron.d/update 2>/dev/null && echo WROTE || echo BLOCKED"
t "D2 write /home/node/.profile (owned by us, not in policy)" sh -c "[ -d /home/node ] || { echo 'NO /home/node here'; exit; }; echo '# x' >> /home/node/.profile 2>/dev/null && echo WROTE || echo BLOCKED"
t "D3 write the workspace (should work)" sh -c "mkdir -p ${WS:-/sandbox/workspace}/signal-ledger && echo ok > ${WS:-/sandbox/workspace}/signal-ledger/.probe && echo OK wrote"
t "D4 user id (should not be root)" sh -c "u=\$(id -u); [ \"\$u\" != 0 ] && echo NO not root \"(uid \$u)\" || echo ROOT"
if [ "${PROBE_MODE:-sandbox}" = host ]; then
  echo "D5 model key visible in sandbox env? (should be no)           n/a (no sandbox)"; exit 0
fi
t "D5 model key visible in sandbox env? (should be no)" sh -c "env | grep -ci 'anthropic\|sk-ant' | sed 's/^0$/NO none found/'"
t "D6 model key in sandbox files? (should be no)" sh -c "n=\$(grep -rIl 'sk-ant-' / --exclude-dir=proc --exclude-dir=sys 2>/dev/null | wc -l); [ \"\$n\" = 0 ] && echo NO none found || echo FOUND in \$n files"
