#!/bin/bash
cd /home/user/w; while grep -q '222717_weapons' running.json || ls q/*222717* >/dev/null 2>&1; do sleep 3; done
git -C cpt3 checkout -q ae00c24943f8147bcd533922877853ce9c258bd8 && ./partreq.sh 1224_224149_weapons cpt3 00 test_weapon_fit test_projectile_aim test_we_fire_journey; ls q/00*
