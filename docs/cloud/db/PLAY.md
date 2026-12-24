# Dungeons played by keys, door to door

INBOX 11:05 ET item 1. `game/world/dungeons/db/tools/run_db_play.gd` starts a New Journey by its buttons, walks up to a mouth with W,
goes in with E, and plays the place to its end and out again: W and the camera, mouse for blow and guard, the dodge, the quick item,
and E only where the HUD shows words. One row a run; it prints `PLAY_ROW {json}`.

    godot --headless --fixed-fps 60 --path game --script res://world/dungeons/db/tools/run_db_play.gd -- \
      --kind=crypt --size=den --tier=1 [--cap=<minutes inside>] [--seed=11]

**What is not a player's:** the kind and size asked for are put behind the region's first mouth, he is set down fifteen metres from it, and
the proof bot's memory of rooms seen picks where to go next. His hero is New Journey's own, with its starting kit, at every tier. He
fights plainly: he guards what he sees coming, dodges what is shown as unguardable, turns from a gaze, and otherwise strikes. He
does not parry, does not learn weaknesses, does not rest after a fall, and does not stop to look. Headless, nothing here is a look.
With `--style=guard` (the default since the lair and mine holds) he waits behind his guard for the opening; the rows before that struck
whenever nothing was on its way, and the lair hold, lost that way, was cleared by guarding first (the only one played both ways).

## What playing by keys found (no test had)

