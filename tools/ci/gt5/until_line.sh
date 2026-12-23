#!/bin/bash
# until_line.sh "regex" res://script : suites that print their verdict and then do not exit on Linux; exit 0 only on ", 0 failed"
f=$(mktemp /home/user/gt/data/ul.XXXX); $G --headless --path game --script "$2" >"$f" 2>&1 & p=$!
while kill -0 $p 2>/dev/null; do if grep -qE "$1" "$f"; then sleep 15; if kill -0 $p 2>/dev/null; then echo "(did not exit by itself within 15 s of its verdict; ended by the runner)" >>"$f"; kill -9 $p; fi; break; fi; sleep 2; done
wait $p; r=$?; cat "$f"; grep -E "$1" "$f" | grep -q ", 0 failed" && r=0; rm -f "$f"; exit $r
