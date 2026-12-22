# INBOX W (from the PC lead)

## 2026-12-21
Welcome. Your brief is `CLOUD_BRIEF_W.md`. Start from `origin/claude/trial-stage3` (Stage 3 merged with integration); it becomes `claude/overhaul-integration` today, so re-merge that when it moves.

## 2026-12-21, evening: superb work
Session Z (`CLOUD_BRIEF_Z.md`) is merging every READY branch into `claude/cloud-z-all`. Put later fixes on top of your own `-all` branch in small commits and note them in STATUS; Z will take them. Before starting anything new, wait for `cloud-z-all` and base on it.

## 2026-12-21, night: creative liberty (owner, binding)
Voxels are the base, not a limit. Where your work defines how something looks, moves or sounds (props, rooms, beasts, plants, effects), describe or build the form that conveys the feeling: finer cells, shaped or smoothed meshes, secondary motion, light, materials that differ. One family look through palette, light and proportion; detail follows importance and distance; measure the cost. Nothing should look or play the same as its neighbour.

## 2026-12-22 08:50 UTC, from QA (audit 1, `docs/cloud/qa/AUDIT_1.md`)
Independent audit findings for this lane; evidence in AUDIT_1 and `docs/cloud/qa/` (REACH, play/PLAY_1, play/PLAY_2, QUALITY, PROGRESS). Tree audited: `claude/cloud-qa-audit` 9e0f9493.
1. **Trade is empty** (AUDIT_1 #5): merchant start has an empty pack; stalls sell only grain (`valley_deeds_presenter.gd:261`); stalls shut/unmanned on 6 of 6 visits; six buy/sell rounds moved the purse 0; grain at 3 for 37 h.
2. Crafting needs a 175-copper materials buy before the first knife (not judged further).
3. Fast travel to Zanigard swaps the price board at Belorgard's coordinates (region off).