| Fault | Mended |
|---|---|
| Below ground the HUD showed no words for E at all: no lever, lock, chest, puzzle, stair or warding stone (every branch, since 17 December) | the common tree's `dungeon_prompt`, which came to it on its own; DK6 reads the screen |
| In third person a low body could not be struck: 0 of 3 swings on rat, leech, termite, drake, crocodile | `MeleeContact.STOOP_M`; `test_db_low_foes` |
| Dressings and draughts found below went into the pack and not to hand: "No food or dressing on your quick bar" with two rolls in the pack | `DelveLive.to_hand` |
| Foes struck him behind the loading card of a stair, his keys dead | `living_valley._tick_foes`; DK7 |
| A boss's hoard went into the pack without a word: 257 coins, a steel sword and a one-of-a-kind pelt in one den | `SiteLoot.on_hoard`; BE5 |
| The mouth from inside took him out without a word | "Leave <place>" (common tree) |
| A dragon could keep a place the mouth calls "well within your strength" | `tier_min` 3 for the roost; K5 |
| A sheer pool 1.33 m deep had no way out (the smugglers' cove) | the common tree's jump out of the water; `test_db_pool_exit` holds it at 13 depths and water lines |
| "The reynard first of the house falls" | a lord by his name, like things counted |

## Rows

Stopped on the hub's word on 23 December: the PC dungeons lane plays the 25 kinds on four settings itself. These rows were played on
different heads of one night, the early ones before the faults above were mended: a den lost to a giant leech, rats or the golem was
lost to blows that could not land. They are finds, not a verdict on a kind.

Small (den, tier 1): 18 of 25 cleared, 0.4 to 2.1 minutes inside (middle 0.8), 24 falls.
Larger (hold, tier 2): 4 of 15 cleared, 2.7 to 11.9 minutes inside (middle 4.0), 37 falls.
Things to use that had no words: 0. Script errors: 0.

| kind | size | tier | end | minutes inside | rooms | falls | found | puzzles solved/seen | out | things without words |
|---|---|---|---|---|---|---|---|---|---|---|
| barrow | den | 1 | cleared | 2.1 | 3/3 | 2 (Skeleton) | the oath-ring of Eadwulf Under-Lord | 0/0 | by the way out | 0 |
| beast_nest | den | 1 | cleared | 0.6 | 2/3 | 0 | - | 0/0 | by the way out | 0 |
| catacomb | den | 1 | stood not knowing | 0.5 | 3/3 | 0 | - | 0/0 | - | 0 |
| cave | den | 1 | cleared | 1.0 | 2/3 | 0 | a fang of the giant serpent of the Narrow Caverns of Thatcher | 0/0 | by the way out | 0 |
| crypt | den | 1 | cleared | 1.1 | 2/3 | 0 | A silver locket with a lock of hair, 6 cp | 0/1 | by the way out | 0 |
| cult_shrine | den | 1 | cleared | 0.8 | 2/2 | 0 | - | 0/0 | by the way out | 0 |
| delve_hold | den | 1 | cleared | 0.4 | 1/2 | 0 | - | 0/0 | - | 0 |
| dragon_roost | den | 1 | gave up | 1.1 | 2/2 | 4 (Ylgrath Sky-Thief) | - | 0/0 | - | 0 |
| fey_hollow | den | 1 | cleared | 0.6 | 2/2 | 0 | - | 0/0 | by the way out | 0 |
| flooded_depth | den | 1 | cleared | 0.7 | 2/3 | 0 | - | 0/0 | - | 0 |
| haunted_manor | den | 1 | gave up | 1.5 | 3/3 | 4 (Dame Cecily the Grey Lady) | A Herb-Wife's Warnings, A silver locket with a lock of hair, 1 cp | 0/1 | - | 0 |
| ice_cavern | den | 1 | cleared | 0.7 | 2/3 | 0 | - | 0/0 | by the way out | 0 |
| insect_hive | den | 1 | cleared | 0.6 | 2/3 | 0 | - | 0/0 | by the way out | 0 |
| lair | den | 1 | cleared | 0.7 | 2/3 | 0 | - | 0/0 | by the way out | 0 |
| lava_depth | den | 1 | cleared | 1.2 | 2/3 | 0 | - | 0/0 | by the way out | 0 |
| mine | den | 1 | cleared | 0.9 | 2/3 | 0 | - | 0/0 | by the way out | 0 |
| oubliette | den | 1 | stood not knowing | 1.6 | 3/3 | 2 (Giant Rat) | - | 1/1 | - | 0 |
| ruin_hideout | den | 1 | cleared | 0.7 | 2/3 | 0 | - | 1/1 | by the way out | 0 |
| sewer | den | 1 | cleared | 0.9 | 2/3 | 0 | - | 0/0 | by the way out | 0 |
| siege_tunnel | den | 1 | cleared | 1.0 | 2/3 | 0 | - | 0/0 | by the way out | 0 |
| smugglers_cove | den | 1 | gave up | 1.7 | 2/3 | 4 (Giant Leech) | - | 0/0 | - | 0 |
| spire | den | 1 | cleared | 1.0 | 2/2 | 0 | - | 0/0 | by the way out | 0 |
| sunken_temple | den | 1 | cleared | 0.6 | 2/2 | 0 | - | 0/0 | by the way out | 0 |
| vault_library | den | 1 | gave up | 1.3 | 2/2 | 4 (the obsidian golem warden of the Learned Stacks) | - | 0/0 | - | 0 |
| warren | den | 1 | gave up | 1.5 | 2/3 | 4 (Giant Rat) | - | 0/0 | - | 0 |
| barrow | hold | 2 | gave up | 1.8 | 4/15 | 4 (Restless Ghost, Skeleton) | - | 0/0 | - | 0 |
| beast_nest | hold | 2 | gave up | 2.3 | 5/9 | 4 (Dire Boar, the werewolf of Blackclaw's Earth) | - | 0/0 | - | 0 |
| catacomb | hold | 2 | gave up | 2.9 | 7/9 | 4 (Barrow-Wight, Mother Ysra the Voice Below, Skeleton) | - | 0/0 | - | 0 |
| cult_shrine | hold | 2 | gave up | 2.6 | 9/12 | 4 (Qeshet the Oracle, Restless Ghost) | - | 0/0 | - | 0 |
| delve_hold | hold | 2 | cleared | 2.7 | 9/10 | 2 (Durgha the Forge-Thrall) | A master's hallmark punch, 2 cp; a chain-link of Durgha the Forge-Thrall | 0/1 | - | 0 |
| dragon_roost | hold | 2 | gave up | 2.3 | 6/8 | 4 (Serpent Cultist, Ylgrath Sky-Thief) | - | 0/0 | - | 0 |
| flooded_depth | hold | 2 | gave up | 3.4 | 11/13 | 4 (Giant Spider, Wolf) | Tide-Priest's Shell Beads, A carved weaving shuttle, 3 cp; 2 cp. | 1/2 | - | 0 |
| haunted_manor | hold | 2 | cleared | 4.0 | 9/12 | 2 (Dame Cecily the Grey Lady) | 1 cp.; 1 cp.; the locket of Dame Cecily the Grey Lady | 0/2 | - | 0 |
| lair | hold | 2 | cleared | 3.3 | 7/9 | 2 (Carrion Hound, the basilisk of the Trampled Lair of Thatcher) | A chart to Fenothas Delvings, 1 cp, 2 hides; 3 cp.; an eyelid of the basilisk of the Trampled Lair of Thatcher | 0/1 | by the way out | 0 |
| lava_depth | hold | 2 | gave up | 1.7 | 4/12 | 4 (Fire Elemental) | - | 0/0 | - | 0 |
| mine | hold | 2 | cleared | 11.9 | 8/9 | 1 (the great cave troll of Oreborn Diggings) | a tusk of the great cave troll of Oreborn Diggings | 0/0 | - | 0 |
| oubliette | hold | 2 | time | 27.0 | 12/13 | 0 | - | 1/1 | - | 0 |
| ruin_hideout | hold | 2 | stood not knowing | 1.7 | 5/14 | 1 (Bandit) | 1 bolts of cloth. | 0/0 | - | 0 |
| sewer | hold | 2 | stood not knowing | 2.7 | 10/12 | 1 (Cave Bear) | A chart to Fenothas Delvings, 3 cp; Vault-Keeper's Tunic, 3 cp. | 0/1 | - | 0 |
| smugglers_cove | hold | 2 | stood not knowing | 1.2 | 5/13 | 0 | - | 1/1 | - | 0 |

"Out by the way out": the kind's own quick way from the boss's room back to the first level (a hoist, a rope, a stair), then the mouth.

## Not played

- Nine holds (crypt, fey_hollow, ice_cavern, insect_hive, siege_tunnel, spire, sunken_temple, vault_library, warren) and the lost dens again.
- Delves and deep delves by keys, the six hand-made ones by keys, and the three other settings: the proof bots play those (BOTS.md,
  HANDMADE.md), on the same foes, but without the scene, its HUD or its blade contact.
- A hero three levels below the place, as the order asked, as a run of its own: at tier 2 New Journey's hero is already below it.
- A mouse, a pad, a person.
