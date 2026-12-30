# RES 1230_200036_creatures_gt7
- **FINAL**, GT7, 2026-12-30 20:32 UTC. claude/prod-creatures-b13 0e596e205. **Taken by GT7, 20:02 UTC: test_every_script_loads, test_wild_arts, test_wild_monsters, test_creature_voices, test_valley_life_hook.** What is not named here is not mine.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **4 green, 1 red.** SCRIPT ERROR lines: 430. Orphan or leak lines: 1 suites.

**`test_wild_arts`: 65 of 78, 13 red rows and 430 SCRIPT ERROR lines, from three places in the test; the beasts' signs themselves work.**
- **WA11, seven rows (`... : []`): the test's voices have no ear.** `CreatureVoices._ear` is `Vector3.INF` until somebody sets it, so every sound is out of reach and nothing is heard. The sign does come, in every one of the seven (43 to 57 m). **Proven**: with `voices._ear = Vector3.ZERO` in a scratch copy all seven are green, each with its own sound and caption. Mend: that line after `CreatureVoices.new(1)` in `_signs()`.
- **WA5, six rows ("sign is spoken of"): the table `tells` in `_told()` has no entry for `sign`**, so it looks for "no words for it". Read in the code. Either the test leaves `sign` out (it is heard, not told of) or it gets words per species; that is the lane's to say.
- **The 430 SCRIPT ERROR lines** ("Invalid access to property or key 'knocks'", `wild_arts.gd:239`) come from the planted half of WA11 alone: it empties `b.arts`, but the dead man's `life` is still `round_of_doors`, which asks for `b.arts.knocks`. In the game I see nobody who empties `arts` of a living band. Mend: in the plant take only `sign` out, or end `round_of_doors` when `arts` has no `knocks`.

## Red
- `test_wild_arts` rc 1, 34 s, 430 SCRIPT ERROR, peak 3174 MB, 1 beside at start
    - FAIL WA5 charcoal_outlaws: sign is spoken of
    - FAIL WA5 vrykolakas: sign is spoken of
    - FAIL WA5 dust_devil: sign is spoken of
    - FAIL WA5 harpy_flock: sign is spoken of
    - FAIL WA5 giant_scorpion: sign is spoken of
    - FAIL WA5 satyr_band: sign is spoken of
    - FAIL WA11 harpy_flock lets a man know of it before he is at 30 m (sign at 43 m: [])
    - FAIL WA11 dust_devil lets a man know of it before he is at 30 m (sign at 45 m: [])
    - FAIL WA11 giant_scorpion lets a man know of it before he is at 30 m (sign at 48 m: [])
    - FAIL WA11 charcoal_outlaws lets a man know of it before he is at 30 m (sign at 44 m: [])
    - FAIL WA11 bone_coyote lets a man know of it before he is at 30 m (call at 57 m: [])
    - FAIL WA11 vrykolakas lets a man know of it before he is at 30 m (sign at 47 m: [])
    - SCRIPT ERROR: Invalid access to property or key 'knocks' on a base object of type 'Dictionary'.
    - SCRIPT ERROR: Invalid access to property or key 'knocks' on a base object of type 'Dictionary'.

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| test_wild_monsters | 0e596e205 | pass | 62 | 3.3 | 0 |
| test_every_script_loads | 0e596e205 | pass | 119 | 3.2 | 0 |
| test_creature_voices | 0e596e205 | pass | 113 | 4.5 | yes |
| test_valley_life_hook | 0e596e205 | pass | 115 | 4.4 | 0 |
