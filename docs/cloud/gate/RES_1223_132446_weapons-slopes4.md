# RES 1223_132446_weapons-slopes4
- **FINAL**, GT7, 2026-12-23 18:34 UTC. claude/prod-slopes-keep 5f029402e, the named suites.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **9 green, 2 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 8 suites.

- **slopes4's two reds are the base's too** (pc-one-batch2 9f1d60db6): the stable by the road stands 9.3 m off there, 8.3 m here (8 allowed); the ridden tick is a timing with jobs beside; the lance from the saddle (SADDLE rows) fails the same way.

## Red
- `test_valley_mounts` rc 2, 332 s, 0 SCRIPT ERROR, peak 3298 MB, 2 beside at start
    - [FAIL] STABLE :: at Belorgard's edge (25 to 60 m from the crossroads) by a road (rail within 8 m of the road's edge) — 46.5 m out, road 8.3 m
    - [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 156.1 us, idle 7.8 us, live average 201.8 us
    - the base pc-one-batch2 9f1d60db6: RED too (rc 2): [FAIL] STABLE :: at Belorgard's edge (25 to 60 m from the crossroads) by a road (rail within 8 m of the road's edge) — 48.7 m out, road 9.3 m // [FAIL] PERF :: a ridden horse tick costs under 100 us in the valley, a standing one under 10 us — ridden 105.7 us, idle 5.2 us, live average 164.3 us 255 s
- `test_n_water_e2e` rc 1, 403 s, 0 SCRIPT ERROR, peak 3341 MB, 2 beside at start
    - [FAIL] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- {  }
    - [FAIL] SADDLE :: its point is in him when it strikes -- inf m from his body
    - [FAIL] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 100.0
    - [FAIL] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.088, "speed_mps": 1.95, "weapon_id": "wpn.polearm.spear", "hit": true, "target_id": "field_man", "damage": 38.7, "horse_stamina": 96.1 } lance=0.0
    - [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.1, "horse_stamina": 96.2 } lance=0.0
    - [FAIL] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.251, "speed_mps": 1.95, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 44.7, "horse_stamina": 96.3 } lance=0.0
    - the base pc-one-batch2 9f1d60db6: RED too (rc 1): [FAIL] SADDLE :: a gallop's run-up with the spear couches a lance that strikes him -- {  } // [FAIL] SADDLE :: its point is in him when it strikes -- inf m from his body // [FAIL] SADDLE :: the charge costs her stamina; the rider stays up -- 100.0 -> 100.0 // [FAIL] SADDLE :: riding by, the attack key strikes him with the ash_spear, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.088, "speed_mps": 1.95, "weapon_id": "w 332 s

## Green (seconds)
test_n_home_e2e 270 (orphans/leak lines), test_n_home_unit 38, test_m_council_save 46, test_w_ledger_land 232 (orphans/leak lines), test_fix_companions 296 (orphans/leak lines), test_life_companions 306 (orphans/leak lines), test_save_released_formats 50, test_failed_quick_load_keeps_band 179 (orphans/leak lines), test_sellsword_muster_journey 479 (orphans/leak lines)
