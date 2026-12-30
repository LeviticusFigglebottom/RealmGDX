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

# Locks by the means of whoever owns them (cloud X, 30 December 2026; ledger A30)

Branch `claude/cloud-x-locks`. Before: one strongbox was a lock; every other theft from a house was a throw of the dice at its door. Now those acts ARE
locks, with the strongbox's own play (`ValleyThiefLife.probe`, the same picks, fence, witnesses and marks). New: `game/world/townlife/parts/town_locks.gd` (the
townlife part `locks`); numbers and words: `data/themes/fantasy/towns/locks.json`. An act of a house is a lock when its row says `"handler": "locks"`
and `"lock": {"what": ...}`; its `chance.win` is what lies behind it, its `chance.lose` what being caught costs, and its `p` is not thrown any more.

## What he meets, and where

| Lock | Where | When | What lies behind it |
| --- | --- | --- | --- |
| **the back door** ("Try the back door", was "Force the back shutter") | every shut house with a shelf: in Belorgard Cobb's shop, the smith, the baker, the stable, the shrine, the tower; in the country every shop | 21:00 to 4:00 | the first thing on its shelf and a twentieth of its till |
| **the alms box** | temples and shrines, Belorgard's too | while they are open | at most 14 coppers, out of the house's till |
| **the guild strongbox** | a town's guildhall | while it is open | at most 50 coppers, out of its till |
| **the rich man's vault** | a churchyard | any hour | a ring |
| the strongbox behind the first stall | Belorgard's market | any hour | as above in this file |

- **Two sorts of lock**, by what the owner has: a house's till on a usual day, or a person's coin. From 250 coppers up it is a fine one. In a village of common means:
  shop and smith fine; baker, stable, shrine and tower plain. A rich town's temple has a fine one, a poor town's guildhall a plain one. The row on the
  door's card says which ("A fine lock."), and the lock's card says it at length.
  - *Plain*: two catches, five places to try, five wrong tries a night.
  - *Fine*: three catches, seven places, eight wrong tries, a pick wears out sooner, and one catch clicks falsely beside its place ("You are close, on one side or the other").
- **Three ways.** *The pick*: a wrong try wears it, a worn one snaps and is heard. *The key*: no pick, no sound, nobody looks twice. *A blow*: open at once, heard over 22 m, everybody looks round.
- **Who catches him.** Whoever is about and sees it, by the witnesses' rule (dark, crouch, light; he stays crouched while a house's card is up now): one charge a night for one lock,
  and he may still go in. Or the house wakes: a wrong try 1.5 to 2.5 in a hundred, a snapped pick 10, a blow 45, carrying it off 2; four times that while it is open and minded,
  so a blow by day is always caught. Then the act's own price: no welcome in that house, the charges, a worse name, and no second go before tomorrow.
- **Keys.**
  - *Lent*: a keeper who thinks well of him (regard 30) has a spare one ("Ask for the spare key"). With it he lets himself in after hours and buys, the coin in the dish. He can rob the house
    with it too: then that keeper is through with him (regard -70), charge or no charge.
  - *Taken*: a fine lock's key hangs by the door by day; "Slip the key off its hook" is a thief's act with its dice (45 in a hundred, better in the crush), once a day. It fits two nights.
  - The stall's strongbox: its owner has the key about them, a third thing in that pocket. It fits until that lock is changed.
- **After.** At home the keeper finds the lock forced one to three hours later and says so, without a name; a country town talks of a loss in the morning (thief.md). The goods bear the mark;
  the hooded man buys them.

## Bounds

One back door a night in the whole town (the old rule); an emptied house has a new lock for four days; one left standing open too; a lock gone stiff or a house awake waits for the next
night; a pick costs 6 coppers. Coin comes out of that house's till, a thing out of its stock; a thing off a shelf is worth at most 20 coppers to the fence, who pays his cut.
A loaded game throws the same dice again. The bank's vault keeps its own rule (TownBank); so do the hands in the till by day. His own house has no lock for him.

## Found on the way

- **At home a thief caught by the keeper was never charged**: the crime was written down with no witness. At a lock the keeper is a witness now (entered among the people as the night watchman is).
  The dice thefts of Belorgard's open houses (a loaf off the rack) still have that hole: not touched here.
- What was taken from a house used to be used up or sold clean. Behind a lock it is a marked thing in the pack.

## Tests

`tests/life/test_life_locks.gd`, from New Journey, by keys and buttons (what is staged stands at its head; planted: every lock plain, a house full again at once). Two older tests opened
the back shutter by its dice and now go through the lock's card: `test_town_work_time` WT7 and `test_life_thief_country` TH6; what they ask of the outcome is as it was.

Run on 30 December: `test_life_locks` 15/15 (seed 11), `test_life_thief_country` 10/10, `test_life_law_country` 16/16; the strongbox's own `test_life_lock_purse` as before. `test_life_stealth` SL7
(how far a run is heard) is red here and was red the same way without this work (at 1f359d52d9).

## Saves

`PLYR` `town_life` `parts.locks` (rows, keys, hook) and in `valley_law` `thief` a `box_key` and a `by` on what is still to be missed. All optional: old saves load.

## Left

- Nothing is drawn for a back door or an alms box: the card at the house's front door is where it is done, and no door swings open.
- A lent key buys and robs; it opens nothing else.
- Real locks inside furnished rooms (a rich house's chest one walks up to) are not there: the noble house's lock is its back door.

## For the PC to look at (nothing here can be seen without a card)

- Belorgard, 22:30, crouched at the door of the shop by the market cross: the lock's card with its seven places, a key's row above them, at 1080p and 21:9: does it fit, does the pad reach
  every row, does he stay down while it is up. The baker's (by the granary) beside it: five places.
- The wayside shrine at noon: the card of the alms box; then "Break it open" with people on the road.
- The eye under the crosshair while a house's lock card is up: does it show who is looking.
