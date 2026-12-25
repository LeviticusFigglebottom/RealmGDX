# Magic, part knobs: New Journey's rules of magic in the walked valley (spec G125)

Path: Title -> New Journey -> the wizard's rules (the magic group) -> Belorgard. Before this part five of these rows
changed nothing a player of the walked valley could meet; the law, the foes that cast, backlash, prices in Will and its
return were read already.

| Row | What it does now | Where it is read |
| --- | --- | --- |
| `magic.prevalence` | *none* (and `systems.magic` off): there is no magic at all. Nobody teaches, no shrine, no table, no tome, and no spell answers, written ones neither (one rule with T's `magic_silent`). *rare*: lessons cost half as much again. *everywhere*: 0.7 of the price | `SpellCraft.silent`, `lore_of`, `price_mult`; `ValleySpellCaster.magic_silent` |
| `magic.lore_density` | 0: no teacher, no shrine, no tome on a board, in a chest or a grave. Below 1 tomes are rarer and lessons dearer (to x2), above 1 more tomes on the boards and cheaper lessons (to x0.6) | the same; `ItemSources.shop_plan`, `make_all`, `real_thing` |
| `magic.learning_speed` | practice in Elements and Mysteries times this (the other eighteen skills as ever), lessons, vigils and tomes that much shorter | `SkillBook.skill_mult`, `SpellCraft.minutes_of` |
| `magic.schools` | a school left out is neither taught nor read out of a tome | `SpellCraft.school_on` |
| `magic.spellmaking` = tutor only | the table's writing row is shut and says whom to ask; the teacher's card has it | `ValleyMagicLife.open_place`, `_open_tutor` |

Dark Age and Frontier Colonies begin with magic rare: their lessons are dearer from the start.

Numbers: `data/magic/walked.json` `journey`.

## Proof

`test_sk_magic_knobs.gd` (the rules, by a journey's own road, no valley) and `test_sk_magic_knobs_live.gd` (the cards, by keys). 6 of 6 without the valley, and each of the five rules taken out (`SK_KNOB_FAULT=<row>`) fails its own check and no other; the live one 4 of 4 (planted `SK_KNOB_FAULT=1`: KL1, KL2 and KL3 fail)

## Not proved

- The rows were not pressed in the New Journey screen here: that a row's value arrives in `config_overrides` is
  `tests/config_live`'s to prove, and it does so for other rows of the same group.
- `magic.mind_spells`, `magic.profane`, `magic.wild_surges`, `magic.ley_density`: not looked at.
