# STATUS P (cloud lead P: town voices and long-play soak)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| 1 Crisis barks and dialogue | `claude/cloud-p-voices` | 77109baa | GATES RUNNING (core profile) | test_town_talk 41/41, test_valley_town_voices 18/18, dialogue/people/talk/inn suites 16/17 (the 1 is test_crime_chain, pre-existing, part 4), test_m10_second_theme_gate 29/29, data_tools_ci 70/70, overhaul_checks_ci OK (report-only), raw_rng 0, theme_lint 0 T01 (13067), l10n 0/0, input 0, datalint 0, save_audit OK, fork_drift fresh | TextGrammar now also loads a theme pack's own grammar (`game/themes/<theme>/data/dialogue/*.json`); new registry `themes.dialogue.town` in data/packs/registries.json |
| 2 People act on the crisis | `claude/cloud-p-acts` | - | STARTED | - | - |
| 3 Long-play soak of the walked valley | `claude/cloud-p-soak` | - | STARTED | - | - |
| 4 test_crime_chain and TM04 | `claude/cloud-p-oldfails` | - | STARTED | - | - |

Base: `origin/claude/duet-stage3` (032c6256); `origin/claude/overhaul-integration` does not contain it yet.

## Log

### 2026-12-21
- 20:50 UTC: session started from the brief; no earlier STATUS_P. Branch base `origin/claude/duet-stage3`. Linux toolchain bootstrap running.
- 21:10 UTC: part 1 WIP pushed (8c74ab14): TownStory (coming/here/easing/over), TownTalk, town.json for fantasy and prehistoric; wired into the valley residents' barks, BarkDirector, greetings, a town topic, shop prices and the notice board. Parts 2, 3, 4 running as subagents in their own worktrees.
- 21:40 UTC: part 1 at 77109baa. Fixes found on the way: data/themes/prehistoric/ tripped surfacing_lint E11 (moved the prehistoric lines into the pack), mod_lint wanted a registry for town.json (added), hedge transforms on shouts read badly (barks said plainly), one resident repeated a quiet line five times (per-slot ring of the last 16 town barks), a prosperous town talked of plenty forever (plenty or want over 10 days is ordinary life again). Core profile running on the branch.
