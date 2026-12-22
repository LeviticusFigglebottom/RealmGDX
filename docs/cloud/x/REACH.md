# B2 reach audit: what a player can actually meet (cloud X, 2026-12-21)

How this was checked: the code was read statically on `origin/claude/trial-stage3` (`c416fbbc`), following real input
from the title screen. Each part's own end-to-end test proves its row once that part is done.

## The path in

- **New Journey:** `MainMenu.launch_new_world()` (`game/scenes/menu/main_menu.gd:964`) builds a config with
  `scene: valley` and emits `start_world`. `launcher.gd` maps that to `scenes/valley/living_valley.tscn`
  (`_on_menu_start_world` :667, then `start_world_from_config` :1135).
- **The walked world:** `LivingValley` (`living_valley.gd`), with its state in `ValleySession`. The session holds
  `progression = ProgressionWorld` (skills, factions, companions, deeds), `hub_cc = CcSession` (law), and the
  `ValleyRankVerbs`, `ValleyManor` and `WarBandSave` subsystems.
- **Input:** `interact` (E / pad X) calls `action_context_interact()`. Candidates come from `interact_candidates()`,
  prompts from `interact_prompt()`, uses from `use_interact_target()` (`living_valley.gd:2605-2830`); the pick rule is
  `InteractPick`. World cards are `REHOSTS` rows in `ValleyEconomyBinding` anchored on grounded props.
