# The rules that live in the history alone

Lead's order of 2026-12-22 21:58 ET, point 3. Eighteen rules a world card sets act only in the Chronicle (`HISTORY` in
`game/tests/config_live/test_preset_rules_by_rule.gd`). One line each: what a player could SEE of it. "Now" is what the
walked valley shows of it on `claude/cloud-pr-differ`; "not yet" means nothing in the valley names it.

| Rule | What a player could see of it | Shown now |
| --- | --- | --- |
| `politics.war_frequency` | Whether his town is at war the day he arrives: levy, dear iron, heralds, talk of the enemy | Yes: a world of frequent wars opens on one (`JourneyKnobs.wait_for_war`); talk and board |
| `politics.government_mix` | Who rules, and by what right: crown, council, temple, free city, chief | Talk is ready for each; the rule itself acts once `claude/cloud-pr-centuries` is in |
| `politics.realm_count` | How many banners there are to learn | Yes: "one of six realms", the map, the council page |
| `politics.max_realm_share` | Whether one realm is nearly everywhere, and whether people trust it to last | Yes: talk of a vast realm, firm or shaky |
| `politics.minor_realms` | A small lord next door whom the great ones press | Only among the realms on the map and the council page |
| `politics.admin_capacity_mult` | Distant orders obeyed or ignored; provinces breaking away | Only through "firm" or "shaky" |
| `politics.colony_founding` | New settlements, and settlers on the road | Not yet |
| `politics.war_curve` | Whether wars come in waves | Not on a first evening; over years |
| `economy.starting_wealth` | How full the realm's chest is: tolls, taxes, the levy's pay | The toll's reason names the treasury |
| `economy.caravan_density` | How many caravans pass, and what they bring | The wayside's caravans, when one is on the road |
| `economy.volatility` | Prices that jump between two market days | On the price board, over several days |
| `settlement.density` | How far it is to the next hearth | On the map; not walked while the country is closed |
| `settlement.max_tier` | Whether there is a great city anywhere to speak of | On the map |
| `settlement.size_distribution` | One great town and many hamlets, or all alike | On the map |
| `world.wilderness_share` | How much land is worked: craft goods scarce, wild near | Prices, once `claude/cloud-pr-centuries` is in |
| `history.epoch_years` | The year on the calendar; how much has happened before him | The date and the annals |
| `sim.dynamism` | How much news there is in a week | The board's and the heralds' pace |
| `sim.town_fire_rate` | Burnt houses, timber dear | When a town within reach burns |

## The three for the first evening
Chosen because a stranger meets them by talking to the first person at the gate, before he owns or knows anything:

1. **`politics.war_frequency`**: he arrives in a war, or he does not. Done, gate `test_world_opening`.
2. **`politics.government_mix`**: whose town this is. The words are in; the rule is in the centuries part.
3. **`politics.max_realm_share` with `politics.realm_count`**: one realm everywhere, or many that watch each other. Done, gate `test_town_world`.
