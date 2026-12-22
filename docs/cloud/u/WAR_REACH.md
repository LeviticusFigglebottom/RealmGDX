# Reach: a declared war (cloud U, INBOX_U 2026-12-22 09:55 ET; AUDIT_2 #1)

Branch `claude/cloud-u-war`, from `claude/cloud-z-all` 6874f0c5 with `claude/cloud-u-all` merged (road parties).
Headless Linux, Godot 4.8-beta5, llvmpipe / NOT GPU-verified.

## The chain as it stood (probe from New Journey)

Probe: a local driver (not committed: it preloads QA's `qa_play_common.gd` from `claude/cloud-qa-play2`). It boots Title -> New Journey -> "Rule a Realm" ->
Quick Begin by buttons (QA's play2 driver), seed 11. Then it declares war through the desk and runs the valley clock
an hour at a time for 120 h.

| Step | Exists? | Where | What the probe saw |
| --- | --- | --- | --- |
| The ruler at the map table, seven "Declare war on ..." rows | yes | `DirectiveDesk._war_options`, `valley_activity_stations.gd` | The player is Yvain, ruler of the Empire of Caeliabrook. The walked valley **is the capital, Pellaemund**. The seven targets lie 1.7-3.9 km away |
| The price on the card | words only | `DirectiveDesk.KINDS` "price" | "their realm answers in arms". No number |
| Declaration -> Chronicle war | yes | `players.cpp apply_directive` -> `OP_DECLARE_WAR` | wars 0 -> 1 at once |
| Own host raised, paid | yes | `raise_realm_army` (2 coin a man) | 183 troops at the capital, treasury -366 |
| Any number of wars | **yes (fault)** | `directive_check` refuses only the same town | six more rows stay open at no cost |
| The enemy answers in arms | **no** | `faction_decide`: a host only at the monthly (or live-day) pass, and only with coin in the treasury | Corobrook raised **no host in 120 h** |
| The host leaves by the road | yes, at once | `intent_army` | at 19:00, in the dark, with no warning. 3.6 km gone by 01:00 |
| The host meets the enemy | **never** | the 1 km meeting in `intent_army`; `RealmBattle.find_meeting` for the instanced battle | no enemy host, so no meeting |
| A siege | yes, unseen | `OP_SIEGE` | Ulengard (3.9 km) besieged from h+12. Not taken in 120 h (10+ days at siege_rate 1) |
| March with the levy | a flag only | `ValleyWarBand.march_choice`, `ValleyBattle.march_with` | the row flips to "Stay". The battle needs an enemy host, and there is none |
| The battle (instanced) | exists | `ValleyBattle.open_battle`, `WarTip` | never opened |
| Terms, an end | **missing** | only the Chronicle's own peace draw (`faction_decide`, about 2-17% a month) | none in 120 h; there is no op for a peace with a price |
| Cost each week | **missing** | `faction_pass` upkeep = troops x 5% **a month** | the treasury reads the same for days |
| News at home, the levy's losses | exists in part | `RealmWatch` (levy names, battle notices) | the levy's names on the board; nothing more, because nothing happened |
| One large event at a time, warning | **missing** | none | none |

**Where it breaks:** the enemy never takes the field, so the battle that every later step hangs on never comes. The
host leaves at once in the dark. No war ever ends with a price. Wars cost nothing after the first day and are
unlimited.

## What this part adds

See `docs/cloud/u/WAR.md` (written as the work lands).
