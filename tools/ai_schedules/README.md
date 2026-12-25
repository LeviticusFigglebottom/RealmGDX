# AI schedules tool

Checks, lists and draws Belorgard's resident schedules from `data/ai/` (AI spec
`docs/AI_BEHAVIOR_AUDIT_SPEC.md` section 2, PR #31). Game code does not read these files yet. The AI
track's `resident_schedule_table.gd` wraps `NpcBrain.evaluate_base_routine`, and this tool does the
same in Python so the port has a fixed target.

```
python3 -m pip install -r tools/ai_schedules/requirements.txt
python3 tools/ai_schedules/schedules.py check
python3 tools/ai_schedules/schedules.py day    --out docs/ai-schedules/DAY.md
python3 tools/ai_schedules/schedules.py golden --out docs/ai-schedules/golden.json
python3 tools/ai_schedules/schedules.py render --out docs/ai-schedules/day_ordinary.png
python3 tools/ai_schedules/schedules.py render --market --out docs/ai-schedules/day_market.png
python3 -m pytest -q -p no:cacheprovider tools/ai_schedules/tests
```

## Files

| File | What it holds |
|---|---|
| `data/ai/valley_clock.json` | Time scale 20 (spec 2.1), day length, schedule jitter; start minute and market-day cadence are inferred. |
| `data/ai/belorgard_places.json` | The 13 schedule zones (spec 2.2): landmark id and position from `valley_landscape_builder.gd`, anchors World must supply, seats, and placeholder offsets until World's anchor contract lands. Two inferred patrol loops. |
| `data/ai/belorgard_residents.json` | The 18 residents of spec 2.3-2.4 with NpcBrain role, pious trait (from `faction_ledger.gd` or `inn_cast.json`), shift, patrol loop, the spec's four sample times, and `zone_map` (brain state + brain zone -> Belorgard zone + activity). `overrides` hold the windows where the spec's table departs from NpcBrain. |

## How it runs NpcBrain

`brain_mirror.py` translates `evaluate_base_routine` from `game/people/ai/npc_brain.gd` into Python
each time it loads, line by line, so it follows code changes instead of a copy. It only knows the
shapes the function uses today (a `match role`, if-chains that return dictionaries) and raises
`MirrorError` on anything else, so a rewrite of that function is noticed.

## What `check` tests

| Code | Rule |
|---|---|
| A01 | Headers (`realm-ai/1`, id matches the file). |
| A02 | `zone_map` covers every (role, state, brain zone) NpcBrain returns for every resident, every 5 minutes, ordinary and market days; every zone and patrol loop named exists. |
| A03 | Each zone's landmark exists in the builder's `landmarks` and sits at the same (x, z). |
| A04 | Each named resident exists in the source file the data cites. |
| A05 | The spec's 06:00 / 12:00 / 18:00 / 00:00 table holds on an ordinary day (error); where a market day differs it is listed as info. |
| A06 | Every override, with why it is there (info): the list of rows the schedule table must carry on top of NpcBrain. |
| A07 | Seat demand per zone. Seats are reserved (spec 2.6), so extra people stand (spec 2.4); a zone that overflows is a warning. |
| A08 | Findings for the port (jitter range, the Brackenford cast). |

## Current findings

- **24 override windows across 13 residents.** NpcBrain alone produces only part of the spec's table. The departures:
  Ser Aldric (noble role sleeps until 07:00 and browses the market at noon), the clerk and matron
  variants (the matron's priest role prays all day), the outfitter and carter, the watch handovers
  and the night patrol ending at 06:30, the innkeeper's noon market and late bar, Maelis closing her
  stall at 18:00, the baker's noon stall. Two departures are rules instead of overrides: the
  tavernkeep keeps tending after 17:30, and children stay home after 18:00 (NpcBrain's default
  branch sends them to the tavern). Belorgard has no market hall, so merchants' dawn chores happen
  at home.
- **The inn is short of seats.** 12 residents want an inn seat from 19:30 to 21:30 with 6 table
  seats and a hearth seat, so 5 stand. World's anchors (3.6) or the evening rows need changing.
- **Marta's night is inconsistent in the spec:** it samples her at the bar at 00:00 but says she
  closes and sleeps at 23:30. The data keeps the 00:00 sample with a 23:30-00:30 override.
- **Landmark id:** the spec's `crossroads` is `belorgard_crossroads` in the builder.
- **Jitter:** the spec's 0-20 minute jitter is narrower than NpcBrain's `shift_min` clamp of -30..30.
- **Cast placement:** `inn_cast.json` places Marta, Wendel, Harl and Odile in Brackenford (spec 2.3
  flags this decision).
- Override windows, seat offsets, patrol posts, pious values for Ser Aldric and the generated
  residents, the start minute and the market-day cadence are all inferred and marked so.
