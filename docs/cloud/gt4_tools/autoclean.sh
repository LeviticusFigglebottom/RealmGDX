#!/bin/bash
# autoclean.sh: run clean.sh when less than 12 GB are free
while sleep 120; do [ $(df --output=avail -BG /home | tail -1 | tr -dc 0-9) -lt 12 ] && bash /home/user/w/bin/clean.sh > /home/user/w/clean.log 2>&1; done
