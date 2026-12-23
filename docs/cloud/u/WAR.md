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

## Losing a war (INBOX_U 2026-12-22 11:50 ET, the lead's decision)

| When | What the player meets | The rule (Chronicle) |
| --- | --- | --- |
| New Journey, "Rule a Realm" | Three crowns of the living world: a great one, a middling one, a beset one | `docs/cloud/u/CROWNS.md` |
| The war row, before the click | "Its neighbours fear you: X and Y would answer beside it, about 145 men in all against your 183." | `war_answerers`: realms that border either side, at peace with everyone, no pact with you, whose ruler does not like yours, that you outweigh by `politics.war_answer_fear` (1.5); at most `politics.war_answer_max` (2), the strongest first. A realm you do not outweigh so gets no help: a small crown is not ganged up on |
| About an hour after the declaration | Envoys on the road: a toast, the board and a card with every host in numbers. "Stand by the declaration" or "Call the heralds back" | `recall_war` (directive 12), open until the march: no war, legitimacy -3%, the levy's pay is spent |
| 08:00, the march | "The banners of X have joined the host of Y: 145 men stand against us." | `war_answer`: their men join the named realm's host, so it stays one war and one battle |
| A battle lost | Their herald: tribute, a town (score -2), or fight on (as before) | `terms_check` |
| The siege of the capital succeeds | A card, "A peace under the walls": a town, coin and standing are taken; the reign goes on | `war_dictate` (event subkind 13), while the realm has another town or 50 coin |
| Nothing left to give | A card, "The crown is gone": the realm falls, the player lives on as a subject | `destroy_realm`, as for any realm |

- A small crown's levy: a declaration calls out the townsfolk (at least 40), as its card says. Before, a crown with a
  poor treasury raised no host at all.
- A player's realm is no longer annexed in peace by a larger neighbour (`OP_ANNEX`): that ended a reign without a word.
- The peace line counts the levy's hire: `cost0` is the treasury before the decree (`war_terms.levy_cost`).
- A campaign card open at the save is asked again after the load (`WarCampaignLog.cards`).
- **Knobs** (appended at the end of the schema, staged, live): `politics.war_upkeep` 1, `war_feed_days` 90,
  `war_white_peace_days` 7, `war_march_hour` 8, `war_tribute_share` 0.1, `war_answer_max` 2, `war_answer_fear` 1.5, `war_siege_days` 6 (a town whose realm has no host left falls
  within that time in a declared war; before, a siege of 156 men on a village took two months and a lost war never ended). A staged
  knob at its default is not in the KNOB chunk, so the goldens do not move and no bless is needed.
- **AI-only worlds are unchanged:** every new rule needs a decree war or a player on a throne.

**Played from New Journey, seed 11, the beset crown (no test setup; `WALLS` and `FALL` in the journey test):** the Kingdom of
Corobrook, 40 men, declares war on the Empire next door, 183 men. The battle is lost on the first morning. "Fight on": after 7
nights the Empire stands under the walls and takes the town of Ulengard and 295 coin; the crown stays. Four more wars take
183, 105 and 50 coin, then nothing is left: on the 28th night after the first peace the realm falls, and the player sleeps,
wakes and walks on as a subject.

**Two faults this play found, fixed:** a decree given after a battle made the decree desk and the realm battle call each other
until the stack ran out, and every later command was lost (`CommandBus.sink_has`, `test_sink_chain`); a decree given mid-hour
could stay "on its way to the court".

**Balance, for the lead:** in The Old Empire almost every realm but the empire calls out the floor of 40 men, so the middling
crown is outweighed as much as the beset one (`CROWNS.md`). Neighbours seldom attack by themselves (1 of 5 seeds in two years):
a small crown mostly loses the wars it begins.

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
- Defaults: 1 coin a man a day, a season (90 days) of upkeep per war for a second war, a plain peace
  at score 0 after 7 days, tribute at 10% a point (minimum 50), the march at 08:00. Knobs since 2026-12-22 (above).
  - They touch only realms in a war a decree began, so every world without directives is unchanged: goldens
    6/6 and 18/18 unchanged, no knob, no fingerprint change.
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

