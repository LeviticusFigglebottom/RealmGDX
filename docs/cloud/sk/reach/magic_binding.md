# Magic, part binding: a written spell in the blade (spec rows P27 and A113)

A spell the player has written is bound to the weapon in his hand at the writing table, paid in Will and in things of the
valley, and used in a fight. Branch `claude/cloud-sk-magic-enchant`. Code: `game/magic/spell_binding.gd` (the rules),
`game/scenes/valley/sk/spell_binding_card.gd` (the table's rows), `SpellField.blow` (what a blow lays), `SpellCraft.bound`
(whose seal it is). Numbers: `data/magic/walked.json` blocks `binding` and `bodies.blow`. Words: `binding` in both themes'
`magic/walked.json`.

## Path from the title

| Step | Where | Input |
| --- | --- | --- |
| practice | Elements or Mysteries at 15; until then the table does not speak of blades | cast, or learn |
| an iron | the smithy | E, "buy" |
| four herbs | the wise-woman's bench (or picked) | E, "buy" |
| a Touch written | the writing table by her bench | E, "Write a new spell" |
| bind it | the same table, the weapon in hand | quick key, E, "Bind a spell to your ...", then the Touch |
| use it | any foe: strike him | attack key. The HUD's weapon name counts the blows left |
| fill it again | the table, two herbs and an hour | E, "Fill the ... again" |
| let it go | the table; the blade may be sold or lost | E, "Let go of the ..." |

## The rules

- Price: 1 iron, 4 herbs, 2 hours, and 16 Will kept back from the pool for as long as a blow is left. Twelve blows.
  Two bindings a hand, one a weapon. Straw men, shields and misses spend nothing.
- A blow lays what the school's Touch lays, and a fifth of its hurt: Flame burns, Frost slows, Tide soaks, Stone throws
  off balance, Rot eats armour, Sanctity is for the dead only. It shoves nobody. Storm cannot be bound.
- Rot bites the hand with each blow that eats armour: 3 health, half of what the Touch takes (three blows a foe at most).
- The blade answers only the hand that holds its seal. Sold, it is plain steel to the buyer, and the seller still pays Will for it.
- The town: a feared or banned school on a drawn blade, inside the town and seen, is judged as a cast of it, once a day. The
  table says so before he binds it. Put away, nobody minds.
- Bows, thrown weapons, staffs, bare hands and lent weapons take none.
- Saved: the blade's half with the item (`LDGR`), the binder's half with `spell_craft` (`PLYR`). An older save has none.

