# Cloud SK acts (SPEC_LEDGER P04): in every skill, by level 50, one perk that lets him do something new

Every one of the 400 perks is marked `kind: "act"` or `"number"` in `data/progression/skill_trees/<skill>.json`; an act
carries an effect key whose registry entry names how it is done (`act`: an input action, or `card:<where>`). The lint
(`tools/skill_trees/skill_trees_lint.py`, ST13) checks the marks, that the key or card exists, that every skill has an
act by tier 2 (level 50), and that the act is told in both themes' words. `test_sk_acts_rules.gd` ACTR0 counts all 400.

No key was added. An act answers to a key the player has, on a thing that key did nothing with before; or it is one more
row on a card that is there. Without the perk each key and card is exactly as it was. The perk ids and sides are the
same, and so are the numbers those perks had: a save that chose one simply has the act now. Nothing tells the player of
an act before he has chosen it, and none is in reach in the first hour: the trees open by themselves only to the level a
start gives (tier 1), and all of these but Dirty Boxing (a start with 25 in fists) are tier 2.

| Skill | Perk (fantasy name) | What he does, with which key or card | What it costs him | How a foe or the world answers | What carries it |
| --- | --- | --- | --- | --- | --- |
| blade | 2a The Bind | **Shove**, sword in hand, in the opening his own parry made: the man's weapon is wrenched away and lies on the ground | the shove's stamina, and the opening (no riposte after it) | he fights on with fists (0.4 of the harm, arm's reach); a man who holds nothing or a staff loses nothing; Ser Aldric yields the bout and keeps his sword | riposte window (CombatFeelHooks), ValleyGear's heaps, the outlaw's own weapon |
| heavy | 2a Shield-Splitter | **Heavy attack** on a raised shield splits it for good | the heavy swing | he never guards again, and there is no shield to loot; a light blow is still caught and answered | the encounters' guard rule |
| polearm | 2a Hold the Line | **Guard** held, standing still: the point is set, and man or wolf that walks onto it is struck and stopped | 10 stamina each time | once in 3 s a foe; a raised shield turns it; bowmen do not come | apply_player_melee_hit, the guard |
| short | 2b Mercy Stroke | **Attack** a man nearly down (15%): he is finished | - | he must be brought there first; a post is no man | was there |
| ranged | 2a Pinning Shot | **Attack** (a full draw) from a **crouch**: the arrow goes through his foot; he cannot come on for 2.5 s | 12 stamina, the long draw, standing low | a raised shield stops it; he still strikes and shoots; once in 10 s a man | the arrow's own report |
| unarmed | 1a Dirty Boxing | **Shove** with empty hands: a reeling man is kicked back 1.1 m; any other gets soft ground in his eyes, loses the blow he was winding up and begins none for 1.5 s | the shove's stamina | not twice in 8 s; nothing to scoop from stone or boards; beasts do not mind | the shove key, which did nothing to anybody out here |
| unarmed | 2a Strip the Weapon | **Shove** a reeling man with empty hands: his weapon is in yours | the shove's stamina, and coming that near | as the bind | as the bind |
| riding | 2b Ride Him Down | **Shove** from the saddle at a trot or faster: she shoulders down the man before her | 18 of her wind and half her way | a levelled spear turns her; blown or slow she will not | the shove key (refused in the saddle until now), HorseBody |
| athletics | 2b Over the Wall | **Jump** at a wall: he gets half a metre higher than others (2.2 m, over a man's head), and what everybody climbs takes him little over half the time and no wind | - | a house is still a house | RigActor's ledge climb (`WALL_MORE_M`, `WALL_HASTE`) |
| smithing | 2a Charcoal Thrift | **Forge card**, "Break up": a spare weapon becomes a bar of iron | a sack of charcoal, the weapon | stolen things and what he holds are not taken | StationCraft, `station_sell` |
| roguery | 2a A Face in the Crowd | **Steal** (crouched) behind someone in the street: their purse | the risk | whoever sees it names him, and the watch comes as for any theft; never to their face, one a person and three a day | the theft deed, witnesses and law (the key's words were in the help; the valley had nobody listening) |
| scouting | 2b Lie in Wait | **Road card**, before outlaws: "Lie in wait, and fall on them" | an hour | one time in four or so they hear him and stand ready; never offered against the watch | WildEncounters' own choices, odds and fight |
| tactics | 2b Voice of the Line | the band's **Hold** and **Charge** keys in a battle: the whole line of his side obeys | one order in 6 s | a line that waits lets the enemy pick where to strike; a broken line hears nobody | ValleyBattle, the order keys |
| engineering | 2a With Your Own Hands | **Plot table**, "Raise ... with your own hands": the next stage without a wage | six hours of the day, his wind, a day more than the builders | the stuff must still be on site | ValleyHomestead |
| charm | 2b Word of Honour | **Arrest card**, "You have my word": let go until the same hour tomorrow | he must come and pay | broken: a quarter more, and no guard takes his word until it is settled; never for a blow, a killing or a fire | ValleyLaw.holds_watch |
| leadership | 2a Rallying Cry | any **order key** rallies a routed band | - | - | was there |
| trade | 2b Many Buyers | **Road card**, before carters, pilgrims, hunters, refugees: sell them three measures from the pack | a quarter of an hour | the stall's own price; outlaws do not buy | WildEncounters' choices, the stall's price |
| medicine | 2a Field Dressing | **Interact** by a fallen member of his band: he stands at once | a dressing from the pack, and going to him | he must be reached under the enemy's blows; the dead stay dead | ValleyWarBand's getting up |
| stewardship | 2b Rent in Advance | **Home card**, "Ask for four weeks ahead" | a quarter of it, and no rent for four weeks | turned out early, the lodger is owed the rest | ValleyHomes' weeks |
| elements | 2a Into the Red | **Cast** with the Will gone: the spell goes for his own blood | 5 to 25 health | below 15 he is refused as ever; the overspend still turns on him | the Will rule (ValleySpellCaster) |
| mysteries | 2b Open Hand | **Cast** with no staff: the touch of water, earth, rot, sanctity or mind from the bare palm | half as much Will again; arm's length only | a touch hurts nobody | the touch cast |

## Older promises looked into

- `WeaponSkills.invoke_perk_verb` (unarmed: kick, dirt, disarm; blade: bind; heavy: shield splitter; polearm: hold the
  line; ranged: pinning shot) had no caller outside tests, as the ledger says. These seven are now real as above. The
  older verbs of tiers 3 and 4 (half-swording, hook and pull, cleave, vault, skewer, ember nock, called shot, catch the
  blade, into the fire) are still words in `data/combat/perks.json` only; their perks tell only what is felt.
- The shove key did nothing to anybody in the valley: the encounters' bodies carry no hurtbox for it. Without a perk
  that is still so.

## Where it does not reach

- The barrow's dead (DungeonBestiary) and the wild's beasts (their own hosts) carry no such records: the hand's acts,
  the set point, the pin and the split shield pass them by. Set point does stop the crag's wolves.
- A weapon taken from a man in a loaded game: a fight is not saved, so he has it again.

## Proofs

`test_sk_acts_keys.gd` (weapons, at the foe's own brain and body), `test_sk_acts_rules.gd` (the rest at the rule that
carries each, and the count), `test_sk_acts.gd` (from New Journey, by keys), `tools/skill_trees/tests` (ST13).

## For the PC to look at (nothing here is GPU-verified)

1. The yard, a bout with Ser Aldric, empty hands, **shove** on turf: the hero's shove clip plays, Aldric flinches and lowers
   his guard for a breath and a half. There is no dust drawn for the dirt, and a man rubbing his eyes has no pose of his own.
2. The crag, a sword, parry an outlaw and **shove**: his weapon goes from his hand and lies on the ground by the hero.
3. An axe, a **heavy** on a raised buckler: the shield vanishes from his arm (no splinters are drawn).
4. A war saddle or the stock one, a trot, **shove**: the man goes back 1.6 m and reels; Bramble has no pose for the shoulder.
5. The square at eleven, **crouch** behind a resident and **steal**: the hero has no reaching pose.
6. The arrest card, the home card, the plot's table, the forge's card and the road's card each with their new row at the
   largest text size.
