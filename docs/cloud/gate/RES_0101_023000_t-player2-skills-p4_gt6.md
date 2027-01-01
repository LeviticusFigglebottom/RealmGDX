# Result 0101_023000_t-player2-skills-p4_gt6 (FINAL, complete, by GT6)
- branch: claude/cloud-t-as-player-p4 @ f5452c6c; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 4; leak or orphan lines: 1

taken by GT6: suites test_sk_grit, test_sk_might, test_sk_presence, test_sk_reach_player, test_sk_wits, 02:35 UTC. **What is not named here is free.**

From 03:05 on T's newer b11d5bbb (same game; its journeys answer the first line's card): test_sk_might, test_sk_presence, test_sk_reach_player, test_sk_wits.

**test_sk_grit on f5452c6c: 5 of 12. One cause, six rows after it:** GRIT4, the rest at the Flagon's door does not happen ("rest 0->0 card=false"), so the card of choices does not open, no perk is chosen, and GRIT5 to GRIT10 ask for perks he has not. It runs again on b11d5bbb, where the journeys answer the first line's card.

test_sk_grit, test_sk_presence, test_sk_reach_player, test_sk_wits: superseded by 0101_032500_t-player5-skills-p4, where GT6 has them.

**test_sk_might on b11d5bbb: no verdict, nothing of it ran.** tests/life/life_journey.gd does not compile there (line 44, a variable inferred from a Variant), so no suite with the shared journey can run on that commit; 7250ded8 has the cure. It runs there, in 0101_032500.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_sk_grit | f5452c6c | **FAIL** rc=1 | 233 | 5.3 | 0 |
| test_sk_might | b11d5bbb | **FAIL** rc=-15 | 704 | 3.6 | 4 |

**test_sk_grit** @ f5452c6c (rc=1, 233 s)
```
FAIL GRIT4 a rest at the Flagon's door opens the choice card; its buttons choose the five grit perks  [rest 0->0 card=false chosen=[]]
FAIL GRIT5 Heavy Hands: fists break a fifth more poise; the other side's legacy perk stays locked, stamina is WeaponSkills' own  [mods { "family": "unarmed", "level": 5, "stamina_mult": 0.9925, "poise_mult": 1.01, "pierce_add": 0.004, "reach_add_m": 0.0, "draw_mult": 1.0, "perks": [], "tree_level": 25 } raw { "family": "unarmed", "level": 5, "stamina_mult": 0.9925, "poise_mult": 1.01, "pierce_add": 0.004, "reach_add_m": 0.0, "draw_mult": 1.0075, "perks": [] }]
FAIL GRIT6 Long Legs: the body carries sprint_mult 1.1 and a held sprint reaches SPRINT x 1.1; the other side's wind is not on it  [mods {  } top 5.00 (before 5.00)]
FAIL GRIT7 Hired Hand: a forge shift pays 3 copper more; the other side's hand is not added  [purse 163->163 wage 24 bonus 2 shift { "skill": "craft", "before": 40.0, "after": 41.5, "bonus_cp": 2, "workplace": "smithy" } hand 32.0 skill 32]
FAIL GRIT8 Smith's Word: the forge's buyer pays an eighth more and the sale pays it; the other side's day cap is not raised  [quote { "fair": 38, "short": false, "town": 0.923, "glut": 0, "glut_factor": 1.0, "price": 38, "purse_left": 123, "sold_today": 0, "sales_cap": 3 } plain 38 sold { "ok": true, "station": "forge", "sold_item_id": 4611686018487647874, "price_cp": 38, "quote": { "fair": 38, "short": false, "town": 0.923, "glut": 0, "glut_factor": 1.0, "price": 38, "purse_left": 123, "sold_today": 0, "sales_cap": 3 }, "glut_after": 1, "purse_left": 85 } purse 126->164]
FAIL GRIT9 Fewer Heats: a piece worked by hand at the forge needs 4 strikes, not 5  [mode { "ok": true, "mode": "deep", "station": "forge" } buy { "ok": true, "station": "forge", "price_cp": 33, "left_today": 3, "lot": "a bar of iron and a sack of charcoal" } begin { "ok": true, "step": "begin", "deep": { "station": "forge", "recipe": "knife", "material": "bloom", "cost_cp": 30, "steps": 0 }, "telemetry": { "temp_c": 25, "lo_c": 900, "hi_c": 1250, "gauge": 0.0, "strikes": 0, "target": 5, "billet_temp_c": 25.0, "source_max_c": 1267.5, "optimal_c": 1110.0, "gauge_phase": 0.0, "gauge_speed": 1.25
FAIL GRIT10 quick load brings the choices back and the perks are on the body again  [["blade_1a"] vs ["blade_1a"] mods {  }]
```

**test_sk_might** @ b11d5bbb (rc=-15, 704 s)
```
SCRIPT ERROR: Parse Error: The variable type is being inferred from a Variant value, so it will be typed as Variant. (Warning treated as error.)
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Compile Error: Failed to compile depended scripts.
SCRIPT ERROR: Invalid call. Nonexistent function 'begin' in base 'GDScript'.
```
