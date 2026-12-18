# Cloud M status

Brief: `docs/cloud/CLOUD_BRIEF_M.md`. Base: `origin/claude/overhaul-integration` 2b115976.

## Now
| Part | Branch | Commit | State | Gates | Frames owed |
|---|---|---|---|---|---|
| 1 Audit (`docs/cloud/m/REACH.md`) | claude/cloud-m-reach | 14ab752f | **done** (read-only trace, economy + politics/war/people, plan in §3) | n/a (doc) | - |
| 2a Economy felt (market fresh at midnight with reasons, real dialogue prices, caravan ETA/late/arrival, price-shock & famine news) | claude/cloud-m-economy | - | in progress | - | TBD |
| 2b Realm watch (realm-aware war news, heralds/proclamations, levy of named residents, refugees, refresh boot snapshots) | claude/cloud-m-realm | - | in progress | - | TBD |
| 3a War band (up to ~20, shouted FOLLOW/HOLD/CHARGE, allies in real fights, morale) | claude/cloud-m-warband | - | in progress | - | TBD |
| 3b Lord directives in Chronicle (OP_P_DIRECTIVE: taxes up/down, make peace, muster, build wall; hash-neutral when unused) | claude/cloud-m-directives | 98031ace | **READY for review** (not yet merged with a newer integration) | goldens 6/6 + long 18/18 unchanged (re-run by lead: 6/6 OK), lint OK, chronicle_ci portable gates pass, directives.sh 34/34, test_directive_desk_live 21/21 | map table decrees card; F11 realm line; PolicyEnacted notice |
| 3c Faction rank verbs, manor live, instanced battle | - | - | queued after 2b/3a | - | - |
| 4 Deeds | - | - | not started | - | - |

## Log
- 2026-12-18 10:51 UTC: session start (scheduled run). Inbox empty. Toolchain build started; audit of Chronicle -> player reach started.
- 10:58 UTC: REACH.md pushed (claude/cloud-m-reach 14ab752f). Key finding: most of the world is hidden by the live clock's filter (importance floor 0.3, place must be a settlement, no realm ids in the notice context) and by boot-only snapshots; politics cadence is monthly so a 10-min session sees almost no new politics; policies, ambitions, real levies and player political verbs do not exist in C++. Started lanes 2a (economy) and 2b (realm watch) in parallel worktrees.
- 11:01 UTC: started lanes 3a (war band) and 3b (directives, C++; goldens must stay unchanged when no directive is issued). Inbox empty.
- 11:27 UTC: inbox empty. Linux toolchain OK (Godot 4.8-beta5, 3 extensions, import exit 0, native smoke OK). WIP pushed: economy 327ee027, realm a1bae885, warband ff20bdc7, directives a38daa6b (all unverified until each lane's report).
- 12:05 UTC: 3b directives done (98031ace). Officers (ruler, heir, office holder, noble/official role, or fame >= politics.directive_min_fame plus ledger rank Elder) issue one decree per realm at the retinue's map table (~(-33,-24) m WNW of the green, E, "Realm decrees"). Same seed 4 months: raise taxes treasury 45302->45988, unrest 0.065->0.160. New DIRV contract table is unhashed/unsaved while empty and the 10 politics.directive_* knobs are staged, so goldens do not move. PC-lane edit: game/ui/chronicle_book.gd +17 lines (realm_policy field, realm_line(), subtitle line, export line). Not done: build wall raises wall level but adds no BR_WALL row (needs sites.cpp: PC worldgen lane's file, asking first); no Council hub page hook (desk is at the map table); make-peace effect untested; treasury moves monthly (~15 real hours at default speed) so the felt result is the notice and the levy at once, the coin later.
