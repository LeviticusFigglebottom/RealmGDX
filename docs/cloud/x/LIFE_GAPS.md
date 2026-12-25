# What a life still lacks (B2, measured on `cloud-z-nextfix` dd651c6cb, 2026-12-23)

**How.** Each row was followed in code from real input: `LivingValley.interact_candidates` (`game/scenes/valley/living_valley.gd:3018`)
-> `pick_words` (:3167) -> `use_interact_target` (:3230), the providers of `ValleyLife` (`valley_life.gd:39`) and the `REHOSTS` cards
(`valley_economy_binding.gd:29`). **Nothing was run for this page.** "Read" = read in code. A test name = that test's own gates cover it, green in its
lane's notes, not run again here. Files without a folder are in `game/scenes/valley/`.
"No caller" is this search, run from `game/`: `grep -rnE --include=*.gd '<name>' . | grep -v tests/`.

Measured against VISION 2 (you matter), 2.1 (a mean, a loop back, a cap), 4 (bands) and B2's list (`CLAUDE_RESUME_HANDOFF.md` section 6).
**In short: every B2 system has a door in the walked town now. What is missing is the second step: what a system promises after you have entered it.**

## What a player can do by keys and prompts

| Part | Real today | Test |
| --- | --- | --- |
| Skills | Perks felt in the blow, trades, the drill-master; trees by SK | `test_life_skills`, SK's |
| Faction | One hall: join, rise, propose two motions, lobby, vote, the members' rooms | `test_life_factions` |
| Companions | Six people, five kinds of terms; follow, fight, speak of deeds, camp, take a weapon, leave | `test_life_companions`; a death in the field: read only |
| Home | Two houses at their doors: bed, chest, furnishing, lodger, weekly upkeep, repossession. Or build one (N) | `test_life_property`, `test_n_home_e2e` |
| Law | Seen and charged, arrest, cells, assize, fence, hood, parcel job | `test_life_law`, `test_fix_crime`, `test_crime_seen` |
| Family | Court, wed, children; the heir plays on by choice or after permadeath, with house and goods (N) | `test_n_family_e2e` |
| Work | Forge, watch shift, the land's trades, barrel; buy or found a business (CT, `town_own.gd:640`) | `test_n_week_e2e`, `test_town_own_card` |

Struck from the candidate list, because they work (read): the heir (`n/valley_family.gd:846`, `valley_causal_ripples.gd:1327`), a chest at home and at the Flagon
(`game/items/valley_gear.gd:396`), a business in town.

## What only exists as code, or promises and does not keep

| Thing | Where | Why it does not reach the player |
| --- | --- | --- |
| **A companion's loyalty perk** | `game/progression/companion_party.gd:165-255`, `get_active_loyalty_perks` :894 | The card shows "Shield Oath at 70", then "(active)" (`valley_companion_life.gd:679`). The only caller is the model of a page. `block_stamina_mult`, `backstab_bonus`, `stagger_resist_add`, `loot_coin_mult`, `sway_mult`: no reader. It changes nothing |
| **The family in a bought house** | `n/valley_family.gd:406`, `n/valley_weave.gd:237` | `resident_home_lot` knows only N's homestead. Own Eastgate Cottage and marry: the spouse sleeps at the Flagon. `ValleyHomes` is named nowhere in `n/` |
| **Inheriting from another person** | `property_deeds.gd:587` `record_notable_death` | No caller; so `probate_open` is never true and `claim_inheritance` (:618) always refuses. The one will in the data (`Patron Edric Vale`, :160-178) is a house in no walked place |
| Rank verbs on page K | `game/ui/screens_m7/character_screen.gd:1040`, `faction_ledger.gd:1161` | REQUISITION answers "Issued 3 days field rations..." and gives nothing, as often as pressed (from Initiate on). `call_escort`, `inspect_vault` say the same kind of thing and have no button. PROMOTE (:1037) raises you without the hall's oath and dues |
| A fall in rank | `valley_council.gd:378`, `valley_rank_verbs.gd:141` | Doors and verbs refuse at the next visit; the title stays and nobody tells you. Search `demote`: items only |
| Lease and Transfer, page P | `game/ui/screens_m7/companions_property_screen.gd:420`, :465 | "Leased to Tenant Artisan (+12)" lives in the page and is never paid. Transfer gives the house to the bailiff at once: no question, no money |
| Houses on the ledger's civic page | `civic_cards_model.gd:34`, `ledger_specs.gd:496` | Sells up to 24 Chronicle dwellings and the default houses of Draidor and Wilarwyn for real copper. They have no door. Seen by merchants, artisans, office holders, and by you once you own a house (`data/ui/ledger_who_may.json` `met`) |
| Washing a stolen good clean | `valley_law.gd:1202` `launder_start`, :1228 `launder_collect` | No caller; the raw router ops skip the pack. Rules proved by code calls in `test_w_ledger_law` WL9-WL11. The fence's card (`valley_law_life.gd:287`) has no row |
| Truce and guild charter | `faction_ledger.gd:83`, :90 | In the catalogue; not offered, no effect in town |
| Standing with the town | `faction_ledger.gd:1517` `get_settlement_rep` | Read for one thing only: the price door of a house (`valley_homes.gd:162`) |
| A wounded companion's recovery (`player.companion_death` off) | `companion_party.gd:522` | "needs 3 days to recover": nothing counts `recovery_days` down |
| Perk verbs | `weapon_skills.gd:704` `invoke_perk_verb` | No caller. SK's trees took their place; SK decides |
| Heists | `game/people/underworld/underworld_heist_sim.gd` | Dev console, codex and page tools only. Hidden on purpose (`data/ui/out_of_play.json` `heist`): not a gap to close now |

