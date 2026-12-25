# Cloud SK: where the player meets the skill trees (reach audit)

Path: Title -> New Journey (the creator, a ready-made character or a take-over) -> the walked valley. Each row says
what a player reaches by real input, what is only a panel (a model the PC still has to draw), and what is missing.
Per attribute, the skills' own paths are in `docs/cloud/sk/reach/<attribute>.md`.

## The twenty skills (one doc per attribute)

| Attribute | Skills | Doc | Learned live from New Journey (proven) | Perks proven live / at the consumer only |
| --- | --- | --- | --- | --- |
| Might | blade, heavy, polearm | `reach/might.md` | post hits, the armory rack's weapons, the drill-master's lesson (spars and parries wired, not driven) | damage, stagger, kill stamina, shove live; parry window, war band drill, guard break at the consumer |
| Finesse | short, ranged, riding | `reach/finesse.md` | dagger and bow at the post, riding Bramble on the road | arrow speed, felt numbers, horse speed live; backstab, finishing blow, saddle fighting, band pace at the consumer |
| Grit | unarmed, athletics, smithing | `reach/grit.md` | walking and running, forge shifts and pieces | sprint, stamina regen, the forge's sales live; swim, breath, landing, road pace, thrift at the consumer |
| Wits | roguery, scouting, tactics, engineering | `reach/wits.md` | a stall theft and the fence, walking the fog, a battle, the homestead's plan and stages | fence pay, reveal radius, the line's breaking point, builders' wage live; witnesses, hood, sentence, encounters, siege at the consumer |
| Presence | charm, leadership, trade | `reach/presence.md` | Charm in talk, hiring at the muster and shouting orders, buying and selling at a stall | persuasion odds, band cap and wages, buy and sell prices live; courtship, morale shock, rally, station sales at the consumer |
| Lore | medicine, stewardship, elements, mysteries | `reach/lore.md` | a bench brew, buying and letting a house, casting by school (the creator's hybrid start carries a staff) | brew potency, rent, Will cost and comeback live; illness, band get-up, upkeep, overcast, bolt damage at the consumer |

Every key's consumer (file and function) is in its attribute doc; every key is proven at its consumer with a planted
fault (`test_sk_<attribute>_keys`), and each attribute's live test proves learning by doing, the choice by the fire,
at least one live number per skill, the other side as the planted fault, and save/load.

## The shared parts (lead)

| What | Before SK | Now | Proof |
| --- | --- | --- | --- |
| A start that fits who you are | WeaponSkills seeded six weapon families from the creator; 13 other creator skills were stored and never used | **Reached**: on first sight the book is seeded once from the creator (attributes 20..80 -> 1..4; skills mapped onto the tree), the weapon levels and smithing an older save holds, and one focus point in each of the three strongest skills. A taken-over person starts with their trade's tree (rules `takeover_roles`, archetype x 60) and its perks chosen | `test_sk_trees_live` TR1 |
| Old saves | - | **Reached**: a save without `skill_book` is seeded from what it holds; a weapon perk it had is kept as that tier's choice; a save's unknown skill or perk is dropped | TR1, `test_sk_book` BK8 |
| Learning by doing | Six weapon families from hits | **Reached** for weapons (through `WeaponSkills.use_recorded`, so the anti-cheese rules hold); every other skill from its attribute's hook module | TR2 and the six parts' tests |
| Told once and quietly | A toast per weapon level | **Reached**: a level is one short line, coalesced per skill (newest wins), 3 s apart; a tier opening, new points and reaching the learning limit are one line each; a load raises none | TR3 |
| Choosing a perk | Weapon perks came by themselves at 25/50/75/100 | **Reached**: after a rest (the Flagon's E, a bed) a card offers the two perks of the lowest waiting tier, with what each does; "Decide later" keeps it waiting | TR4, TR5 |
| Changing your mind | - | **Reached** for weapon skills: the drill-master's card offers "Unlearn <perk>" for the highest chosen tier of each weapon skill: `40 + 30 x tier` copper from the one purse and a day of practice (never below the tier's own level); you choose again by the fire. **Missing**: unlearning a perk of the other skills; their teachers stand in the world now ([reach/teachers.md](reach/teachers.md)), `SkillBook.retrain` is ready | TR6 |
| Teachers | The drill-master's lessons (weapon XP, to level 30) | **Reached** for twelve skills more: the townspeople whose trade it is, asked in their own talk ("Would you show me how you work the iron?"): price by regard, once a day of each and two a day in all, never past the teacher nor his own limit; the war's levy takes some of them away. The drill-master's lessons raise the weapon skills as before, and Matron Edyth teaches magic. **Nobody** teaches engineering. Who, where and the numbers: [reach/teachers.md](reach/teachers.md) | `test_sk_teachers`, `test_sk_teachers_live` |
| Books | - | **Reached**: six books as things: on a stall's boards about one week in seven, in one deep chest of eight, one on a shelf of the Hartley house; read once from the pack, asking an attribute ([reach/teachers.md](reach/teachers.md)) | `test_sk_teachers`, `test_sk_teachers_live` TL8, TL9 |
| Rivals | - | **Only an API**: `SkillBook.rival_mult(mine, theirs)` (0.5..2). Used where a part had an opponent's level (see the attribute docs) | - |
| The screen | Character sheet (K) cards per weapon family | **Panel only (PC)**: `SkillTreeModel` (summary, six attributes, every skill's level / limit / focus / pace, the ten tiers, the next choice, what changed and why); spending attribute and focus points is in the model (`raise_attribute`, `add_focus`) | TR7 |
| Spending points | - | **Reached**: when the waiting perks are chosen, the fire card offers focus for the four skills practised most and growth in their attributes (each says what it does to the limit) | TR5b |

## For the PC to draw and photograph (nothing here is GPU-verified)

1. **The choice card**: New Journey (old_empire, seed 11), fight at the yard's timber post with the dagger until
   short blades reach 25 (or any skill), then rest at the Sunken Flagon (E at the door): the card "Thinking Over the
   Days" with the two perks and their words, "Decide later". Check both perk hints fit.
2. **The drill-master's card**: E at the drill ring (about x 43.5, z 17.4): below the six lessons, "Unlearn Flowing
   Edge: 70 copper". Press it: the notice "Old Habits".
3. **Skill toasts**: the dagger at the post: "Your short-blade work improves: level 1." and later "... can choose how
   it grows." once, not a flood.
4. **The skill screen (to build)**: draw `SkillTreeModel.snapshot()`: six attribute columns (Bannerlord's shape),
   each skill a card with level / limit bar, focus pips, pace word; a skill opens to its ten tiers as two columns
   (side a, side b) with the chosen one marked by shape and word, not colour only; the summary's free points with
   + buttons (`raise_attribute`, `add_focus`); "what changed" as a short list. Look wanted: an old ledger or a
   training-yard board, upright text, the culture skin.

The acts of every skill (what a perk by level 50 lets him do that he could not): [ACTS.md](ACTS.md).
