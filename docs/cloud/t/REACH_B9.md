# REACH_B9: accessibility, gamepad reach, localisation completeness, released saves

Cloud T, part b9, branch `claude/cloud-t-b9`, 2026-12-21. Headless Linux only (Godot 4.8-beta5, llvmpipe / NOT
GPU-verified). Every claim below is proved by a test named next to it; every new check has a planted fault it catches.

## 1. Save migration from every released format

Proof: `game/tests/saves/test_save_released_formats.gd` (F1-F5, 38 checks). Fixtures: `game/tests/saves/fixtures/released/`
(made by the code of each tag; manifest `released_formats.json`; the playtest generator is
`tools/save_audit/released/gen_playtest_fixture.gd`). Table and reasons: `docs/SAVES.md` section 7.

| Tag | What a player had on disk | Reachable today | How |
|---|---|---|---|
| proto-0.1 | nothing (CLI snapshot format 1 only) | refused with a reason, shelf marks it unreadable | Title, Load Journey |
| proto-0.2, m2-0.1, m3-0.1 | `m2_prefs_<slot>.cfg`; CLI snapshots (format 2) | prefs migrate key by key; snapshots load via `load_valley`, a player joins, a day passes, re-save is format 3 | prefs on boot; snapshots are not on the player's shelf (they were never player saves) |
| playtest-2026-12-18 | `.rlmsav` format 3 + `prefs_<slot>.cfg` + `host_prefs.cfg` | the shelf lists it, Load hands it on, same tick, people, notices, player; plays on; prefs keep every value | Title, Load Journey, Load |

Bug found and fixed: every contract-0.4 save from before the 49 knobs appended since (m3-0.1 snapshots and every
playtest save) was refused: "knob table does not round-trip through the schema" (`chronicle/src/save.cpp`). The PC must
rebuild the Windows chronicle DLL.

