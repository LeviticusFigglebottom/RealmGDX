# Seen or not, a purse, and a strongbox (cloud X; ledger A28, G154, A30, A31)

Branch `claude/cloud-x-stealth`. New: `game/scenes/valley/x/valley_stealth.gd` (the share of him there is to see, the
eye's first word), `valley_thief_life.gd` (purses, the strongbox). The eye itself is cloud T's (`ValleyAwareness`, `AwarenessEye`). Numbers:
`data/world/stealth.json`; words: `data/themes/fantasy/realm/stealth_words.json`.

## What the player meets
- **Crouch and dark count.** One share of the 18 m from which people see: the weather and the dark (lane WE) times his
  own body (0.5 crouched and still, 0.6 creeping). A lit torch or lantern, a fire within 5.5 m, the Flagon's lamp or a
  watchman's lantern undoes the dark. By night eight metres off: upright seen, crouched not. He is heard from 4 m
  upright, 1.6 m creeping, 0.8 m crouched and still, 8 m at a run. The watch after him and the crag's men read the same
  share (the crag's notice 22 m, the watch loses him sooner).
- **The eye** is cloud T's, one line under the crosshair: who might see him, who does. It shows while he crouches, at an open pocket or
  the strongbox, and after a deed says who saw it. It reads the witnesses' own rule (`CrimeWitness.notice_pm`) on X's rows, so crouch, dark,
  lantern and noise are in it, for the crag's men too. X's own small eye was taken out at the join (24 December).
- **The night watchman sees.** He walked the town and was nobody in the people's store, so every theft by night was
  free. He joins it (and old journeys) by the name he goes by, takes warrants and can be talked to.
- **A purse.** Crouched, behind somebody within 1.8 m: "[T] Lift something from Vela" beside the talk's words. His purse
  (a sixth of his real coin, at most 15) and two belongings by his trade, at `PickpocketSim`'s odds, told in words.
  With the perk A Face in the Crowd (cloud SK, `roguery.act_purse`) the hand in a purse is never felt; only eyes give him away.
  Upright, or from the front, the key says what is wrong. Caught (he sees, or feels a clumsy finger): no coin, charged
  at once. Seen by others: he has it, and is charged.
- **The strongbox** behind the first market stall holds that stall's goods, out of the market's real stock, and an eighth
  of its keeper's coin (at most 20). E: five places to try the pick, "further to the right"; or break it open, which
  everybody within 20 m hears and looks round. Seen at the lock: one charge for one lock.
- **Unseen**, the deed names nobody and there is no charge; one to three hours later the owner misses it and says so.
- **The hooded man** buys all of it and sells two picks for 12 coppers.

## Found on the way
- The heist sim joined the player's slot as "burglar 90000": after a look at the Ledger's heist page (or now at a lock)
  every command of the bus was refused, a room at the inn too. It keeps the slot's own person now.
- A deed with no name on it was logged under some earlier deed's event; it has its own now.

## Tests
`tests/life/test_life_stealth.gd` (past one watchman by the keys, day and night, upright, crouched, with a lantern; the
eye against the witnesses at every step; planted: the dark ignored, the crouch ignored) and
`tests/life/test_life_lock_purse.gd` (one evening: a purse and a belonging unseen, a purse seen, the box picked and
emptied unseen; F5/F9, what is missed, the fence; three days on the box broken by day and seen). What is staged is said
at the head of each.

## Bounds
One try a person and day, and never more coin than is his; the box is filled and locked anew (another lock) after three
days; goods leave the market's stock; a belonging is worth 5 to 20 coppers and the fence pays his cut; the law's own caps
hold. A sentence takes everything marked. Laundering stays for stall wares only.

## Saves
`PLYR` `valley_law` gains an optional `thief`; the lock and the picks are in the heist sim's own rows. Old saves load.

## Not done
- The other towns' and hamlets' crowds are no witnesses (they never were) and have no pockets; the eye does not count
  them. Lairs and beasts go by scent and are not in the eye. The baker and the children of Belorgard still see nothing.
- Nothing solid stands where the strongbox is without a display. A second player's box is his own.

## For the PC to look at
- The strongbox: behind the stall at about x -15, z -7 (Belorgard), any hour: its place, the way its lock faces, nothing through it.
- The eye with X's rows at 1080p and 21:9, crouched at the market at noon, then at 23:00, and beside the Flagon's lamp.
- The prompt with both keys (crouched behind somebody on the green), and whether he stays down while the card is up.
