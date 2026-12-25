#!/bin/bash
cd /home/user/w; while grep -q '1224_213831_country-pt3_gt3' running.json || ls q/*213831* >/dev/null 2>&1; do sleep 3; done
git -C cpt3 checkout -q bed54f79a36013cff13ee8759c5acd556fd1b77e && ./partreq.sh 1224_222717_weapons cpt3 00 test_shot_as_drawn
until ls res/1224_222717_weapons_gt3/*.json >/dev/null 2>&1; do sleep 5; done
grep 222717 runner.log | cut -c1-140; grep -E 'FAIL|AS10|SHOT AS' res/1224_222717_weapons_gt3/*.log | cut -c1-180
