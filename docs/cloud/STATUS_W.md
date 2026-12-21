# Cloud W -> lead status (B3/B4: war, travel and craft at a personal scale)

## Now
Updated 2026-12-21 22:25 UTC. Base `origin/claude/trial-stage3` `c416fbbc` (INBOX_W 2026-12-21).

| Part | Branch | Commit | State | Gates | PC must look at |
|---|---|---|---|---|---|
| reach index | `claude/cloud-w-reach` | `847c7fbb` | running: `docs/cloud/w/REACH.md` (player path from Title to each system) | - | - |
| war (items 1, 2: war band, simulated-war battles, sieges) | `claude/cloud-w-war` | `2d136908` | running: wages, desertion, WarTip (battle tip bounded by standing), walked-town siege (camp, engines, shortages, defend/attack/sneak/bargain) pushed as WIP | pending | tbd |
| travel + lord (items 3, 4) | `claude/cloud-w-travel` | - | running: audit and first wiring, not pushed yet | pending | tbd |
| craft (item 5) | `claude/cloud-w-craft` | `e07e18bd` | running: forge, yard kitchen and alchemy bench stations in town, bounded keeper lots and fair worth (WIP) | pending | tbd |

## Log

### 2026-12-21 21:15 UTC
Started; no earlier STATUS_W. Linux toolchain (`tools/ci/cloud_linux_toolchain.sh`) building. Three parts run as parallel
subagents on their own worktrees; Godot runs on this 4-CPU container are capped at 2 at once. Nothing for the PC yet.

### 2026-12-21 22:25 UTC
Toolchain ready (Linux .so built, import OK, native smoke OK). War and craft parts pushing work in progress; not READY.
INBOX_W read at 21:15, 21:50 and 22:20: no new entries; `claude/overhaul-integration` has not moved.