**Whose it is, not ours to start:** a burnt household. `claude/prod-burnt` (the PC's dungeons lane) has the record and sends them to the inn; it is not in this tree. What they are
**owed** is X's, after that merge. A war for one who rules nothing: U. Debts at the bank and outlying markets: W. Threads for days two to four: Y. Magic and its law: SK. Quest lines: MQ. Keepers of trades: CT.

## The gaps, by what a player misses first

1. **The bond that gives nothing.** Met on the first evening. Two gifts of grain make Alden loyal by the numbers (25 -> 50 -> 75), and the toast names a perk that does not exist.
2. **Your house is not your family's home.** The biggest thing a player buys and the biggest promise he makes do not know each other. Page P can also lose him the house in one click.
3. **Nobody can leave you anything.** "Buy or inherit" is B2's own word; only buying is real.
4. **Rank that costs nothing and falls in silence.** K's PROMOTE and REQUISITION; a fallen Warden is not told. (Route PROMOTE to the hall; say the fall once, from `ValleyRankVerbs._day_changes`.)
5. **Companions ask nothing of you** after they join. `_earn_by_deed` (`valley_companion_life.gd:1071`) already matches a deed to a wish; it looks only at those who still wait.
6. **The fence cannot wash goods.** *Built (`claude/cloud-x-life`, `test_w_ledger_law` WL9-WL11 by his card): "Have him take the mark off one ware" for his fee, an hour's work, then "Take back what he has cleaned".*
7. **The ledger sells houses that stand nowhere.** *Built (`claude/cloud-x-house`): it offers only what `ValleyHomes.house_by_bid` knows.*
8. A house cannot be sold. (Walked into: built, `property.md`.) 9. Town standing opens one door. 10. Two motions without effect. 11. Lock-up without escape or bribe (`law.md`).

## Plan 1: a loyal companion is felt

**Built (`claude/cloud-x-life-bond`, `test_life_bond`).** Differences from the plan below, found in the code:
- Approval's daily bound is on what pleases: a deed they like counts once a day of its kind, one they dislike counts every time (a thief does not get
  the second theft free). The deed's tick decides the day, so callers without a tick (model tests) are unbound.
- Nobody follows into the barrow, so `award_hoard_result` alone would never pay Vespera's fifth: the coin on a fallen outlaw
  (`award_bandit_loot`, `ValleyGear.search_body`) carries it too. Coin from a dungeon chest does not.
- The card can only be opened beside its companion, so "not felt" is read when they are down; the card names the distance in every state.

