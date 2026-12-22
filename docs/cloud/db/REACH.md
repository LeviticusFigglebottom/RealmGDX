# Cloud DB: what the player reaches

The player's path from Title, New Journey, into the world, to each part of lane DB. (This branch writes the
"Bosses" section; the other parts add theirs.)

## Bosses

Region on (`REALM_REGION=1`) only, like every site dungeon. Proof: `test_db_bosses_e2e` (seed 1, New Journey, player
commands only: set down at a stand, the interact key, the melee swing, the valley's combat frame), 10/10;
`test_db_bosses_unit` 19/19 (planted faults). Details: `docs/cloud/db/BOSSES.md`.

| What | Before DB | Now | How the player gets there |
| --- | --- | --- | --- |
| A boss in a site dungeon | the boss pack was a stronger body of the faction, nothing else (no phases, no name); `BossEncounterSim` (3 chronicle bosses) reachable only through the tactical combat panel, never in a dungeon | **live**: 23 bosses keyed by kind, faction and body; 2-3 phases by health, signature tells every 3rd wind-up, the room acts (adds, dark, collapse, flood, fire, ward) | walk to a mouth, E; down the stairs (E at a stair); walk into the boss room: its name and intro on the HUD (toast) |
| Learning its weakness | - | **live**: rumour ("Rumours?" to any resident), record (next to the boss room), survivor (level 0 entry room); saved per player | talk to a resident and pick "Rumours?"; or `[E] Read ...` / `[E] Hear ... out` in the dungeon |
| The weakness in the fight | - | **live**: weak type x1.5, open while winding x1.6, tells +0.3 s with the answer, one ward anchor fewer, endings that need it | automatic once learnt |
| Another way out | - | **live**: bargain, rest, trick, starve (3 days), spare (phase 3 of a person), free, leave; saved for everyone; coin through the one purse; deed, journal, town talk | `[E] <the ending's prompt>` at the dais (or at the boss for spare/leave, at the way in for a seal) |
| Names in the Chronicle | `BossEncounterSim` deeds only for its own panel bosses | **live**: a named boss slain: deed history by name, `BossEncounterSim.record_live_kill` (Chronicle `submit_deed`, triumph notice), its relic into the ItemLedger, the weapon's slay record named | kill it |
| The dragon over a region | - | **data-ready, pure tested**: prices x1.12-1.15 at its town, raid days, talk, tribute, news when slain; live once a `dragon_roost` site exists (kinds part) | travel to the roost's town: dearer bread, talk of it |

Not reachable / open:
- The dragon, the hive queen, the gaoler, the grey lady, the rime wight, the thorn queen and the sapper captain wait
  for their kinds (`dragon_roost`, `insect_hive`, `oubliette`, `haunted_manor`, `ice_cavern`, `fey_hollow`,
  `siege_tunnel`); their data is valid and keyed now (BU2).
- No HUD element of its own: lines go to the toast stack (`DungeonBestiary.notice`); the cues are a signal with no
  sound or look yet (PC lane). The record and the survivor have no prop; the held escort stands idle in the room.
- Raids are talk and a price bump, not a notice of their own; a sealed boss is starved only when its level is next
  mounted after 3 days.

PC photographs (seed 1, region on): slot 1 (Black Wenna of the Crooked Road, ruin hideout, level 0): the survivor in
the entry room; the boss room at the intro; phase 2 (the escort out, "side doors bang open"); phase 3 (fire patches on
the floor). Slot 3 (Quorrin, spire, level 3): the ward anchors in phase 2 and the roof dust in phase 3.
