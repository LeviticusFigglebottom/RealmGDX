# STATUS R (cloud lead R: realms rise, toppling a ruler)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| 1. A small realm's way up | `claude/cloud-r-rise` | `37395081` | WIP, tuning against the soak | - | - |
| 2. Overturning a ruler, by standing | `claude/cloud-r-plot` | `60f38d5e` | READY (on stage3 `032c6256`) | goldens 6/6 + 18/18 unchanged; chronicle_ci green; `plots.sh` all pass; data_tools 70/70; overhaul 69/69; theme 0 T01/T02 (13067); l10n 0/0; input 0; raw_rng 0; player_singleton 0; save_audit OK; fork_drift fresh | **chronicle/ changed: rebuild Windows DLLs** (`submit_plot` etc.); GPU look at the war-council "Plots against the ruler" page; balance call: no probe run ended in a coup (see log) |
| 3. Proof live (Godot tests, soak cause) | `claude/cloud-r-plot` | `60f38d5e` | READY | `test_plot_live.gd` 34/34 (success with save/reload, crushed then prison/release, betrayed), registered in CI; soak run F with `claimant` probe (BIG_PROBES): 6/6 presets within every band | Windows: `plots.sh`, `run_m1.sh`, `test_plot_live`, `test_ruler_war`, `test_directive_desk_live`, `test_valley_player_words`, `test_wave7_valley_stations` |

## Log

- 2026-12-21 20:50 UTC: session started from `origin/claude/duet-stage3` (`032c6256`; integration `29f4c86d` does not yet contain it). INBOX_R read. Linux toolchain bootstrapping. Parts 1 and 2 run as parallel worktrees.
- 2026-12-21 22:05 UTC: Linux toolchain bootstrap OK (Godot 4.8-beta5 + 3 .so). WIP pushed on both part branches. INBOX_R unchanged.
- 2026-12-21 23:30 UTC: Parts 2+3 READY on `claude/cloud-r-plot` `60f38d5e`. New player command `OP_P_PLOT` (start, join, back a claimant, win notables by persuasion or pay, strike, revolt, expose, leave), odds by `deed_standing`; a coup seats the claimant on the same realm (Succession subkind coup, why() leads to the plot); failure: gallows below standing 2, a year in prison below 3, exile plus bounty at 3+, half the wealth to the treasury. No new save chunk (plot Situation fields). `PlotDesk` per slot + war-council page, 61 l10n strings. Lead re-checked: goldens 6/6 and `plots.sh` pass. Pre-existing failure not ours: `test_l10n_locale_pack_override` fails on unchanged `032c6256` too (C21 added a 6th decree card, no `directive.kind.declare_war` string). Balance note for the PC lead: in the soak no claimant probe ended in a coup (about 22 of 60 strikes crushed, 9 betrayed, 2 found by the court); a standing-2 lord does not take a cohesive realm. Merge note: `OP_P_PLOT` was appended to the ops list; if Part 1 also appends ops, the second merge renumbers.
- 2026-12-22 01:00 UTC: Part 1 WIP `37395081`: per-realm rise measure (`chronicle_cli --realms-every`, "One rose (realm)" column), roads up under `politics.model=living` only (leagues against a feared realm, claims, momentum, unions, hired swords), `rise_test` with planted faults; tuning against the 6x10x300 soak. INBOX_R unchanged.
