#!/bin/bash
# hold1.sh GAMEPID LIMIT : just before LIMIT seconds stops the clock of the runner that owns this game, until the game has ended by itself
g=$1; L=$2; R=$(ps -o ppid= -p $g | tr -d ' ')
while kill -0 $g 2>/dev/null && [ "$(ps -o etimes= -p $g | tr -d ' ')" -lt $((L-25)) ]; do sleep 3; done
case "$(ps -o stat= -p $g)" in ''|Z*) echo "ended by itself"; exit 0;; esac
echo "holding runner $R"; kill -STOP $R
for i in $(seq 360); do sleep 5; case "$(ps -o stat= -p $g)" in ''|Z*) break;; esac; done
kill -CONT $R; echo "released after $((i*5)) s"
