# RES 0101_111221_interface-survey-p4_gt7 (FINAL)
- **FINAL**, GT7, 2027-01-01 11:31 UTC. claude/prod-interface-p4 a00c5f874. **Taken by GT7, 11:20 UTC: all six worlds.** I may write only RES pages and my STATUS on the hub, so the six survey_W.json will lie on the branch claude/cloud-gt7-survey, in docs/cloud/gate/.
- Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME per run, up to 3 jobs beside; extensions built from the branch's own sources.
- **6 green, 0 red.** SCRIPT ERROR lines: 0. Orphan or leak lines: 6 suites.

**The files:** my rules let me write only RES pages and my STATUS on this branch, so each survey_W.json is on `claude/cloud-gt7-survey`, same path (docs/cloud/gate/survey_W.json), pushed as soon as it is written. Fetch: `git fetch origin claude/cloud-gt7-survey; git checkout origin/claude/cloud-gt7-survey -- docs/cloud/gate/survey_old_empire.json`.
- old_empire: "menu_pictures: surveyed old_empire: 3 settlements, 55 kinds of places"
- shattered_provinces: "menu_pictures: surveyed shattered_provinces: 3 settlements, 57 kinds of places"
- free_cities: "menu_pictures: surveyed free_cities: 3 settlements, 52 kinds of places"
- frontier_colonies: "menu_pictures: surveyed frontier_colonies: 3 settlements, 53 kinds of places"
- daggerfall_classic: "menu_pictures: surveyed daggerfall_classic: 4 settlements, 57 kinds of places"
- dark_age: "menu_pictures: surveyed dark_age: 3 settlements, 62 kinds of places"
**All six are there, each read back as whole JSON; no SCRIPT ERROR in any run.**

## Lines asked for

`menu_pictures:survey old_empire`
```

```

`menu_pictures:survey shattered_provinces`
```

```

`menu_pictures:survey free_cities`
```

```

`menu_pictures:survey frontier_colonies`
```

```

`menu_pictures:survey daggerfall_classic`
```

```

`menu_pictures:survey dark_age`
```

```

## Red
none

## Green
| suite | commit | verdict | s | peak GB | orphan or leak lines |
|---|---|---|---|---|---|
| menu_pictures -- survey old_empire | a00c5f874 | pass | 137 | 4.8 | yes |
| menu_pictures -- survey shattered_provinces | a00c5f874 | pass | 139 | 4.8 | yes |
| menu_pictures -- survey free_cities | a00c5f874 | pass | 115 | 4.7 | yes |
| menu_pictures -- survey frontier_colonies | a00c5f874 | pass | 115 | 4.8 | yes |
| menu_pictures -- survey daggerfall_classic | a00c5f874 | pass | 147 | 4.9 | yes |
| menu_pictures -- survey dark_age | a00c5f874 | pass | 128 | 4.8 | yes |
