# STATUS SK (cloud lead SK: skill trees in the shape of Bannerlord)

## Now

**`claude/cloud-sk-all` @ `d187dcf9f` is READY for the PC** (all eight parts merged; contains `origin/claude/cloud-z-all`
`fbef13500` and `origin/claude/overhaul-integration`; gates green on this merge). SK itself changes no `chronicle/`,
`gdx*` or schema (the base does: the PC's DLL rebuild is the base's). Headless Linux only: nothing is GPU-verified.

| Part | Branch | State | Gates on `d187dcf9f` | PC must look at |
| --- | --- | --- | --- | --- |
| 0 engine, rules, bridge, lint | `claude/cloud-sk-trees` -> all | READY | `test_sk_book` 10/10; `skill_trees_lint` 0 (tests 15/15, planted faults) | `docs/cloud/sk/DESIGN.md` |
| 1 might: blade, heavy, polearm | `claude/cloud-sk-might` -> all | READY | MIGHT 11/11, keys 12/12 | `docs/cloud/sk/reach/might.md` photo list |
| 2 finesse: short, ranged, riding | `claude/cloud-sk-finesse` -> all | READY | FIN 12/12, keys 9/9 | `reach/finesse.md` |
| 3 grit: unarmed, athletics, smithing | `claude/cloud-sk-grit` -> all | READY | GRIT 12/12, keys 9/9 | `reach/grit.md` |
| 4 wits: roguery, scouting, tactics, engineering | `claude/cloud-sk-wits` -> all | READY | WITS 13/13 (one run crashed in the engine's threads, `propagate_notification` from a worker, signal 11: the base's threaded voxel code; the rerun passed), keys 31/31 | `reach/wits.md` |
| 5 presence: charm, leadership, trade | `claude/cloud-sk-presence` -> all | READY | PRES 15/15, keys 7/7 | `reach/presence.md` |
| 6 lore: medicine, stewardship, elements, mysteries | `claude/cloud-sk-lore` -> all | READY | LORE 13/13, keys 16/16 | `reach/lore.md` |
| 7 screen model, teachers, books, paths, reach | all | READY | `test_sk_trees_live` 11/11; `test_sk_reach_player` 8/8 (clicks from Title, keys through `Input.parse_input_event`); `test_life_skills` 13/13 | `SkillTreeModel` to draw; `docs/cloud/sk/REACH.md` photos 1-4 |
| 8 bots, 30 days, curves | all | READY | `test_sk_bots` 6/6 | `docs/cloud/sk/CURVES.md` |

Other gates on `d187dcf9f`: `data_tools_ci` 80/80 (skill_trees gates included); theme_lint = baseline 12978, 0 T01/T02/T03;
l10n `--strict` 0/0; key_usage 0; raw_rng 0; input_lint `--strict-raw` 0; save_audit `--check` OK; fork_drift fresh;
config_reach 0 errors; public_lint 0. Not run: the full `-Profile core` sweep.

Headless Linux only: nothing here is GPU-verified.

## Log

### 2026-12-22
- 07:30 UTC: session started. Brief and INBOX read; no earlier STATUS_SK. Branch `claude/cloud-sk-trees` from
  `origin/claude/cloud-u-all` @ `f97d0ee9`. Linux toolchain bootstrap running. Mapping the live hooks for every skill
  (combat, riding, athletics, craft, trade, war band, law, talk, property, healing, discovery, building, magic).
- 08:40 UTC: toolchain built (Godot 4.8-beta5 + three Linux .so). Engine `SkillBook` (game/progression/skill_book.gd):
  six attributes over twenty skills, levels 0-300, learning limit `25 + 20 x attribute + 30 x focus`, a tier every
  25 levels with two perks, bounded effect keys; GameSession subsystem `skill_book` (PLYR). Bridge
  `ValleySkillBookLife`: seeds the start once (creator, an older save's weapon levels and smithing), learns weapon
  skills from `WeaponSkills.use_recorded`, gates the 24 older weapon perks by the tree's choice, folds tree keys into
  the felt numbers, quiet toasts, a choice card after a rest. Six attribute parts started in parallel (one worktree
  each). Known: `test_life_skills` SK5-SK7 fail on this base (the tree took over the weapon toasts; a typed-array
  error in the gate, fixed in `0f49ea60`); the might part updates or fixes them.
- 09:40 UTC: `claude/cloud-sk-trees` merged `origin/claude/cloud-z-all` and `origin/claude/overhaul-integration` (no
  conflicts, no `chronicle/`, `gdx*` or schema change: no DLL rebuild). Added `SkillTreeModel` (PC to draw), retraining
  at the drill-master (price + a day of practice), `lesson` / `read_book` / `rival_mult` APIs, take-overs start with
  their trade's tree, free points spent by the fire, `test_sk_trees_live`, `test_sk_bots`. First bot run: a warrior
  maxed blades (300) by day 14; added a quadratic term to the XP step and slowed rate and character levels (warrior
  now 234 at day 30). Six parts pushing to their branches. INBOX_SK: nothing new.
- 11:30 UTC: all six parts READY and merged into `claude/cloud-sk-all` (conflicts only in the CI list, StationCraft's sales
  cap (trade + smithing now add), and the war band's follow pace (z-all's new movement keeps the riding perk)).
  Twenty skills, 400 perks, `skill_trees_lint` 0 on the whole tree. Decisions: a repair teaches engineering only
  (it taught smithing too); forge perks read the session's book without creating one; `player.skill_rate` (existing
  knob, no schema change) is the trees' speed. Bots on all twenty: first choices came after 3.5-7.5 h of mixed play,
  so below level 25 the rate doubles; now 6/6 bands (CURVES.md). INBOX: audit 1 orders read. For SK: (1) reach is now
  also proven QA's way (`test_sk_reach_player`: clicks from Title, keys through `Input.parse_input_event`, card
  clicks), running; (2) item 7: the trees now speak at most twice in ten minutes (choices before levels; a level is
  told at 1 and every 5). Not GPU-verified. `chronicle/` and schema untouched: no DLL rebuild.
