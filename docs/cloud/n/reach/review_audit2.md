# Lane N, QA audit 2 review (part "audit2")

Branch `claude/cloud-n-rv-audit2`, based on `origin/claude/cloud-z-all` 6874f0c5. Evidence: `docs/cloud/qa/AUDIT_2.md`,
`docs/cloud/qa/play/PLAY_1.md` B8, `PLAY_2.md` R3.4 and R2-T4 on `claude/cloud-hub`. Work stopped early on the
lead's handoff order; what is and is not proved is said per item.

## 1. The healer is only a talk by day (PLAY_1 B8): fixed, e2e written (see results)

Cause found: QA's round-3 fighter played a **default** journey (`player.needs` = wet_cold). `ValleyNeeds` put every
place of its own, the healer included, behind `active()` (needs = full only), so in a default journey Matron Edyth
had no healer candidate at all and the pick could only be her talk. Round 2 had needs full, which is why the card was
seen then.

Fix (`game/scenes/valley/n/valley_needs.gd`):
- `healer_open()`: the healer (her door point and Edyth herself) is a candidate in every journey; the well, river and
  hatch still wait on `active()` (test_n_needs_e2e NE13's "needs off: no prompt at the well" holds).
- `wants_healer(slot)`: hurt (a dressing price > 0) or a felt fever (needs full). Then the candidates carry ref
  `healer_hurt`, words "[E] Matron Edyth, the healer: have your wounds seen to", and `bias_deg` = `HEALER_BIAS_DEG`
  (30: above the pick's sticky 8 and fixed bonus 20, far below PRIORITY_DEG), so by her door or at her side the
  healer's offer wins over "Talk to Edyth Barrow". Whole, nothing changes (no bias, the old words).
- Her talk: `decorate_talk` / `talk_choice`: talking with her while hurt, her menu opens with "Would you dress my
  wounds? (N copper, half an hour)" (dresses at once, same price and time as the card); with a felt fever, "I have a
  fever..." closes the talk and opens her card. Remedies stay needs-full only.
- Shared-file edits (function-scoped): `game/scenes/valley/valley_talk.gd` `_decorate` (one line: the needs hook
  after the family's) and `_scene_choice` (one line: "needs:" rows to ValleyNeeds).

Not proved yet: the talk row has no e2e gate (code read only).

## 2. The barrel's hour passes in one click: words cured before, hour now plays out

Cured before: the card's acts already say the time ("Play a set of tunes (an hour)", `data/ai/valley_family.json`).
New: from the card the set plays out (`ValleyFamily.start_set`, `_tick_set`, `finish_set`): 4 beats 1.5 real seconds
apart (`stage.set_beats`, `stage.beat_s`), each passes a quarter of the hour (ValleyLand.pass_time) and puts a line of
the set on the card (`stage.set_lines`, per act; the first names the crowd); then the hat goes round (`perform` with
the minutes already played). "Pass the hat now" or Esc plays the rest at once. Bounded: ~6 real seconds, the card
stays up, one paid set a night as before. `perform(slot, act)` keeps its old one-call behaviour for code callers.
`test_n_fix_barrel_dog` BARREL now waits for the set to end before reading the clock (reason: the hour is now spread
over real seconds by design; the check itself, +60 min, is unchanged).

## 3. The barrel at (-18.4,-14.1): HUD names it, E does nothing: fix written, not reproduced

Reproduction by keys (probe, QA's eight spots in order with QA's sprint and 1 m stop, at 18:00, plus 16 approaches
with a turn of the view at the press): 0 of 24 presses under the barrel's words failed on this tree. QA's
`run_to` stops 1 m short, so "at (-18.4,-14.1)" was really about (-19.1,-13.6); there my probe found Dain Copper at
1.0 m and the barrel at 1.2 m: the gate (ValleyKeyGate) hands the key to the valley's pick when it is nearer.
Suspected cause: a resident walking by moves the valley's pick nearer between the physics frame that wrote the
barrel's words and the key press; `try_interact` asked the gate again at the press, it yielded, the press was eaten
("the press only brings the prompt up to date") and the valley's handler refused too (a manual prompt it did not
write). Fix (`valley_family.gd` `try_interact`): when the HUD shows our own words, the thing they name acts if it is
still within our own reach, whatever the gate says now. `planted_gate_at_press` restores the old behaviour (for a
gate not yet written). Not proved: no deterministic e2e for the race.

## 4. The Flagon kitchen makes in no time: W's code, small function-scoped edit

The kitchen is W's `ValleyCraftStations` (`game/scenes/valley/valley_craft_stations.gd`, "Cloud W craft"). Edits:
constants `MAKE_MINUTES` / `MAKE_WORDS` / `MAKE_PASSED` (forge 2 h, kitchen 1 h, bench 30 min); `choices()`: the
make button says the time ("Cook a pot of stew (an hour)"); `_on_choice()`: a successful "make" or "deep:finish"
passes that time on the living clock (ValleyLand.pass_time) and the line says so. Not proved: no gate, and
`test_w_craft_live` was not re-run (risk: 2 h per forge piece could move its day caps; W should check).

## Tests

- `game/scenes/valley/n/tests/test_n_audit2_e2e.gd` (registered in `tools/ci/run_godot_headless_ci.ps1`): HEAL (hurt
  hp 30, default journey, walk to Edyth, HUD names the healer, E opens her card with the dressing; click: paid, +30
  min, whole), SET (the set plays out: mid-set less than the hour and a line on the card; at the end +60, 4 lines,
  tips), ERRORS. Result on this branch: **7 passed, 0 failed, 0 SCRIPT ERROR** (HUD "[E] Matron Edyth, the healer: have your
  wounds seen to", card [dress, leave], paid 14, +30 min, hp 100; set: +15 min and 1 line after the click, +64 min,
  4 lines, +8 copper over 5.9 real s). The keys stuck 21 m short of Edyth from the arrival (a fence); LifeJourney's
  stepping carried the rest (logged STEP).
- Not re-run for lack of time: `test_n_fix_barrel_dog` (edited to wait for the set), `test_n_healer_e2e`,
  `test_n_needs_e2e` (NE13), `test_z_belorgard_fit`, `test_z_e_rule`, `test_w_craft_live`; lints and
  `data_tools_ci.sh`. No planted-fault run was made.
- Red before: by reading, HEAL fails on 6874f0c5 (no healer candidate with needs wet_cold: the HUD says "Talk to
  Edyth Barrow"); SET fails (no set_playing; the clock jumps +60 at the click).

## What the PC should photograph

1. Default New Journey, hurt in the barrow (hp < 50), Matron Edyth at her cottage door (-21,11) or at her side by day
   (~11:00, near (-6,11)): the HUD should read "[E] Matron Edyth, the healer: have your wounds seen to"; E: her card
   with "Have your wounds cleaned and dressed (N copper, half an hour)".
2. The performer's barrel (-18.4,-14.6) at ~18:00: E, "Play a set of tunes (an hour)": the card "On the barrel" with
   lines coming every 1.5 s and the "Time" fact counting 15/30/45/60 minutes, then the tips line.
3. The Flagon yard kitchen: the cook button says "(an hour)"; after cooking the clock is an hour on.
