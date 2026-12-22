# Cloud U: audit items

Branch `claude/cloud-u-audit`. Everything here was run on Linux, headless; nothing was looked at on a GPU.

## 1. The destrier's bond (AUDIT_1 #4)

**Player-facing:** nothing new. It was already fixed before this branch: the Royal Stables' "groom" takes an hour, bonds
once a day (again after dawn, 06:00), and the card's button goes off and says when.

- The fix is lane X's `c7dd33b8c` (`ValleySkillLessons` "groom" bound, `valley_activity_stations.gd`
  `_exec_stables_action`), and the ledger's groom shares the bound. Its test is `game/tests/life/test_fix_forge.gd`
  (FF4 the first press, FF5 the second refused), through the card opened by E. Its planted fault is on the forge only.
- Added: `game/tests/life/test_groom_bound.gd`, **7/7**, through the stables' real action
  (`perform_station_action("royal_stables", "groom_destrier")`): bond +115, clock +60 minutes; the second is refused with
  bond 0 and clock 0; another slot has its own day; the slot's save section keeps the day taken; the next day it bonds
  again.
- **Planted fault (GB6):** the bound let through (`planted_off`), as before the fix: the second grooming bonds +115 and
  the test's check for a refusal fails.
- **Not done:** the save check is the section's own round trip (`to_dict` through JSON to `from_dict`), not a whole save
  file (`test_life_skills` SK10 does that for the same section's "shift" bound). The hamlet scene's `groom_steed`
  (`hamlet_activity_stations.gd`) has no bound; it is not on New Journey's path and was left alone.