- The march is time passing at the muster field's edge, not a walk to another place: the walked world is the
  valley. The battle field opens around the player there. The other towns are still Belorgard renamed
  (AUDIT_2 #2).
- The walked siege (W) and the Chronicle's siege are still apart: a host that besieges a town without meeting a
  host stays at the siege. The end then comes by terms (a plain peace after a week, or by score).
- A war the AI declares on the player's realm gets the news and the terms, but not the 08:00 hold or the price
  card: those belong to decree wars.
- The look of the marching host on the road (banners, column) is road life's army party (TRAFFIC.md). PC: photograph
  it.

## Planted faults of the journey test (each in its own copy of the game, 2026-12-22)

| Fault | Caught by |
| --- | --- |
| The campaign never asks to march | MARCH, BATTLE, TERMS, PEACE (10 checks) |
| Terms never offered | STAY: the terms card, "Fight on" |
| The war row's price in words only | PRICE |
| A pledge opens the battle wherever the player is | ASLEEP (since the pledged player closes the march card at the inn; the older 07:00 check could not see it) |
| `sink_has` always false | `test_sink_chain` CHAIN (stack overflow) |

## Photograph (PC, GPU)

0. Losing: New Journey, seed 11, "Rule a Realm", "A Beset Crown", Quick Begin. Declare war on the Empire at the map table,
   sleep, wait past 08:00; "Fight on"; sleep a week at the Flagon: the card "A peace under the walls". With the great crown:
   declare war on Corobrook, wait an hour: the card "The neighbours stand together".

1. New Journey, "Rule a Realm", seed 11, Quick Begin. At the map table, open Realm decrees: the war rows' hints with
   their numbers. Declare war on Corobrook.
2. The muster rail at 18:20: "March with the levy", and the line on the muster field.
3. Sleep at the Flagon, then an hour in the common room. At 08:00, the march card. Then the host leaving Pellaemund
   by the east road toward Ulengard, 08:00-09:00.
4. "March with the host now": the muster field's edge, the hour lines, and the battle opening around the player.
5. After the battle, the envoy's terms card. After the peace: the notice board and the O panel's treasury.

## The messenger (the lead's slice plan and QA, 2026-12-23)

- A battle the ruler was not in is told to him by a **runner from the host** (`game/world/realm/war_messenger.gd`): a toast says one is on the road; he comes in
  out of sight, runs round the houses to wherever the ruler stands, follows a ruler who walks on and waits outside a door. "[interact] Hear the messenger": a
  card with his own words; bread, a bed and 10 copper (a `Gift` deed the town sees), or back to the host. Only then do the board and the feed have it. Unheard for three
  hours, he leaves his word at the board. The envoy's terms wait for him ("The people who bring it"). The word is saved; his body sets out again after a load.
- On the march and at the camp's night the **sky goes with the Chronicle** (`ValleyOrientation.pass_minutes`).
- A charge shouted by a ruler without a band is taken up by the line, which goes at once.
- `test_war_*`: MARCH 23, STAY 18, LOSE 11, WALLS and FALL 14, HOST 20, TOWN 16 checks.
- **Photograph:** seed 11, great crown, declare, sleep, wait at the Flagon until the battle is over, step outside: the runner on the square; the card; his walk away. At night
  he carries a lantern. **Bodies and poses that do not exist yet:** a runner's dust and satchel, a bow or a knee before the ruler, a rider's horse.

## Small realms with weight (the lead's slice plan, 2026-12-23)

- **Who may call:** a ruler whom a bordering neighbour outweighs calls a league against it at the map table, Realm decrees. The row says beforehand who would swear, how
  many men would march, what the envoys' gifts cost (25 coin a realm) and that the great neighbour will hold it against him. Realms join that border or fear the same neighbour and
  are at war with nobody; no more than `politics.war_league_max` (3) march, the strongest first, so a league is a match for an empire and not half a world.
- **What it is:** treaties in the Chronicle (`DIR_CALL_LEAGUE` 14), saved with it. The partners man his walls, and when he declares war on that neighbour their men stand in **his** host at 08:00.
  Seed 11, the beset crown: 40 men become 160. Shattered Provinces, seed 6: 40 become 246 against 247. The war's own row counts them before the click.
- **What it does not do yet:** a partner cannot be asked for coin and does not leave when you lose (its own calls: "The wars he did not begin"). Refusals: `DR_NO_PARTNER` 17, `DR_NOT_FEARED` 18.
- **A player's ruler no longer falls in a battle he never saw.** The Chronicle named a bold ruler commander of his host, a player's too; its dice could kill him while he sat at the inn, and the
  crown went to a stranger. An officer leads a player's host now (`commander`, apply.cpp); neither a battle's nor a town fire's lot takes a player.
- Tests: `war_terms_test` [11] and [12]; `game/tests/war/test_small_crown.gd` (two worlds: a league that had formed by itself, and one he calls; `U_SMALL_ONLY=formed|called`).

## How the war stands, from above and from below

- One card (`game/world/realm/war_stands.gd`) at the map table and from the recruiting serjeant: who fights whom, both hosts by number and place, battles won and lost, the league, and then
  **what is open to this player now and where**: a ruler, a soldier of the host and a bystander read the same war and different roads into it.
- **A reign never ends without a word:** whatever took the crown (a claimant, a rising, a union, a war) is told once, on a card, in the history's own words for it.
- **Photograph:** the card at the map table on the evening of a declaration; the league's row; the host leaving with several realms' banners. **Missing:** the partners' own colours on their men; envoys as bodies.

## The wars he did not begin (2026-12-23, `claude/cloud-u-whole`)

- **Nothing is done in his name.** The Chronicle decided for a player's realm as for any other: in three reigns of sixty years it declared six wars he never ordered, and could sign a peace, join a
  league or swallow a neighbour. It still makes the draws (nothing else in the month shifts) and no longer acts on them.
- **A war brought to him** is the same large event as his own: a herald's card with both hosts by number and who stands beside him, the levy called out the same evening, the march at 08:00, those who
  fear the attacker and his own league in his host, a battle, a siege, terms. "Call a league tonight" stands on the card where somebody would answer.
- **A league partner calls to arms:** a rider's card with three hosts by number and the last hour for an answer. March (his war too, border or not), stay at home (out of the league, and
  remembered), or let the rider wait: asked again a day later, and after three days the silence is the answer. The decrees page has the same two roads.
