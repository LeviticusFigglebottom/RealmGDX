# prod-quest: the orientation questline "The Road In"

Lane `prod-quest`, branch `claude/cloud-prod-quest`, cut from integration `f82d09c` and merged with integration
(`193d7d9`, then the head at the final gate run; see Gates). Scope: PRODUCTION_PLAN "Cloud A: prod-quest": a
designed first hour from arrival to the open valley, 6-10 steps, written for the tone, journal entries, map pins,
rewards, a skip for returning players, and each step flavoured by the creator's starter discipline.

## What was built

Eight steps, from dusk on the meadow road to the barrow mouth. Every step completes from real game events.

| # | Step (journal title) | Completes when (real event) | Reward |
|---|---|---|---|
| 1 | Down the Meadow Road | the player stands within 4.5 m of the Sunken Flagon's door (FlagonDoor's `entry()`), or goes through it | — |
| 2 | A Cup at the Sunken Flagon | back out through the Flagon's door after being inside (the door's `arrive_at = flagon_door`), or a conversation with Marta (WS3's `ValleyTalk.responded`, `talking_key = marta_quillfeather`) | — |
| 3 | A Night Under the Flagon's Roof | a rest at the Flagon's door (`action_rest_tavern`, the surfaces' rest count grows; the living clock runs to 07:00), or 6 h slept inside the Flagon; **and** the clock past 05:00 of the next day | Flagon latch-token (item; Marta, in the morning) |
| 4 | Bread, Nails and Notices | a purchase on the one purse (a "Bought" row in ValleySurfaces' journal: the stall card, the Market page) **and** the notice board read (its card, or the hub's notice board) | 10 cp |
| 5 | Ser Aldric's Yard | the lessons, each from the combat stack's own signals: **guard** = `enemy_attack_resolved` "blocked" from `duelist_ser_aldric`; **parry** = `parry_triggered` from him; **light / heavy** = a melee `combat_hit` on a straw man or Aldric, heavy by the swing (`last_melee_swing.heavy`); **bow** = an arrow's `combat_hit`; **spell** = a `spell_bolt` `combat_hit`. Counts by discipline (below) | the yard's gift, by discipline (item) |
| 6 | Smoke over the Watchtower Crag | the three Watchtower Crag outlaws (`bandit_skirmisher`, `bandit_marksman`, `bandit_cleaver`) all down | 40 cp |
| 7 | A Horse Called Bramble | prod-mount's `mount_acquired(slot, horse_id, how)` (ValleyMounts, merged here): bought at Harrow's Stable, or earned (Maud's card offers the quest's choice; `quest_offer_taken` -> `grant_horse(..., "earned")`) | Bramble |
| 8 | The Barrow Mouth | within 12 m of the Sunken Barrow's archway (`ValleyWorld.barrow_pos`) **while mounted**, or into the Hollowbone Barrow by its portal | 25 cp + door-stone rubbing (item) |

Around it:
- **The start choice** is on the orientation card, not a modal: "Show me the valley" / "I know these roads". Walking
  to the Flagon is the same as choosing to be shown. The same skip is in the journal on every orientation entry:
  **"Set the guided road aside"**. A skip closes every remaining step as "Set aside: you already knew this road.",
  pays every unpaid reward, pins every place and grants Bramble: the same end state as a full run (tested).
- **Journal**: each step is a PlayerQuestLog entry (`orient_<step>`, `quest_kind = "orientation"`, no clock, giver,
  objective, the step's text), accepted when the step starts, pinned as the tracked quest, completed with its outcome.
  The journal shows these without a day count ("◆ ACTIVE").
- **Map pins**: one per step at its place, through ValleySurfaces `add_map_pin` (the quest board's way), labelled
  "The Road In: <step title>".
- **Rewards**: coin through the one purse (`ValleySurfaces.credit_coin` + `ValleyPurse.reconcile` +
  `ValleyDeeds.reconcile_purse`), items through the slot's ItemLedger (`ItemModel.create_loot_unique` + `add_item`;
  the history says who gave it, where).
- **The card reads the line**: `OnboardingOverlay.set_quest_beat` puts the current step (eyebrow, title, text,
  checklist, the next thing to do with the player's own keys) on the orientation card instead of the five old arrival
  beats; in the yard the card teaches the next lesson in Aldric's words. Buttons: "Journal" / "Hide". In the valley the
  card was always suppressed (`live_clean_start`); while the line runs it is shown, after it ends it is quiet again.
  Inside the Sunken Flagon (the inn scene) the card shows the step read from the realm-travel snapshot.
- **Discipline flavour and lifepath**: `creator.orientation_flavour` (SCHEMA.md v1.1 §4) from the journey's creator
  chunk (`CreatorJourney.creator_from`: `session.journey.creator`, else the launch config), else the OPENING preset
  (only for journeys without a creator chunk), else blade; and `creator.lifepath.drive` adds one line to the arrival
  (why you came: the debt, the kin's letter, the graveside vow, the rival's name, the grandfather's compass). Both are
  fixed in the save when the line starts. Every step's text differs for blade, bow and staff; the yard's
  lesson counts, order and gift, Marta's and the others' talk lines differ too.
- **Save**: the session subsystem `orientation` (chunk PLYR, per slot), so quick save, autosave, Continue and the
  realm-travel snapshot carry it. Canonical JSON, whole numbers and strings only.
- **Talk**: lines for Marta, Ser Aldric, Captain Torwald and Maud Harrow per step and discipline are data
  (`orientation.json` `talk`); when WS3's ValleyTalk is in the valley, ValleyOrientation listens to its `responded`
  signal, counts Marta's welcome and shows the step's line in the same panel (`panel.show_response`), tested live
  against WS3's real ValleyTalk (OQ14). WS3's functions are not edited.

### New files
- `game/quests/data/orientation.json`: the line's text and rules (steps, lessons, items, places, talk).
- `game/quests/orientation/orientation_line.gd` (`OrientationLine`): per-slot progress, rules, journal/pins/rewards,
  skip, the card's beat, save protocol, `read_slot_from_save`.
- `game/scenes/valley/valley_orientation.gd` (`ValleyOrientation`): the valley glue (events, card, journal action,
  toasts, the rest's clock move, prod-mount hooks).
- `game/quests/orientation/orientation_interior_card.gd` (`OrientationInteriorCard`): the card inside the Flagon.
- `docs/slice/prod-quest/MOUNT_HOOKS.md`: the contract with prod-mount (adopts its QUEST_HOOKS.md).
- Tests: `game/quests/tests/test_orientation_line.gd`, `game/tests/prod_quest/test_orientation_live.gd`.

## Decisions (one line each)
- Not a parallel quest engine: the line is authored content whose steps live in PlayerQuestLog, pinned like the board, paid through the purse and ledger; OrientationLine only holds which step and which counters.
- The M5 beat engine and QuestDirector are for Situation-backed quests; the orientation has no Situation, so it uses their journal and pins but not their generation.
- The start choice is on the non-modal orientation card (plus the journal), never a modal card, so it cannot block other lanes' New Journey flows or tests.
- The line is offered on a New Journey (`journey.mode = new_game`) or with `session_config.orientation = "offer"`; `"off"` disables it; quick launches and old saves of non-new journeys never see it.
- An old save of a New Journey without the line gets it offered on Continue (the choice to skip is right there).
- Marta's welcome counts on the way back out of the Flagon (the inn is another scene and has its own people store; WS2's known seam), and on a valley talk with her once WS3 is merged.
- A rest at the Flagon's door now moves the living clock to 07:00 (at most 14 h, else 8 h) through `LivingClock.advance_minutes`; before, `action_rest_tavern` only moved ValleySurfaces' own hour, so the night passed nowhere.
- Yard lessons count only on yard targets (straw men and Ser Aldric) and only from his blows for guard and parry.
- Lesson counts by discipline: blade guard 2, parry 2; bow 3 arrows; staff 3 spells; hybrid parry 2, spell 2; everything else 1.
- The yard is the combat encounters' training yard at Aldric's post (dummies and the duelist), not the props lane's sparring ring (polish-r4); the lesson works wherever the dummies and Aldric stand.
- The first fight is the existing Watchtower Crag outlaws (no new encounter); the step completes when all three are down, whether or not the line was active when they fell.
- Bramble is earned (free) through Maud's quest choice because the crag came first; buying for 150 cp also completes the step.
- The barrow mouth is the Sunken Barrow archway landmark (-14, 136); the existing "Descend" portal stands in the village at (13.5, 17.5), so entering by that portal also counts.
- Names are prod-mount's (Bramble, Maud Harrow, Harrow's Stable); prod-mount is merged into this branch (`8dc6915`), the stand-in stable was deleted at the merge point.
- Marta's latch-token is given in the morning (end of the rest), not on the way out of the Flagon, so the door's round trip leaves the ledger as it was (test_flagon_door FD07).
- The pronoun (`derived.pronoun`) is not needed: the line speaks to the player in the second person.
- The card's checklist is one compact line (✓/◇ per item) so the card stays inside the HUD region.

## Edits to shared files (by function, for the merge)
- `game/scenes/valley/living_valley.gd`
  - `_process`: one line after the deeds presenter's tick: `ValleyOrientation.of(self).tick(dt)`.
  - `action_rest_tavern`: one line before the rent (`rests_before`), one after the flush: `ValleyOrientation.after_rest(self, rests_before)` (the clock to first light).
- `game/scenes/valley/valley_session.gd` `_rebuild_subsystems`: one line after `DungeonBarrowSave.register(self)`: `OrientationLine.register(self)` (kept out of `_register_session_subsystems`, which prod-mount appends to).
- `game/scenes/inn/inn_evening.gd` `_process`: one line after the `pc` guard: `OrientationInteriorCard.tick(self)`.
- `game/ui/screens/onboarding_overlay.gd` (prod-ui owns the layout; these touch only content): new signal `quest_beat_action`, var `_quest_beats`, new funcs `set_quest_beat`, `clear_quest_beat`, `has_quest_beat`, `_on_next_pressed`, `_on_dismiss_pressed`; `get_current_beat` (a quest beat after the contextual hint), `is_effectively_visible` (a quest beat owns visibility), `_render_slot` (quest beat branch: "n of N", the beat's button labels, text + checklist), `_ensure_ui` (the two buttons call the new handlers). prod-ui's `_snap_card_height` / `_layout` untouched.
- `game/ui/screens/journal_screen.gd`: new signal `quest_action_requested`, var `quest_actions_provider`; `_render_quest_detail` (no-clock status badge; provider buttons), `_format_row_button_text` (no day count for a no-clock quest).
- `tools/ci/run_godot_headless_ci.ps1`: core rows `test_orientation_line`, `test_orientation_live`.
- `docs/SAVES.md`: one mapping row (`orientation_line.gd`, PLYR, slot).
- Not edited: `world_hud_orchestrator.gd`, `launcher.gd`, `main_menu.gd`, `valley_world.gd`, WS3's files.

## Merge notes
- **prod-mount** (`claude/cloud-prod-mount` @ `8dc6915`) is merged into this branch; the stand-in stable is deleted. Merging prod-quest after prod-mount needs nothing more; `test_orientation_live` runs the stable step for real (Maud's card, earn, saddle, mount, ride to the archway).
- **prod-creator** (in integration `8633943`): bound; the live test makes its characters with `CreatorRules` (blade through the wizard's `journey_creator`, bow and staff in bare valleys through `session_config.creator`).
- **slice-ws3** (merged into integration `c3082da`, merged here): no WS3 function is edited. ValleyOrientation mounts `ValleyTalk.of(valley)` itself while the line runs (WS3 mounts it on the first interact and talks in the same call, which would miss Marta's first conversation), listens to `responded`, and re-shows the response with the step's line (`panel.show_response`). If WS3 prefers its own flow, ValleyTalk `_decorate` may append `ValleyOrientation.of(host).talk_lines(talking_key, npc)` instead; the re-show is then skipped by the `orientation_lines` flag.
- **prod-ui**: the orientation card is now shown in the valley while the line runs (it was suppressed by `live_clean_start`): its region must hold eyebrow, title, about 3 lines of text, one checklist line and the hint. The inn card shows the line's step instead of the five arrival beats.
- FORK_DRIFT.md not committed (lead regenerates).

## Gates (Linux headless, Godot 4.8-beta5, cloud toolchain; `XDG_DATA_HOME=<worktree>/.xdg_data`)
GATES_PLACEHOLDER

## Findings for other lanes
- The Timber Target Post (`dummy_timber`) cannot be hit by a melee swing from straight in front on the yard side
  (+Z): `HitSweeper.world_blocks` finds a world collider between the hero's chest and the post (seed 11, hero at
  (31.4, 2.75, 14.1), post at (31.4, 2.75, 12.8)). From another side the swing lands. Combat-feel or the props lane
  should look at what stands there (a fence or the sparring ring's collision).
- `docs/SAVES.md` row for `game/tools/visual_audit/ws2_flagon_frames.gd` is stale on integration (save_audit), and
  release_pkg's test expects `input=122/122` while the smoke script now says 124: both fail data_tools_ci on
  integration without this lane.

## Frames owed (PC lead renders; live flow through `launcher.tscn`, New Journey, old_empire, seed 11, first
## settlement, background `market_craft` (sellsword, so the blade flavour), 1920x1080 and 2560x1080)
One frame per step, each showing the orientation card in its HUD region (bottom left, above the vitals):
1. **Offer.** Right after New Journey loads, 18:00, player at spawn on the green. Card: "The Road In" with
   "Show me the valley" / "I know these roads"; no F1 panel over it.
2. **Down the Meadow Road.** After "Show me the valley", camera behind the player 6 m out from the Flagon's door
   (`FlagonDoor.entry().outside + out_dir * 6`), looking at the door, 18:00-18:10: the lamp, the card's step 1 of 8.
3. **A Cup at the Sunken Flagon.** Inside the inn at the threshold (`InnEvening.SPAWN_V`), facing the room: the inn's
   card reads "A Cup at the Sunken Flagon", not the arrival beats.
4. **A Night Under the Flagon's Roof.** Back on the forecourt, 2.4 m out from the door, prompt "[E] Rest at the
   Tavern" and card step 3; a second frame right after E: the sky at 07:00.
5. **Bread, Nails and Notices.** At the notice board (6.5, -20.5) at 07:30 with the board card open beside the
   orientation card (step 4, checklist "✓ Something bought at the market · ◇ The notice board read").
6. **Ser Aldric's Yard.** At noon, 1.6 m in front of Ser Aldric facing him, spar started: card body "Ser Aldric:
   Shield up (...)", checklist of six lessons.
7. **Smoke over the Watchtower Crag.** At (-42, 165) looking north at the tower, mid-morning: card step 6.
8. **A Horse Called Bramble.** At Harrow's Stable (prod-mount's `stable_anchor()`, or the stand-in (44, 10)) with the
   stable card open: "Ask Maud how a stranger might earn her".
9. **The Barrow Mouth.** Mounted, 8 m south of the Sunken Barrow archway (-14, 136) looking north: card step 8.
10. **The end.** Same place, one second later: the toast "The archway breathes cold on your face..." and no card.
11. **Journal.** J during step 5: the "Ser Aldric's Yard" entry selected, with "◆ ACTIVE", the objective, and the
   "Set the guided road aside" button.

**Contact strip of the yard lesson** (sample every 0.25 s, 12 frames, third person, camera 3 m behind the player,
1920x1080, seed 11, noon): (a) Aldric's wind-up, the block held, the blocked blow's sparks; (b) a parry at the start
of his swing and his stumble; (c) a quick cut and a heavy blow on the Timber Target Post from its west side (see the
finding above); (d) an arrow and a spell bolt into a straw man from 6 m. The card's checklist should tick through in
the same strip.

## Questline text as written (`game/quests/data/orientation.json`)

**Offer card:** "The Road In": "You come to Belorgard with the afternoon half gone, a stranger with the road still on
your boots. Smoke from a dozen chimneys, a lamp hung over the tavern door, and somewhere a dog with firm opinions
about newcomers. Would you be shown the valley, or do you know these roads already?" Choices "Show me the valley"
(A guided first day: the Flagon, the market, Ser Aldric's yard, the crag, a horse of your own and the barrow mouth.)
/ "I know these roads" (Set the guided day aside. You keep what it would have given you, and Bramble waits for you
at Harrow's Stable.). Hint: "Walk to the Sunken Flagon to begin. The same choice waits in your journal (J)."

**End:** "The Road In is behind you. The valley is yours now, with all its roads and all its troubles." / skipped:
"You set the guided road aside. Your things are in your pack, and Bramble waits at Harrow's Stable."

### 1. Down the Meadow Road (`arrival`)

*First evening · Belorgard* · giver: The road · objective: Reach the door of the Sunken Flagon before full dark. (After dark: Find the door of the Sunken Flagon by its lamp.)

- **default**: The road brings you in with the afternoon half gone. Across the green hangs the lamp of the Sunken Flagon. Whatever brought you to this valley, a fire and a bed come first.
- **blade**: Your sword-arm aches from the road and your shield has taken the shape of your back. Across the green hangs the lamp of the Sunken Flagon. A fire first; the world can wait until morning.
- **bow**: You have counted three hares and a fox since the bridge without once unslinging the bow. Across the green hangs the lamp of the Sunken Flagon, and the smoke from its chimney smells of mutton.
- **staff**: The staff is warm under your hand, the way it gets near old places; something in this valley is older than the village. Across the green hangs the lamp of the Sunken Flagon.
- **hybrid**: Steel on one hip, a spark in your pocket, and nobody here who knows which you will reach for. Across the green hangs the lamp of the Sunken Flagon.
- hint: Walk ({move}) to the door of the Sunken Flagon, west of the green.
- requires: `{"default": {"at_flagon": 1}}`
- done: default: The Flagon's door, at last, and the smell of mutton coming out to meet you.
- reward: `{}`

### 2. A Cup at the Sunken Flagon (`welcome`)

*First evening · The Sunken Flagon* · giver: Marta Quillfeather · objective: Go into the Flagon and be welcomed by Marta Quillfeather.

- **default**: Marta Quillfeather keeps the Flagon the way a captain keeps a ship: loudly, and with a ledger. She will have your name before your coat is off. Go in, warm your hands, and let her look at you.
- **blade**: Marta Quillfeather keeps the Flagon the way a captain keeps a ship: loudly, and with a ledger. She will want your sword hung by the door. Go in, warm your hands, and let her look at you.
- **bow**: Marta Quillfeather keeps the Flagon the way a captain keeps a ship: loudly, and with a ledger. She will want your bow unstrung before you sit. Go in, warm your hands, and let her look at you.
- **staff**: Marta Quillfeather keeps the Flagon the way a captain keeps a ship: loudly, and with a ledger. She has thatch over her head and long memories of sparks. Go in, warm your hands, and let her look at you.
- **hybrid**: Marta Quillfeather keeps the Flagon the way a captain keeps a ship: loudly, and with a ledger. A sword and a staff will get you two questions instead of one. Go in, warm your hands, and let her look at you.
- hint: Step inside ({interact} at the door) and speak with Marta ({interact}).
- requires: `{"default": {"welcomed": 1}}`
- done: default: Marta has decided you will do. For tonight.
- reward: `{"item": "orient.flagon_token"}`

### 3. A Night Under the Flagon's Roof (`rest`)

*First night · The Sunken Flagon* · giver: Marta Quillfeather · objective: Rest the night at the Sunken Flagon.

- **default**: The road is in your legs. Marta has a room under the eaves, a straw mattress that smells of lavender and old rain, and a price she calls fair. Sleep. The valley will still be here at first light, and so will its troubles.
- **blade**: The road is in your legs and the shield-strap has worn a groove in your shoulder. Marta has a room under the eaves, a straw mattress that smells of lavender and old rain, and a peg by the bed for your sword. Sleep. The valley will still be here at first light.
- **bow**: The road is in your legs. Marta has a room under the eaves with a window that looks north over the heather; you unstring the bow and hang it where you can reach it in the dark. Sleep. The valley will still be here at first light.
- **staff**: The road is in your legs and the staff hums faintly in the corner, as if it is listening to the hill. Marta's room under the eaves smells of lavender and old rain. Sleep. The valley will still be here at first light.
- **hybrid**: The road is in your legs. Marta has a room under the eaves; the sword goes under the bed, the staff against the door, and you lie awake a while deciding which you trust more. Sleep. The valley will still be here at first light.
- hint: Rent the room and rest by the Flagon's door ({interact}), or sleep inside.
- requires: `{"default": {"rested": 1, "morning": 1}}`
- done: default: You wake to the smell of bread and a rooster with no sense of proportion.
- reward: `{}`

### 4. Bread, Nails and Notices (`errand`)

*First morning · The market cross* · giver: Marta Quillfeather · objective: Buy at the market, and read the notice board by the market cross.

- **default**: "A measure of grain for my ovens," Marta says, "and while you are out, read the notice board. If you mean to stay, you will want to know who is owed what." The market cross is busy at this hour, prices chalked on slates, the board beside it white with nails.
- **blade**: "A measure of grain for my ovens," Marta says, "and read the board while you are out. If anyone in this valley wants a sword, it will be nailed up there." The market cross is busy at this hour, prices chalked on slates.
- **bow**: "A measure of grain for my ovens," Marta says, "and read the board. Somebody will be offering coin for wolves; somebody always is." The market cross is busy at this hour, prices chalked on slates.
- **staff**: "A measure of grain for my ovens," Marta says, "and read the board. Somebody's well has gone bad, or their cow has; you can usually tell which from the handwriting." The market cross is busy at this hour.
- **hybrid**: "A measure of grain for my ovens," Marta says, "and read the board. Steel or sparks, there is work posted for both." The market cross is busy at this hour, prices chalked on slates.
- hint: Buy something at a stall or in the Market, then read the notice board ({interact}).
- requires: `{"default": {"bought": 1, "board_read": 1}}`
- done: default: The board is full of other people's trouble, and the grain is heavier than it looked. Marta waves the change away.
- reward: `{"coin_cp": 10}`

### 5. Ser Aldric's Yard (`yard`)

*First morning · Ser Aldric's yard* · giver: Ser Aldric of Belorgard · objective: Learn the yard's lessons from Ser Aldric of Belorgard.

- **default**: Ser Aldric of Belorgard has drilled the village watch for twenty winters, and he does not believe in talking a man through a fight he could simply have. "Show me what the road taught you," he says, and takes up a waster.
- **blade**: Ser Aldric of Belorgard looks at your shield before he looks at you. "A sword-hand. Good. Then you will not mind learning the guard properly." He takes up a waster. Spar with him ({interact}) and the straw men will wait their turn.
- **bow**: Ser Aldric of Belorgard looks at your bow and sighs. "An archer. You will want to know what to do when they reach you, because they will." He takes up a waster. Spar with him ({interact}), then the straw men.
- **staff**: Ser Aldric of Belorgard eyes your staff the way a farmer eyes a sky. "A hedge-witch. Then learn to keep a blade off you long enough to be useful." Spar with him ({interact}), then the straw men.
- **hybrid**: Ser Aldric of Belorgard looks from your sword to your staff and back. "Both hands full. Then you had better be twice as quick." He takes up a waster. Spar with him ({interact}), then the straw men.
- hint: Spar with Ser Aldric ({interact}) and work the straw men.
- requires: `{"default": {"guard": 1, "parry": 1, "light": 1, "heavy": 1, "bow": 1, "spell": 1}, "blade": {"guard": 2, "parry": 2, "light": 1, "heavy": 1, "bow": 1, "spell": 1}, "bow": {"guard": 1, "parry": 1, "light": 1, "heavy": 1, "bow": 3, "spell": 1}, "staff": {"guard": 1, "parry": 1, "light": 1, "heavy": 1, "bow": 1, "spell": 3}, "hybrid": {"guard": 1, "parry": 2, "light": 1, "heavy": 1, "bow": 1, "spell": 2}}`
- done: default: Aldric lowers the waster. "You will not die on the first road. The second, I make no promises about." / blade: Aldric lowers the waster and rubs his wrist. "You will not die on the first road. Take this; a blade wants looking after." / bow: Aldric lowers the waster. "Keep your distance and you will live. Take these; mine fly truer than the carters' sticks." / staff: Aldric lowers the waster and checks his eyebrows. "Keep them off you and you will live. Take this; my mother swore by it." / hybrid: Aldric lowers the waster. "Twice as quick, I said, and you were nearly. Take this; it has been on both sorts of fight."
- reward: `{"item_by_flavour": {"blade": "orient.yard_whetstone", "bow": "orient.yard_fletchings", "staff": "orient.yard_rowan_charm", "hybrid": "orient.yard_sword_knot", "default": "orient.yard_whetstone"}}`

### 6. Smoke over the Watchtower Crag (`road`)

*Second day · The north road* · giver: Captain Torwald Reed · objective: Clear the outlaws from the Watchtower Crag on the north road.

- **default**: Three outlaws have made a nest of the old watchtower on the crag above the north road, and the carters have stopped coming. Ser Aldric thinks you are ready. Captain Torwald thinks you are cheap. Both may be right.
- **blade**: Three outlaws hold the old watchtower on the crag above the north road: a skirmisher with a buckler, a marksman on the tower, and Gorm Ironhand with his cleaver. Close the distance behind your shield; the marksman cannot shoot what he cannot see.
- **bow**: Three outlaws hold the old watchtower on the crag above the north road. The tower gives them height; take it from them. The marksman first, from the trees, before he knows you are there.
- **staff**: Three outlaws hold the old watchtower on the crag above the north road. Their camp is straw and old timber, which is either a gift or a warning. Mind what you burn; the wind comes off the crag toward the farms.
- **hybrid**: Three outlaws hold the old watchtower on the crag above the north road. Steel for the skirmisher, fire for the man on the tower, and whatever you have left for Gorm Ironhand.
- hint: Follow the north road to the Watchtower Crag. Three of them: a skirmisher, a marksman and Gorm Ironhand.
- requires: `{"default": {"crag_clear": 1}}`
- done: default: The crag is quiet. Somewhere below, a carter will hear of it tonight and not believe it. Captain Torwald counts out the watch's bounty coin by coin.
- reward: `{"coin_cp": 40}`

### 7. A Horse Called Bramble (`stable`)

*Second day · Harrow's Stable* · giver: Maud Harrow · objective: Earn or buy Bramble at Harrow's Stable.

- **default**: Maud Harrow keeps the stable at the edge of Belorgard, and a bay mare called Bramble who is too clever for the plough and too stubborn for the carters. The crag outlaws had two of Maud's colts off the south paddock last month. She has heard what you did up there.
- **blade**: Maud Harrow keeps the stable at the edge of Belorgard, and a bay mare called Bramble who has carried a man in mail before and did not think much of it. The crag outlaws had two of Maud's colts off the south paddock last month. She has heard what you did up there.
- **bow**: Maud Harrow keeps the stable at the edge of Belorgard, and a bay mare called Bramble who does not startle at a bowstring. The crag outlaws had two of Maud's colts last month. She has heard what you did up there.
- **staff**: Maud Harrow keeps the stable at the edge of Belorgard, and a bay mare called Bramble who has stood through a barn fire and will not forgive anyone for it. The crag outlaws had two of Maud's colts last month. She has heard what you did.
- **hybrid**: Maud Harrow keeps the stable at the edge of Belorgard, and a bay mare called Bramble who will stand for steel and, Maud hopes, for sparks. The crag outlaws had two of Maud's colts last month. She has heard what you did up there.
- hint: Go to Harrow's Stable and speak with Maud ({interact}): earn Bramble, or buy her for 150 coppers.
- requires: `{"default": {"horse": 1}}`
- done: default: Bramble regards you with one dark eye, decides you will do, and eats your sleeve.
- reward: `{}`

### 8. The Barrow Mouth (`barrow`)

*Second day · The Sunken Barrow* · giver: Ser Aldric of Belorgard · objective: Ride Bramble north to the mouth of the Sunken Barrow.

- **default**: North of the crag, where the road gives out into heather, the Sunken Barrow opens its mouth in the hillside: a stone archway older than any name in the valley, cold air breathing out of it at the warmest noon. Ride there and see it with your own eyes.
- **blade**: North of the crag, where the road gives out into heather, the Sunken Barrow opens its mouth in the hillside: a stone archway older than any name in the valley. Men in mail went down there once, the songs say, and the songs do not say what came back up. Ride there and see it with your own eyes.
- **bow**: North of the crag, where the road gives out into heather, the Sunken Barrow opens its mouth in the hillside. No birds nest on the stones and no hare runs the heather near it; a hunter notices that. Ride there and see it with your own eyes.
- **staff**: North of the crag, where the road gives out into heather, the Sunken Barrow opens its mouth in the hillside. Your staff has been warm since you came over the bridge; this is why. Ride there and see it with your own eyes.
- **hybrid**: North of the crag, where the road gives out into heather, the Sunken Barrow opens its mouth in the hillside: a stone archway older than any name in the valley, cold air breathing out of it at noon. Steel will not help you in there and fire may not. Ride there and look.
- hint: Saddle Bramble and ride north past the crag to the Sunken Barrow's archway.
- requires: `{"default": {"barrow_reached": 1}}`
- done: default: The archway breathes cold on your face. The valley is open to you now: its roads, its troubles, and whatever waits below.
- reward: `{"coin_cp": 25, "item": "orient.barrow_rubbing"}`


### Ser Aldric's lessons (teach / done, by discipline)
- **guard** (Turn his blow with your guard): default: Hold {block} as his blade comes. Watch his back foot: when it slides, the cut follows. | blade: Shield up ({block}) and lean into it. Your shield is a wall only if you put a man behind it. Watch his back foot. | bow: An archer still needs a guard. Hold {block} and take his cut on the stave or the dagger, not your ribs. | staff: Turn the staff crosswise and hold {block}. Wood takes a blow better than you think and worse than iron. | hybrid: Blade up, {block}, and let the spark wait. A guard first, always; tricks after. — done: default: "Good. A blow you stop is a blow you never have to heal." | blade: "Good. Again, and this time do not shut your eyes."
- **parry** (Parry: meet his blow as it falls): default: Raise your guard ({block}) the instant his blade starts down, not before. Late is a bruise; early is an opening. | blade: Now the hard one. Meet his blade with {block} at the very moment it starts down, and he will stumble into your answer. | bow: Meet his blade with {block} as it starts down. You will not win a long fight up close; a parry buys you the step back you need. | staff: Catch his cut on the staff's heel ({block}) as it falls. A parried man is a still target, and still targets burn. — done: default: "There. Did you feel him stumble? That is the moment you were waiting for."
- **light** (A quick cut on a straw man): default: Strike a straw man with a quick cut ({attack}). Quick cuts keep your feet under you. | bow: Draw your dagger and cut a straw man ({attack}). Quick, close, and then away again. | staff: Rap a straw man with the staff ({attack}). Quick blows keep a man honest while the fire gathers. — done: default: The straw man rocks on its post. Aldric grunts, which is praise.
- **heavy** (A heavy blow that breaks a guard): default: Now put your weight in it ({heavy_attack}): slower, harder, and it breaks a guard. | blade: Now put your shoulders in it ({heavy_attack}). Slow to start, and nothing on that post stands up to it. | staff: Two hands, full swing ({heavy_attack}). A staff swung properly will break a shield arm. — done: default: The post groans. "Slow, but honest. Use it when they have their guard up, not when they have their knife out."
- **bow** (Put an arrow in a target): default: Take up a bow and put a shaft in a straw man from the line. Draw, breathe, loose. | blade: Even a sword-hand should know which end of a bow is which. Take one up and hit a straw man. | bow: Show me. Draw to the cheek, breathe out, loose on the empty lung. Hit a straw man, and keep hitting it. | staff: A bow is a slow sort of spell. Take one up, draw, and hit a straw man. — done: default: The shaft thrums in the straw. "Further than your arm reaches. Remember that." | bow: Thock. Thock. Aldric nods slowly. "Whoever taught you was patient. Be as patient with the crag."
- **spell** (Send a spell at the timber man): default: Take up a staff and send a bolt ({cast_bolt}) at a straw man. Fire answers if you ask it plainly. | blade: I am no hedge-witch, but you should feel a staff kick once before you meet one. Cast at a straw man ({cast_bolt}). | staff: Show me what the hedge taught you. Send a bolt ({cast_bolt}) into a straw man, and another, and mind the thatch. | hybrid: Now the spark. Staff in hand, bolt ({cast_bolt}) into a straw man while the steel is still warm. — done: default: Smoke curls off the straw. Aldric steps on it, carefully. "Useful. Terrifying, but useful." | staff: The straw man wears a black scar for its trouble. "I have seen witches less tidy. Do that on the crag."

### Talk lines (data for the dialogue system)
- `marta_quillfeather` / welcome / default: Come in off the road, then. I'm Marta; this is my Flagon, and that is my ledger, and you are not in it yet.
- `marta_quillfeather` / welcome / blade: Come in off the road. A sword, is it? Hang it by the door. Nobody draws steel under my roof but me, and I only draw ale.
- `marta_quillfeather` / welcome / bow: Come in off the road. Unstring that before you sit, love. The last archer who didn't is why my good cask has a hole in it.
- `marta_quillfeather` / welcome / staff: Come in off the road. A staff-bearer. Mind my thatch with your sparks; the last one cost me a summer.
- `marta_quillfeather` / welcome / hybrid: Come in off the road. A sword and a staff both. Either you're very good or very lost. Sit, and we'll find out which.
- `marta_quillfeather` / rest / default: Room under the eaves is yours if you've the coin. Mind the third stair; it has opinions.
- `marta_quillfeather` / errand / default: Grain for the ovens, and read the board. Go on, the morning won't wait and neither will my bread.
- `ser_aldric` / yard / default: Show me what the road taught you. Then I'll show you what it didn't.
- `ser_aldric` / road / default: The crag. Three of them. Go in angry and you'll come back carried.
- `ser_aldric` / barrow / default: The barrow's been quiet for a hundred years. I'd like it to stay that way. Go and look; only look.
- `torwald_reed` / road / default: You're the one Aldric's been knocking about. Clear the crag and the watch will pay. Fail, and the watch will bury you, cheaply.
- `maud_harrow` / stable / default: You're the one that cleared the crag. They had two of my colts. Bramble's yours if you want her, and she'll decide if she wants you.

### Gifts
- Flagon latch-token: "A brass token stamped with a sunken cup. Marta Quillfeather gives one to guests she means to see again."
- Ser Aldric's whetstone (blade), A dozen goose-fletched shafts (bow), Rowan charm on red thread (staff), Ser Aldric's old sword-knot (hybrid).
- Rubbing of the barrow's door-stone: "Charcoal on vellum: a spiral, a broken crown, and a word in no tongue anyone in Belorgard can read."
