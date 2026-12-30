# The endings of the great lines a player has reached by keys

One New Journey each, seed 11, by held keys, E and the cards' buttons (`story_play_lib.gd`), to the ending and a week beyond.
39 of the 44 endings can be chosen; 5 only the world brings. An older count ("25 of 39", 23 December) was never written down
by name and is not used here: this list names what ran, on `claude/cloud-mq-next6` on 24 and 25 December.

| Ending | The way he took | Proved by |
| --- | --- | --- |
| below.sealed | listen, dig, who, deal, down, read, follow, toll, seal | `test_story_play_below`, `test_story_ends_by_keys` |
| below.opened | listen, drink, who, deal, down, breath, toll, seam | `test_story_play_below_2` |
| crown.crowned | carry, pardon, join, agree, open | `test_story_play_crown` |
| crown.iron | hand, map, spy, allow, serve | `test_story_play_crown_2` |
| faith.fraud | go, watch, soup, watch, write, count, cart, truth | `test_story_play_faith` |
| faith.opened | go, carry, side, boy, keep, count, stand, doors | `test_story_play_faith_2` |
| guilds.commune | ask, look, press, job, pay_pip, crack, green, commune | `test_story_play_guilds` |
| guilds.knife_rules | pay, knife, job, crack, boss, deal | `test_story_play_guilds_2` |
| past.answered | listen, time, leave, truth, pilgrim, forgive, talk, stand | `test_story_play_past` |
| past.betrayed | listen, time, scrub, lie, thank, hand_over, through | `test_story_play_past_2` |
| war.turncoat | sign, drill, strip, hold, obey, sell | `test_story_play_war` |
| war.endless | sign, letter, half, hold, spare, terms, copy, truth (the dice lost; won, it is peace_made) | `test_story_play_war_2` |
| wild.plough | talk, eat, coin, pay, plough, cut | `test_story_play_wild_2`, with the country ON |
| below.bargained | listen, dig, who, deal, down, breath, toll, bargain | `test_story_ends_by_keys` |
| faith.broken | go, carry, find, boy, keep, accuse, stand, chains | `test_story_ends_by_keys` |
| faith.church | go, carry, find, boy, keep, accuse, stand, church | `test_story_ends_by_keys` |
| crown.old_king | hand, steward, sign, keep | `test_story_ends_by_keys` |
| guilds.guild_rules | watch, bribe, master, deal | `test_story_ends_by_keys` |
| past.reckoned | listen, time, scrub, truth, thank, forgive, pay_full | `test_story_ends_by_keys` |
| past.gone | listen, time, truth, gift, forgive, talk, again, lost, gone (he meant to have himself buried; the dice said no) | `test_story_ends_by_keys` |
| war.peace_made | sign, letter, run, back, talk, oath, truth | `test_story_ends_by_keys` |
| wild.kept | talk, eat, fair, make, pay, plough, road | `test_story_ends_by_keys` |
| wild.covenant | talk, show, follow, spare, pay, terms, covenant, rules | `test_story_play_wild`, with the country ON |
| below.destroyed | listen, skip, down, breath, toll, burn | `test_story_ends_by_keys` |
| faith.absorbed | go, carry, kneel, boy, keep, accuse, stand, absorb | `test_story_ends_by_keys` |
| guilds.yours | watch, bribe, keep, mine | `test_story_ends_by_keys` |
| wild.revenge | talk, eat, coin, let, go | `test_story_ends_by_keys` |
| below.forgotten | listen, skip, down, breath, toll, leave | `test_story_ends_by_keys` |
| crown.council | hand, leave, steward, sign, shrine | `test_story_ends_by_keys` |
| wild.warden | talk, show, follow, burn, pay, stones, warden | `test_story_ends_by_keys` |
| faith.starved | go, carry, find, boy, keep, accuse, clock, leave | `test_story_ends_by_keys` |
| war.deserter | sign, drill, run, bribe | `test_story_ends_by_keys` |
| past.named | listen, time, leave, truth, gift, forgive, talk, say, both (seed 12) | `test_story_ends_by_keys` |
| war.yielded | sign, drill, strip, hold, spare, spared (seed 12) | `test_story_ends_by_keys` |
| past.buried | listen, time, leave, truth, gift, forgive, talk, bury (seed 12) | `test_story_ends_by_keys` |
| crown.torn | carry, pardon, join, agree, doorway (seed 12) | `test_story_ends_by_keys` |
| guilds.justice | watch, bribe, lord, trial (seed 12) | `test_story_ends_by_keys` |
| war.sacked | sign, drill, strip, hold, carry, sally, wall, storm (seed 12) | `test_story_ends_by_keys` |
| war.fallen | sign, drill, run, back, sally (seed 12) | `test_story_ends_by_keys` |

**The world's own (no choice leads there):** crown.passed (the ruler changes), faith.martyred (the zealot dies), past.unsaid (the friend
dies), war.paper_peace (peace comes), wild.reclaimed (the town falls). The bots reach them by the engine (`BOTS.md`).

**35 of the 39 are reached by keys (25 December, evening).** Those of that evening ran on `claude/cloud-mq-hamlets10` (the first five) and
on batch 10's head 10290b429 (crown.council, wild.warden, faith.starved, war.deserter, past.named, war.yielded, past.buried).

**All 39 since 30 December** (crown.torn, guilds.justice, war.sacked and war.fallen on seed 12, on `claude/cloud-mq-gifts-r29`).

`godot --headless --path game --script res://tests/stories/test_story_ends_by_keys.gd -- line=crown end=torn seed=12` (about eight
minutes). Add a row here with every green run.
