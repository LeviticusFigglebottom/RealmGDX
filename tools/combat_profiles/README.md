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
| P05 | First person is shorter in every timing row and cheaper in light stamina; no hyper armour in first person. The bow's longer first-person hold before sway is reported as info (the spec chose it). |
| P06 | Block arcs 120 degrees (cos 0.5) and 140 degrees (cos 0.34), 0.15 m first-person forgiveness capsule, NPCs on `tp`. |
| P07 | Each weapon id exists in `data/combat/weapons.json`; reach equals `FALLBACK_WEAPONS` `reach_m` + 0.55; bow draw and hold match `draw_time` / `hold_time`; hands agree. |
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

- **lucerne_warhammer:** the spec has it two-handed with reach 1.80 m, which matches
  `FALLBACK_WEAPONS` (1.25 m, 2 hands). `weapons.json` has it one-handed at 0.80 m. One of the two
  weapon tables needs to change; the spec follows the fallback.
- **telegraph_min_ms** is not in `feedback.json` yet. `profiles.json` copies the value (400) for the
  checker; `feedback.json` stays the source once the AI track adds it.
- **NPC windups:** NPCs use the third-person profile, and 10 of its windups are under 24 frames (for
  example the dagger's 9-frame light). Spec 4.4 item 5 says the FSM clamps every enemy windup to the
  floor after all modifiers, so an NPC with a dagger telegraphs for 24 frames while the player's own
  dagger stays at 9. The port needs that clamp in the FSM for NPC actors only.
