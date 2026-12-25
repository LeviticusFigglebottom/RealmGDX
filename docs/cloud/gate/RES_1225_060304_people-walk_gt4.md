# Result 1225_060304_people-walk_gt4 (final)
- branch: claude/prod-people-walk; run on 9e03991f; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME, up to 3 jobs beside (GT4, session of 24 Dec)
- 0 pass, 1 not green; SCRIPT ERROR 0

Also taken: test_place_bodies_stand part 3 (hermit_cottage to obsidian_quarry). Parts 4 (witch_hut to toll_bridge) and 5 (hunting_lodge to hot_spring) are free.

**test_place_bodies: only PB13 ("twenty seeds are twenty places"), and only the six kinds of the creatures' lane** (termite_cathedral, wolf_den, mammoth_graveyard, fossil_bed, monster_lair, bone_pit): none of the people's. The creatures' own branch has newer plans of them, where wolf_den, bone_pit and fossil_bed are down from 41, 190 and 100 pairs alike to 3, 4 and 11 of 190 and the other kinds pass (f36351e50, 084911f34); this tree has the older ones.

1225_133557_people-walk asks on a newer commit; test_valley_life and part 3 of the bodies are not run on this one.

| suite | run with | verdict | seconds | peak GB | SCRIPT ERROR | leaked at exit | commit |
|---|---|---|---|---|---|---|---|
| test_place_bodies | - | RED (exit 1) | 728 | 3.4 | 0 | - | 9e03991f |

test_place_bodies, the failing lines:
```
FAIL PB13 termite_cathedral: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.80, on average 0.41; house alike 0.57, yard alike 0.32, 1 heights [one height]]
FAIL PB13 wolf_den: twenty seeds are twenty places  [41 of 190 pairs are one plan; most alike 0.97, on average 0.76; house alike 1.00, yard alike 0.73, 1 heights [one house] [one yard] [one height]]
FAIL PB13 mammoth_graveyard: twenty seeds are twenty places  [0 of 190 pairs are one plan; most alike 0.77, on average 0.61; house alike 0.00, yard alike 0.61, 1 heights [one yard]]
FAIL PB13 fossil_bed: twenty seeds are twenty places  [100 of 190 pairs are one plan; most alike 0.99, on average 0.89; house alike 0.80, yard alike 0.82, 2 heights [one house] [one yard] [one height]]
FAIL PB13 monster_lair: twenty seeds are twenty places  [90 of 190 pairs are one plan; most alike 1.00, on average 0.88; house alike 0.00, yard alike 0.78, 3 heights [one yard]]
FAIL PB13 bone_pit: twenty seeds are twenty places  [190 of 190 pairs are one plan; most alike 0.97, on average 0.94; house alike 0.00, yard alike 0.93, 4 heights [one yard]]
test_place_bodies: 804/810 passed
```