- **Exists:** the perks and their numbers (above); the one place that puts mods on the body, `ValleySkillsLife.apply_felt_mods` (`valley_skills_life.gd:188`), its caps `WeaponSkills.FELT_CAPS` (`weapon_skills.gd:804`); its readers in `rig_actor.gd:403,490` and `dungeon_fight.gd:213,291`.
- **Link:** a static `ValleyCompanionLife.bond_mods(cp, band, slot, mods)`, called after SK's `weapon_felt` (:197), also when `mods` is empty. A perk counts only while its companion is in the band, up, and within 12 m.

| Perk | Goes into |
| --- | --- |
| Hilda (heavy), a sworn notable (any weapon): poise break | `poise_mult`, already read (`dungeon_fight.gd:292`), under its cap |
| Alden: block stamina x0.85 | one factor at `rig_actor.gd:1653`, `float(skill_mods.get("block_stamina_mult", 1.0))` on `bc.cost` |
| Bram: stagger resistance | one factor on the poise a blow takes, `rig_actor.gd:1696` |
| Vespera: back stab x1.25; coin x1.2 | `dungeon_fight.gd:270` beside `sb["mult"]`; `valley_economy_binding.gd:544` |
| Maren: stamina regen x1.18 | a factor beside `wind_mult`, `rig_actor.gd:479` (SK rewrites `athletic_mods` each tick: use `skill_mods`) |
| Torin: aim | no sway exists in play; use `fsm.draw_speed_mult` (`valley_skills_life.gd:200`) x1.15 |

  Cut the words that stay untrue from `desc` (guard poise, shared brace, wound recovery, arrow recovery, charge momentum). `desc` is also saved in the roster (:419): read it from the catalogue. Show `desc` on the card (:679).
- **Bound first:** approval has no daily limit. One measure of grain pays +25 each time, so a real perk would cost two sacks. Count one kind of deed once a day per companion (a `last_deed_day` key like `last_camp_day`, `companion_party.gd:1000`).
- **Where:** the crag, the barrow, the drill ring; on the companion's own card.
- **Proof** (`test_life_bond`, from New Journey, by `LJ`): earn and ask Alden; give grain on two days at the granary by its card; Alden's card reads "active"; block a light blow of the same bandit with Alden near, and one with Alden told to hold 20 m off: stamina paid per point of damage is x0.85. F5/F9 keeps it. A second gift on one day adds nothing.
- **Planted fault:** `bond_mods` returns `mods` untouched: the two blocks cost the same, red. Second: ignore the distance: the held companion still helps, red.

## Plan 2: the family lives in the house you bought

- **Exists:** `ValleyFamily._keep_spouse_home` (`n/valley_family.gd:436`) asks four times a second and moves the spouse either way; `ValleyWeave.resident_home_lot` (`n/valley_weave.gd:237`) builds a lot with door and seat; its toast, notice and door greeting (:275, :290); `ValleyHomes.houses` holds `door`, `out`, `side`, `label` for each house (`valley_homes.gd:216`) and `door_open_for` (:317) knows a repossession.
- **Link, in N's `valley_weave.gd` (agree with N, who has no work open on it):** `_bought_home(slot)` = the owned house that is the hearth (`property_deeds` `hearth_home`), else the first of `homes_of(slot)`, and only while `door_open_for` is true. Read `houses` only; the property provider fills them. When the homestead is not finished, `house_ready`, `lot_id` ("house_cottage_e"), `house_label` (the house's name) and `resident_home_lot` answer from it. Same `places.homes` / `seats` / `seat_order` writes as :255-258.
- **Then:** `open_home` (`valley_homes_life.gd:184`) adds `ValleyWeave.door_greeting(lv, slot)` to its body. `moved_in_notice` says "south of Belorgard": a second wording for a house in town (`data/ai/valley_weave.json`). A repossessed house sends them to the Flagon by itself; say so once.
- **With it, small:** page P's Lease and Transfer go (`companions_property_screen.gd:981-998`), or act through `ValleyHomes` at the door. T and CT press every button: tell them.
- **Where:** the doors of Eastgate Cottage (`cottage_e`) and Orchard End (`cottage_back_se`). N's homestead wins when both are finished.
- **Proof** (`test_life_family_home`): buy Eastgate Cottage at its door as `test_life_property` PR5 does; court and wed as `test_n_family_e2e` COURT/WED does; at 22:00 the spouse's agent stands or sleeps at `house_cottage_e`; the door card greets by name; F5/F9 keeps it; leave three weeks of upkeep unpaid: back at the Flagon; pay: home again. `test_n_weave_e2e` stays green.
- **Planted fault:** `_bought_home` returns `{}`: the spouse's lot is `sunken_flagon_tavern`, red. Second: ignore `door_open_for`: they sleep behind a locked door, red.

