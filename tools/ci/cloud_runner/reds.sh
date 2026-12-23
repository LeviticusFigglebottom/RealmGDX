#!/bin/bash
sed -n '/## Red/,/## Green/p' /home/user/gt7/out/docs/cloud/gate/RES_$1.md | cut -c1-${2:-420}
