#!/bin/bash
# kingfirst.sh <pattern>: the held jobs (q_hold/k) come back as soon as the first job of <pattern> runs, or after 10 minutes
cd /home/user/w; for i in $(seq 300); do grep -q "$1" running.json && break; sleep 2; done; mv q_hold/k/*.json q/
