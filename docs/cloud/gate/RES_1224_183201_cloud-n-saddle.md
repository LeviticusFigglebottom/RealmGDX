# Result 1224_183201_cloud-n-saddle (complete, by GT6)
- branch: claude/cloud-z-next6 @ b8ece370; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 1 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

Taken by GT6, 24 December 18:35 UTC.

**Not N's.** claude/cloud-z-next6 b8ece370 is red on the same row alone: "and the steel is in him", 0.46 m from his body (N's 6519a2df: 0.47; 0.30 allowed). The other 54 are green. One run here, two at N, near the same number, so it is no chance. For Z and the weapons lane.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_valley_saddle | b8ece370 | **FAIL** rc=1 | 378 | 4.0 | 0 |

**test_valley_saddle** @ b8ece370 (rc=1, 378 s)
```
  [FAIL] SADDLE :: and the steel is in him -- 0.46 m from his body
```

test_valley_saddle @ b8ece370, lines asked for:
```
    (on foot: 1.22 m off, took 21.70 of 900; { "hit": true, "skill_reach_add_m": 0.12, "reach_m": 1.67, "arc_deg": 140.0, "lunge_m": 0.38876867294312, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "foot_man_92", "contact_gap_m": -0.08177731186152, "contact_clip_t": 0.27758333)
  [PASS] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's right -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 38.1, "horse_stamina": 96.2 } lance=106.4
  [PASS] SADDLE :: riding by, the attack key strikes him with the arming_sword, the rider's left -- { "handled": true, "ok": true, "kind": "swing", "damage_mult": 1.239, "speed_mps": 1.7, "weapon_id": "wpn.blade.arming", "hit": true, "target_id": "field_man", "damage": 44.3, "horse_stamina": 96.2 } lance=106.4
    (on foot: 1.22 m off, took 21.70 of 900; { "hit": true, "skill_reach_add_m": 0.12, "reach_m": 1.67, "arc_deg": 140.0, "lunge_m": 0.3884162902832, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "foot_man_4497", "contact_gap_m": -0.08607742935419, "contact_clip_t": 0.2775833)
    (on foot: 1.22 m off, took 26.50 of 900; { "hit": true, "skill_reach_add_m": 0.12, "reach_m": 1.67, "arc_deg": 140.0, "lunge_m": 0.38876342773438, "heavy": false, "profile": "tp", "archetype": "arming_sword", "target_id": "foot_man_4773", "contact_gap_m": -0.08258664608002, "contact_clip_t": 0.284972)
```
