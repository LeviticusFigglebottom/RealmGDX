# STATUS MQ (cloud lead MQ: the story engine and the major quest lines)

## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| all (frame + seven lines) | `claude/cloud-mq-frame` | `97ba2e17` | **READY** (fresh merge on `cloud-u-all` `f97d0ee9` + `cloud-z-all` `7e1c3003` + `overhaul-integration` `ae62fb98`) | 4 MQ suites: `test_story_lines` 13/13, `test_story_engine` 15/15, `test_stories_journey` 11/11, `test_story_bots` 14/14 (3 presets, 717 plays, 279/279 choices, 41/41 endings); 0 SCRIPT ERROR; neighbours green: `test_villains_journey` 16/16, `test_valley_town_crisis` 7/7, `test_z_belorgard_fit` 9/9, `test_valley_life_hook` 5/5; data_tools 76/76; overhaul OK; theme_lint 0 T01 (12949 = baseline); raw_rng 0; input strict 0; l10n strict 0/0; save_audit OK; fork_drift fresh | Merge this one branch. No `chronicle/` change: no DLL rebuild. No PC-lane file touched. Shared edits: `valley_session.gd` (2 lines: subsystem, price term), `valley_life.gd` (1 provider line), `valley_deeds.gd` (4 lines: story mood), `people/town_pressure.gd` (4 lines: `story` term, +-30), `data/packs/registries.json` (2 registries), CI list (4 rows), `docs/SAVES.md` (2 rows). Docs: `docs/cloud/mq/STORIES.md` (engine and schema), `REACH.md`, `BOTS.md` (lengths, choices, a year later), `SETPIECES.md` (21 set pieces: place, cast, camera, light, music). llvmpipe / NOT GPU-verified: no frames taken |
| next 1: the crown keeps its word | `claude/cloud-mq-next` | `a3e31782` | done, READY with the rest | `chronicle/tests/claim.sh` 29/29 (in run_m1; guard has a planted fault); chronicle_ci ALL PORTABLE GATES PASS, goldens 6/6 and 18/18 unchanged; `test_story_claim` 13/13 (3 presets, refusals, planted); `test_story_bots` 14/14 (279/279 choices, bounded retry); lines 13/13, engine 15/15, journey 11/11; theme_lint 0 T01 (baseline); l10n strict 0/0; input strict 0; save_audit OK | **`chronicle/` changed: rebuild the DLLs.** `OP_P_SEAT` (appended; neutral name for theme lint), binding `submit_seat` / `seat_check` / `seat_rejections`, EK_SUCCESSION subkind `SH_CLAIM`, theme text `CLAIM`, SIM_CONTRACT §20.13 |
| next 2: play two lines as a player | `claude/cloud-mq-play` | `2b5b525c` | in progress (sub-lane): war line by keys and clicks from New Journey | - | `docs/cloud/mq/PLAY.md` on that branch lists the gaps found so far (G1..G11) |
| next 3: night at night, first hour quiet | `claude/cloud-mq-night` | `9d3258e4` | done, merged into `cloud-mq-next` (`f4b4d688`) | `test_story_hours` 6/6 (each check with a planted fault); bots 14/14 with hours | Stage field `hours` (dawn, morning, day, noon, dusk, night, midnight; 21 stages marked, four scenes' words set right). First hour = 2880 game minutes from the slot's start: no lead but "Your own past" until the player asks "Anyone need a hand?" at the innkeeper (new talk row; `game/scenes/valley/valley_talk.gd` +2 lines). Saves: `quiet_until`, `asked`, `now_min` (SAVES.md row). Photograph: the feast at the fish weir/mill after 21:00, the guild alley at midnight |
| next 4: prehistoric words, seven lines | `claude/cloud-mq-words` | `a697f0ec` | done, merged into `cloud-mq-next` | `test_story_theme_words` 12/12 (coverage 1270/1270 words + 92/92 shared, 81 fantasy-only terms barred, 6 planted faults) | overlay `data/themes/prehistoric/stories/`; registries `themes.stories.*` |
| 0 reach audit | `claude/cloud-mq-reach` | `567ad7e0` | done (in frame) | - | `docs/cloud/mq/REACH.md` |
| lines war, crown | `claude/cloud-mq-lines-a` | `bd1dad4b` | done (in frame) | validator | - |
| lines below, faith | `claude/cloud-mq-lines-b` | `1524a47c` | done (in frame) | validator | - |
| lines guilds, wild | `claude/cloud-mq-lines-c` | `fa67e601` | done (in frame) | validator | - |

## Log

- **2026-12-22 ~07:30 UTC:** Session start (scheduled run, no earlier STATUS_MQ). Base `origin/claude/cloud-u-all`
  (`f97d0ee9`) + `claude/cloud-z-all` (`fb72922f`) + `claude/overhaul-integration` (`ae62fb98`), clean merges, on
  `claude/cloud-mq-frame` (`18c8aa72`). Linux toolchain bootstrap running. Reach audit started in a parallel worktree.
  Plan: the engine is a pure deterministic model (like Y's `VillainRoll`) cast from a Chronicle snapshot, lines as
  data, a `ValleyLife` provider "stories" that puts the cast where the player meets them, one save chunk.
- **2026-12-22 ~09:00 UTC:** Frame pushed (`126841c8`): `StoryEngine` (pure model: leads one at a time, stages,
  waits, clocks that move on without you, checks, fights, the world's answer to cast deaths / town fallen / war /
  peace / ruler changed, recast by rule or an orphan ending, endings that mark the world, mood and price terms,
  songs; LAIR mixed save), `StoryCast` (30 person rules and 11 place rules over the live Chronicle, figures as the
  fallback so every preset casts), `ValleyStories` (ValleyLife provider: anchors, HUD prompt, card, journal quest
  `story:<line>`, effects on purse, deeds, a real death, trait nudges, bounty, rumours, notices, proclamations, pins,
  R's plot desk, a real fighter). Line validator with 9 planted faults. "Your own past" line (10 stages, 6 endings,
  casts the creator's tie). No `chronicle/` change.
- **2026-12-22 ~10:40 UTC:** All seven lines in `claude/cloud-mq-frame` (war 12 stages / 8 endings, crown 12/6,
  below 11/5, faith 10/7, guilds 12/5, wild 11/6, past 10/7), written in three parallel worktrees and merged. Bots
  found and the engine now fixes: a player's own person could be cast (after regicides the player can be a ruler's
  heir; the Chronicle refuses to kill a player) - players are never cast; the elder rule could pick the ruler; a site
  role with no site fell back to a person's name. Theme lint: data keys (`purse`) and Chronicle role tokens marked
  `theme-lint: ok`. Mod spec: `stories.lines`, `stories.words` registries (mod_lint caught them).
- **2026-12-22 ~11:00 UTC:** Fresh merge of `cloud-z-all` `7e1c3003` (72 locally generated `.uid`/`.import` files that
  z-all now tracks were deleted first: untracked, generated by `--import`). All gates green, part READY.
  Known limits, honest: no hour condition (night scenes are night in the words only); no pronouns per cast member
  (the writing avoids he/she); a coup without a death (seating a chosen claimant) needs a Chronicle lever the binding
  does not have - the crown's "crowned" kills the king and the Chronicle's succession picks the heir, so the claimant
  may not be the one crowned (the ending's words say the claimant is crowned: needs the PC lead's call); the war line
  needs an enemy realm (every preset tried has one); both themes: the lines are written for the fantasy theme, the
  prehistoric theme reads the same words; a fight is a bandit's body and brain.
- **2026-12-22 ~11:05 UTC:** Second scheduled run. INBOX 06:10 ET read: three orders on `claude/cloud-mq-next` (from
  `cloud-mq-frame` + `cloud-z-all` `4cdf9647`; `overhaul-integration` already in). Toolchain bootstrap on a fresh
  container. Sub-lanes started in their own worktrees: `cloud-mq-play` (two lines by keys and clicks, war with
  enlisting, siege, change of sides; wayfinding mended) and `cloud-mq-night` (hours on stages, first-hour silence).
- **2026-12-22 ~11:50 UTC:** Order 1, the lever: `OP_P_CROWN` in `chronicle/` (players.cpp `crown_check` /
  `apply_player_crown`, a 5-line guard in `sys_politics.cpp` so the realm's own succession after a killing does not
  unseat a crowned claimant; only a claim trips it). Refusals: dead, rules, player (a player's person never; a player
  sits only through a plot by standing), not_sworn, bad_realm, no_actor. The story effect `crown` and the `crowned`
  ending (kill, then crown the named claimant). **`chronicle/` changed: the PC rebuilds the DLLs.**
- **2026-12-22 ~12:20 UTC:** The lever renamed `OP_P_SEAT` (theme lint barred "crown" in core code); refusal order puts the
  claimant's own reasons first (dead, player). Bots: a seated claimant lowers legitimacy, so later crown plays met more
  ruler changes and 4 choices went unplayed; plans the world cut short are now played again (twice a plan, 12 a line):
  279/279. Prehistoric words for all seven lines merged (clans, chiefs, the long hearth, shells for coin).
- **2026-12-22 ~12:45 UTC:** `cloud-z-all` `b274da63` merged (no `chronicle/` change); night and first-hour sub-lane
  merged; the prehistoric overlay given the new hour and ask words and the four scenes whose time words changed
  (`test_story_theme_words` 12/12). Play sub-lane (two lines by keys and clicks) still running on the new tip.
- **2026-12-22 ~15:15 UTC:** `cloud-mq-next` gates on its tip (`f4b4d688`): story suites claim 13/13, hours 6/6, theme
  words 12/12, lines 13/13, engine 15/15, journey 11/11, bots 14/14; neighbours villains journey 16/16, valley life hook,
  belorgard fit green; data_tools 76/76; overhaul OK; theme_lint 0 T01; l10n 0/0; input 0; save_audit OK; fork_drift
  fresh; chronicle_ci all portable gates. The play sub-lane is walking the war line end to end: found so far that each
  rest's autosave held about a gigabyte in a long headless play (the bot turns "Autosave After Resting" off; **for the
  save/perf owner**), a townsman on the Flagon's forecourt can take the E meant for the rest, and the goal line's
  hours were not read before setting out (mended).

