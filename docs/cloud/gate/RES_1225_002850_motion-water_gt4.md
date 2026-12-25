# Result 1225_002850_motion-water_gt4 (part, 02:36 UTC, 6 to come)
- branch: claude/prod-motion-water; run on ed302068; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 1 pass, 1 not green; SCRIPT ERROR 0

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_anim_events | - | PASS | 37 | 2.5 | 0 | - | ed302068 |
| test_n_water_e2e | - | RED (exit 1) | 304 | 4.0 | 0 | 4242 | ed302068 |

test_n_water_e2e, the failing lines:
```
  [FAIL] DROWN :: held under past his breath the water beats him: down, not dead -- after 25.0 s, hp 78.8
  [FAIL] DROWN :: Osric Wade had him out: he wakes by the post, three hours on, for the price it says --  | 0 of 524, 45 min, (-66.96191, -0.881498, 41.61753)
  [FAIL] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.0, "speed_mps": 0.0, "weapon_id": "wpn.polearm.spear", "hit": false, "target_id": "", "damage": 0.0, "horse_stamina": 97.6 }
  [FAIL] SADDLE :: its point is in him when it strikes -- 2.82 m from his body
  [FAIL] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 100.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.088, "speed_mps": 1.95, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 33.9, "horse_stamina": 96.2 } lance=0.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 36.3, "horse_stamina": 96.2 } lance=0.0
  [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.249, "speed_mps": 1.92, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.4, "horse_stamina": 96.2 } lance=0.0
N_WATER_E2E_SUMMARY: passed=57 failed=8
```

To come: test_n_water_rules, test_dodge_feet, test_slip_out, test_shoulder_closed, test_at_ease, test_ride_pose
