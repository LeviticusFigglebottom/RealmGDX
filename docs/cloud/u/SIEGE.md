# Cloud U: a siege somebody can stand in (INBOX_U 2026-12-22 17:00 ET, 3)

Branch `claude/cloud-u-siege`. Headless Linux, Godot 4.8-beta5, llvmpipe / NOT GPU-verified: nothing here judges the look.

## The audit: where the chain broke

| Step | Before | Where |
| --- | --- | --- |
| The Chronicle besieges a town | yes: progress an hour by the host's men against the walls, a town of a beaten realm falls within `politics.war_siege_days` | `sys_politics.cpp intent_army`, `apply.cpp OP_SIEGE` |
| The walked town shows it | yes: camp, engines, besiegers, dear food, shut stall | `ValleySiege`, `ValleySiegeProps` |
| A fight at the walls | yes, five against five, once a day, for anybody | `ValleySiege._assault` |
| **The fight changes the siege** | **no**: breaches and relief stayed in the walked town; the Chronicle's siege went on as if nobody had fought | no operation carried it |
| **The ruler gives the day's orders** | **no**: a ruler had a passer-by's four answers (sneak out with grain, sell himself to the other side) | |
| **An attacker reaches his own siege** | **no**: the host besieged a town 2-4 km away; "Fight on" was followed by news or silence | `ValleyWarCampaign` |
| **A siege can be raised** | **no**: only terms, or the fall | |
| The town afterwards | no: `lift` cleared everything at once | |

The war band and the muster work as before: whoever follows the player fights beside him at the walls.

## What a player meets now

**The besieger (a ruler who won the battle and chose "Fight on")**

| When | What |
| --- | --- |
| The host reaches their town | Toast, board, and a card, "The siege of <town>": the road's hours, the war's cost a day. "Ride to the siege" or "Leave it to the captains" |
| The ride | An ordinary journey by the road (`ValleyRoadTravel`): hours, encounters, news |
| At the siege lines (`[@interact] Siege lines`) | The commander's card: our host, the men behind the walls, how much of the siege is done, breaches. One order a day |
| Storm the walls by the ladders / the breach | Two fights: the line before the works, then the climb. Ladders stand free for 90 s; the player climbs one hand over hand (walk at it, or the interact key at its foot), stands on the wall's walk 3.6 m up, goes down the stair behind it and fights on inside with the men he has left. Through a breach he goes by the interact key. Won: a third of the siege, and a breach. Nobody goes up: the storm has failed |
| Keep the engines at work | A twelfth of the siege; a breach after two days of it. The town may come out the next day |
| "They mean to come out at the engines today" | Said the day before. Stand and meet them, or the engines burn: two days without them and a third of the work lost |
| Ask them to open the gates | From half the siege on; the gates open within the hour |
| Sleep in the camp / Ride home | 07:00 the next morning / the road back; the host goes on alone |

**The besieged (a ruler whose battle was lost)**

| Order | What |
| --- | --- |
| Man the walls | Won: an eighth of their work undone, a day's relief for the stalls. Lost: a third gained, a breach |
| Lead a sally | Won: the engines burn and a third of their work with them; with no more than that done **the siege is raised**, which counts as a battle won. Lost: an eighth gained |
| Mend the works (40 copper) | A twelfth undone |
| Their terms | The Chronicle's own terms of peace, on the same card |

**Anybody else** keeps the four answers. Defending or attacking now moves the real siege too, a third as far as a ruler does.

**Afterwards, for 20 days:** the works stand in ruins with rubble in each breach and stakes and a cold tent outside; food is
dear and stalls thin, easing day by day; houses stand burnt (one for each breach, three where the town was taken) when the town is
next built (a journey back, or a load); the town talks of it (cloud P's town talk reads the Chronicle's siege: here, easing, over).

**One large event at a time:** the ride's card waits in the campaign's queue like the others. One order a day bounds the siege to an
evening: two storms and two days of engines take a town.

## The Chronicle (`chronicle/` changed: rebuild the DLLs)

