# Cloud SK, part grit: brawling, athletics and smithing (reach)

Path for all three: Title -> New Journey (old_empire, seed 11 in the tests) -> the walked valley. Tests:
`game/tests/sk/test_sk_grit.gd` (GRIT0..11, from New Journey by player input) and
`game/tests/sk/test_sk_grit_keys.gd` (GRITK1..9, every key at its consumer, perk vs the other side). Hook:
`game/scenes/valley/sk/hooks/sk_hooks_grit.gd`. Data: `data/progression/skill_trees/{unarmed,athletics,smithing}.json`,
words in `data/themes/{fantasy,prehistoric}/progression/skill_trees/`.

Choosing: after a rest (E at the Sunken Flagon's door, or a bed) the bridge's card offers the lowest waiting tier;
GRIT4 rests at the Flagon's door and presses the card's buttons. In GRIT4 the levels are seeded
(`book.seed_slot`: unarmed 25, athletics 25, smithing 75) only to reach the tiers quickly; everything else is play.

## Unarmed (Brawling; prehistoric "Wrestling")

| What | State | Where |
| --- | --- | --- |
| Practice: blows with fists, knuckles or gauntlets | **Reached** (GRIT1): `weapon_hit:unarmed` through `WeaponSkills.use_recorded` (the bridge), so the anti-cheese rules hold (the post teaches little past low levels) | fists into a loadout slot (`LivingValley.action_equip_weapon_in_slot`, what the loadout screen calls), `weapon_slot_4`, attack at the yard's timber post |
| Fists in hand | **Partly reached**: the default loadout has no fists; a player needs the loadout screen (or a fists item) to put them in a slot. **Missing**: an "empty hands" key or a brawl in the Flagon that puts fists in hand by itself; no tavern-brawl source exists (`brawl` is only a crime word in ValleySurfaces) | |
| Tiers 1-4 side a | the four older WeaponSkills perks (`legacy` unarmed_25..100: dirty boxing, disarm, catch the blade, into the fire), gated by `WeaponSkills.perk_gate` | GRIT5 proves the gate stays shut for the unchosen side |
| Felt keys | `unarmed.poise_mult`, `stamina_mult`, `reach_add_m`, `pierce_add` (rules.json) folded into the body's felt numbers by `ValleySkillBookLife.weapon_felt` (FELT_CAPS) | GRIT5 live (poise x1.2 on the body with fists); GRITK8 all four |

## Athletics (prehistoric "Running")

| What | State | Where |
| --- | --- | --- |
| Walking, running, swimming | **Reached** (GRIT2): the hook polls `lv.player_actor` each tick (0.25 s): metres walked (`stride:walk`, 0.01 XP/m), at a held sprint faster than a walk (`stride:run`, 0.04), swimming (`stride:swim`, 0.08). Not in the saddle, sitting or down; a step over 20 m in one poll is a teleport (trip, load) and does not count. Capped a world day (3000 / 2000 / 800 m) | anywhere; swim: the river and the lake |
| Climbing | **Wired, not proven live**: `RigActor.air_steps` (mantles) + a quarter of `ground_steps` (steps up), 60 a day (`stride:climb`) | the town's stairs, ledges |
| Falling well | **Wired, not proven live**: `RigActor.landed` faster than 7 m/s (a 2.5 m drop; a jump lands at 3.6), XP x impact, 10 a day (`stride:fall`) | |
| Perks on the body | the hook puts `body_mods` on `RigActor.athletic_mods` every tick; RigActor reads `sprint_mult` (`_move`: SPRINT x), `wind_mult` (`tick`: Vitals regen x), `swim_mult` (`_move`: the steering want while swimming x), `land_mult` (`_move`: the landing absorb x) | GRIT6 live (sprint 5.0 -> 5.5 by the sprint key); GRITK1-4 |
| Breath | the hook keeps `SwimController` max breath x `athletics.breath_mult` (only written while a perk holds it, put back once) | GRITK5 |
| The walked roads | `ValleyRoadTravel.travel`: a road trip's minutes / `road_pace` (self alone on foot; band when the war band you lead has members; 1.0 mounted or by ferry) | GRITK6 (pure; a live trip was not run) |
| **Missing** | carry weight (no encumbrance acts in play: the K sheet shows weight only); sprinting costs no stamina in RigActor, so "sprint stamina" became stamina regen (`wind_mult`); fall damage does not exist (a perk softens the landing check instead) | |

## Smithing (prehistoric "Toolmaking")

| What | State | Where |
| --- | --- | --- |
| A shift at the smithy's forge | **Reached** (GRIT3): ValleySurfaces `day_labour` (workplace smithy) -> `smithing:shift`, 40 XP, two counted a day | E at the smithy (about 4.5 m from `world.smithy_pos`) |
| Making at the forge | **Reached** (GRIT3): StationCraft `station_craft` (a finished forge piece) -> `smithing:craft`, 20 x (1 + 2 x quality), eight a day | the forge card (E at the forge yard: `ValleyCraftStations`), Buy, Forge a knife |
| Mending | **Wired, not proven live**: ItemLedger `repair_item` (SIM) -> `smithing:repair`, six a day | the inventory's repair (where the UI sends it) |
| Perks | `smithing.hands_add` (StationCraft.hand_of -> `_make` and the hand loop: quality and worth), `thrift_add` (StationCraft.forge_need: timber less, never below one; the card's "Takes" line and shortfall follow it), `sale_mult` (StationCraft.quote, forge buyer), `sales_add` (StationCraft.sales_cap: `_cmd_sell` and the card), `shift_add` (ValleySkillsLife shift pay), `strikes_add` (StationCraft deep forge target strikes) | GRIT7 shift +3 copper live, GRIT8 quote x1.12 and the sale live, GRIT9 4 strikes live; GRITK7 hands, thrift, sales cap |
| **Missing** | leader's versions: no smith companion and no "your town's smithy" hook exist to read a party or town scope; every smithing key is `self` | |

### One owner of the smithing level (OWNERS.md: "smithing is counted twice")

Three numbers exist today: `StationCraft.skill_by_slot["forge"]` (30..80, the hand a piece is worked with),
ItemLedger knowledge `craft` (TradeSkills: shift pay bonus, the K sheet's smithing card) and the tree's `smithing`.
Done here (safe): the tree learns from every shift, piece and mend; the shift's toast names the tree's level (the
tree toasts its own rise; ValleySkillsLife no longer says "improves" a second time when the book is bound); the
tree's perks add to the hand at the forge (`hand_of`). Proposed next (for the lead, touches X's and W's files):
1. `StationCraft.skill_of(slot, "forge")` reads `30 + tree level / 6` (capped 80) when a book is bound, and
   `_finish_made` stops adding SKILL_PER_CRAFT; `skill_by_slot["forge"]` stays in the save only for old saves.
2. `TradeSkills.shift_bonus_cp` takes the tree's level; `practise_trade("craft")` stops at the seeding value (the
   seed already reads it).
3. The K sheet's smithing card (`CharacterInventoryModel`) shows the tree's level and limit.

## Keys and their consumers

| Key | Scope | Consumer (file: function) |
| --- | --- | --- |
| unarmed.poise_mult / stamina_mult / pierce_add / reach_add_m | self | game/scenes/valley/sk/valley_skill_book_life.gd: weapon_felt (-> RigActor.skill_mods) |
| athletics.sprint_mult | self | game/actors/player/rig_actor.gd: _move |
| athletics.wind_mult | self | game/actors/player/rig_actor.gd: tick |
| athletics.swim_mult | self | game/actors/player/rig_actor.gd: _move |
| athletics.land_mult | self | game/actors/player/rig_actor.gd: _move |
| athletics.breath_mult | self | game/scenes/valley/sk/hooks/sk_hooks_grit.gd: apply_body (SwimController max_breath) |
| athletics.road_mult | self, band | game/scenes/valley/valley_road_travel.gd: road_pace / travel |
| smithing.hands_add | self | game/crafting/station_craft.gd: hand_of (-> _make, _deep) |
| smithing.thrift_add | self | game/crafting/station_craft.gd: forge_need (-> _cmd_craft, _deep, the card) |
| smithing.sale_mult | self | game/crafting/station_craft.gd: quote |
| smithing.sales_add | self | game/crafting/station_craft.gd: sales_cap (-> _cmd_sell, the card) |
| smithing.shift_add | self | game/scenes/valley/valley_skills_life.gd: _on_command_applied |
| smithing.strikes_add | self | game/crafting/station_craft.gd: _deep |

## Files edited outside the part (small, function-scoped, commented `# cloud SK`)

- `game/actors/player/rig_actor.gd` (PC lane: actors): the `athletic_mods` var; `tick` (regen), `_move` (sprint,
  stroke, landing absorb).
- `game/crafting/station_craft.gd`: `sk_fx`, `hand_of`, `forge_need`, `sales_cap` (new helpers); `_cmd_craft`,
  `_make`, `_deep`, `_deep_forge`, `quote`, `_cmd_sell`.
- `game/scenes/valley/valley_craft_stations.gd`: `choices` (the needs line and the sale's day cap follow the perks).
- `game/scenes/valley/valley_road_travel.gd`: `travel` (the trip's minutes), `road_pace` (new).
- `game/scenes/valley/valley_skills_life.gd`: `_on_command_applied` (shift pay; the toast names the tree's level).

## For the PC to photograph (nothing here is GPU-verified)

1. Brawling: New Journey (old_empire, seed 11), put fists in slot 4 from the loadout screen, press 4, punch the
   yard's timber post: "Your brawling improves" toast; the choice card after a rest shows "Dirty Boxing" / "Heavy
   Hands".
2. Athletics: hold sprint on the green (about the timber post, toward the east) by day: the body's top speed (5.0
   m/s, 5.5 with Long Legs). A swim in the river: Strong Stroke visibly faster against the bank.
3. Smithing: the forge yard (`world.smithy_pos` + (1.2, 0, -2.4)), forge card: "Forge a knife: takes 1 iron, 1
   timber"; with Charcoal Thrift the arming blade's line says 1 timber; with Smith's Word the sale line shows the
   higher price; with Fewer Heats the hand loop's "strikes 0/4".
4. The shift's toast at the smithy: "Smithing N. The smith adds ..." with N the tree's level.
