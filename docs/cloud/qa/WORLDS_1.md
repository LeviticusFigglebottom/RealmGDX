# Two worlds, one newcomer each: does the first evening differ?

QA, 2026-12-23 03:33 UTC. `claude/cloud-z-one` 3535f5ca4 (holds PR's rules, 6f40c4862). Seed 11, New Journey by clicks (the world's card clicked), then the same steps by keys in each world. **The Old Empire** twice (the second run is the control: what differs between those two is chance, not the world) and **Dark Age** once; then one night outside the walls in each, the same loop of 15 places. 5 runs, no crash, 0 errors. Headless: nothing here is about looks.
Drivers: `game/tests/qa/qa_play_evening.gd`, `qa_play_nightwalk.gd` on `claude/cloud-qa-audit3`, `preset=<id>`.

## The answer
**On paper yes, in the evening he lives through no.** A player who does not read the notice board or compare prices cannot tell which world he chose. Grade for row 1 of the slice (worlds), as far as these two show it: **D**.

## What differs
| | The Old Empire | Dark Age |
| --- | --- | --- |
| Notice board, first evening | three towns that let no grain out, and wolves | wolves only |
| Board, next morning | the same, and a sermon | a boundary quarrel, bad blood, a missing man, a stolen ring |
| Bandit chief, usurper, cult leader | other names | other names |
| Iron, tools, cloth | 112, 189, 96 | **19, 33, 16** |
| Year, moon, tide | 5, waxing, neap | 150, waning, spring |
| Rumours put on the map | beasts at the wallow and the barrow | a hoard, good hunting, wishing stones |

## What does not
- **The arrival, word for word:** the same card, the same goal, the same afternoon, 150 coppers, a steel sword.
- **Danger:** Dark Age promises "the dark between them is hungry", and its rule says very high for monsters. From 18:00 to 23:30 on foot through deep wood, crag, hillfort and altar: one wolf pack at the same den in both worlds, 17 health lost in one, 15 in the other, and nobody else at all. By day nobody in either.
- **The people:** "Best harvest I can remember. We'll feast tonight!", "The Lord has blessed this valley", "Plenty for all this season" in both. In the Old Empire that is said beside a board with three starving towns.
- **The town, its people, its trades, the inn at 12 coppers.**

## What is wrong in it
1. **Dark Age is the easier world.** Everything he needs costs a sixth, and nothing hunts him. It should be the other way round.
2. **People do not speak of the world they live in.** PR has this in work (`cloud-pr-differ`); it is the cheapest way to make the first evening differ.
3. **A term that runs backwards** (Dark Age, one run): "Wolves at The Wolf Ridge above Fenunric" had 1 day left on the first evening and 3 days left next morning.

## What would do it, in the order a player meets it
1. The arrival card in the world's own words, one sentence each.
2. The first person he speaks to says what is wrong here.
3. One thing to see before the Flagon's door: refugees, a shut stall, a guard at the bridge, a gibbet that is not empty.
4. The first night outside must cost more in Dark Age than in the Old Empire.

## Not tested
The other four worlds, other seeds, days two and three, dungeons. In 11 of the 15 stretches a hedge or a bank stopped my walker, and the harness then moved him on in a straight line, frame by frame while the clock ran: about 920 of the 1440.0 m of the loop, the same in both worlds. He was there to be met, but he did not walk it by keys.
