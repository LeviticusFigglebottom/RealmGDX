# Lane N: hunting the valley's own beasts

From the spec ledger, G150 and P132 ("hunting is no stalking", LATER L-200). Branch `claude/cloud-n-hunt`, on `claude/cloud-n-fishing`.
Linux headless; NOT GPU-verified.

## What was there, what was missing

`WildlifeHerds` (AI lane) already keeps deer, boar, foxes, rabbits and birds that graze, lift their heads and bolt by how the
hunter moves: a soft step gets within six metres of a deer, a sprint is seen at twenty-one. An arrow went through them.

## What a player meets now

With a bow in hand, a thrown weapon or a bolt he can take a deer, a boar or a rabbit where it stands.
- One that never saw him is hit where it counts, and one arrow is enough for a deer. With its head up it takes more; on the run
  it is hurt, runs on, bleeds and falls where its flight ends. "The deer is hard hit. Follow it."
- What falls lies there for a day. The interact key dresses it: "Dress the deer (40 minutes)", two or three measures of meat; three
  rabbits make one. It goes into the pack like any meat.
- The rest of the herd is off at the noise.
- A beast killed is gone from the country for 24 days, over loads too, and deer and boar come off the same stock as the hunting
  ground's own two hours: a wood hunted hard is an empty one. The buyer's glut bounds the rest.

**Lane Y carries this on** (`claude/cloud-y-hunt`, `docs/cloud/y/HUNT.md`): prints that lead to the herd, the wind, blood to follow, hides,
one way in and one buyer (A05 and G150). What stands here is the part it builds on. N adds `ItemTrade.MARK_KEY`: a thing with somebody's
mark is bought by no shop. Y's real bow for 45 needs it, since in the default journey a smith pays 218 for a shortbow: put
`"mark": "the warden"` into the bow's row of `land.json` `tools` and the seller's mark is set (`ValleyLand._mint_tool`).

## Proof: `test_n_hunt_e2e`

Real arrows at the living herds, the interact key at what lies there. Planted `N_HUNT_PLANT=air` (the arrow passes, as it did):
HU02 red. Results in STATUS_N. The bow itself is not drawn by keys in this test: the arrow is loosed by code.

## Shared files

None outside lane N. `ValleyHunt` is a node of the arrow's own group (`projectile_targets`) and takes beasts out of
`WildlifeHerds.animals` by its public list and `_bolt` (AI lane: please keep those two, or tell me).

## For the PC to photograph

1. A deer that falls: its `dead` clip on level and on sloping ground; does it lie, not float or sink?
2. A wounded one: is it seen to run and drop; can one follow it by eye at dusk? **There is no blood on the ground** (gore setting: a
   trail would be the creatures lane's).
3. The words when standing at it, and that a carcass is gone after dressing.
