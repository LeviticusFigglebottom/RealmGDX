# Cloud DB play judge (inbox 11:05 ET item 2)

Every kind judged as a player would: (a) no kind is another with other walls, (b) each has a moment to tell about and a
real choice, (c) each has a way out after the boss that is not the whole way back. State: **WIP at handoff** (see
"Not done").

## What was built
- `data/themes/fantasy/dungeons/judge.json` (theme data): per kind its own `boss`, `moment` {type, at, line},
  `choice` {ending}, `way_out` {type, link rope|lift, prompt, line}, `alike_to`, `pc`.
- `game/world/dungeons/db/site_judge.gd` (`SiteJudge`): `apply(plan)` (called by the planner after occupants) gives the
  plan the kind's own boss body (so `DbBossBook.pick` gives the kind its own boss: a dragon in every roost, the queen
  in every hive), `mission.moment` (the set-piece room, else the spine's room before the boss, or the boss room for
  `at: boss`), `mission.choice` (an ending of that boss other than the sword) and `mission.way_out`: a one-way link
  from the boss room straight to level 0's way in, made the plan's shortcut (replaces S's one-way door when that was
  only a door on the last level). `check(plan)`, `walks(plan)`, `fingerprint/alike/alike_pairs` (eight parts: shape,
  dwellers, hazards, puzzles, boss, moment, choice, way out; names never count; `ALIKE_MAX 0.5`, built parts
  `CORE_MAX 0.6`).
- Data: endings for the four bosses that had none (`deep_serpent` leave_it_the_lake, `ember_wyrm` quench_the_vent,
  `basilisk` mirror_its_gaze, `rime_wight` return_the_crown) with words and weakness lines that teach them; `cave` added
  to `deep_serpent`'s kinds; kinds.json / puzzles.json changes per row below.