- **A realm that is losing to him cannot end the war for nothing:** it sues, and he names the price. One that is ahead or even may still let it go.
- Tests: `war_terms_test` [13] to [16]; `game/tests/war/test_war_brought.gd` CALL and BROUGHT (the attacker's order is a labelled setup, `Chronicle.debug_declare_war`).
- **Not done:** a partner cannot be sent coin instead of men; an ally's host does not march at his side as bodies of its own colours.
- **Photograph:** the herald's card; the rider's card. The bodies: "The people who bring it", below.

## The people who bring it (2026-12-23, `claude/cloud-u-heralds`)

The war's news and questions come from somebody in the town. `WarMessenger` (the runner's own node, now with roles: `ROLES`) walks them; the campaign keeps the cards.

| Who | Card | Goes first | Waits to be heard | Not heard |
| --- | --- | --- | --- | --- |
| The enemy's **herald** | `brought`: war is declared on the ruler | 1 | 3 h, and never past 07:00 on the morning of the march | his card opens by itself |
| The host's **runner** | his own: a battle the ruler was not in | 2 | 3 h | the word is left at the board |
| The enemy's **envoy** under a white branch | `terms` | 3 | 3 h | the card opens by itself |
| A league partner's **rider** | `call` | 4 | 3 h, and never into the last 12 h of the three days | the card opens by itself |