- 12:40 UTC: on `claude/cloud-sk-all`: `test_sk_reach_player` 9/9 (audit rule 1: Title -> New Journey -> The Open World
  by clicks, keys through `Input.parse_input_event`, E at the drill ring unlearns, E by the Flagon rests, the card's
  perk is clicked and the next blow at the post carries it; the trees within two lines in ten minutes). A night slept
  in the Flagon's interior (another scene) is now answered too (the book keeps the night it last offered). Keys tests
  8/8 suites green; live: trees 12/12, finesse 12/12, grit 12/12, wits 13/13; might 3/11 after the z-all merge (the
  yard's armory rack became the smith's shop, so its "E until an axe" no longer arms you): the might part is adapting
  the test. **For Z (item 3):** by the Flagon, about 4-5 m from the door, E rests with no words on the HUD (prompt
  empty, `legacy_key_action` = rest); our reach test found it there; when "no words, no act" lands, the trees still
  answer a night slept inside.
- 14:20 UTC: `claude/cloud-sk-all` @ `460cf9757` merged the newest `origin/claude/cloud-z-all` (integration
  `b033b701`) and `overhaul-integration` (no conflicts, no `chronicle/`, `gdx*` or schema change). Might and lore
  adapted their live tests to it the player's way (the smith's boards for an axe and a spear; the quick bar and the
  spell key; keys through `Input.parse_input_event`): might 11/11, lore 13/13, `test_life_skills` 12/12. The skill
  tree files are registered for data packs (`data/packs/registries.json`; mod_lint 176/176, datalint 0, parity
  fixture current). `data_tools_ci` 77/78 before that fix (only mod_lint's coverage test, now green). Full SK
  sequence re-running on this tip.
- 16:30 UTC: the parts' live tests now drive the game the player's way on the merged tip (keys through
  `Input.parse_input_event`, card and board buttons clicked; where a test still tops up the purse or seeds a level it
  says so in its header). Two changes to keep the first hour quiet (audit item 7) and keys never held: after a night
  the card opens only when a perk waits (points follow the perk in the same card), and a start comes with the tiers
  its starting levels open already chosen (no card on the first night; a teacher unlearns them). With these,
  `test_life_skills` (X's, with its once-a-day forge) is 13/13. A repair teaches engineering only. On `0d5a66812` the
  base merged 62 more z-all commits (resolved: X's arrest fine in DialogueService beside the charm keys, the
  homestead's camp now only at night beside the engineering plan fee, the stall's till-share theft beside the
  roguery lift key). **The base changes `chronicle/`** (z-all's, not SK's): Linux toolchain rebuilding now, then
  the full SK sequence; the PC rebuilds DLLs for that base anyway. SK itself touches no `chronicle/`, `gdx*` or schema.
- 20:40 UTC: READY. Final base merges brought N's inn card (E by the Flagon asks first: Sleep by night, wait for
  dusk by day): the parts' tests now take the night that way (`game/tests/sk/sk_night.gd`); presence rests where the HUD
  says Rest. Open, for the owner and other lanes: (1) the K sheet still shows WeaponSkills' cards: it should draw
  `SkillTreeModel` (PC lane); (2) books and teachers for the fourteen non-weapon skills are API only (no place yet);
  (3) presence asks whether `DialogueService.attitude_score`'s fixed speech 30 should read the charm level; (4) grit
  proposes the tree become smithing's one level (StationCraft and TradeSkills read it); (5) `CompanionParty`'s hard cap
  of 4 blocks a companion-cap perk; (6) some live tests still top up the purse once or seed a level near a tier, each
  said in its header.
