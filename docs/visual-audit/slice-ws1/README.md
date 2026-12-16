# Vertical slice WS1: journey continuity

Branch `claude/slice-ws1`, cut from integration `528b684`. Scope: slice plan WS1 (title → New Journey → valley →
realm travel and back; dev tools gated; start hour).

## What changed

- **The valley is the world the wizard made.** `ValleySession.boot` adopts the wizard's live Chronicle (`chronicle`
  in the New Journey config) when its state hash matches, instead of building a second world and running 2 years.
  The valley spawns in the chosen settlement (`settlement_id`; no more `settlements[0]`), joins with the adopted
  person, and keeps the background in `session.journey` (saved in TRVL as `journey`, written only when present, so
  older saves are byte-identical). If the wizard world cannot be adopted, it replays `create_world` with the
  journey's seed, preset and overrides, then joins the same settlement when it exists.
- **Start time (lead decision Q4).** A new journey (`mode == "new_game"`) runs the Chronicle to 18:00 on the OPENING
  start date: `start.near_holiday_days` (default 2) days before the start culture's next core, season-anchored
  holiday (`data/cultures/<culture>.json`). With 0 days, or no core holiday, it is the next 18:00. The sky clock
  (AtmosphereRig) reads the tick, so it opens at dusk. Code: `game/scenes/valley/journey_start.gd`.
- **OPENING tie in the valley.** The background family maps to an OPENING preset
  (`people/data/backgrounds.json`): history → pilgrim (mentor), market → sellsword (debt_owed), kin → hedge_witch
  (kin), calling → smuggler (rival), adopted notable → nobody (heirloom). The partner is the wizard's named tie
  person if they live in the start settlement, else a resident in a role the preset prefers, else the lowest-id
  resident. Pure function of the Chronicle state; no RNG. The result is in `session.journey.opening`, with the hook
  sentence.
- **Realm travel carries the journey both ways.** The launcher keeps `active_journey` (seed, preset, overrides,
  settlement, background, adopted person, OPENING preset). Leaving a world reads `journey_state()` from it. Leaving
  the valley also writes a travel snapshot (`<saves>/.travel/valley_slot<N>.rlmsav`; the Load list skips dot-folders).
  Coming back to the valley loads that snapshot when the seed and theme match, so the Chronicle hash, deeds and clock
  are the ones the player left. The inn now gets the OPENING preset as `local_preset`; it used to get the *world*
  preset id, so its Opening fell back to "nobody". The hamlet gets seed and preset but not the start settlement (it
  stays the second settlement, Q3).
- **Dev tools only in debug builds (Q8).** `game/core/dev_gate.gd`: true only when `OS.is_debug_build()`, with a test
  override. A release build never constructs the Realm Tools window or its corner button,
  `set_realm_tools_open(true)` refuses, the orchestrator's `allow_dev_console` is false and `set_dev_console_open`
  refuses, and `--dev-shortcuts` is ignored.

`ui/realm_travel_signpost.gd` was not changed: its `travel_requested` payload goes through
`RealmLauncher.travel_to_realm`, which now fills in the journey, so the signpost needs no state of its own.

## Gates

| Gate | Result |
|---|---|
| Two wizard runs (old_empire seed 11 / roster 0 / history background vs frontier_colonies seed 23 / roster 2 / market background) give different spawn settlements and OPENING ties (`tests/slice_ws1/test_journey_continuity.gd` JC01-JC07) | PASS: settlement …817 vs …822; mentor/Yvain of Keliford (pilgrim) vs debt_owed/Emeric of Draifell (sellsword); both on the wizard's own Chronicle |
| New journey at 18:00 on the OPENING date (JC08-JC10) | PASS: minute-of-day 1080, 2 days before Harvest Home (day 197), rig hour 18.002 |
| valley → F7 inn → F7 valley keeps seed and Chronicle hash (JC11-JC16) | PASS: seed 11 → 11, hash 0x583e774ccc6b58 → same, settlement and background kept; inn `local_preset = pilgrim` |
| Release has no Realm Tools node and no console (`tests/slice_ws1/test_release_dev_gate.gd`, DG01-DG10) | PASS 10/10. Proof method: the real launcher, title and valley run with `DevGate.force_for_tests(FORCE_OFF)`, which is exactly what `OS.is_debug_build() == false` yields; the tree has none of the 8 Realm Tools node names, and pressing the `dev_console` action's own InputMap event does not open the console. A debug control (DG01-DG02) shows the same checks do see the tools and console when allowed |
| Frames: shot 01 and the first frame after New Journey at 18:00 | **Owed**: the owner was using the PC and the lead suspended all windowed runs |

Both suites are registered in the core CI profile. New-journey boot time through the launcher, headless: about 8.1 to
8.4 s, including about 196 game days of Chronicle run to reach the start date.

## Known limits

- Background coin, kit and skills are stored in `journey.background` but not applied. The wizard's coin is in
  crowns and the valley ledger is in copper pennies, so this belongs to the economy work (WS7).
- The OPENING `Opening.apply` itself still runs only in the inn's people store (WS2). The valley records the tie on
  the Chronicle side.
- A realm-travel hop that changes the theme starts the valley fresh from the journey instead of the snapshot.