- **Panels:** K Character, P Companions/Property, O Council, U Crime, `\` Realm Ledger (`player_screens_host.gd`).
  These are menus, not places.

## Per system

Key: **W** = reached in the world by walking up and pressing a prompt; **P** = a panel button only; **H** = headless
or test only; **-** = missing.

### 1. Skills and perks

| What | Reach | Where |
| --- | --- | --- |
| XP for the six weapon families from real hits | W | `valley_economy_binding._on_combat_hit` -> `WeaponSkills.record_combat_use` |
| Perks change combat (stamina, poise, armour pierce, reach, draw speed) | H | `get_combat_modifiers` has no caller outside `progression/` |
| Perk verbs | H | `invoke_perk_verb` is never called in play |
| Telling the player "your blade skill rose", "perk unlocked" | - | no toast or bark |
| Trade skills (smithing, cooking) rising by use | P | shown on the Character page from ItemLedger; crafting is the C panel and the smithy fallback |
| Character sheet | P | K, and the Ledger "character" page |

### 2. Factions

| What | Reach | Where |
| --- | --- | --- |
| Reputation from deeds | W | caravans, rank-verb civic deeds, causal ripples |
| Joining a faction | P | `join_faction` = `promote_rank`, a button on K; there is no person or place to join at |
| Promotion | P | K button, with no one to grant it |
| Rank verbs | W (some) | road-watch checkpoint and drill ring cards (`ValleyRankVerbs`) |
| Council votes cast | P | O screen |
| Motions proposed and resolved, with a visible outcome in town | H | `propose_motion` is a router op only; `resolve_council_vote` is called only by tests |
| Reputation opening and closing doors | - | standing gates only property purchase and rank verbs |

### 3. Companions

| What | Reach | Where |
| --- | --- | --- |
| Recruiting | P | Ledger "companions" page only; no person in the world asks or can be asked |
| Following and fighting | W | `ValleyWarBand` bodies; orders by `warband_*` actions; muster at the yard rail |
| Camping and banter | H | `trigger_camp_banter` has no caller; the war-council table uses `CompanionRetinueSim` instead |
| Opinions of your deeds | W (silent) | `perform_deed` applies approval, but nothing tells the player |
| Gear | - | not modelled in `CompanionParty` |
| Leaving | W (silent) | a walk-out at `broken` happens in the model; the body's departure and its words are unproven |
| Dying | W | a war-band death dismisses with `fell_in_battle` |

### 4. Property

| What | Reach | Where |
| --- | --- | --- |
| Buying an estate | W | assize waystone -> manor card -> `PropertyDeeds.purchase_property` |
| Buying a house in the walked town | P | P screen; no door, notice or seller in town |
| Inheriting | W (auto) | ripples claim it; `record_notable_death` has no live caller |
| Stash | P | Ledger "civic" page; no chest in the world |
| Resting at home | - | only the tavern or an inn bed |
| Decoration | P | Ledger "homestead" furnish; nothing placed in the world |
| Upkeep, tenants, business | W (clock) / P | the manor's weekly rent runs on the clock; the business is a Ledger page |

### 5. Law

| What | Reach | Where |
| --- | --- | --- |
| Crimes (theft at a stall, burning the granary, raiding a caravan) | W | deed cards |
| Witnesses | W | `CrimeWitness` sight line |
| Guards and arrest | W | watch pursuit; arrest card at 3 m (pay the fine, go to jail, resist) |
| Trials and pleas | P | U screen, Ledger "law" page |
| Fines | W / P | arrest card, U screen |
| Prison | - | "jailed" is a dialogue outcome with no cell, no time served |
| Disguise | P (no effect) | `DisguiseSim` equip on the Ledger; `CrimeWitness` never reads it |
| Fences | H | `fence_*` router ops only |
| Crime syndicates | H | `UnderworldHeistSim`, dev console only |

## Gaps the B2 parts close (in the brief's order)

1. **Skills:** perks change combat numbers in play; the world tells you when a skill rises or a perk opens; a trainer
   in town.
2. **Factions:** a person in town who lets you join and promotes you; council motions resolved on the clock with a
   town-crier outcome; a door that opens or closes by standing.
3. **Companions:** recruiting by talking to a person in the walked town; camp at a fire; spoken approval; gear;
   leaving with words.
4. **Property:** a house for sale in the walked town with a door; a chest; sleep at home; upkeep.
5. **Law:** disguise read by witnesses; a fence in town; a cell and time served; trial at the court.

Each part adds an end-to-end test from New Journey that uses player commands only (walk, face, `interact`, card
buttons). The PC photographs the places listed in `STATUS_X.md`.

## After B2 (cloud X, `claude/cloud-x-all`, 2026-12-22)

Each row below is proven by an end-to-end test that starts from New Journey and uses player commands (walk, face,
interact, card buttons, quick save/load, resting); every part has a planted fault its test catches. Part docs:
`docs/cloud/x/{skills,factions,companions,property,law}.md`.

| System | Was | Now (in the walked valley) | Test |
| --- | --- | --- | --- |
| Perks felt in combat | H | W: stamina, poise break, armour pierce, reach, bow draw on the player's own body, capped (`WeaponSkills.felt_combat_mods`) | `test_life_skills` 12/12 |
| Skill rises told | - | W: rate-limited toasts for levels and perks | same |
| Trades | P | W: forge shifts raise smithing and pay a skill bonus (0-12) | same |
| Trainer | - | W: the drill-master at the drill ring, paid lessons, 2 a day, none past level 30 | same |
| Joining, promotion | P | W: the realm's hall (`cottage_ne`), oath and dues, refusals with reasons | `test_life_factions` 15/15 |
| Council | H | W: Elders propose, members lobby and vote; the council sits every 7th day; crier + notice board; tariff cuts stall prices, watch funding raises shift pay, both fade over 28 days | same |
| Reputation doors | - | W: the members' rooms refuse by rank, standing, infamy | same |
| Recruiting | P | W: six companions wait in town with terms (price, clean hands, standing); cap 4 | `test_life_companions` 11/11 |
| Opinions | W (silent) | W: spoken by name after deeds; strained warns, broken walks out, loyal names the perk | same |
| Camp | H | W: make camp at night with followers; banter; bounded approval nudge | same |
| Gear | - | W: lend a weapon; the body fights with it (damage 0.75-1.4x) | same |
| Leaving, dying | W (silent) | W: parting with words; a fallen companion is dead (or wounded with the death knob off) and mourned | same (death path wired, not staged) |
| A house in town | P | W: Eastgate Cottage and Orchard End for sale at their doors; door opens to its owner | `test_life_property` 15/15 |
| Home | - | W: sleep at home, a chest, furnishing sets placed by the door, a lodger's rent | same |
| Upkeep | W (clock) | W: weekly upkeep, arrears warned, repossession after 3 weeks, recovered by paying | same + `test_m_valley_homes_rules` 7/7 |
| Inheritance | W (auto) | unchanged: `record_notable_death` still has no live caller (follow-up) | - |
| Prison | - | W: going quietly is a lock-up with a sentence (4-48 h), held goods returned | `test_life_law` 22/22 |
| Trial | P | W: the assize by the waystone: plead, witnesses counted, fine or sentence | same |
| Disguise | P (no effect) | W: bought from the fence; a crime with nobody within 2.5 m is not identified; the watch leaves a disguised wanted player be | same |
| Fence, syndicate | H | W: the hooded fence behind the Flagon at night buys stolen goods, sells the disguise, offers a parcel job; heat rises and falls back | same |
