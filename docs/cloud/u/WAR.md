# Cloud U: a war that happens (INBOX_U 2026-12-22 09:55 ET; AUDIT_2 #1)

Branch `claude/cloud-u-war`. The chain audit and where it broke: `docs/cloud/u/WAR_REACH.md`.
Headless Linux, Godot 4.8-beta5, llvmpipe / NOT GPU-verified: nothing here judges the look.

## What a ruler meets now (seed 11, "Rule a Realm", the valley is the capital Pellaemund)

| When | Where / how | What happens |
| --- | --- | --- |
| 18:10 | Map table -> Realm decrees | Each "Declare war on ..." row has its price in numbers: "366 coin now (183 men at 2 a man), about 1281 a week while the war lasts; the Kingdom of Corobrook calls out about 40 men. The treasury holds 25830." |
| on the click | the Chronicle | War. Our host is raised and paid. **Their realm answers in arms at once**: every hand, paid or not, at least 40 men. Both hosts wait at home until **08:00 the next morning** |
| at once | toast, notice board | "War with X. The host musters at Pellaemund: 183 men, and X calls out 40. It marches in the morning (08:00); the war costs 183 coin a day while it lasts." |
| the decrees page again | | The other wars are refused, in numbers: "The treasury cannot keep another host: a second war needs 32940 coin (a season's upkeep for every war); it holds 25281." |
| any time before 08:00 | muster rail or muster field: "March with the levy" | "You will march with the levy. The host leaves Pellaemund in the morning at 08:00; be up and about the town then, and you will be asked to fall in." |
| each midnight | the Chronicle | Each decree war's hosts are paid, 1 coin a man a day (the treasury on O falls). An unpaid host melts away by a twentieth a day |
| 08:00 | toast, board | "The host of R marches out of Pellaemund by the road toward Ulengard, 183 men under the banners." Road life draws the host on the valley road where its true position bears on one (`RoadParties.chronicle_on_road`) |
| 08:00, pledged | the march card | "March with the host now" / "Stay in the valley". Asked again after half an hour if the card is closed unanswered |
| on the march | the muster field's edge | The player stands with the levy. The hours pass, one every few frames, with a line each hour ("On the march with the host: 2 h. Their host is 1.4 km ahead."). The battle opens around the player when the hosts are within ValleyBattle's meeting reach (2.5 km). Capped at 48 h |
| the battle | ValleyBattle (W) | The instanced battle, the four shouts, WarTip bounds the player's part, the Chronicle takes the slice |
| not marching | everyone | Two hours before the hosts meet: "Scouts ride in: the host of X is 2.1 km from ours. The two will meet within two hours." Then the news: "News of the battle: the host of R beat X. Ours now 171 men, theirs 0. The war stands at 1 won, 0 lost." |
| after any battle (the ruler) | the terms card, when nothing else is open | Won: "X sues for peace": take a tribute (10% of their treasury per point of score, up to 3), take a town (score 2 or more, never the capital), a plain peace, or fight on. Lost: "X names its terms": pay a tribute, cede a town (score -2 or less), or fight on. The same terms are rows on the map table's decrees page |
| the peace | Chronicle, toast, board, rumours | The coin or the town changes hands; the crown's legitimacy rises 5% (tribute) or 8% (a town), and falls 5% (tribute paid) or 10% (a town ceded). The decree war ends, and so does its upkeep. "Peace with X. From the declaration to the peace the treasury of R went from 25830 to 26100 coin." RealmWatch brings the levy home (who came back whole, hurt or not at all) |

**One large event at a time:** the campaign's cards wait while another card, the pause or a battle is open. A card
whose moment has passed is dropped (a march after the hosts met, terms after the peace). Only the realm's host is
marched with. A second war is refused unless the treasury can keep every host for a season.

**Fits an evening:** in seed 11 the hosts meet 1-3 hours after 08:00 (the neighbours are 1.7-3.9 km away). A war
declared at 18:10 is fought by about 10:00 the next morning and can be ended at once.

## The Chronicle (`chronicle/` changed: the PC rebuilds the DLLs)

- `players.cpp`, section "a ruler's war":
  - `war_levy_estimate`, `war_upkeep_day`, `war_feed_need`, `war_score` (battles won less lost, plus 2 for each town
    taken less lost, since the war began), `directive_war`, `terms_check`, `apply_terms`, `war_host_holds`,
    `war_intercept`, `war_upkeep`, `drop_war_directives`.
  - `directive_check` adds the feed rule. `apply_directive` makes the enemy answer in arms and applies terms.
- `core_tokens.h` (appended):
  - directive kinds 7-11 (`terms_white`, `terms_take_tribute`, `terms_pay_tribute`, `terms_take_town`,
    `terms_cede_town`), applied at once and never held;
  - rejections 15 `cant_feed` and 16 `terms`;
  - `OP_DEBUG_HOST`, a journaled test-only setup.
- `sys_politics.cpp` `intent_army`: a decree war's host holds until 08:00, and the realm the decree named marches
  to meet the host.
- `apply.cpp`:
  - `OP_MAKE_PEACE` drops the decree war;
  - `OP_DEBUG_HOST`.
