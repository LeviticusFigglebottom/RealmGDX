# Magic, part weather: rain, iron and leather

Spec rows G008 (rain makes Storm worse), G110 (Tide, then Storm), G102 (armour means something to magic; its iron rule is
`claude/cloud-sk-magic-iron`'s).

| What a player finds | Where | Input |
| --- | --- | --- |
| in rain or a storm, under the open sky: Flame hurts less and takes no hold, Frost freezes fast, Storm hurts a third more and leaps 8 m instead of 4 | anywhere outdoors | the staff's own spells and written ones, G |
| the same is true of him: a foe's Storm hurts more on a soaked hero, a foe's Flame does not burn on | the hedge-caster on the road, the lich | - |
| a roof keeps the rain off; under ground there is none | a porch, a gate, a house | step under it |
| Storm runs through mail and plate; a burn holds longer in them (7 s for 5) | outlaws in mail, the yard's posts | G |
| soaked leather stays wet longer (18 s for 12) and drags at the legs | wolves have none, outlaws do | Tide |
| the table's words for each school say so | the writing table | E |

Rules: `data/magic/walked.json` `bodies.rain`, `bodies.soft`, `bodies.statuses`, `foes.conduct`. One place asks: `SpellField.is_wet` /
`rained_on` / `conducts`. A drizzle (under 2500 of 10000) is nothing; the game's rain is about 6000, its storm 9400.

**A fault cured on the way.** Flame, Tide and Storm off the staff left nothing (no burn, no soaking, no leap) on a body whose
collider bears no `combat_target_id`, the yard's posts among them. `SpellField._struck` now takes the nearest body, as the damage does.
The ledger's spells page is back in play (`data/ui/out_of_play.json`): what stands in the book is cast in the world.

## Proof
- `test_sk_magic_bodies_keys` 21/21: BK19 rain, roof, drizzle, fine; BK20 iron and leather; BK21 the hero.
- `test_sk_magic_rain` 5/5, live from New Journey by keys: Storm at the timber post 21 dry, 29 in rain; the mail post keeps 1.38 of
  Storm's hurt and 0.82 of Flame's; Flame burns on when dry, never in rain. Seeded: the weather, Will, the hour.
- `test_soak_shock` (the matter simulation) is in the CI list now.
- Planted: see each test's header.

Not proved: nothing is GPU-verified. A known bolt underground takes no extra hurt from a body soaked by Tide (written ones do).

## Photo list (PC)
1. The yard, 10:00, `rain`: Storm Bolt at the timber post, the leap to the mail post, third person.
2. The same with Flame: the bolt lands and no fire stays; then in fine weather, where it does.
3. A bandit of the crag in rain, struck by a Frost Fan: frozen, "Frozen fast" on his bar.
