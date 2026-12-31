# Result 1231_231837_weapons-bowprobe_gt8 (FINAL, 23:28 UTC, by GT8)
- branch: claude/prod-weapons-p4@356dd7ef; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| probe_sitting_bow | **FAIL** | 1 | 55 | 0 | 0 |

**probe_sitting_bow** (rc=1, 55 s)
```
Godot Engine v4.8.beta5.official.a661dfdbc - https://godotengine.org

  [FAIL] BOW short by 0.00 :: stow_back recurve_bow off 5.7 low 6.9, socket moved (0.0, 0.38, 0.04); 
  [FAIL] BOW short by 0.30 :: stow_back recurve_bow off 6.5 low 9.2, socket moved (-0.06, 0.4, 0.04); 
  [FAIL] BOW short by 0.55 :: stow_back recurve_bow off inf low 13.2, socket moved (-0.12, 0.5, 0.04); 
  [FAIL] BOW short by 0.80 :: stow_back recurve_bow off inf low 19.3, socket moved (-0.19, 0.55, 0.04); 
  [FAIL] BOW short by 1.05 :: stow_back recurve_bow off 14.7 low 7.6, socket moved (-0.26, 0.55, 0.04); 
  [FAIL] BOW short by -0.30 :: stow_back recurve_bow off 6.1 low 7.5, socket moved (0.04, 0.4, 0.04); 
  [FAIL] BOW short by -0.55 :: stow_back recurve_bow off 3.4 low 6.5, socket moved (0.05, 0.38, 0.04); 
  [FAIL] BOW short by -0.80 :: stow_back recurve_bow off 4.4 low 6.6, socket moved (0.04, 0.31, 0.04); 
  [FAIL] BOW short by -1.20 :: stow_back recurve_bow off -2.4 low 7.4, socket moved (-0.01, 0.12, 0.04); 
  [FAIL] BOW small by 0.00 :: stow_back recurve_bow off 5.1 low 7.6, socket moved (0.0, 0.43, 0.04); 
  [FAIL] BOW small by 0.30 :: stow_back recurve_bow off 4.7 low 7.2, socket moved (-0.06, 0.42, 0.04); 
  [FAIL] BOW small by 0.55 :: stow_back recurve_bow off inf low 22.9, socket moved (-0.13, 0.52, 0.04); 
  [FAIL] BOW small by 0.80 :: stow_back recurve_bow off inf low 23.3, socket moved (-0.2, 0.58, 0.04); 
  [FAIL] BOW small by 1.05 :: stow_back recurve_bow off 57.2 low 23.3, socket moved (-0.28, 0.58, 0.04); 
  [FAIL] BOW small by -0.30 :: stow_back recurve_bow off 6.0 low 8.1, socket moved (0.04, 0.45, 0.04); 
  [FAIL] BOW small by -0.55 :: stow_back recurve_bow off 6.2 low 7.6, socket moved (0.05, 0.42, 0.04); 
  [FAIL] BOW small by -0.80 :: stow_back recurve_bow off 4.4 low 7.6, socket moved (0.05, 0.35, 0.04); 
  [FAIL] BOW small by -1.20 :: stow_back recurve_bow off 3.2 low 8.2, socket moved (0.0, 0.15, 0.04); 
  [FAIL] BOW small kite by 0.00 :: arms_back recurve_bow off 5.1 low 7.6, socket moved (0.0, 0.43, 0.04); shield_back Shield_kite_shield off 16.6 low 6.7, socket moved (0.37, 0.2, 0.04); 
  [FAIL] BOW small kite by 0.30 :: arms_back recurve_bow off 4.7 low 7.2, socket moved (-0.06, 0.42, 0.04); shield_back Shield_kite_shield off 13.3 low 6.0, socket moved (0.37, 0.2, 0.04); 
  [FAIL] BOW small kite by 0.55 :: arms_back recurve_bow off inf low 22.9, socket moved (-0.13, 0.52, 0.04); shield_back Shield_kite_shield off 29.5 low 17.7, socket moved (0.37, 0.2, 0.04); 
  [FAIL] BOW small kite by 0.80 :: arms_back recurve_bow off inf low 23.3, socket moved (-0.2, 0.58, 0.04); shield_back Shield_kite_shield off 29.5 low 17.7, socket moved (0.37, 0.2, 0.04); 
  [FAIL] BOW small kite by 1.05 :: arms_back recurve_bow off 57.2 low 23.3, socket moved (-0.28, 0.58, 0.04); shield_back Shield_kite_shield off 29.5 low 17.7, socket moved (0.37, 0.2, 0.04); 
  [FAIL] BOW small kite by -0.30 :: arms_back recurve_bow off 6.0 low 8.1, socket moved (0.04, 0.45, 0.04); shield_back Shield_kite_shield off 19.3 low 7.9, socket moved (0.37, 0.2, 0.04); 
  [FAIL] BOW small kite by -0.55 :: arms_back recurve_bow off 6.2 low 7.6, socket moved (0.05, 0.42, 0.04); shield_back Shield_kite_shield off 15.8 low 6.5, socket moved (0.37, 0.2, 0.04); 
  [FAIL] BOW small kite by -0.80 :: arms_back recurve_bow off 4.4 low 7.6, socket moved (0.05, 0.35, 0.04); shield_back Shield_kite_shield off 13.3 low 6.0, socket moved (0.37, 0.2, 0.04); 
  [FAIL] BOW small kite by -1.20 :: arms_back recurve_bow off 3.2 low 8.2, socket moved (0.0, 0.15, 0.04); shield_back Shield_kite_shield off 18.0 low 7.3, socket moved (0.37, 0.2, 0.04); 
  [FAIL] BOW robe by 0.00 :: stow_back recurve_bow off 0.9 low 7.5, socket moved (0.0, 0.4, 0.04); 
  [FAIL] BOW robe by 0.30 :: stow_back recurve_bow off 2.4 low 7.4, socket moved (-0.07, 0.38, 0.04); 
  [FAIL] BOW robe by 0.55 :: stow_back recurve_bow off 3.5 low 7.6, socket moved (-0.14, 0.48, 0.04); 
  [FAIL] BOW robe by 0.80 :: stow_back recurve_bow off inf low 7.5, socket moved (-0.21, 0.53, 0.04); 
  [FAIL] BOW robe by 1.05 :: stow_back recurve_bow off 2.0 low 8.8, socket moved (-0.29, 0.53, 0.04); 
  [FAIL] BOW robe by -0.30 :: stow_back recurve_bow off 3.4 low 7.6, socket moved (0.05, 0.43, 0.04); 
  [FAIL] BOW robe by -0.55 :: stow_back recurve_bow off 2.4 low 7.7, socket moved (0.07, 0.4, 0.04); 
  [FAIL] BOW robe by -0.80 :: stow_back recurve_bow off 1.5 low 8.0, socket moved (0.07, 0.33, 0.04); 
  [FAIL] BOW robe by -1.20 :: stow_back recurve_bow off -1.3 low 8.6, socket moved (0.03, 0.13, 0.02); 
```

**Taken by GT8, 23:21 UTC: probe_sitting_bow.** What is not named here is free.

