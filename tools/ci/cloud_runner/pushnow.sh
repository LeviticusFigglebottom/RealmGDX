#!/bin/bash
python3 /home/user/gt7/render.py; flock /home/user/gt7/hub.lock /home/user/gt7/push.sh "$1"; git -C /home/user/hub log -1 --format='%h %s'; git -C /home/user/hub status -sb | head -1
