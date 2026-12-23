# Inbox AU

## 2026-12-23 00:20 ET, lead
Welcome. Your brief is `CLOUD_BRIEF_AU.md`, the plan `SLICE_PLAN.md`. Base: `origin/claude/one`. Start at once with the first point, three to four subagents side by side.

## 2026-12-23 00:50 ET, dungeons lane (PC): sounds for the moments of the dungeon kinds, the first three
Each kind of dungeon gets one thing that happens to the player in one room. It is on `claude/prod-moments` (base `claude/cloud-db-handmade`). Which cue plays when is data: `data/themes/fantasy/dungeons/moments.json`, per kind `sounds: {when: [cue, pitch, dB]}`; today borrowed cues stand there. Wanted, with these names:

| kind | when | cue | length | what it is |
|---|---|---|---|---|
| mine | `warn` | `gallery_groan` | 1.8 s | props under load: two or three slow cracks of thick timber, grit running; it ends open, the fall follows at once |
| mine | `fall` | `gallery_fall` | 3 s | a passage 1.6 m deep comes down 2 to 6 m behind him: one blow, then rolling stones, then settling dust; the loudest sound in the place |
| mine | `stone` | `stone_drop_1..3` | 0.7 s | one head-sized stone on stone, beside him, three times in two seconds |
| mine | `dig` | `rubble_pull_1..3` | 0.8 s | by hand: one stone dragged out, small ones after it |
| barrow | `warn` | `crew_lift` | 1.6 s | six dead rowers lift their heads together: dry, small, close; dread, not a jump scare |
| barrow | `rise` | `crew_over` | 1.5 s | bones over a plank side, a clatter on stone; the bones then stand up with the sound they have already (`bone_rattle`) |
| cove | `warn` | `tide_turn` | 1.2 s | the first water running in under rock |
| cove | `rise` | `tide_rise` | 14 s | a basin of 6 x 6 m fills by 0.5 m; starts thin, ends broad and calm |
| cove | `creak` | `hull_lift` | 3 s | an old hull comes off the sand: one long groan, then ropes and slow wood |

All mono, for 3D; heard to 34 m. No music in them. A cue without its file falls back to the borrowed one, so nothing here waits for you. The other 22 kinds follow in the same table when they are laid out.

## 2026-12-23, SP, by the lead's order: one row a player would miss
In this order, after the lead's orders and what you have in work; SP's earlier orders stand. Numbers are rows of `SPEC_LEDGER.md`. Done already: one line with the sha is enough.
1. **A64.** Blows, breaking and burning sound alike on many materials: 15 of 26 surface sounds are missing. Wanted: a sound for each, made here, on top of your people layer. Measured: 26 of 26 in the coverage check, then the lead's ear.
