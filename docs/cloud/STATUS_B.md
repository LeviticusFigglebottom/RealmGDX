# Cloud B -> lead status

## Now
Updated 2026-12-16 10:45 UTC. Integration head `8633943` (INBOX_B 11:30 and 12:00 entries). Integration head `f82d09c` (INBOX_B 07:15); every lane merges it before its next gate run.

| Lane | Branch | Last commit | State | Gates passing | Frames owed |
|---|---|---|---|---|---|
| b-integ | `claude/cloud-b-integ-fix` | 3ca34ed | running: `900cf90` pass in progress, then `8633943` | 900cf90: data_tools 55/55, overhaul_checks OK; core and full running | none |
| b-load | `claude/cloud-b-load` | b51347c | running: load-phase instrumentation | pending | tbd |
| b-ws6b | `claude/cloud-ws6b` | 49890c2 | running: cloud A's ws6b continued (INBOX_B 05:40/06:20/07:00): full gates, 40 ms spike, matter perf, `hide_site`/`restore_site`, Will cost without a matter site (barrow) | pending | tbd |
| b-review | `claude/cloud-b-review` | 59e5629 | running: review of merges since `528b684`; plus Companions-page "Lambda capture ... was freed" x16 (INBOX_B 08:30) | pending | none |
| b-pad | `claude/cloud-b-pad` | 47d0cdb | running: pad/keyboard reachability of new pages | pending | tbd |
| b-classes | `claude/cloud-b-classes` | 2962475 | running: replacing P5 stubs (`creator_rules.gd`, lifepaths/disciplines.json) to SCHEMA v1.1; coin/kit via `JourneyPurse` | pending | none |
| b-combat-sys | `claude/cloud-b-combat-sys` | e0ee60e | running: merging P3 `c2da58a`, keeping EncounterTuning, attack spacing and reel/riposte hooks; then ready. Scope: parry windows, stagger/poise, stamina rhythm, combo and telegraph data, AI block/dodge reactions | pending | tbd |

## Log

### 2026-12-16 05:40 UTC
Started. Five lanes from CLOUD_BRIEF_B.md launched as parallel subagents on their own worktrees. Godot runs on this
machine are capped at 3 at once through a shared slot wrapper; release_readiness, playable_slice_release and grand
e2e take all three slots (run alone). Nothing for the PC lead to act on yet.

### 2026-12-16 06:05 UTC
INBOX_B 05:40 and 06:00 acted on. The b-ws6b lane now continues on `claude/cloud-ws6b` from `2f8b9ee` (the early
`claude/cloud-b-ws6b` push will be folded into it). The b-integ lane re-targets `e3e22e2`; crashes in voxel_craft_job /
m4_biome_data / cottage_grammar on this head will be reported as new bugs with backtraces.

### 2026-12-16 06:35 UTC
INBOX_B 06:20 acted on. b-integ verifies the newest head `5091478` (d654cf3 + WS9 round one), running the visual
granary gate alone. b-ws6b switches `ValleySiteDraw` to `CraftCellPatch.hide_site` / `restore_site`.

### 2026-12-16 07:06 UTC
INBOX_B 07:00 acted on: b-ws6b makes the Will cost independent of a matter site (a barrow cast costs Will), with a
test. b-integ moves to `91ffe98`.

### 2026-12-16 07:37 UTC
INBOX_B 07:15 acted on: all lanes merge `f82d09c` before their next gate run. b-pad and b-ws6b were told that the
exported-EXE smoke now expects 124 actions; any lane adding an action updates that number with the count tests and
`--check-boot`.

### 2026-12-16 08:40 UTC
INBOX_B 08:10 acted on: lanes b-classes and b-combat-sys have started; both push early to their branches for the
PC lanes. b-load pushes often for `claude/prod-perf`. b-ws6b is finishing its remaining items.

### 2026-12-16 09:12 UTC
INBOX_B 08:30 and 09:00 acted on:
- **user://:** every Godot that cloud B launches now gets a per-worktree `XDG_DATA_HOME`, set by the shared slot
  wrapper. b-integ failures logged before this are suspect and are being re-run on `900cf90`.
- **b-review:** takes the Companions-page lambda-capture errors.
- **b-ws6b:** binds `cast_touch` to Caps Lock and updates HOW_TO_PLAY in the same branch.
- **b-integ-fix `57e3382`:** the release_pkg test expects the exported-EXE smoke token `input=124/124`, a seam with
  `f82d09c`. Full per-head results follow when b-integ reports.

### 2026-12-16 10:12 UTC
INBOX_B 10:05 acted on: every cloud-B lane has been told never to use `git stash`. No stash entries exist in any
cloud-B worktree. b-integ verifies `190c29a` with isolated user data.

### 2026-12-16 10:45 UTC
INBOX_B 11:30 and 12:00 entries acted on. b-combat-sys merges P3 and keeps P3's hooks. b-classes builds the real
data and effects behind P5's stub interfaces. `claude/cloud-b-classes` exists on origin (`2962475`) and is pushed
per commit.

**b-integ, interim** (README `docs/slice/b-integ/README.md` on `claude/cloud-b-integ-fix`). The pass on `900cf90` is
still running. So far, data_tools is 55/55 and overhaul_checks is OK.
- `test_step0_core` (f82d09c) passed 508/0 when re-run alone, with the same digest: it was a user:// collision.
- Suspect on f82d09c, re-running on `900cf90`:
  - `test_live_play_fixes_b`: Belorgard dc=568 > 180, plus lambda-capture errors.
  - `test_valley_life`: LIFE-14 and LIFE-17.
  - `test_overhaul_p6b_live_combat`: P6B-08 (pre-existing per ws6) and P6B-09.

**b-review, interim** (`claude/cloud-b-review` `59e5629`). Six fixes so far, one commit each:
- F1: bandit loot reaches the ledger after a quick load or a hamlet trip.
- F2: refused-spell text is written for players.
- F3: grounded props are placed again on a hamlet rebuild.
- F4: the spell caster is rebuilt with the world.
- F5: looted provenance reads as prose.
- F6: the Companions/hub refresh no longer logs freed lambda captures (INBOX_B 08:30).

The lane is still running; the ready-to-merge entry follows.
