# Result 1231_215741_quests-gg_gt3 (part, 1 to come, 22:07 UTC, by GT3)
- branch: claude/prod-quests-p4 @ 6d6fbaf1a; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, direct runs, at most 3 other jobs beside

**Still GT3's, running or waiting: test_take_over_anyone.** Whoever takes one of these: name it in your RES file, and it leaves this list.

**test_take_over_lord: Wilkin is passed over now and the lord meets his four people; TA09 is still red, for one reason only: `_card_words()` is " {  } | {  } | {  } ".** It reads `way_offer()`, `beat()` and `way_words()`, and since 0e5e60fb18 the offer is not put to one who takes over a life (valley_orientation.gd:402). `words.contains(who["name"])` cannot come true any more. The name does stand on the page of the menu where he is chosen ("You live as Juta of Selilmar, noble of Pellaemund, aged 68 ..."), so the row could ask there.

**One thing a player loses with that page,** if it is nowhere else: on the base it told the lord "Your word carries at the War Council Table: taxes, peace, the levies and the town walls. The Realm Ledger (\) shows your realm. Your mare Bramble is stabled with Maud Harrow, at the edge of town." (`offer_takeover.skip_hint`). By the logs of this suite nothing says it now. Is it said on another way?

**test_take_over_servant, TA10: the same.** Everything the game does is right (Bertha has her post, her lord Edda of Noristead, two of her people greet her by name); what fails is `words.contains(...)` on the empty page: "servant in the house of ..." and "share a roof" / "nobody at home". So with the page he also loses the word about who lives under his roof.

0 pass, 2 not; SCRIPT ERROR lines 0; leaks at exit: none

| suite | verdict | seconds | peak GB | jobs beside at start |
|---|---|---|---|---|
| test_take_over_lord | **red** | 161 | 4.5 | 2 |
| test_take_over_servant | **red** | 156 | 4.4 | 2 |

test_take_over_lord:
```
CHECK FAIL TA09 a lord to the evening ["Juta of Selilmar", "my lady", 4]
TEST take_over_anyone FAIL (1 checks, 1 failed)
```

test_take_over_servant:
```
CHECK FAIL TA10 a servant, his house and his own people [{ "id": 108777518040796525, "name": "Bertha of Belifell", "role": "laborer", "role_word": "servant in the house of Edda of Noristead", "age": 49, "leanings": "open-handed and slow to anger", "office": 0, "station": "servant", "size": 6, "sex": "f", "common": { "household": 144115188075864562, "member": 0 }, "master": "Edda of Noristead" }, {
TEST take_over_anyone FAIL (1 checks, 1 failed)
```
