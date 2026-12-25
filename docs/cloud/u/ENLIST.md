# Cloud U: war for one who rules nothing

Branch `claude/cloud-u-enlist`, on `claude/cloud-u-warloss` 113a55fb. Headless Linux, Godot 4.8-beta5, no GPU: nothing
here judges the look. **`chronicle/` is not changed.**

## Audit: where the chain broke for a commoner

| Step | Before | What was found |
| --- | --- | --- |
| Is there a war near a newcomer? | **no** | The default world (The Old Empire): 0 to 6 wars in 7 years (4 seeds, `chronicle_cli`). "A Land at War" set only the preset, whose 80 years of history end the feuds: seed 11 opened with **two realms left and no war, and none came in 40 days**. The way to begin did not do what its words say |
| Does the realm's host exist? | sometimes | Realms at war raise hosts of 40 to 200 men. Mostly the richer side only: it sits down before the enemy's town, and the poorer realm has no host. Two hosts in the field at once is the rarer case |
| Can he join it? | a flag | "March with the levy" at the muster rail (`ValleyWarBand.march_choice`), only for the town's own realm, only while its host is out; no terms, no oath |
| Is he called, warned? | **no** | The campaign's march card belongs to a ruler's own decree war. For any other war the pledge waits until a battle opens around him, wherever he is |
| Is he paid? | **no** | He pays (his own band's wages). The guard shift at the road watch is paid, but it is not the host |
| Does he rise? | **no** | `FactionLedger.RANK_LADDER` is standing with a realm (Outsider to Councillor), not a place in the host |
| Can he desert? | **no** | Nothing to desert from |
| Hiring sellswords | yes | Being one: no |

**Reused, not rebuilt:** `ValleyWarCampaign.begin_march` (the hours on the road), `ValleyBattle` (field and sally),
`WarTip` (what one man may claim), `WarBand` (the men beside him are members with the four shouts), the one purse,
`FactionLedger` (the realm's regard), `ValleyDeeds` and `ValleyLaw` (the crime, the guard), `RealmCollectors.submit_tax`
(the fine into the treasury). New: a rank in the host (three rows of data), because the ledger's ladder is another thing.

## A war in reach, honestly

- **"A Land at War" now begins in the war.** Its row in `data/config/experiences.json` sets `history.epoch_years` 3 (the
  same rule row the player can change). Seeds 1, 2, 3, 4, 6, 7, 11: a besieging or a field host in reach on the first
  evening. Seed 42: the town's realm is at war, and its host comes out within 24 days.
- **A foreign banner.** The serjeant also takes men for up to two other realms at war whose hosts are out within 12 km,
  never one at war with the town's own realm.
- **The default world stays at peace, and the serjeant says so:** "No war now: you hold the town and answer the roll. You
  will be called if war comes." A garrison's pay, roll and discharge work.

## What a player gets, step by step

| When | Where / how | What happens |
| --- | --- | --- |
| Any hour | East of the training yard, a banner and a serjeant: "Speak with the recruiting serjeant" | The banners that take men, each with its war in one line |
| Before the click | "Hear the terms of X" | 10 copper a day and 10 more for a battle stood; 7 days (20 copper now) or 30 (60 now); the roll every 3 days, 7 days unseen is desertion; a missed drum costs 20, the second is desertion; desertion costs the pay owed, a fine of 70 or 110, the watch, the realm's regard; the discharge pays 2 a day and 10 a battle |
| Every 3 days | The same post | "Answer the roll and draw your pay (30 copper)". If the realm's treasury cannot feed its host for a day, the pay is late |
| When hosts are near, or the host lies before an enemy town | Toast, caption, notice board | "The drum beats ...: be at hand at 21:00", 1 to 3 hours ahead. For the siege lines every 3 days, for the same two hosts once a day |
| At the hour | A card | Both hosts in numbers. "Fall in and march" or "Do not answer" with its price. Closed unanswered: asked again after half an hour, missed after 3 hours |
| On the road | The muster field's edge | The campaign's march, an hour every few frames |
| The line | Around him | Two hosts in the field: the instanced battle, and the Chronicle takes the result. At siege lines: the garrison sallies at the company's trench |
| After it | A card | Won, lost or even; what was counted to him; the pay on the drumhead; a rank |
| 4 marks and a battle | the same card | File-leader: 15 a day, two men beside him who take the four shouts |
| 9 marks and two battles | the same card | Serjeant: 22 a day, four men, and a voice: while the pay is late he may ask half of it out of the company's chest |
| The term's end | The post | An honourable discharge: what is owed, the sum on top, the realm's regard, the rumour |
| Walking out, absent, a second missed drum, or 70 m from a field still fought | | A deserter: pay forfeit, a fine, "desertion" on the watch's sheet (wanted; within the hour a guard has the warrant), regard down, his shame on the board |
| Making good | The post | Pay the fine (it enters the realm's treasury when the town is that realm's; the bounty only, once the watch has had its due), or go back into the ranks for the days owed. Either answers the watch's charge |

Marks: 2 for a battle stood, 1 for a field won, 1 for each enemy WarTip counted (at most 3 a battle). Being carried off
the field senseless is not leaving it.

**One large event at a time:** the cards wait for any other card, the pause and a battle; the campaign's come first.

**Coin:** the Chronicle already charges a treasury one coin (10 copper) a man a day for its host: a footman's wage is that
coin. No operation takes a private soldier's pay out of a treasury a second time, and none was added.

**Knob:** `player.service_pay_mult` in a host's overrides scales wages and bounties; 0 closes the roll.

## Files

New: `game/combat/service/service_terms.gd` (rules), `service_log.gd` (saved, PLYR `war_service`), `valley_service.gd` (the
post, the cards, the drum, the line); `data/combat/service.json`; `data/themes/fantasy/realm/service_words.json`;
`game/tests/war/test_service_rules.gd`, `test_enlist_journey.gd`.

Shared files touched, each by a few lines:

- `game/world/realm/valley_war_campaign.gd`: `read_world(realm)`, `begin_march(slot, realm)`, `leave_march`, and the news of the
  town's war does not end a march with another realm's host. `war_campaign_log.gd`: the march keeps its realm.
- `game/combat/warband/valley_war_band.gd` (one line in `frame`), `game/scenes/valley/valley_session.gd` (one register line),
  `game/scenes/valley/valley_law.gd` (`_crime_word`: "desertion").
- `game/scenes/menu/main_menu.gd` (`select_experience` applies a way's `set`), `data/config/experiences.json`.
- `data/packs/registries.json`, `docs/SAVES.md`, `tools/ci/run_godot_headless_ci.ps1`, `game/tests/z/test_z_belorgard_fit.gd`
  (the post is one of the systems that read the key).

## Tests

- `res://tests/war/test_service_rules.gd`: 15 checks, seconds.
- `res://tests/war/test_enlist_journey.gd`: seven journeys (`test_enlist_<journey>.gd`: a CI row each); `U_ENLIST_ONLY=serve|field|miss|fell|peace|walk|absent`
  runs one. All of them: about 25 minutes on a shared 4-core box; one: 3 to 7.

| Journey | World | Played | Checks |
| --- | --- | --- | --- |
| SERVE | A Land at War, seed 7 | terms, sign, F5/F9, the drum, the march, F5/F9 on the road, the sally, pay, file-leader, two men and a shout | 21/21 (one more when he falls) |
| FIELD | seed 2, a foreign banner | the field of two hosts; he runs: a deserter, wanted; serves on; stands in the next field and is paid | 17/17 |
| MISS | seed 7 | two drums not answered: a fine, then desertion | 9/9 |
| FELL | seed 7 | brought down in the line: no desertion, paid, a day at the inn | 7/7 |
| PEACE | The Open World, seed 11 | roll, pay, a full term, the discharge | 12/12 |
| WALK | seed 11 | walks out, the guard's warrant, F5/F9, the fine, the treasury 25830 to 25837 | 11/11 |
| ABSENT | seed 11 | never answers the roll: warned, struck off | 6/6 |

The last run of all seven together was 83/85. Both failures were the test's own guesses about a fight that is not the same every
run: STAND took a purse robbed after a fall for no pay, and FELL took a field lost before he was brought down for the end of
its try. Both were corrected (the pay must now be named on the card; FELL answers up to four drums) and those two journeys run
again alone: 17/17 and 7/7. The seven were not run together once more after that.

Once, on a box running three Godots, SERVE stood still for 25 minutes at the inn after a fall and was ended by its time limit. The cause
was not found and it did not come back (FELL plays the same stretch). The test now names what the inn answered if it does.

Also run: `test_war_campaign_journey` MARCH 22/22 (the campaign's changed lines), `test_z_belorgard_fit` 9/9 (the post is a
key owner), `test_journey_experiences` 9/9, `tools/ci/data_tools_ci.sh` 86/86. Setup that is not a player act: only
WALK, when the purse is short of the fine (it was not).

## Planted faults

Each put in by hand, run, and taken out again.

| Fault | Caught by |
| --- | --- |
| The fine no longer above the bounty | unit DESERT (2) |
| Kills above WarTip's cap counted | unit LINE |
| Entity ids saved as plain numbers | unit SAVE |
| Rank without battles | unit LINE |
| Wages past the term's end | unit PAY |
| Desertion leaves no deed | WALK: wanted, WATCH |
| The fine never reaches the treasury | WALK: AMEND |
| Pay handed over but still owed | PEACE: ROLL (2) |
| No bound on absence; the warning repeated | ABSENT (2) |
| The terms' desertion line without its price in copper | TERMS |
| The second missed drum forgiven | MISS (2) |
| Leaving the field not seen | FIELD (4), AMEND, STAND |
| No men join the file-leader | SERVE: RISE |
| Pay said but not put in the purse | SERVE: PAY |
| A sally's kills not bounded by standing | SERVE: LINE |
| The march not in the save | SERVE: SAVE, BATTLE |
| The drum with no warning | SERVE: DRUM. The first form of this check let it through; it now reads the hour the drum itself named |

No fault of their own: the REGARD, DISCHARGE and FELL checks.

## Not proved, limits

- **The Chronicle's siege does not move for a sally** at the lines: this branch has no operation for it. The lead's
  `RealmBattle.siege_day` (`claude/cloud-u-siege`) is that operation; `ValleyService._sally_closed` is where to call it.
- The road is time passing at the muster field's edge, and the field opens by the town (as the ruler's campaign).
- No journey plays: late pay and the serjeant's voice, the rank of serjeant, a drum called off, the
  service ended by a realm's fall. Their rules are in code; only the thresholds are unit-tested.
- The arrest itself is X's (`test_fix_crime`); here the test sees the guard take the warrant.
- A town other than Belorgard has the post at the same offset from its yard; not looked at.

- **`game/shipped_cache` is stale** (`shipped_cache_check.sh`): the new words change the data key. It must be baked again after the merge;
  not done here, because any other data change of the lead's stales it again.

## Photograph (PC, GPU)

1. New Journey, "A Land at War", seed 7, Quick Begin, 18:00. The post: 17 m east and 9.5 m south of the training yard's middle,
   about (51, 25.5): the serjeant, the banner, the prompt. Then the terms card at 1080p: six facts and four buttons must fit.
2. Sign for 7 days. Wait at the Flagon to 21:00: the call card. "Fall in and march": the hour lines, then the sally by night:
   can the two sides be told apart in the dark?
3. The card after the battle ("You are made file-leader"). Three days on at 21:00: the two men beside you, and a shout.
4. Seed 2, the same way: the banner at 1.3 km (the Kingdom of Ithuric), the drum at 19:00, the field. Run 70 m: the card,
   the watch.

## Bodies and poses that do not exist yet

- The serjeant stands with a sword as any guard: no roll in hand, no drumhead table, no drum and no drummer.
- No pay pose: coin counted from hand to hand, a line of men waiting to be paid.
- No column on the march around the player, only the muster field's edge.
- No trench, gate or night fires at the siege lines: the sally is an open field.
- The men of the file wear the watch's kit, not the banner's colours; the post's banner is always blue.
- No guard walking a deserter off, no one carrying a wounded man from the field.
