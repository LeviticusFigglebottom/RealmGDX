# Combat profiles tool

Checks, resolves and draws `data/combat/profiles.json`, the third-person and first-person timing
tables from `docs/COMBAT_CONTROLS_AUDIT_SPEC.md` section 4 (PR #31). Game code does not read the file
yet. The Camera and combat track ports `ActionFSM` onto it; this tool gives that port a fixed target.

```
python3 -m pip install -r tools/combat_profiles/requirements.txt
python3 tools/combat_profiles/profiles.py check
python3 tools/combat_profiles/profiles.py resolve --out docs/combat-profiles/resolved.json
python3 tools/combat_profiles/profiles.py table   --out docs/combat-profiles/RESOLVED.md
python3 tools/combat_profiles/profiles.py render  --out docs/combat-profiles/timelines.png
python3 -m pytest -q -p no:cacheprovider tools/combat_profiles/tests
```

## What `check` tests

| Code | Rule |
|---|---|
| P01 | Header (`realm-combat/1`, id `profiles`), required keys, 60 fps. |
| P02 | Every archetype names a known family, and each family's `members` list matches the archetypes. |
| P03 | Frame values are whole and positive; chain-from and cancel frames sit inside the swing. |
| P04 | The spec's own summary line holds (third person light: totals 26/42/51/46/64 f, stamina 9/14/16/10/24, parry 150/167/117/133/100 ms, i-frames 367/300/267/300/250 ms). |
| P05 | First person is shorter in every timing row and cheaper in light stamina; no hyper armour in first person; first person has no parry window, guard or protected dodge frames of its own (it takes `tp`'s). The bow's longer first-person hold before sway is reported as info (the spec chose it). |
| P06 | One guard arc (`shared.guard_arc_deg`) and one dodge price for both views, 0.15 m first-person forgiveness capsule. |
| P07 | Each weapon id exists in `data/combat/weapons.json`; `reach_m` is within 0.05 m of how far the voxel weapon's tip gets in its cuts, and `thrust_reach_m` in its thrusts, within 30 degrees of the aim, measured (a longer side reach is printed as information) (`docs/combat-profiles/measured_reach.json`, written by `game/combat/tests/measure_weapon_reach.gd`) and the family hit cone `arc_deg` is no wider than the tip sweeps (30 degrees is always allowed); `weapons.json` and `FALLBACK_WEAPONS` agree on the nominal reach; bow draw and hold match `draw_time` / `hold_time`; hands agree. |
| P08 | After the archetype multipliers, chain and cancel frames still fall inside the resolved recovery. |
| P09 | `telegraph_min_ms` (400) is in `data/combat/feedback.json` (a warning until it is), and which NPC windups the FSM will clamp up to the 24-frame floor. |

## How archetype multipliers are applied

Spec 4.2 says "per-archetype multipliers apply on top (frames are rounded after multiplying)". The tool
reads that as: `frame_mult` scales the attack frames (windup, active, recovery, chain-from, cancel
frames and the hyper-armour windup frame); `poise_mult` scales poise damage; `parry_mult` scales the
parry window. Dodge, block, stamina and hit-stop stay family values. Rounding is half away from zero,
which is GDScript's `roundi`. This reading is inferred; if the port chooses otherwise, change
`resolve_one` and regenerate `docs/combat-profiles/`.

## Current findings (seed data as committed)

- **Reach is measured, not derived.** The voxel weapons are shorter than the smooth meshes the spec's
  reach column was written for (arming sword 1.50 m then, 1.25 m now; spear 2.55 m then, 1.55 m now).
  `reach_m` is the tip's farthest flat distance from the hero's axis during ACTIVE frames, within 30 degrees of the aim, from
  `measured_reach.json`. `weapons.json` `reach_m` is the nominal design reach that grid lengths derive
  from (`tools/gear_grids`), and is no longer added to an offset.
- **lucerne_warhammer** has its own row, `wpn.polearm.lucerne` (two-handed, nominal 1.9 m);
  `wpn.blunt.warhammer` stays the short hammer.
- **telegraph_min_ms** is not in `feedback.json` yet. `profiles.json` copies the value (400) for the
  checker; `feedback.json` stays the source once the AI track adds it.
- **NPC windups:** NPCs use the third-person profile, and 10 of its windups are under 24 frames (for
  example the dagger's 9-frame light). Spec 4.4 item 5 says the FSM clamps every enemy windup to the
  floor after all modifiers, so an NPC with a dagger telegraphs for 24 frames while the player's own
  dagger stays at 9. The port needs that clamp in the FSM for NPC actors only.
