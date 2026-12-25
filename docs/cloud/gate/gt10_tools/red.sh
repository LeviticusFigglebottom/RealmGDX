#!/bin/bash
# red.sh suite : the red lines of my core run, and what the hub knows of that suite
cd /home/user/gt10; F=$(ls -t logs/1225_111441*_$1_*.log | head -1); grep -nE "\bFAIL|SUMMARY|passed|SCRIPT ERROR|Parse Error" "$F" | cut -c1-${2:-480} | tail -25
echo "--- hub"; grep -hE "$1\b" /home/user/hub/docs/cloud/gate/RES_122* | grep -vE "Mine by name|Taken by|taken by|^Still" | cut -c1-330 | sort -u | tail -9