- `OP_P_BATTLE` phase 2, `BP_SIEGE` (`apply.cpp apply_player_siege`): storm, sally, press, mend, yield. No draw, no new save field,
  journaled like any battle; battle rejections 206 `no_siege` and 207 `refused`. A sally that raises the siege emits
  `BATTLE` won by the town's realm (`war_score` +1); in a decree war the beaten host rests until the second morning.
- `get_settlements` rows carry `besieger` and `siege_progress`.
- AI-only worlds never issue it: goldens unchanged.

## Tests

- `chronicle/tests/war_terms.sh`, [9] and [10] (run by `chronicle_ci.sh`). Planted faults, each in its own copy, all caught: a storm that gains
  nothing, a sally that never raises, no rest for the beaten host, gates open at any time, the floor left at 40. The rest check first
  missed its fault (the host had gone for another town) and now looks at the host itself.
- `game/tests/war/test_siege_journey.gd` (in the headless CI list), both from New Journey by buttons, walking, the interact key and clicks:
  - HOST 20/20: declare, the battle by news, "Fight on", the card, the ride, the camp, a storm and its climb, a day of engines, the gates
    asked for, the town taken on the third day, the town afterwards.
  - TOWN 16/16: the beset crown, the battle lost, the host before his own town, sallies and the walls, F5/F9, the peace under the walls.
    The test's player swings by keys, with no war band. In one run the first morning's sally won (three men by his own hand) and **raised the siege**; in
    others he held out three to five days and the peace was dictated. The journey accepts either end.

- `game/tests/war/test_siege_ladder.gd`: the works alone under a body: up all three ladders and by the key, level and on slopes of 6 in 100, along
  the walk, down the stair unhurt; a breached run has neither wall nor ladder; no ladder set, no way up. Planted: a wall without a body.
- HOST climbs in the journey as well (21/21): on the ladder, 3.6 m up when the fight goes on.

## The works, their numbers (2026-12-24)

`works_rampart` (the lord's own building works) was used for the stormed wall until now: its walk is 1.7 m up and its parapet looked at the town.
The storm has models of its own in `tools/ai_props/aip_places.py`: `siege_wall` (a run of 4.9 m, walk 58 voxels up and 24 deep, merlons with
crenels a metre wide where a ladder leans) and `siege_stair` (14 steps of 25 cm). Their bodies are plain boxes in `ValleySiegeProps`, not PropSolids'
(which would make steps of half a metre). `ValleySiegeProps.LADDERS` and the models' `LADDERS_AT` go together. Motion lane's file touched:
`rig_actor.gd`, `take_line` (a key takes hold of a line) and `_onto`, split from `_seek_line`.

## Photograph (PC, GPU)

1. New Journey, seed 11, "Rule a Realm", the great crown. Declare war on Corobrook at the map table, sleep, wait for the news, "Fight on", wait (about
   14:00): the card "The siege of Ulengard". Ride.
2. The camp east of the notice board, 44 to 70 m out; the works between it and the town, 24 m out (five runs of wall, 3.6 m to a walk with merlons on the field side, a stair behind one of them; those that would stand in a
   house are left out); the card at the banner.
3. "Storm the walls by the ladders": the line at the works' foot, the three ladders against them, the prompt at the ladder, the fight inside.
4. After the storm: the gap and its rubble. After a sally of theirs won: the charred engines.
5. The gates opened: the camp gone, ruins, cart and stores by the gate; ride home and back within 20 days: three burnt cottages (north, north-east, north-west).
6. The beset crown: lose the first battle, "Fight on", one night: the camp before your own town; "Lead a sally" and "Man the walls".

## Bodies and poses that do not exist yet

- **Soldiers on the ladders:** the player climbs (motion lane, `ClimbLine`); his men still appear inside.
- Carrying a ladder forward, men on the engines (they stand by them), a man with a torch at an engine, fire on the engines (they turn char-black).
- Defenders on the walkway of the works: they stand before and behind it, never on top.
- The keys carried out on a cushion: words only.

## Limits

- The walked town is Belorgard's layout under every name. A town of the wider realm that is not one of the map's four hamlets is reached by the
  atlas's journey: hours pass, but nobody is met on that road.
- Burnt houses appear when the town's ground is built (a ride, a load), not at the moment the town falls.
- The two storms' climb is not saved: a load in the fight ends that day's storm, as any battle's.
