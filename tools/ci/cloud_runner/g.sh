#!/bin/bash
# g.sh FILE: digest without the noise of old requests
/home/user/gt7/s.sh "$1" | grep -vE '^[a-z0-9 ]+RES_|FREE 1229|FREE 1230_0[012]|cannot access|^\[exited' | cut -c1-${2:-420}; ls /home/user/gt7/jobs/*.run /home/user/gt7/jobs/*.json 2>/dev/null | sed 's/.*jobs.//' | cut -c1-90 | head -${3:-14}
