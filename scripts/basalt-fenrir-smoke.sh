#!/bin/bash
# Smoke check for the Basalt fenrir lane: engine up, /v1/models answers,
# one tiny chat turn completes. Usage: scripts/basalt-fenrir-smoke.sh [PORT]
set -u
PORT="${1:-8089}"
BASE="http://127.0.0.1:${PORT}"
echo "== basalt smoke: $BASE =="

code=$(curl -s -o /dev/null -w "%{http_code}" --max-time 10 "$BASE/v1/models" || echo 000)
echo "GET /v1/models -> $code"
if [ "$code" != "200" ]; then
  echo "FAIL: server not answering (is basalt serve running?)"
  exit 1
fi

echo "-- tiny completion (max_tokens=8) --"
resp=$(curl -s --max-time 120 -X POST "$BASE/v1/chat/completions" \
  -H 'Content-Type: application/json' \
  -d '{"model":"inkling2-mini-64k","messages":[{"role":"user","content":"Reply with the single word: pong"}],"max_tokens":8,"temperature":0}')
echo "$resp" | head -c 600
echo
if echo "$resp" | grep -q '"choices"'; then
  echo "PASS: engine answers chat completions"
  exit 0
fi
if echo "$resp" | grep -q 'model_not_found\|does not exist'; then
  echo "WEAK: server up, model not registered yet (mock mode or pack not loaded)"
  exit 2
fi
echo "FAIL: no choices in response"
exit 1
