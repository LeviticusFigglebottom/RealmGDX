# Lane N: fishing with the rod in hand, and the millpond

From the spec ledger, A07 ("timing decides, fish by season and place"; it was one place and a card's draw). Branch
`claude/cloud-n-fishing`, on `claude/cloud-n-hands`. Linux headless; NOT GPU-verified.

## What a player meets

At the mill race, with a rod, the card offers two ways:
- **"Fish with the rod in hand".** The card closes, the line goes out and a red float settles. It may tremble; that is no bite.
  When it goes under with a splash the HUD says "Strike!", and the interact key has about a second (a little more with
  every level of fishing). In time, the fish is on. Too soon: "A swirl, and it is gone." Too late: the worm is taken. Walking off
  draws the line in.
- **"Lay a line and wait"**, the old way, for who does not care for that: about three in five of the same bites.

Both take twenty minutes and six of stamina, and both take the fish out of the same water, so the rod in hand fills the creel
faster but not fuller than the water allows: a week's earnings are bounded by the pool as before.

**The millpond** (`millpond_water` + (14, 18), the bank south of Wade's jetty) is a second water with fish of its own (perch, pike,
bream, now and then a sturgeon) and a stock of its own: three, one back a day. In winter it is frozen; the race never is.
The biggest fish he ever took is remembered (`best_g`) and beaten with a word.

## Rules

`ValleyAngling` (`game/scenes/valley/n/valley_angling.gd`): a cast's course is pure (`make_plan`, `state_at`, `press_at`), real
seconds; whether something bites is ValleyLand's (hour, stock), what it is, FarmingFishingSim's (season, water). While the line is
out the place's words are the cast's own, so the one rule of the interact key holds: it does what the HUD says. Numbers:
`land.json` `angling`, `pond`.

## Proof: `test_n_angling_e2e`, by the interact key on the HUD's words

2000 pure casts; a strike in time, too soon and too late; twelve casts each way; the pond; the save, an old save. Planted
`N_ANGLE_PLANT=numb` (no time to strike): AN02 red. Results in STATUS_N.

## Shared files

`farming_fishing.gd` `cast_fishing`: one line, `weather.struck` lands the fish.

## For the PC to photograph and hear

1. The float at the race at dusk and by day: is it seen from the angler's eye, first and third person? Red enough, not too large?
2. The dip and its splash: can one strike by the ear alone?
3. The angler himself has no rod in his hands and no line runs to the float. **For the motion lane: a rod pose and a line.**
4. The bank at the pond: does he stand dry, is the way there free of reeds?
