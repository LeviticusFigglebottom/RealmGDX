# Cloud SK, part lore: medicine, stewardship, elements, mysteries

Lore over four skills (fantasy: Lore; prehistoric: the theme's name). Data: `data/progression/skill_trees/<skill>.json`;
words: `data/themes/{fantasy,prehistoric}/progression/skill_trees/<skill>.json`. Learning by doing:
`game/scenes/valley/sk/hooks/sk_hooks_lore.gd`. Consumers find the book through `LoreSk.book(session)`
(`game/scenes/valley/sk/lore_sk.gd`), which never makes a book (SkillBook.of would register one in any GameSession);
with no book every key reads as its identity, so every default path is unchanged.

Tests: `game/tests/sk/test_sk_lore.gd` (live; audit 1 rule 1: New Journey by its buttons, "The Open World", the
creator's "hybrid" discipline card; every key through `Input.parse_input_event`; card buttons by their pressed;
LORE0-LORE12) and
`game/tests/sk/test_sk_lore_keys.gd` (every key at its consumer function with and without the perk; LORE20-LORE35).

## Path from the title

Title -> New Journey (the wizard's defaults) -> the walked valley, Belorgard. Everything below is reached on foot.

| Skill | Practised where (real input) | Source ids |
| --- | --- | --- |
| medicine | the wise-woman's bench by the north-west cottage (grounded prop `wise_bench`, about x -22, z 15): walk up, E, card: "Buy a bunch of herbs" (3 a day), "Brew a healing draught" (simple), or the deep still loop | `medicine_brew` (xp 24 x (1 + quality)) |
| medicine | Matron Edyth at her door (cottage_nw) when the journey's `player.needs` is `full`: a remedy that cured something | `medicine_remedy` |
| medicine | foraging herbs (`gather_forage`, the camp gather panel; a panel, not a walked verb) | `medicine_forage` (8 a game day) |
| stewardship | a cottage's door (Eastgate Cottage, `cottage_e`, about x 32.8, z -11.8): E, card: buy (200 coppers; a forge shift pays once a day, so the live test tops the purse up once), furnish, let the room, pay arrears; the week reckoned on the living clock | `steward_buy`, `steward_furnish`, `steward_let`, `steward_week`, `steward_arrears` |
| stewardship | the war council table (activity station), "decree_<id>" | `steward_decree` (3 a game day). Only for a player who holds an office; not reachable from a fresh New Journey |
| elements | the staff by its quick-bar cell (cell 2 for the creator's "hybrid" discipline; the default "blade" start carries none), Flame (a hybrid starts with it on cell 5) or Storm (spell_radial, the spell key, readies the next spell the staff answers to; or the inventory puts it on cell 7), the cast key (G): any spell of heat, cold, charge, air | `elements_cast` (4), `elements_cast_matter` (10, it landed on a matter site); 60 casts a game day |
| mysteries | the staff, Tide (spell_radial, or on cell 6 from the inventory), the cast key: any spell of water, earth, rot, sanctity, mind | `mysteries_cast`, `mysteries_cast_matter`; 60 a game day |

Choosing: any rest the player takes (the Flagon's room, a home's bed, a camp) raises the surfaces' rest count; the
bridge then opens the "Thinking Over the Days" card with the lowest waiting tier at the next quiet moment (no other
card open: the test leaves the home card first). Another skill's tier may come first (a hybrid's smithing): the test
clicks that one's side a and goes on to the lore tiers.

## Magic: how the tree relates to the per-substance skill

`data/magic/progression.json` describes a per-substance skill 0..100 (the "Person Skills side table") whose ranks gate
forms and cells per cast. In the walked valley that table is not advanced: a valley cast goes through
`ValleySpellCaster.cast` (MagicSystem) or `cast_composed` (`M9SpellComposer.compose_spell`, rank from the recipe,
default 3); only `M9SpellComposer.cast_spell` (the M9 arena, bosses) advances `skills[substance]`. So the tree does
not replace or mirror it: elements and mysteries are the walked valley's practice by school group (the skill files
list their `schools`; `ValleySpellCaster.sk_skill_of` reads them), and their perks act on the caster's own rules:
Will price, the Will-debt floor that refuses a cast, the overspend backlash is rolled on, Will's comeback, the pool's
size, a bolt's damage. Wards are not given a perk: `evaluate_ward` is called by nothing in play yet. Ranks, forms
and cells per cast are left to the M9 table (no perk touches them), so the existing magic tests keep their numbers (no book in a rig: every key is identity).

## Keys and consumers

| Key | Scope | Consumer (file: function) | Proven |
| --- | --- | --- | --- |
| medicine.brew_potency_mult | self | game/crafting/station_craft.gd: `_make` (the bench brew's potency, so its quality and worth) via `tree_potency_mult` | live LORE7, keys LORE20 |
| medicine.catch_mult | self | game/scenes/valley/n/valley_needs.gd: `drain_to_now` via `catch_prob_for` | keys LORE21 |
| medicine.night_cure | self | valley_needs.gd: `after_sleep` via `night_cure_for` | keys LORE22 |
| medicine.sick_slow_mult | self | valley_needs.gd: `_apply_effects` via `pace_for` | keys LORE23 |
| medicine.remedy_price_mult | self | valley_needs.gd: `remedy_price` (card and `buy_remedy`) via `price_for` | keys LORE24 |
| medicine.getup_s_mult, medicine.getup_hp_add | band | game/combat/warband/valley_war_band.gd: `_tick_member` via `getup_for` | keys LORE25 |
| stewardship.rent_add | town | game/scenes/valley/valley_homes.gd: `rent_of` via `rent_for` | live LORE8, keys LORE26 |
| stewardship.max_sets_add | town | valley_homes.gd: `furnish`, `rent_for` via `max_sets_for`; the home card (valley_homes_life.gd `open_home`) | keys LORE26 |
| stewardship.upkeep_mult | town | valley_homes.gd: `upkeep_of`, `_week` (the charge) via `upkeep_mult_for` | keys LORE27 |
| stewardship.grace_weeks_add | town | valley_homes.gd: `_week` (repossession limit) via `grace_weeks_for` | keys LORE28 |
| stewardship.furnish_price_mult | self | valley_homes.gd: `furnish` via `furnish_price_for`; the home card | live LORE8 (fault), keys LORE29 |
| elements.will_cost_mult, mysteries.will_cost_mult | self | game/scenes/valley/valley_spell_caster.gd: `charge_will`, `_charge_will_cost`, `will_short` via `sk_school_fx` | live LORE9, keys LORE30 |
| elements.overcast_add | self | valley_spell_caster.gd: the same three, via `sk_debt_floor` | keys LORE31 |
| elements.backlash_mult | self | valley_spell_caster.gd: `cast`, `cast_composed` (the overspend passed as `will_over`) | keys LORE32 |
| elements.bolt_damage_mult | self | game/scenes/valley/living_valley.gd: `action_cast_spell_bolt` | keys LORE32 |
| mysteries.will_regen_mult, mysteries.regen_wait_mult | self | valley_spell_caster.gd: `_regen_will` via `sk_regen` | live LORE10 (rate), keys LORE33 |
| mysteries.will_pool_mult | self | valley_spell_caster.gd: `will_of` (the pool every charge, refusal and comeback reads) via `sk_pool_max` | keys LORE34 |

## What is reachable, what is a panel, what is missing

- Reachable by real input from New Journey: the bench (medicine's main practice and its live key), the staff and the
  three spells (elements and mysteries, Will price and comeback live; the default "blade" start carries no staff, so
  the player picks the creator's "hybrid" or "staff" discipline on New Journey's creator step), a house (stewardship, the rent live), the rest
  that opens the choice card, quick save and load.
- Knob-gated: the healer, the fever and the needs' slowdown exist only with `player.needs = full` (default
  `wet_cold`): the remedy source and four medicine keys are proven at their consumer functions, not live.
- A panel: foraging (`gather_forage`) is the camp gather panel's command; there is no walked forage verb in Belorgard.
- Slow to reach: a larger Will pool is felt only after many casts (proven at `will_of`); composed spells
  (`LivingValley.action_cast_composed`) have no key binding yet, so their casts teach and are priced by the same rules
  but are not reached by a key; a repossession (weeks unpaid), a downed band member (a fight with a hired band). Proven at the
  consumer function.
- Missing: there is no bandage or injury verb in the valley and the player's own health does not mend over time (only
  a won spar restores it), so medicine has no "heal yourself after a fight" perk; there is no steward companion
  and no town mood or tax a newcomer can hold, so stewardship's town scope means a house you own. Decrees need an
  office: the source is wired but not reachable from a fresh start. Spell ranks, forms and cells per cast stay the
  M9 table's (see above).

## Closed by this part

The four skill files and their words; the hook module (bench brews, remedies, forage, houses, decrees, every cast by
school group, each bounded); 20 keys read where they act, each identity without a book or a perk.

## Edits outside the SK area (each small, function-scoped, commented `# cloud SK`)

- game/scenes/valley/valley_spell_caster.gd: helpers `sk_book`, `sk_skill_of`, `sk_school_fx`, `sk_debt_floor`,
  `sk_regen`, `sk_pool_max`; reads in `will_of`, `cast`, `cast_composed`, `_charge_will_cost` (optional
  `substance` argument), `will_short`, `charge_will`, `_regen_will`. Logic only, no visuals.
- game/scenes/valley/living_valley.gd: `action_cast_spell_bolt` (the bolt's damage).
- game/crafting/station_craft.gd: `tree_potency_mult`, two lines in `_make` (the bench brew's potency).
- game/scenes/valley/n/valley_needs.gd: `catch_prob_for`, `pace_for`, `price_for`, `night_cure_for`; reads in
  `drain_to_now`, `_apply_effects`, `remedy_price` (optional `slot`), `after_sleep`, `card_choices`, `buy_remedy`.
- game/combat/warband/valley_war_band.gd: `getup_for`; the get-up in `_tick_member`.
- game/scenes/valley/valley_homes.gd: `upkeep_mult_for`, `max_sets_for`, `furnish_price_for`, `grace_weeks_for`,
  `rent_for`; reads in `upkeep_of`, `rent_of`, `furnish`, `_week`.
- game/scenes/valley/valley_homes_life.gd: `open_home` shows the sets and price the steward pays.
- No PC-lane file (game/rig, game/ui, menus, settlement, region, dungeon, spell visuals) was edited.

## PC photo list (nothing here is GPU-verified)

1. The wise-woman's bench (x -22, z 15), mid-morning of day 1: walk up, E; the crafting card with "Buy a bunch of
   herbs" and "Brew a healing draught" (with Steady Hand at the Still the same draught's quality reads higher); after a brew, the toast "Your healing craft improves: level 1." (skill toast).
2. The training yard by the timber post (a "hybrid" start), staff in hand (quick key 2), Flame (quick key 5), look down, G: the touch kindles the ground; the
   toast "Your elemental casting improves" a few casts later.
3. Eastgate Cottage's door (x 32.8, z -11.8), evening: the home card after buying, furnishing and letting; rest; the
   "Thinking Over the Days" card offering "Steady Hand at the Still" / "Keep Your Distance" (or another lore tier).
4. The home card after choosing Good Landlord: the lodger line reads 20 coppers a week (16 without).
