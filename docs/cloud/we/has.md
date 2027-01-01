# No word speaks of a thing he does not have

Branch `claude/cloud-we-has`, on `cloud-z-p4` ea4e952d26. QA's AUDIT_16, section 3, and the lead's word of 1 January: look for its kin in the same sweep.

## The cause of "your horse is stiff with cold"
`ValleyMounts.bodies` holds every horse a slot can see, the one **for sale** in the stable too. The shelter took the nearest of them within 40 m. The question has one home now: `ValleyMounts.his_near(slot, pos, within)`, only what goes with him (his own, lent, or one he took), in sight, not stolen from him. **Whoever writes "your horse" asks there.**

## The sweep
Every string of `data/` with "your" and a horse, hound, house, door, roof, cloak, hood, torch, lantern, companion, men or ship in it was read (about 300), and its caller where it stands by itself. The prehistoric theme was left out.

| Was said | To whom | Now |
| --- | --- | --- |
| "Your horse has stood out in it", "Your horse: stands out in it" | anybody near the stable | only who has one with him; in her stall she stands dry |
| "... and your horse stiff" on the page for passing the time | everybody | only with a horse out in it |
| "Your horse stamps and blows." (he wakes at his camp) | asked Bramble, even when his own is another | whichever of his stands there |
| "Behind you a door is barred", "the town's lamps are lit", "The last lamp is behind you" | also out in the country, or coming up out of a barrow | within 70 m of a place's edge; elsewhere an old saying of the road says the same, without a door |
| "You got off your horse for the stone man", "before you are off your horse" | whoever came on foot | no horse in it |
| "I still shoe your horse", "Can your horse back up?", "Your horse first, then you", "Your roof wants looking at" | anybody | said so that they hold for anybody |
| "your horse hears your whistle from twice as far", "... and your horse's" | whoever gets that blessing | "a horse of yours", "any horse you ride" |
| "Shade your lantern", "They put out your light first" (the moth roost) | whoever has none | no lantern in it |

**Read and left, because something asks first:** the saddle's, the boat's, the house's, the warband's and the companions' pages, the lines in the saddle, the theft of his horse, the pet's. **Left, for their owners:** "It takes your torch and a good while." (the frozen man) and "Put your lamp inside it" (the geode), both DB's `dungeons/own.json`; a child's "Can I hold your sword?" to a Warden without one; "on your cart" in a lord's levy at the mill and the bowyer's.

## A short line for the journal (INTERFACE's page)
`short` goes with these rumours to `record_rumor`: what the town tells of the hungry night and of the wood (12), a hanging, a burial, a taken deer. It is kept once the journal keeps the field (it does on `claude/cloud-mq-large`); until then nothing changes.

On the join (`claude/cloud-we-after`) the twelve rumours of the weather's meetings have theirs too.

## Proved (Linux headless)
`test_we_has_it` by New Journey: no horse, hers for sale beside him, nothing said; planted as it was, both lines come; his own, both come; the first dark far out and by the houses, planted; every file with "your horse" or "your hound" must name who asks first, so that the next one is not silent.