- `chronicle.cpp`: daily `war_upkeep`.
- `theme.cpp`: the five terms' sentences. It also guards the repeal words against kinds 7-11.
- The gdx binding:
  - `war_targets` rows carry `levy`, `cost_now`, `upkeep_week`, `feed_need`, `treasury`, `wars` and `enemy_levy`;
  - `war_terms(actor)` gives one row per war: score, counts, days, upkeep, and the terms open with their price;
  - `debug_set_host_troops(army, troops)` is journaled test setup.
- Constants, not knobs: 1 coin a man a day, a season (90 days) of upkeep per war for a second war, a plain peace
  at score 0 after 7 days, tribute at 10% a point (minimum 50), the march at 08:00.
  - They touch only realms in a war a decree began, so every world without directives is unchanged: goldens
    6/6 and 18/18 unchanged, no knob, no fingerprint change.
  - If the PC wants them tunable, they are the candidates for `politics.*` knobs appended at the end.
- Determinism: no draw anywhere. The order of events decides.
  - `chronicle/tests/war_terms.sh` checks save/load in mid-war bit-identical.
  - `OP_DEBUG_HOST` goes through the journal.

## GDScript

- `game/world/realm/valley_war_campaign.gd` (`ValleyWarCampaign`): the war as the player meets it (above). Ticked
  from `ValleyWarBand.frame` (one line in W's file).
- `game/world/realm/war_campaign_log.gd` (`WarCampaignLog`): saved per slot, subsystem `war_campaign` (PLYR). One
  line in `ValleySession._register_session_subsystems`; a `docs/SAVES.md` row.
- `game/world/realm/directive_desk.gd`: the war rows' price in numbers; `cant_feed` in numbers; `terms_options`,
  `wars`; `issue` takes `terms_<token>:<town>`.
- `game/combat/warband/valley_battle.gd` (W's, 3 lines): "March with the levy" opens the battle only while the
  slot is on the road with the host (`ValleyWarCampaign.on_march`). Without this, the battle opened around a
  sleeper at the inn: the probe saw it at 08:00 after a night at the Flagon.

## Tests

- `chronicle/tests/war_terms.sh` (34 checks; run by `chronicle_ci.sh` with the standalone tests):
  - both hosts at once, held to the morning, then marching;
  - upkeep at midnight on both sides;
  - no terms before a battle;
  - the second war refused, and allowed once fed;
  - the hosts meet within days (2 h of march);
  - score 1: the winner takes a tribute (not the other way, no town at 1, a plain peace for the winner);
  - peace, the coin moved, the decree dropped, the upkeep ended;
  - a town at 2, never the capital;
  - losing: a stronger host, the battle lost, they demand tribute, a town ceded at -2, the crown's legitimacy
    falls;
  - save/load in mid-war bit-identical.
  - Planted faults, caught by hand and reverted:
    - no enemy host -> `declare.enemy_answers_in_arms`;
    - no hold -> `hold.*`, `upkeep.*`, `terms.none_before_a_battle`;
    - no upkeep -> `upkeep.*`;
    - no feed rule -> `cost.second_war_cant_feed`;
    - terms ignoring the score -> `terms.none_before_a_battle`;
    - no intercept -> `meet.battle_within_six_days`.
- `game/tests/war/test_war_campaign_journey.gd` (registered in the headless CI list): three journeys from New
  Journey by buttons, the stepping walk, the interact key, card clicks, F5/F9 and `warband_charge`.
  - MARCH: price, refusal, pledge, F5/F9, the night, the march card, the march, the battle, terms, peace.
  - STAY: scouts, news, "Fight on", the terms on the decrees page.
  - LOSE: a stronger enemy host as labelled setup, the battle lost, the tribute paid, legitimacy falls.
  - Results and planted faults: see STATUS_U.

## Not done / limits

- **Losing by play alone is not reachable from New Journey.** "Rule a Realm" always crowns the empire: on seeds 1,
  2, 3, 5 and 11 it calls out 183-446 men against neighbours of 40-63. A war it begins is won. The losing journey
  therefore makes the enemy host stronger as labelled test setup. A start as a smaller realm would make it a
  player's road.
- The march is time passing at the muster field's edge, not a walk to another place: the walked world is the
  valley. The battle field opens around the player there. The other towns are still Belorgard renamed
  (AUDIT_2 #2).
- A save taken while a campaign card is open does not bring the card back after the load. The terms stay on the
  map table's decrees page, and the march is asked again after half an hour.
- The walked siege (W) and the Chronicle's siege are still apart: a host that besieges a town without meeting a
  host stays at the siege. The end then comes by terms (a plain peace after a week, or by score).
- A war the AI declares on the player's realm gets the news and the terms, but not the 08:00 hold or the price
  card: those belong to decree wars.
- The look of the marching host on the road (banners, column) is road life's army party (TRAFFIC.md). PC: photograph
  it.

## Photograph (PC, GPU)

1. New Journey, "Rule a Realm", seed 11, Quick Begin. At the map table, open Realm decrees: the war rows' hints with
   their numbers. Declare war on Corobrook.
2. The muster rail at 18:20: "March with the levy", and the line on the muster field.
3. Sleep at the Flagon, then an hour in the common room. At 08:00, the march card. Then the host leaving Pellaemund
   by the east road toward Ulengard, 08:00-09:00.
4. "March with the host now": the muster field's edge, the hour lines, and the battle opening around the player.
5. After the battle, the envoy's terms card. After the peace: the notice board and the O panel's treasury.
