#!/bin/sh
# Runs every smoke test; exit code 1 if any fails.
cd "$(dirname "$0")" || exit 1
fails=0
for f in *.lua; do
  out=$(python3 run.py "$f" 2>&1)
  if [ $? -ne 0 ]; then fails=$((fails + 1)); echo "FAIL $f: $(echo "$out" | tail -1 | cut -c1-200)"; else echo "ok   $f"; fi
done
echo "$fails failed"
[ "$fails" -eq 0 ]
