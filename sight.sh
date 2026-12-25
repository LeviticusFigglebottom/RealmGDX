#!/bin/bash
cd /home/user/w; until [ -f res/1224_214431_weapons_gt3/test_lock_sight.json ]; do sleep 2; done
git -C cnext checkout -q c8cd54c0eb51b516a80970b350390296a49a4871 && python3 add.py 00 1224_214316_weapons_gt3 /home/user/w/cnext test_lock_sight test_camera_lock_mouse test_ws8c_lurk_lock test_every_script_loads && python3 peaks.py
until [ $(ls res/1224_214316_weapons_gt3/*.json 2>/dev/null | wc -l) -ge 4 ]; do sleep 4; done
for f in res/1224_214431_weapons_gt3 res/1224_214316_weapons_gt3; do echo "== $f"; grep -hE 'FAIL|SUMMARY|passed|checks' $f/*.log | cut -c1-260 | tail -12; done; grep -E '1224_214(431|316)' runner.log | cut -c1-130