## Plan 3: a loyal companion who falls leaves you their house

**Built (`claude/cloud-x-life-heir`, `test_life_inheritance`, rules H8-H11 in `test_m_valley_homes_rules`).** Differences from the plan below:
- A claimed house becomes the hearth only if it is the first; else the family stays where it lives until you sleep there.
- An heir's succession already claims an open will (`valley_causal_ripples.gd:1347`) without the door; `reckon` now starts the weeks for such a house.
- The board's line is `record_notable_death`'s own notice, reworded; no second one is written.

- **Exists:** a live death, `ValleyWarBand._member_fell` (`game/combat/warband/valley_war_band.gd:1027`) -> `resolve_companion_defeat` (:1044); each companion has a `person_id`; the whole will: `npc_owner_id`, `will_heir_slot`, `record_notable_death`, `claim_inheritance` with its tax, all saved in `PROG`; houses as data rows (`data/progression/valley_homes.json`).
- **Link:**
  1. A third row: `{"site": "cottage_back_ne", "label": "Alden's Cottage", "price": 260, "upkeep": 14, "holder": "comp_alden"}`. That cottage has no resident and no other reader (`valley_site_plan.gd:250`). `ensure_houses` (`valley_homes.gd:182`) writes the holder's `person_id` and name and `available_for_sale: false`. Old saves gain the row by themselves (:179).
  2. `ValleyHomes.on_companion_fallen(slot, cid, tick)`, called at `valley_war_band.gd:1044` when the result has `died`. Only if `final_approval` in `get_departed` is 70 or more: set `will_heir_slot` and `will_heir_relation` "companion", then `record_notable_death(person_id, tick)`. Below 70: no will. The house of a companion who fell unloved goes on sale at its price. `ensure_houses` asks `get_departed` too, for an old save in which the holder is already dead.
  3. The door (`valley_homes_life.gd:78`, :96) now reads "no owner" as "for sale". Three cases more: the holder lives ("Alden's house"), a will to you ("Alden left you this house"), a will to another slot (shut).
  4. The card takes it: fact "The town's tenth", `claim_inheritance(slot, bid, 0.10, false, tick)` between two `_reconcile` calls, then the same first week and `home_state` as `buy` (:359-368). Too poor: it says the sum, and it waits.
- **Told:** the mourning toast exists (`fallen_toast`). Add one line on the will and one on the board. The notice in `record_notable_death` (:603) goes out by itself.
- **Bound:** one house in the world, one death, a tenth in tax, upkeep as always. No luck involved.
- **Where:** the cottage at (33, -37), north-east back lane. It is a plain cottage until its door speaks.
- **Proof** (`test_life_inheritance`): earn Alden, make him loyal by the granary's card, walk with him to the crag and fight. The last blow is real code but aimed by the test (`receive_hit`, a heavy cut past 30 overkill, `combat_rules.gd:158`): **say so in the test**, companions seldom die by themselves. Then: walk to the door, take the house, sleep in it, F5/F9, a week's upkeep. A second run with Alden at 25: the door offers it for sale, not as yours.
- **Planted fault:** take the call out of `_member_fell`: the door still says "Alden's house", red. Second: drop the loyalty test: a companion at 25 leaves you a house, red.

**Order:** 1, 2, 3. Plan 3 stands on Plan 1's daily limit, or loyalty and a house cost two sacks of grain. Files shared with other lanes: `rig_actor.gd`, `dungeon_fight.gd` (PC combat, SK), `n/valley_weave.gd` (N), `ui/screens_m7/` (T, CT).
