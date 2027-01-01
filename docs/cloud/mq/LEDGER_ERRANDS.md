# The Ledger's errands are asked by people (MQ; for DB to read)

1 January 2027. The lead's order c5e200a907: no code before MQ and DB both agree. For the batch after this build.

## As it is (read in the code; DB played it three times)
- The Ledger's page lists up to 32 places (`SiteDungeonModel.site_cards`), ten on the first day. The button "take" sends `site_dungeon_progress / take_errand`.
- Why a place wants somebody stands in `dungeons/site_text.json`: 37 reasons, two notices each. Many name who asks (the reeve, the elders, the smiths, a widow, the kin), some only the town ("{near} pays"). Nobody of them stands anywhere.
- The pay rises in the purse down in the place. Nobody hands it over, nothing on the screen says so.

## As it should be, from the player's side
1. **He is asked.** In the town or village the reason names, one person who lives there has the matter. Either that person says so first when he speaks with them ("My sister's boy went up to the Lamplit Howe ..."), or a notice with that person's name hangs at the board and sends him to them. Never both on one day.
2. **He knows why, and what it is.** The person says: what happened, to whom, what would end it, how deep and how dangerous (DB's words for the scale), what is paid. A day is named only where it is true: the trapped miners and the lost child have one, the old sword has none (`due: -1`).
3. **One at a time.** One new asker on a day, at most three such matters open, and none while the first evening has him (the rule `OrientationLine.holds` and `ValleyErrands.too_early`).
4. **The Ledger is for looking up.** It lists places he has heard of: asked about, read at the board, told as a rumour, or seen himself. No button "take". Where he has the matter in hand, the page says whose it is and what they said. Where he has only heard of it: "Ask in {near}".
5. **He goes back.** Ending it below pays nothing. The journal says: "Tell Odo Marsh in Ithenholt." Odo says what it means to them, and puts the money in his hand; the screen says the sum. The hoard, and what he finds, stay his as now.
6. **It can go another way.** The lord let go, made to leave, or the offering taken: the person answers to that (they wanted it ended OR gone). Somebody else cleared the place: the matter is closed with a word and no pay. The asker died: their kin or the reeve answers; with nobody left the page closes and says so.
7. **He found it first.** A place ended before anybody asked: the person thanks him when he comes by and pays half, once. They do not ask for what is done.

## Who asks
| Kind of asker | Reasons | Taken from |
|---|---|---|
| The reeve, or whoever governs | wight_rising, bandit_bounty, smugglers, monster_bounty, dragon_tribute, siege_gold, goblin_raids, stolen_tithe, mad_mage, cult_rite, haunting | the office's holder; in a village the elder |
| The shrine | stolen_relic, drowned_god, taken_pilgrims, grave_robbers, forbidden_book | the priest, or the eldest who keeps it |
| A trade | rare_ore, miners_trapped, rat_king, beast_raids, stolen_livestock, hive_swarm, fire_rising, sunken_hoard | a person of that trade: smith, miner, herder, fisher |
| The kin | lost_child, lost_heir, lost_apprentice, missing_party, ransom, forgotten_prisoner, family_curse, manor_inheritance, lost_hold, ancestor_blade, fey_bargain, frozen_expedition | a resident of fitting age; the same person from the first word to the last |
| The healer | plague_source | healer, else the innkeeper |

The asker is chosen once, when the place is first named, from people who live there, and kept by person id. No such trade there: the next row down, at last the innkeeper. The words name people, so the lost child has a name, and is that person's child only where the Chronicle has such a child; otherwise "a child of this street".

## Who builds what
| | MQ | DB |
|---|---|---|
| The asker, the talk, the notice, one a day, the journal's page (`set_task`: who, why, scale, due) | yes | |
| What they say: asks, no, in hand, done, let go, done by another, done before | writes, both themes | reads the ones about lords |
| Which places want somebody, and the reason's key | | yes, as now |
| What ends it, and how: `{site_id, how: slain, gone, offering, cleared, by}` | asks for it | gives it as one function |
| Scale in words, and the sum of the pay | asks for it | yes (`SiteLoot.bounty_cp`; **no longer credited below**) |
| Ledger: `take_errand` leaves the page, the "heard of" list | says who was asked | yes (`site_cards`, `SitePreset.known`) |
| An old save with an errand taken from the page | the page's town names an asker; the pay is then theirs | the pay that was already given is not given twice |

## How it is tested
By keys, seed 5 and 11: asked on the second day, the place found from what was said, ended by fighting, F5 and F9 before the return, paid in the town with the sum on the screen, and the asker's word a week after. Planted faults: pay given below; two askers on one day; the page with a place he never heard of; the asker dead.

## Agreed with DB, 1 January, 04:54 UTC
1. **The end of a place:** DB makes `DbBossEnd.ended(session, site_id) -> {site_id, how, by, lord, cleared}`; `how`: "" (he is up), `slain`, `gone`, `sealed`, with the ending's tag beside it. `sealed` is no end yet: he goes back to the asker when it has become `gone`.
2. **Heard of:** `SitePreset.heard` opens to drawn places; MQ calls it for "read at the board" and "told as a rumour", DB writes "seen from outside". It replaces "every drawn place is known".
3. **The pay** (`loot_rules.json`, `caps.bounty`, coppers, for the lord + for the peace): den 30 + 20, hold 50 + 40, delve 90 + 70, deep delve 150 + 100. Credited today in `valley_causal_ripples.gd` (3B); DB takes it out there, MQ's asker pays it.
4. **A lord who goes without money** (let go, freed, laid to rest, tricked, his offering taken) pays both parts in full, as slain does. **Where he let the lord go for money** the asker gives the peace's part and a hard word.
5. **Ended before anybody asked:** half, once.
6. **An old save:** a place whose `bounty_cp` stands in the deed history is paid; nobody pays it again.
7. **A place taken again** stays with the same asker, 40.

MQ builds on `claude/cloud-mq-ledger`, DB on a branch of theirs; the pay below is taken out and the asker's put in by ONE join, never one without the other.
