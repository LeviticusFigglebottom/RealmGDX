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
| Storm the walls by the ladders / the breach | Two fights: the line before the works, then the climb. A ladder stands free for 90 s; the player goes up with the interact key and fights on inside with the men he has left. Won: a third of the siege, and a breach. Nobody goes up: the storm has failed |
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