- **How they come:** out of sight, 46 m off, round the houses to wherever the ruler stands; they follow him and wait outside a door. "[interact] Hear the herald" (the envoy, the league's rider). Answered, they walk
  back until out of sight. The board and the feed have a declaration or a call only once it is heard, or once its card has opened by itself.
- **"Let the rider wait"** (or the card closed): he walks to the inn and stands beside its door. "[interact] Speak to the league's rider" asks him again at any time; after a day he comes by himself. He goes home when the
  matter is settled another way (a decree at the map table, the third day).
- **One at a time:** the next sets out when the last is gone, or is 25 m off and out of sight. The rider by the inn does not count: he stands. Cards nobody carries (the march, the neighbours' envoys seen by scouts, a
  siege's ride, a peace dictated, a crown lost) open as before, also while somebody is on the road.
- **He cannot come** (the ruler is below ground, on the road with the host, or no free ground is near): his three hours run all the same, then the card opens by itself.
- **A ringed town:** only the besieger's own envoy is let in, and he comes from their camp. A herald's or a rider's card opens by itself; the captains' word comes over the wall on an arrow. The ring of the ruler's
  own host stops nobody.
- **The numbers on a card** are written when it opens, not when he set out. A second battle while the envoy is on the road changes his terms; he does not come twice.
- **Saved** (`WarCampaignLog.cards`): the card, its untold news (`text`), and when its bringer set out (`since`, absent in older saves: not yet). Bodies are not saved: he sets out again after a load, and a rider who was let
  wait stands by the inn. A valley scene built anew without a load also asks again what the log holds.
- **The key:** where the ruler stands at something with the interact key of its own (the siege lines, the muster rail), that keeps the key; the man is heard a few steps on.
- **Changed for the runner:** the envoy used to wait 75 s of play for him; now he waits until the runner is heard, or has left his word.
- **Tests:** `test_war_people` (the rules, seconds); `test_war_brought` CALL and BROUGHT; MARCH, STAY, LOSE and the siege's HOST hear the envoy by the interact key; `test_siege_town` RING (the word and the offer are a labelled
  setup).
- **Bodies in use** (road life's rows, nothing new modelled): herald, a guard with a staff; envoy, a merchant with a staff; rider and runner, a guard. A lantern at night.
- **Missing bodies and poses:** a herald's tabard in his realm's colours, and a horn or a scroll; the white branch; the rider's spurs, satchel and sealed letter; his horse tied at the inn or the town's edge (road life has a
  ridden horse, not one that stands tied); a bow or a knee before the ruler; reading aloud from a scroll; the arrow with the letter.
- **Photograph:** seed 11, the beset crown. A great neighbour's war is rare by itself: in a debug build `Chronicle.debug_declare_war(attacker, defender)`. The herald on the square and his card; the rider beside the inn's door by
  day and, with a lantern, by night; the envoy after a lost battle; the envoy between the camp and the gate of a ringed town.

FAULTS
## Planted faults of the league, the card, the messenger and the reign (one copy of the game, 2026-12-23)

| Fault | Caught by |
| --- | --- |
| The partners' coming is not told at the march | small crown LEAGUE |
| The card leaves the league out | small crown STANDS |
| The board has the battle before any runner | STAY: MESSENGER, and what follows it |
| The end of a reign is marked and not shown | enlist PEACE: REIGN |
| A player's ruler commands his host; the lot may take him | `war_terms_test` [12] (2 checks) |
| No join, a free league, no grudge, any neighbour | `war_terms_test` [11] |

| Fault (the wars he did not begin, `war_terms_test`) | Caught by |
| --- | --- |
| A player's realm decides for itself again | [15]: six wars in his name |
| A war brought to him is not held as a decree war | [13] (5 checks), [14] |
| His league stays at home when he is attacked | [14] `his_league_stands_in_his_host` |
| No answer never lapses | [14] three days' silence |
| A called war still needs a common border | [14] beyond the border |
| The losing side may draw its peace | [16]: 24 wars ended for nothing |

## Envoys (2026-12-23, `claude/cloud-u-envoys`)

- "Send an envoy" at the map table, for a crown only: the courts around him, then one court with its ruler, what he thinks of the player, his men, and the price of each thing or why not.
- **A gift** (a twentieth of the treasury, 60 to 500 coin, once a month to a court) warms its ruler. **A pact** needs a ruler who thinks kindly of him, and a court that outweighs his needs more (250 against 100: three gifts, not one): neither makes war on the other, and each comes when the other is attacked. A friend's
  own wars of conquest call nobody. **A broken pact** is not forgiven there, and every other court hears of it.
- Small realms can now live by friends as well as by a league: the league is against one great neighbour, a pact is with one court against anybody.
- Tests: `war_terms_test` [17], [18]; `game/tests/war/test_envoys.gd` (`U_ENVOYS_ONLY=envoys|embassy`). Planted faults caught in [17]: a cold court swears, a friend's own war calls, a friend stays at home, a broken word costs nothing.
- **Courts come to him too** (`politics.court_initiative`, default 1, 0 to 4): once a month at most, two months between two embassies. A neighbour that outweighs him asks a tribute (a tenth of the treasury,
  50 to 400 coin); a friendly one, or one that fears the same neighbour, offers a pact. Pay, swear, send him home, or let him wait; five days' silence sends him home. A tribute refused is a grievance, and
  a bold ruler makes war of it. Measured on 8 small crowns over 280 months with nobody answering: 34 demands, 3 offers, 17 wars brought. This answers the older question whether a beset crown should be attacked.
- **Not done:** no marriage between houses by his order; coin or grain asked of a friend; the envoy is not a body on the road.

## The history remembers (2026-12-23, `claude/cloud-u-history`; SPEC_LEDGER S02, S03, S04, S06)

| Demand | Before | Now (`tools/gauges/world_events.py`, six presets, seeds 1 to 4, 300 years) |
| --- | --- | --- |
| S02 a siege leaves a trace | no event; known by nobody | laid and lifted with their cause; known by 13 % of the people within reach after a month, 3 % after a year |
| S06 wars say why | nothing named behind 64 to 75 % | a cause behind 87 % (`war_terms_test` [19]): an old peace broken, a league, a town taken, hunger, a new ruler |
| S04 a crown taken by force without the player | none in 60 histories | see the table in STATUS_U; `war_terms_test` [19] |
| S03 free cities plot | 1 seed of 10 | 2 of 4 within a hundred years |

The gauge reads the new event for its row "sieges" (three words in `world_events.cpp`; the rest of it is lane SP's).