How fixtures were produced headlessly: `git archive <tag> chronicle data`, `make` the tag's `chronicle_cli`, then
`--preset old_empire --seed 7 --years 1 --set world.size=small --save-at 1:<out>`. The playtest save: a detached checkout
of the tag, `tools/ci/cloud_linux_toolchain.sh --repo <checkout>` (that tag's GDExtensions), then the generator script.
Format 1 cannot be migrated without five retired C++ chunk decoders; no player file of that format exists.

## 2. Localisation completeness

- Runtime: `game/tests/l10n/test_l10n_runtime_leak_audit.gd` (16 checks) walks a live 2-slot session in both themes,
  opens all 30 Realm Ledger pages for both slots, and reads every visible control and every shown model field with
  `game/polish/l10n_leak_audit.gd` for "[missing:" and for bare keys (the release fallback). Run-time ids are exercised
  (per-target decree cards). Planted faults: a sentinel label, a bare-key button, an id-built card title, a bare key in a
  shown field. Verified against the real bug: with `civic_cards_model.gd` from before ac33abe8 the test fails 5 checks.
- Static: `tools/l10n_lint/key_usage.py` (data_tools_ci gate; 5 pytest cases incl. planted unused key and stale
  allow-list). 3008 keys: 1402 read as literals, 1209 through run-time patterns, 397 allow-listed with a reason in
  `tools/l10n_lint/key_usage_allow.json`. The list may only shrink.
- Gaps (allow-listed, not fixed; PC lane files):
  - L10N-GAP-1: the M7 player screens (`game/ui/screens/*`: inventory, map, journal, council, companions, crime, crafting,
    character, market, chronicle viewer) draw English literals; 240 `screen.*`, `empty.*`, `error.*` keys wait for them.
  - L10N-GAP-2: Title / New Journey / Settings / pause / save pages (`main_menu.gd`, `settings_window.gd`, pause menu)
    draw English literals for 70 `new_game.*`, `menu.*`, `settings.*`, `pause.*`, `save.*` keys.
  - L10N-GAP-3: calendar HUD, world HUD, notice toasts, dialogue panel, onboarding (83 keys).
  - L10N-GAP-4: 4 keys with no reader found (`atlas.market_line`, `dungeon.stage.done`, `law.syndicate.standing`,
    `setup.notable.none`).
  The runtime audit cannot see English literals: those screens leak no keys, they simply are not translatable yet.

## 3. Gamepad reach

Proof: `game/tests/ui/test_pad_reach_all_screens.gd` (47+ checks, real `InputEventJoypadButton` / right-stick events
into a sized SubViewport) with `game/polish/pad_reach_audit.gd`: from where focus lands, walk the d-pad graph (and
"right stick, then d-pad" for long pages), list every enabled button / slider / option / text field never reached.
Planted fault: a mouse-only button and a button boxed off by focus neighbours fail, named.

| Screen | Reached by pad | Closed by pad | Notes |
|---|---|---|---|
| Title | yes (was NO: nothing took focus) | n/a | fixed: PadNav on each Title window |
| New Journey, Your realm | yes (Begin Journey / Next were NO) | B to Title | fixed: footer row keeps left/right |
| New Journey, Where you begin | yes (rows below the fold were NO) | B steps back | Back exempt: B does it |
| New Journey, Advanced | yes (31 of 45 were NO) | B | fixed: follow_focus |
| Load Journey (with a save) | yes | B | |
| Credits, World Codex, Co-op | see test output | B | |
| Settings, all 5 tabs | yes | B | RB/LB turn tabs |
| Mod Manager | yes | B | |
| Character creator, 4 pages | yes (look page 46 of 78 were NO) | B steps back (MainMenu) | fixed: follow_focus |
| Realm Ledger, all 30 pages | yes (journal, workshop: far rows by right stick then d-pad) | B | |
| Hub tabs, Chronicle Book, Worldline, cards, notice board, talk | gated by `test_pad_pages` (73 checks, unchanged, green) | B | not walked exhaustively |
| Pause menu | Start opens, d-pad reaches Settings (`test_accessibility_live_reach`) | B | |

Root cause of most gaps: Godot's d-pad focus search skips controls clipped out of view in a ScrollContainer, and no
ScrollContainer in the game had `follow_focus`. PadNav now turns it on for every scroll container of its page.

## 4. Accessibility options

Proof: `game/tests/ui/test_accessibility_live_reach.gd` (LivingValley, pad only: Start, d-pad, A, RB/LB, B).

| Option | On Settings (Title / pause) | Live | Persists |
|---|---|---|---|
| Reduced motion | yes / yes | yes: controller motion_reduction, head bob 0 | yes |
| Text size | yes / yes | yes: HUD orchestrator text scale | yes |
| Colour-blind cues | yes / yes | yes: combat feedback palette (every frame) | yes |
| Caption speaker names | yes / yes | yes: caption strip reads the store per line | yes |
| Bark captions, subtitles | yes / yes | yes: same | yes |
| UI scale | yes / yes | was NO (no reader at all); now the window's 2D canvas (`AccessibilityLive`) | yes |
| Hold / toggle (sprint, crouch, attack, block, yield, radial) | yes / yes (Controls) | yes: InputBinder sync on change | yes |
| Key / pad rebinding | Controls tab rows | not driven here (rebind capture needs raw device events) | binder file |

UI scale applies one factor per window: with several local players on one screen, the window takes the local slot's.

## 5. What the PC must photograph (real GPU)

1. Title with a pad only, no mouse moved: focus ring on Continue / New Journey at boot (Title, 1600x900 and 2560x1080).
2. New Journey, Your realm: d-pad down to the last realm card, the page scrolls with focus; d-pad right along the footer
   from Advanced to Begin Journey and Next.
3. New Journey, Advanced: d-pad to the bottom knob rows; the scroll follows.
4. Character creator, Appearance page: d-pad down to the voice rows ("Hear it", the steppers).
5. Settings, Display: UI scale at 0.75, 1.0, 1.5, 2.0 on the Title and in the valley (HUD, pause menu, ledger): nothing
   clipped, nothing off-screen, the safe frame kept. This is new behaviour; it has only been read headless.
6. Realm Ledger, Workshop page: right stick down, then d-pad, reaches the reserved crafts at the bottom.
7. Load Journey with a playtest-2026-12-18 save on the shelf (copy the fixture, gunzipped, to `user://saves/<w>/`): the
   card reads well, Load works, the valley opens on the saved day.

## 6. Left

- English literals on the screens in L10N-GAP-1..3 (PC lane: port to `t()` keys; the allow-list shrinks as they go).
- The hub tabs, Chronicle Book, Worldline and cards are pad-gated by `test_pad_pages` but not walked exhaustively.
- Rebinding by pad (capture of a new button) is not driven headless.
- Per-player UI scale on a shared split screen.