- Live hooks (function-scoped): `valley_site_dungeons.gd` `link_target` (the way out only from its foot and only when
  the boss is slain or settled; never down from the way in; same-level arrival point `@to`), `take_link` (optional
  `player_slot`; opens the shortcut by `site_dungeon_progress open_shortcut`; no remount for a same-level rope),
  `use_prompt` (the kind's way-out prompt), `banner` (`moment_line`, once a visit); `living_valley.gd`
  `site_dungeon_interact` (passes `local_slot`), `site_dungeon_room_tick` (appends the moment line to the room toast);
  `site_dungeon_planner.gd` `plan` (one line: `SiteJudge.apply`).
- Found and fixed on the way: S's rope/lift shortcut was usable from the way in straight down to the boss level, and a
  one-level rope landed the player where he stood (take_link used the departure point).

## Before -> after (measured by the planner)
- Way out: before, 20-30% of plans of 12 kinds had a way out as long as the way in (S's one-way door on the last level of
  a 3-level delve: e.g. vault_library deep delve in 25 rooms, out 23). After: 750/750 plans pass; over delves the way
  out is 1.0 room, the whole way back 13.2.
- Own boss: before, the roost had a lich or hag boss in 10/20 plans, the hive its queen in 5/20, the ice cavern its
  wight in 5/20. After: every plan has the kind's boss.
- Moment: before, dens and many tier-1 holds had no set piece (0). After: every plan has `mission.moment`.
- Alike: before, barrow~crypt 0.81 in built parts (same style, variants, dwellers, hazards, puzzles). After: most alike
  0.47 in all parts (ruin_hideout~warren), 0.59 in built parts (barrow~catacomb).

## Per kind
| kind | alike to | moment (type: line) | choice (ending, kind) | way out after the boss | what changed | what the PC must build |
|---|---|---|---|---|---|---|
| `barrow` | crypt | wake: As you pass the burial ship its dead crew lift their heads from the oars, and one by one they stand. | `rest` (rest) | breach via rope: [E] Climb the robbers' rope up through the mound | own boss `barrow_king`; (the crypt was moved away from it) | A ship (or horse) burial whose crew stand up in sequence as the player passes; a robbers' hole in the boss chamber's roof with a rope and a shaft of daylight. |
| `beast_nest` | lair | ambush: The pack has been circling you in the dark. In the killing ring they close in from every side. | `leave_her_be` (leave) | climb via rope: [E] Scramble up the root bank to daylight | own boss `den_mother`; variants branching 3, fork 2; traps snare 3, pit 2, tripwire 1; mechanics collapse 1, lever_bridge 1 | A ring of eyes in the dark, then the pack closing from every side; a root bank with daylight through it at the back of the den. |
| `catacomb` | crypt | dark: Every candle in the bone chapel goes out at once. In the dark the skulls on the walls begin to whisper. | `spare` (spare) | well via rope: [E] Climb the ossuary well to the churchyard | own boss `cult_hierophant`; variants cross_plan 3, block 1 | Bone chapel candles going out together (light event) and whispering audio; a stone well shaft with a bucket rope in the boss room. |
| `cave` | ice_cavern | reveal: The lake is not still: a long wake crosses it, slow, from one dark shore to the other. | `leave_it_the_lake` (leave) | climb via rope: [E] Climb the chimney toward the daylight | own boss `deep_serpent`; boss deep_serpent (cave added to its kinds) with new ending leave_it_the_lake (leave) | An underground lake with a moving wake (a long body just under the water); a rock chimney with daylight at its top in the boss cavern. |
| `crypt` | barrow | procession: As you cross the court every effigy of the family turns its stone head to follow you. | `bargain` (bargain) | hoist via lift: [E] Ride the bier hoist up to the chapel | own boss `bone_lich`; style axial -> compound (vaults round the ancestor court); dwellers house_dead 5, grave_robbers 3, cult 1 (no restless_dead); traps spirit_ward/gas/alarm_bell; mechanics seal 4, lift 2; puzzles bell_chime/history_seal/mirror_beam first; way out a bier hoist (lift) | A court of family effigies whose heads turn to follow the player; a bier hoist (a coffin platform on a chain) in the founder's tomb. |
| `cult_shrine` | sunken_temple | ritual: The rite is under way: chanting, a fire in the pit, and someone bound at its edge, still alive. | `offering` (bargain) | stair via rope: [E] Climb the oracle's stair to the hillside | own boss `naga_oracle`; variants cruciform 3, off_centre 2, court 1 | A rite in progress at the sacrifice pit (chanting cultists, a bound captive to free); a stair behind the altar to a hillside door. |
| `delve_hold` | haunted_manor | fire: Something stirs the great forge: the old bellows breathe, and the hall lights red from end to end. | `tribute` (bargain) | lift via lift: [E] Ride the ore lift up to the gate | own boss `goblin_warchief`; variants long_hall 3, stepped 2 | The great forge relighting by itself (red light sweeping the hall, bellows audio); a counterweighted ore lift platform in the throne hall. |
| `dragon_roost` | lava_depth | flyover: A shadow passes over the roost's open roof, and the whole cavern shakes as the dragon lands somewhere above. | `tribute` (bargain) | descent via rope: [E] Go out by the dragon's gate and down the crag | own boss `roost_dragon`; own boss, moment, choice and way out only | The dragon flying over an opening in the roost roof (shadow, wind, roar, dust falling) before the boss; the sky gate with a chain down the outside of the crag. |
| `fey_hollow` | cave | feast: The banquet is laid and the court is waiting. A seat is kept for you, and the food smells like home. | `answer_the_riddle` (trick) | ring via rope: [E] Step out through the ring of mushrooms | own boss `thorn_queen`; links drop -> stair | A laid banquet with fey courtiers and an empty seat; a glowing mushroom ring in the throne room that sends the player to the meadow at dusk. |
| `flooded_depth` | sewer | flood: The waterfall roars louder; the lake is rising over the lower ledges as you watch. | `open_the_sluice` (free) | river via rope: [E] Let the underground river take you out | own boss `flood_spirit`; variants lake 3, offset 1 | A waterfall swelling and the lake rising (animated water level); a dark river channel leaving the boss pool. |
| `haunted_manor` | crypt | vision: For one breath the ballroom is lit and full of dancers. Then it is dark and empty again, and the music goes on. | `return_the_ring` (rest) | lift via lift: [E] Ride the dumbwaiter up to the kitchens | own boss `grey_lady`; variants quarter 3, cross_hall 2 | A ballroom flashing full of ghost dancers for a moment (lights, music, figures), then empty; a dumbwaiter hatch in the master bedchamber. |
| `ice_cavern` | cave | crack: The ice under the bound ship booms and cracks; a line of black water opens toward you. | `return_the_crown` (rest) | slide via rope: [E] Slide down the melt chute to the glacier's snout | own boss `rime_wight`; variants long 3, offset 1; new boss ending return_the_crown (rime_wight, rest) | A ship bound in ice and the floor cracking open toward the player (cracks, black water); an ice chute sloping down to daylight. |
| `insect_hive` | warren | collapse: The great comb cracks along its whole height and breaks, spilling wax, honey and the things that were sleeping in it. | `smoke_it_out` (starve) | breach via rope: [E] Climb out through the broken comb | own boss `hive_queen`; links drop -> shaft | A tall wall of comb that cracks and falls (destructible voxel wall, spilling honey and larvae); daylight through broken wax in the queen's chamber. |
| `lair` | beast_nest | stone: The field ahead is full of men standing still. They are stone, every one, and all face the same way. | `mirror_its_gaze` (trick) | tunnel via rope: [E] Take the beast's own tunnel out to the hillside | own boss `basilisk`; variants hub 3, chain 1; traps rockfall/pit/falling_stone; mechanics collapse 2, water_level 1; new boss ending mirror_its_gaze (basilisk, trick) | A field of petrified men in mid-stride (stone statues of people); a wide worn tunnel leaving the great den toward daylight. |
| `lava_depth` | dragon_roost | eruption: The lava fall surges and spits; the causeway under your feet glows and grows hot. | `quench_the_vent` (starve) | updraft via lift: [E] Ride the cage up the hot vent | own boss `ember_wyrm`; variants long 3, lake 1; new boss ending quench_the_vent (ember_wyrm, starve) | A lava fall surging (emissive pulse, heat haze), the causeway glowing; an iron cage on a chain in a vent shaft in the caldera. |
| `mine` | siege_tunnel | collapse: The props groan, then go: the gallery comes down behind you in a roar of dust. There is only forward now. | `bring_the_roof` (trick) | lift via lift: [E] Ride the winding cage up to the pithead | own boss `pillar_troll`; variants incline 3, bent 2, straight 1 | A gallery collapse behind the player (dust, falling props, the way closed by rubble); a winding cage in a shaft at the mother lode. |
| `oubliette` | ruin_hideout | drop: The floor gives under you. You fall into the dark of the oubliette, among the bones of the forgotten. | `open_the_cells` (free) | tunnel via rope: [E] Climb the prisoners' rope up the escape tunnel | own boss `gaoler`; variants long 3, block 1 | A trap floor dropping the player into the boss pit (a fall cut, landing among bones); a rag rope hanging in a dug escape tunnel. |
| `ruin_hideout` | oubliette | ambush: The feast hall is full and loud until they see you. Every bench goes over at once. | `spare` (spare) | tunnel via rope: [E] Take the chief's bolt hole out to the woods | own boss `bandit_captain`; own boss, moment, choice and way out only | A feast hall full of seated bandits who stand all at once; a trapdoor bolt hole behind the chief's chair with a rope ladder. |
| `sewer` | flooded_depth | swarm: The rat court empties toward you: a carpet of backs pouring over the ledges and through the grates. | `burn_the_stores` (starve) | drain via rope: [E] Go out through the outfall grate to the river | own boss `rat_king`; own boss, moment, choice and way out only | A rat swarm pouring out of a rat court (particles or many small bodies); a rusted outfall grate opening on daylight and a river. |
| `siege_tunnel` | mine | blast: The countermine goes off: the camouflet blows the tunnel in behind you, and the lamps die in the dust. | `spare` (spare) | breach via rope: [E] Climb out through the breach into the ditch | own boss `sapper_captain`; variants twin 3, straight 1; links shaft -> stair; traps tripwire 3, falling_stone 2, rockfall 1, pit 1 | A blast (flash, shock, dust, lamps out) and a cave-in behind the player; a blown breach with daylight and a rope into the ditch. |
| `smugglers_cove` | flooded_depth | tide: The tide comes in through the sea door; the wreck in its berth lifts, creaks and floats. | `take_a_cut` (bargain) | boat via rope: [E] Take the captain's boat out by the sea door | own boss `smuggler_queen`; variants offset 3, long 1 | The tide rising and the wreck floating (animated water level, the hull rocking); a moored boat and a sea door with daylight on open water. |
| `spire` | vault_library | machine: The orrery begins to turn. The floor turns with it, and the doors are no longer where they were. | `bargain` (bargain) | descent via rope: [E] Go out of the window and down the warden's rope | own boss `bone_lich`; own boss, moment, choice and way out only | A turning orrery (brass rings in motion, the floor ring rotating); a sanctum window with a rope down the outside of the tower (a view of the region). |
| `sunken_temple` | cult_shrine | reveal: In the still pool the drowned city shows as it was, lit and full of people, before the water came. | `her_price` (bargain) | water via lift: [E] Let the rising water carry you up the well | own boss `bog_hag`; variants double_ring 3, cloister 2 | A mirror pool whose reflection shows the lit city above (reflection shader trick); a flooded well that lifts the player up. |
| `vault_library` | spire | wake: The reading dome's lamps kindle one by one, and along the shelves the stone wardens open their eyes. | `command_word` (trick) | lift via lift: [E] Ride the book lift up to the scriptorium | own boss `obsidian_warden`; variants nave 3, ring 2 | The reading dome's lamps kindling in a ring and stone wardens' eyes lighting along the shelves; a book lift cage in the forbidden stacks. |
| `warren` | insect_hive | chase: Drums start somewhere below, then everywhere. Every burrow in the warren is waking. | `tribute` (bargain) | tunnel via rope: [E] Crawl up the chief's bolt run to the hillside | own boss `goblin_warchief`; own boss, moment, choice and way out only | Warren drums (audio) and goblins coming from several burrows at once; a narrow crawl up from the boss den toward a lit opening. |

## Proof
- `test_db_judge.gd` (registered): J0 data; J1 25 kinds x 5 sizes (den, hold t1, hold t2, delve, deep delve) x 6 seeds =
  750 plans pass `SiteJudge.check` (way out from the boss room <= half the way in, moment, choice, own boss); J1b lint
  clean; J2 delve way out 1.0 vs back 13.2; J3 alike gates; J4 pacing's way_out beat is the boss room. Planted faults F1
  (a kind with no way out fails every seed), F2 (S's long door fails WAY_OUT_LONG), F3 (no such ending), F4 (renamed
  copy flagged 1.00), F4b (copy with other judge rows still flagged by built parts), F5 (a lich in a roost). 12/12.
- `test_db_judge_live.gd` (registered): the builder's two link ends, the way out barred while the boss lives, the
  prompt, take_link to the way in and shortcut_opened, a delve never down from the top (planted F1: unmarked link would
  lead down), the moment line once. **Not yet proved**: its one run at handoff printed nothing for over 10 minutes at low CPU
  (hung, likely in the stand-in world or a builder wait) and was stopped; first next step below.
- Re-run green after the changes: test_db_kinds 21/21, test_db_bosses_unit 21/21, test_site_dungeon_plan 109/109,
  test_site_secrets 84/84, test_site_puzzles 23/23, test_site_dungeon_story 112/112.

## Not done (next, in order)
0. Make `test_db_judge_live.gd` run (it hung at handoff; find where: run it alone with prints after each `_slot`); done
   when W1-W5 and F1 pass. Until then it is registered in CI and will fail/timeout there: unregister it if it cannot be
   fixed at once.
1. `test_site_dungeon_play` hit the 900 s timeout here without a result (not known whether it is slow on the base too):
   run it alone; done when it passes or its failure is traced.
2. Run `data_tools_ci.sh`, `overhaul_checks_ci.sh`, theme_lint, l10n_lint --strict, datalint, the S sampler
   (`s_sampler.gd --n 200`) and the DB e2e tests (`test_delve_e2e`, `test_db_loot_reach`, `test_db_after_reach`,
   mount/reach tests): done when green (plans changed: a new link per plan where S chose a door, boss bodies).
3. An e2e from New Journey: slay a boss, take the way out by the interact key, stand at the way in; done when it passes.
4. Choices beyond the boss ending (free the prisoner in the cult rite, eat at the fey banquet, the ransom cell): data and
   prompts are only in this doc; done when each has a use point and a consequence.
5. The moment is a toast line only; the event itself (collapse, flyover, drop, flood...) is for the PC to stage (column
   above); the oubliette's drop should really drop the player into the boss room.
6. Shared bosses: crypt/spire (bone_lich), delve_hold/warren (goblin_warchief): give one of each pair its own boss.
