# Magic, part pouch: reagents (spec G117, "optional reagents that multiply effect")

Path: Title -> New Journey -> The Open World -> any discipline with a staff -> the writing table by the wise-woman's bench.

| Step | Where | Input |
| --- | --- | --- |
| a written spell first | the table | "Write a new spell"; only then is there a word about powders |
| fill the pouch | the same card, "Fill the reagent pouch" | E, the row, then the school's row |
| what goes in | one measure from the pack: pine for Flame, a stone for Frost and Stone, iron for Storm, herbs for Tide, mushrooms for Rot, cloth for Sanctity | stalls, the smithy, the woods |
| what it does | the next six written spells of that school hit 1.35 times as hard and what they leave lasts half as long again, for the same Will | cast as ever |
| when it is out | he is told once; the spells go on as plain ones | - |

Practice 8 in the school's skill; twelve casts a school at most. The known Flame, Tide and Storm take nothing. It never widens a spell (docs/MAGIC.md:
"reagents multiply intensity, never cells"). Kept per player by a save (`spell_craft` `pouch`; an older save has none). Numbers: `data/magic/walked.json`
`pouch`; words in both themes.

## Proof

`test_sk_magic_pouch.gd` 6 of 6, from New Journey by keys: fed 28.2, plain 20.9 at the same post, 10 Will each. Planted: `pouch.strength=1.0` fails PO2 (and PO5), `pouch.casts=0` and `pouch.level=99` fail PO1 and what follows.

## Not proved

- Balance: the bench of `test_sk_balance` fights without a pouch. A purse that buys iron for every Storm pays about 5 coppers a cast.
- Only Frost was cast fed; the others go the same way (one function, `SpellCraft.fed`).
- Spells bound to a blade (part enchant) take nothing from it.

## Photo list (PC)

1. The table's card with the pouch row, and the pouch's card with five schools known, at 100 % and the largest text.
2. A fed and a plain Frost Dart side by side: nothing drawn tells them apart yet. A brighter core would.
