#!/bin/bash
# Find max context that fits on the 3090 (q8 Unbound pack) by launching engine per ctx
# and watching whether it survives the load (fit-check fails fast at planning).
cd /home/nicho/work/basalt
MODEL=/home/nicho/models/Inkling-2-Mini-Unbound-v3.1-NVFP4-q8.basalt
for CTX in 131072 114688 100000 90000 81920; do
  echo "=== PROBE ctx=$CTX ==="
  bin/basalt --serve --model "$MODEL" --max-context "$CTX" --gpu 0 \
        --ram-reserve-mib 512 --grammar on > /tmp/probe-$CTX.log 2>&1 &
  PID=$!
  # poll: did it die on a plan error?
  for i in $(seq 1 90); do
    if ! kill -0 $PID 2>/dev/null; then
      MSG=$(grep -iE "short|spill plan|error|RAM ran out" /tmp/probe-$CTX.log | head -1)
      echo "  DIED at ${i}s: ${MSG:-(no error line — see log)}"
      break
    fi
    if grep -qiE "ready|listening|serving|Uvicorn|Started server|loaded" /tmp/probe-$CTX.log; then
      echo "  FIT-OK: serve up at ${i}s (max-context $CTX)"
      break
    fi
    sleep 1
  done
  if kill -0 $PID 2>/dev/null; then echo "  FIT-OK(survived 90s no crash): max-context $CTX"; fi
  kill $PID 2>/dev/null; pkill -f "basalt --serve" 2>/dev/null; sleep 3
done
echo PROBE_DONE
