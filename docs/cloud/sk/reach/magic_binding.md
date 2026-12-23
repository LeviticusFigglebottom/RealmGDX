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

## Proof

`godot --headless --path game --script res://tests/sk/<name>.gd`, on Linux, 2026-12-23:

| Suite | What it shows | Result |
| --- | --- | --- |
| `test_sk_magic_binding` | from New Journey by keys and card buttons: buy, write, bind, straw spends nothing, a toll-taker burns, F5/F9 keeps it, the last blow, filled again, Rot cried in the street, the fine, let go | 10/10, three runs in a row |
| `test_sk_magic_binding_rules` | refusals, prices, each school, whose blade it is, two a hand, the save's own JSON, the law's verdicts | 11/11 |
| `test_sk_magic_binding_balance` | four weapons, bare and with each school, 20 fights each | 4/4 |
| `test_sk_magic_words` | the second theme has every word of the first | 3/3 |

Seeded in the live suite, not played: Elements and Mysteries set to 16 and the purse to 400 (hours of casting and work), the
toll-takers put ahead on the road with 400 health, the hero kept from falling, two blows left before the last one, and Rot given to
him (its lesson is `test_sk_magic_places`). The goods for the second binding are put in his pack.

What it is worth (seconds and health left, against the same fights with bare steel; one seed, so a few points are noise):

| Bound | Won | Seconds a fight | Health left | Quicker | Healthier |
| --- | --- | --- | --- | --- | --- |
| bare | 19/20 | 18 | 64 | x1.00 | x1.00 |
| Flame | 20/20 | 16 | 72 | x1.16 | x1.13 |
| Frost | 18/20 | 17 | 56 | x1.06 | x0.89 |
| Tide | 19/20 | 18 | 60 | x1.01 | x0.94 |
| Stone | 20/20 | 18 | 69 | x0.98 | x1.08 |
| Rot | 19/20 | 18 | 53 | x0.99 | x0.83 |
| Sanctity | 20/20 | 16 | 72 | x1.14 | x1.13 |

The band: no school better than bare by more than x1.22 (the two measures together). Twelve blows last about two fights.

Faults found on the way: a Rot blade took a Touch's whole bite for a fifth of its hurt. Over 30 fights with sword and mace he kept
half the health of bare steel (x0.53) and lost two; at half the bite x0.77 and none lost, and x1.11 quicker. The rules suite never
had the axe and the spear in his hand (SB8). The live suite read the HUD a frame early, met the watch's arrest card
at the writing table, and sent clicks shorter than a physics step, which the game never read (two runs in nine failed on it).

Planted faults, each tried and undone (`SK_MAGIC_FAULT`, `SK_BIND_FAULT`; no file changes), with what turned red:

| Fault | Red |
| --- | --- |
| `binding.hold_will` | SB2 SB6 SB7; BL2 BL6 BL9 |
| `binding.charges=1` | SB4 SB5 SB6 SB7 SB9; BL2 to BL7 |
| `binding.max_held=9` | SB8 SB9 |
| `binding.level=0` | SB1; BL0 |
| `binding.schools=["heat"]` | SB0 SB4 |
| `binding.renew.cost` | SB7; BL7 |
| `binding.look_s=9999` | BL8 |
| `bodies.blow.raw` | SB3 |
| `bodies.blow.bite`, `bodies.schools.rot.bite_hp` | SB4 |
| `bodies.schools.sanctity.dead_from=0` | SB5 |
| `bodies.schools.heat` | BL4 BL6 |
| `law.feared_schools` | SB10 |
| `SK_BIND_FAULT=seal`, `=save` | SB6, SB9 |
| `bodies.blow.raw` at 40, inside the suite | XB3 (x1.59) |
| a word or a `{place}` lost, inside the suite | MG3 |

BL1 (the two shops), XB0 and XB2 have no planted fault of their own.

## Not proved

- No picture and no sound was judged: all of it ran headless. The hero's blade does not look any different: no glow, no drip.
- Frost, Tide and Rot are worth something in one hand or another (XB0 asks no more), but over all four weapons they
  leave him less health than bare steel. Tide is meant to ready a body for Storm, which no fighter on the bench casts.
- The way to level 15 was not walked, nor was Sanctity bound at the table by keys (the rules suite binds it).
- Selling a bound blade was proved on the ledger, not over a shop's counter. A second player's blade was not tried live.
- A blade struck from the saddle or in the dungeon goes through the same `land_swing`; only the bench's dead were struck.

## Photo list (PC)

1. The writing table (-19, 15) by day, sword in hand, level 15: the card with "Bind a spell to your ...": do the price line and the reason fit on one card?
2. The page of Touches with Rot on it: the long warning's line breaks.
3. The HUD's weapon name after binding, "Steel arming sword, Flame bound (12)": does it fit beside the quick bar at 1280 x 720 and at the largest text size?
4. A toll-taker on the road at dusk, struck with the Flame blade, third and first person: the flame at the wound against the steel's own sparks.
5. A barrow skeleton struck with a hallowed blade: the recoil, and that it stays down.
6. The green, Rot blade drawn: the townsfolk's cry over the speaker's head.
7. The inventory card of a bound blade and of a spent one.
