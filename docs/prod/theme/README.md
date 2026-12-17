# Lane c-theme: theme audit, theme lint, theme-data callers (B5 / M10)

Branch `claude/cloud-c-theme` (from `claude/overhaul-integration` @ `3dd7b6eb`), cloud lead C, Linux container.

## State

Audit done (`AUDIT.md`, machine counts in `FINDINGS.md`). Lint `tools/theme_lint/` done and wired into `tools/ci/data_tools_ci.sh` (2 gates). Fixes: in progress.

## Decisions

- Severity: S1 boot/gate-blocking > S2 wrong behaviour > S3 wrong text/look (defined in `AUDIT.md`).
- Words are matched inside string literals only; identifiers like `_build_tavern()` are code structure, not counted.
- Palette = non-grey `#rrggbb` literals and numeric `Color()` literals; greys carry no theme look and are skipped.
- Gated scopes: `game/core`, `game/economy`, `game/themes/*.gd`, `chronicle/src`, `chronicle/gdx/src`, `gdx/src`, `game/world`, `game/quests`, `game/ui`. `game/scenes` (PC lanes) and `chronicle/theme` (the compiled fantasy stand-in) are audited, not gated.
- Tests, `tools/` capture scripts and `results/` are out of scope.

## Audit counts

13,117 findings in 228 files; 10,587 in 169 files in the gated scopes. noun 2,014, rule 4,716, palette 6,315, path 70, branch 2.

## Lint baseline

Start: 10,587 (169 files). Now: 10,587.

## Fixes

Done: none yet. Remaining: see `AUDIT.md` "Fix order".

## Gates

Not run yet on this branch.

## Shared files edited

- `tools/ci/data_tools_ci.sh`: 2 gates added (theme_lint tests, theme_lint check).

## For c-packs

Nothing yet.

## Frames owed

None yet.
