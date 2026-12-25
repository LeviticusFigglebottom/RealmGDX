# Vertical slice WS3: talk in the valley and the hamlet

Branch `claude/slice-ws3`. Base: slice-ws2 `2debd9b` + integration `de00776` (merge `9c40f32`). This lane then merged
integration `d654cf3` (valley-crash, ws5b; merge `dcceaf2`) and `f82d09c` (WS9, mouse-capture fix; merge `ea5a292`),
as the cloud lead asked. Scope: slice plan R13 and WS3; GAME_PLAN M2 "topic dialogue with 6 NPCs, barks" and "tell
apart in 30 s"; UI spec S09; lead decision (e).

## What changed

- **You can talk to the valley's residents.** Walk up to a Belorgard resident and press the interact key while they
  are in front of you (within 2.8 m, a 110° cone, or within 1.3 m facing any way). That opens the S09 dialogue panel.
  The conversation runs on WS5's people: `session.deeds.dialogue`, a DialogueService on Belorgard's PersonStore. The
  town's talk therefore carries everything WS5 built:
  - deed lines, first- and second-hand, with their source ("Just last night Rowan came running to tell me you set
    the tithe granary alight…");
  - rumours, people, prices and small talk;
  - charm, bribe and threaten;
  - the watch's arrest flow.

  The controller is `ValleyTalk` (`game/scenes/valley/valley_talk.gd`), one per local player slot.
- **WS2's OPENING tie comes first.** Every response passes through `ValleyOpening.enrich(slot, resp)`. With the
  sellsword background, Marta's first line is "Hold on — I know your face well enough. You still owe me twelve crowns
  from last we met, and I mean to collect." The player's Person is the one `ValleyOpening.apply_slot` joined, with the
  background's name.
- **Quest givers hook you.** Some residents ask for help: Clerk Rowan Ash (who keeps the notice board), Captain
  Torwald Reed, Ser Aldric, and anyone with a Situation of their own in the store. Each adds:
  - the grammar's `request.hook` line in their own voice;
  - a line that names the work from the board: "It's on the board as "The Empty Sacks of Selomar" in Selomar. 1 day
    left; it is at crisis."

  The menu then offers "I'll take it on." That choice calls
  `session.quest_board.accept_from_hook(slot, 0, giver_name)`. The quest goes into the journal (PlayerQuestLog) with
  a map pin, and a toast says "Written in your journal: …". The conversation then goes on without the offer.
- **Residents are told apart in their first lines.** At a first meeting, the quirk tic is now the speaker's own:
  - Orin "*Whistles through a gap in their teeth*";
  - Wendel "*Whittles a spoon that will never be finished*";
  - Odile "*Glances at the shadows*";
  - Harl "...Not near the water. Never near the water.";
  - Marta hums.

  Before this change, the generic "*fidgets*" won about half the time. It is done with a new opt-in TextGrammar
  option, `conditioned_only`, which drops the catch-all fragments at the top symbol. Only the talk controllers pass
  it, so the inn's lines and their seeds are unchanged.
- **The hamlet binds its own people.** `HamletPeople` (`game/people/hamlet_people.gd`) builds a PersonStore from
  the stamped residents, the same way `hamlet_demo.gd` builds its ItemLedger from the site:
  - one Person per drawn resident, with key = `resident_id`;
  - Chronicle notables under their own names;
  - household kin under names from their culture's name rules (`data/themes/fantasy/cultures/<culture>.json`), so
    the stamped "House 3 Head" becomes "Simkin Mosswell", for example, and kin share a family name;
  - kin bonds, and a visible quirk with a tic of its own.

  It is deterministic through RealmRng. `HamletTalk` (`game/scenes/hamlet/hamlet_talk.gd`) runs the same panel on
  the hamlet's WorldHudOrchestrator.
- **The S09 dialogue panel** (`game/dialogue/ui/dialogue_panel.gd`, plate `dialogue.html`):
  - A bottom panel at most 1100 × 360 du. It may grow only with the text size, and never past 42% of the canvas.
  - The portrait oval (140 × 170 du) sits in its own left cell (`DialoguePortrait`, `dialogue_portrait.gd`): a gilt
    ring and an engraved ground, with the speaker's initials in the skin's title face, ink on ground. It shows
    initials until there is portrait art.
  - A name plaque above the speech column. The speech column scrolls.
  - The choices are one vertical list, numbered 1–9 for the `dialogue_choice_N` keys, in their own column with its
    own scroll. Labels wrap; they never clip.
  - Keys and pad work through actions:
    - `dialogue_next` / `ui_down` and `dialogue_prev` / `ui_up` move the highlight and wrap round the list (pad
      d-pad);
    - `dialogue_confirm` / `ui_accept` (pad A) say the highlighted choice;
    - 1–9 pick a choice directly;
    - `dialogue_close` / `menu_back` / `pause` say farewell.

    The mouse still works.
  - The skin follows the speaker's culture, as before. When the root reports 0 × 0 (headless), the panel now sizes on
    the design canvas (`UiMetrics.canvas_size`), as the other UI surfaces do.
- **The silent "E buys grain" is gone.** In `action_context_interact`, the `else` branch that bought one grain unseen
  has been removed. With nothing in reach, the key does nothing. The WS5 market stall card sells grain.
- **Barks use real names.** Every resident's bark speaker passes the bark gate's real-name rule. Each named
  resident's bark name is the same person the talk panel names: the bark says "Orin Forge" and the panel says
  "Mastersmith Orin Forge". Generated residents (the baker, the night watch, the children) join Belorgard's people on
  their first talk under the name their bark shows, with a quirk of their own.

## Decisions (one line each)
- Choices sit in a third column beside the speech column, not under it. Twelve topics would not fit under the text in 360 du, and the column is still one vertical list.
- The portrait cell shows the speaker's initials in a gilt oval until there is portrait art. The cell, its size and its slot are final.
- A stall keeper at their stall (`stall_front`) is dealt with through WS5's stall card, not the talk panel. The same person can be talked to anywhere else.
- In the valley, talk comes after the props, the Flagon door and the combat interactables, and before WS5's board, granary and stall cards and the tavern/smithy fallbacks.
- In the hamlet, talk comes before the stations and living events: a resident you are facing within 2.8 m is the target you meant.
- Quest givers are Rowan Ash, Torwald Reed and Ser Aldric (`ValleyTalk.GIVER_KEYS`), plus anyone with a wanted Situation in the store. Each asks about the first open work on the board (local first, nearest clock).
- `accept_from_hook` gets giver id 0 and the giver's name. PersonStore ids and Chronicle ids come from separate counters that meet (Marta's store id equals Cedric of Draordor's Chronicle id), so matching by id would take Cedric's quest when you talk to Marta.
- `accept_from_hook` now takes the same work `hook_quest` shows (new): the giver's own quest first, then the first notice the player has not taken. The old code fell back to a local Chronicle quest only, and Belorgard often has none.
- The tell-apart fix is a TextGrammar option (`conditioned_only`), not a change to DialogueService or the data, so inn seeds and goldens are unchanged.
- Generated valley residents are added to Belorgard's store lazily, on first talk. A rebuilt store (after a load) adds them again on their next talk.
- The hamlet's player Person is "the wayfarer", the hamlet's ledger name.
- Quirks that fall back to "*fidgets*" (`collects_buttons`, `loves_cheese`: their tic lines need an argument the context lacks) are not handed to generated or hamlet people.

## Edits to shared files (function + why)
- `game/scenes/valley/living_valley.gd`
  - `action_context_interact`: one line before WS5's presenter, `if not _in_dungeon and ValleyTalk.of(self).interact_from_player(): return`. The grain-buying `else` branch is removed and replaced by a comment.
  - `sync_modal_input_state`: `talk_open := hud_orchestrator.is_dialogue_open()` joins `any_modal` (player input off while talking) and the slot's MouseCaptureOwner gets a `&"dialogue"` reason (cursor for the clickable choices).
  - `overhaul_probe_screens` / `overhaul_probe_open` / `overhaul_probe_close`: a `"talk"` screen (Marta's conversation), so `tests/overhaul_checks/ui_layout_probe.gd` measures the panel on the PC.
- `game/scenes/hamlet/hamlet_demo.gd`
  - `_bind_world_hud_to_hamlet`: `HamletTalk.of(self).bind_people()` after the ledger and HUD binding (rebuilds call it again).
  - `_unhandled_input`: while the talk panel is open the hamlet ignores keys; the interact key tries `HamletTalk.of(self).interact_from_player()` first.
- `game/dialogue/ui/dialogue_panel.gd`: the S09 layout described above. The public API is kept: `show_response`, `close`, `choice_selected`, `bind_input`, `npc`, `player_id`, `active_skin_id`, `active_theme`, `_root`, `_unhandled_input`. New: `choice_buttons`, `portrait_cell`, `speech_text`, `move_selection`, `confirm_selection`, `measure`.
- `game/dialogue/text_grammar.gd` `expand`: the opt-in `conditioned_only` option (top symbol only).
- `game/scenes/valley/valley_quest_board.gd`: `accept_from_hook` uses the new `hook_quest`, and returns `title` and `clock` as well.
- `world_hud_orchestrator.gd`: not edited. `connect_dialogue_panel` (the `:1237` hook) is used as it is.
- `tools/ci/run_godot_headless_ci.ps1`: four core rows (below).
- `docs/SAVES.md`: a `none:tooling` row for the frames tool.
- The collision check over the branches in PC_LANES plus cloud-ws5c, cloud-ws8b, cloud-polish-r4, slice-ws9 and cloud-b-ws6b found no other branch editing these functions. ws6b and polish-r4 touch other functions of `living_valley.gd`. cloud-b-review, cloud-b-pad, cloud-b-load and cloud-b-integ-fix did not exist on origin, so there were no b-pad conventions to follow; pad reach here is plain actions.

## New files
- `game/dialogue/resident_talk.gd` (`ResidentTalk`): the per-slot talk controller. It handles reach, open, choose and close, and mounts the panel through `connect_dialogue_panel`. It also applies the quirk-tic rule.
- `game/dialogue/ui/dialogue_portrait.gd` (`DialoguePortrait`).
- `game/scenes/valley/valley_talk.gd` (`ValleyTalk`), `game/scenes/hamlet/hamlet_talk.gd` (`HamletTalk`).
- `game/people/hamlet_people.gd` (`HamletPeople`): the hamlet's PersonStore and a culture name expander.
- `game/tools/visual_audit/ws3_talk_frames.gd`: the PC frames tool.
- Tests under `game/tests/slice_ws3/` (below).

## Gates (Linux headless, Godot 4.8-beta5, cloud toolchain)
Each test: `godot --headless --path game --script <res path>`. All four are in the core list.

| Gate | Result |
|---|---|
| `res://tests/slice_ws3/test_ws3_talk.gd` (session-level, real ValleySession, sellsword background) | PASS 19/19 |
| — T1 two residents' first lines differ by quirk; 4/4 first-meeting tics are each speaker's own quirk lines | ok |
| — T2 Marta (the WS2 tie): first line is the `personal_tie` line, shown on the panel | ok |
| — T3 Rowan's hook names the board's work; "I'll take it on" accepts via `accept_from_hook` into the journal (status active, journal +1) | ok |
| — T4 granary burned, next evening: Marta's second-hand line names Rowan as her source | ok |
| — T5 hamlet people: real names, deterministic, a talk opens with topics, two first lines differ | ok |
| — T6 every resident bark speaker is a real name (0 bad of 18+), bark name = talk name | ok |
| — T7 0 orphans after the panels opened, closed and were freed | ok |
| `res://tests/slice_ws3/test_ws3_dialogue_s09.gd` (S09 measures at 1280x720, 1920x1080, 2560x1080, 3840x2160; text size 1.0 and 1.5) | PASS 8/8 |
| — portrait cell 140 × 170 du left of the speech column; 12 choices one vertical list, numbered; text fits; panel 1100 × 360 du (378 at text 1.5) inside the safe frame | ok |
| — upright; contrast worst 5.13:1 over body, labels, choices, name and portrait initials in hearthfolk, fjordfolk, imperial, fenfolk, goblin_warren and dark | ok |
| — `dialogue_next`, `ui_down`, `ui_up`, `dialogue_prev` and the pad d-pad move the highlight and wrap; `ui_accept`, `dialogue_confirm` and pad A say the choice; key 5 picks the fifth | ok |
| — ui_layout runtime rules on the panel's controls: 0 findings; `python3 tools/overhaul_checks/ui_layout.py --probe <its out= file>` gives **PASS, 0 runtime findings** (static: 0 rotated, 0 full-rect, 0 unbounded autowrap in 61 files) | ok |
| — 0 orphans | ok |
| `res://tests/slice_ws3/test_ws3_valley_talk_live.gd` (the real LivingValley) | PASS 11/11 |
| — E with nothing in reach: coin, pack, journal, pins, quests and deeds unchanged, nothing opens | ok |
| — E in front of Harl Tenpenny opens the panel through the orchestrator; movement and HUD step aside; cursor reason held | ok |
| — a topic answers; S09 measures hold live (1100 × 360 du, contrast 6.67); E while talking does nothing; the close key says farewell and gives the keys back; 0 script errors, 0 orphans | ok |
| `res://tests/slice_ws3/test_ws3_hamlet_talk_live.gd` (the real HamletDemo) | PASS 5/5: 50 residents → 50 people, 0 "House" names; E opens the panel on the hamlet's orchestrator; two first lines differ, each with its own tic; 0 errors, 0 orphans |
| `python -I -B tools/input_lint/input_lint.py --strict-raw` | 0 raw-key matches |
| `raw_rng_lint.py check`, `mouse_capture_lint.py check`, `shortcut_clash_lint.py check` | 0 / 0 / 0 |
| `bash tools/ci/data_tools_ci.sh` | 52/55. `fork_drift` is the expected staleness (not committed, per the rules). `save_audit` tests and mapping fail only on a STALE row for `ws2_flagon_frames.gd`, which comes from the base (WS2); this lane's frames tool is mapped. |
| `bash tools/ci/overhaul_checks_ci.sh` | exit 0 (report-only); `ui_layout` static PASS; runtime NEEDS_PC |
| `bash tools/ci/run_godot_headless_ci.sh -q` (core list, 70 Godot suites + 5 Python) | see "Core list" |

### Core list
`bash tools/ci/run_godot_headless_ci.sh -q` on the merged branch (integration `f82d09c` base), 75 entries
(5 Python checks + 70 Godot suites): **70/75 PASS** in the full run, and **75/75 once the 5 below were rerun**:
- `test_journey_continuity` (JC15) and `test_ws8b_barrow_save` (B4): rename / "file not found" under the shared
  `user://` path, because another lane ran the same tests at the same moment. Rerun with
  `XDG_DATA_HOME=<worktree>/.xdg_data` (the new isolation rule): PASS 18/18, PASS.
- `test_ws5b_granary_mesh`, `test_flagon_door`, `test_first_ten_minutes`: exit 137 (OOM, other lanes' Godot
  processes held about 9 GB). Reruns: PASS, PASS, and PASS 9/9.
  - One rerun of `test_first_ten_minutes`, made alongside another lane's copy of it, failed TM09 (the director's
    digest of observed barks differed between its two runs). Rerun alone under `.xdg_data`: TM09 PASS (A = B =
    `8d850909a87af198`).

All four WS3 suites passed in the full run: `test_ws3_talk` 19/19, `test_ws3_dialogue_s09` 8/8,
`test_ws3_valley_talk_live` 11/11, `test_ws3_hamlet_talk_live` 5/5. `test_rig` and `test_swing_contact` passed in this
run too.

Also run, because they use the DialoguePanel (full profile, not core):
- `res://scenes/inn/tests/test_ui_reskin.gd`: exit 0.
- `res://scenes/tests/test_launcher.gd`: LAUNCHER SUITE PASS 32/32, 0 orphans.

The frames tool was dry-run headless (`ws3_talk_frames.gd`, scene both). All 6 talk shots measured with vertical
choices, the portrait left of the text, text fitting, inside the safe frame, at most 1100 x 360 du, upright, and
contrast 6.67:1, at 1920x1080 and 2560x1080. The second-hand shot named its source.

## Frames owed to the PC

One command renders all seven, windowed at 1920x1080, High preset:

    godot --path game --script res://tools/visual_audit/ws3_talk_frames.gd -- out=<dir>

Run it with `XDG_DATA_HOME` set to a private directory if other tests are running. The tool boots LivingValley directly: seed 42, sellsword background ("Aaron Wayfarer", tied to Marta). It holds the
sky at 16:30. For each conversation it stands the player 1.5 m in front of the resident, facing them, and presses
the interact key. When the resident is indoors at that hour, it opens the talk directly and says so in the log. The
player's own camera is used. Next to the PNGs it writes `ws3_measures.json`: the S09 measures and the panel's
controls for every shot.

1. **`ws3_1_valley_talk_1080.png`: a valley resident conversation at 1920x1080.** The first of Harl Tenpenny, Orin
   Forge, Odile Vane, Edyth Barrow and Wendel Marsh who is out, after the "Small talk" topic.
   - Must show: the bottom panel with the portrait oval left (initials), the name plaque, the speech column (greeting,
     quirk tic, answer), and the numbered vertical choice list on the right.
   - The panel must be inside the safe frame and clear of the HUD bars, with no clipped text.
2. **`ws3_2_valley_talk_2560.png`:** the same conversation after the window is resized to 2560x1080.
   - Must show: the panel at most 1100 du wide and centred, with the world visible on both sides.
   - Run `tests/overhaul_checks/ui_layout_probe.gd -- out=<dir>/ui_layout.json`. It now opens the `talk` screen at
     all four resolutions. Then run `python3 tools/overhaul_checks/ui_layout.py --probe <dir>/ui_layout.json`: the
     `talk` runs must have 0 findings.
3. **`ws3_3_marta_tie.png`: Marta Quillfeather's first line.** She is out at 16:30 in the dry run. Must show the tie line first: "…You still owe me
   twelve crowns…".
4. **`ws3_4_quest_accept.png`: Clerk Rowan Ash after "I'll take it on".** Rowan is indoors at 16:30, so the tool
   opens the talk directly. The panel is the subject; the world behind is wherever the player stands.
   - Must show: the hook line, the work line ("It's on the board as …"), the player's "› I'll take it on.", and "Then
     it's yours. Mind the clock: …".
   - The toast "Written in your journal: …" should also show.
   - **`ws3_4b_journal.png`:** the journal screen with that quest and its clock.
5. **`ws3_5_hamlet_talk.png`: a hamlet resident's conversation.** hamlet_demo default site, the first visible
   resident, after "Small talk". Must show a real name on the plaque (not "House N …") and the hamlet culture's skin.
6. **`ws3_6_second_hand.png`: a second-hand deed line.**
   - Setup: the granary burned through `session.deeds.burn_granary` with the drawn residents as witnesses. The living
     clock is then advanced to 17:00 the next day.
   - The shot is the first townsperson (not the watch or Wendel) whose opener names their source. Headless, that was
     Marta: "Just last night Rowan came running to tell me…".
   - The log line `second-hand named=true` confirms it.

Also owed by eye:
- With a pad: d-pad up and down move the highlight and A says the choice; B leaves.
- With the mouse: the cursor shows while the panel is open, and the choices are clickable.
- After leaving, the camera takes the mouse back.

## Known gaps and notes for the merge
- The PC must merge this branch's `living_valley.gd` hunks by hand only if another lane changed
  `action_context_interact`, `sync_modal_input_state` or the `overhaul_probe_*` trio. No branch in the collision list
  does today.
- The inn keeps its own panel mount (`inn_evening.gd`). It gets the S09 layout too, because that panel is the same
  class. The inn tests that touch the panel (`test_first_ten_minutes`, plus full-profile `test_ui_reskin` and
  `test_launcher`) are listed in the core-list results below.
- Residents do not stop or turn to face the player while talking yet. That needs a small "held by talk" hook in
  `ValleyResidents` (AI owner).
- An incident in this worktree: on the first merge, a `git stash pop` picked up another lane's stash (the stash ref
  is shared by all worktrees of the repo). It put WS5c work-in-progress into six files here (`dialogue_service.gd`,
  `valley_deeds.gd`, `valley_deeds_presenter.gd`, `valley_granary_mesh.gd`, `craft_cell_patch.gd`,
  `voxel_overworld.gd`). None of it was committed. The files were reset to HEAD once `origin/claude/cloud-ws5c`
  (`afb1e2b`) showed the same work landed. A copy of that diff was kept outside the repo. If the WS5c lane misses a
  stash entry, that is where it went.
