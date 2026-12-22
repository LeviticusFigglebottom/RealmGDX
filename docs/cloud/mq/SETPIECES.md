# The great lines: what they are and what the PC should stage (cloud MQ)

Every scene below is a card today: a stand-in person at an anchor (`data/stories/stories.json`), the card's words, and
nothing else on screen. These are the moments worth real staging. Places are anchors of the walked valley (x, z in
metres). Nothing here was photographed: headless Linux, llvmpipe / NOT GPU-verified.

## The seven lines

| Line | File | Stages | Endings (what changes in the world) |
| --- | --- | --- | --- |
| What You Left Behind (your own past) | `past.json` | 10 | reckoned (debt paid, mood +1), named (both names said in the square: renown, a song, the reeve nudged honest, a proclamation), buried (the reeve owns you), betrayed (the tie dies in the Chronicle, mood -4, a song), answered (a fine and a bounty), gone (you leave; a song), unsaid (the tie died) |
| The War | `war.json` | 12 | peace_made (mood +8, prices -5%, the ruler nudged kind), yielded (one gate for spared prisoners), sacked (the enemy captain killed, loot, a dark song), fallen (the town taken: mood -12, prices +15%), turncoat (coin, a betrayal deed, a treason bounty), deserter (a bounty), endless (peace wrecked: a levy), paper_peace (the Chronicle made peace without you) |
| The Crown | `crown.json` | 12 | old_king (kept, weak: raids), crowned (the king killed: a real succession, R's plot desk), iron (the hand rules: fear, steady prices, the claimant imprisoned), council (a regency of five, mood +6), torn (two banners: mood -12, prices +15%), passed (the succession happened without you) |
| The Thing Below | `below.json` | 11 | sealed (the elder goes down with the stones), bargained (harvests and a debt), destroyed (the scholar dies), opened (the miner's silver, and something asks for the miner by name), forgotten (two bolts on every door) |
| The Faith | `faith.json` | 10 | church (the saint's church: bread cheaper, fast days), broken (riots, the saint imprisoned), absorbed (the old faith takes the miracle), opened (the granary forced: a bounty, bread much cheaper), fraud (the saint walks off; a hungry winter), martyred (a chapel where the shrine stood), starved |
| The Guilds and the Knife | `guilds.json` | 12 | guild_rules (prices +12%, lamps in the lane), knife_rules (cheap goods and protection money, mood -10), yours (you run it: renown, coin, a bounty and a grudge), justice (the boss hanged in the Chronicle, the reeve imprisoned), commune (the lanes stop paying, mood +12) |
| The Wild | `wild.json` | 11 | kept (wolves return, prices +10%), plough (prosperity now, the springs fail later), covenant (rules for cutting, the Green Day feast), revenge (the mill ruined), warden (you keep the wood), reclaimed (the wood takes a fallen town) |

Each line starts with one person (one lead at a time, the past first), can be refused at the start and put aside
later, has a past-life option for at least one creator background, a coin cost shown before it is paid, a check
whose odds grow with what you learned, a clock that moves on without you, a real fight, and rules for when its cast
dies, the town falls, war or peace comes, or the ruler changes.

## Set pieces

| Line | Moment | Place | Cast | Camera | Light | Music |
| --- | --- | --- | --- | --- | --- | --- |
| past | The tie at the door | outside the Flagon (-10.5, -11) | the tie, the Flagon's lit door behind | over the tie's shoulder, the door glowing | dusk, lamp light | the inn's noise muffled, a single low string |
| past | The collector eating an apple | the green (-3, -3) | the hunter on the fountain's rim | low, wide, the hunter small and at ease | bright noon | none, then birdsong |
| past | On the bridge | the stone bridge (-65, 6.5) | the hunter, back to the rail | side-on along the parapet | grey morning, mist off the water | silence, then a fight cue |
| past | Both names | the fountain (4, -6) | the player, the elder clapping, a slow crowd | from the crowd, rising | market-day sun | a single clap, then a chorus |
| war | Eve of battle | the south road (-52, 120) | the captain at a map pinned with daggers, two ridges of campfires | high, looking south over both camps | night, fires | low drums |
| war | Behind the granary in the siege | behind the granary (24, -26) | the sergeant notching bread-days on a door frame | close on the notches, then the ring of enemy fires | dusk | a thin solo fiddle |
| war | The deserter's bridge | the stone bridge (-65, 6.5) | the sergeant on the parapet with an apple, sword across the knees | low, from the road | grey morning | silence, then a fight cue |
| crown | The hand and the boy | the back-lane cottage (-27.5, 35.5) | the hand beside a boy in a cage | flat, square, no movement | flat noon | none |
| crown | The night of the feast | the mill (-99.5, 20) | cloaked rebels, the hall's lights far off | from the mill race up to the town | moonlight | feast music, faint and far |
| crown | The last door | the realm hall door (14, -27) | the king alone in a plain shirt, the crown on the table | through the door, one candle | candle | a quiet harp |
| below | The deepest room | the sunken barrow (-11.5, 133) and the dungeon's last room | a crowned or mould-capped thing on a stone chair, the founders' names in a ring, a silver seam behind | slow push-in | one lamp, sweating walls | a low drone in time with the room's breathing |
| below | The one who came back | the barrow passage | the wearer in a burial shirt, a black stone door behind | from behind the player | lamp light nobody lit | silence, then strings |
| faith | The basket at the shrine | by the wayside shrine (84.5, -18.5) | the barefoot saint, a quiet hungry crowd in the mud | wide, the crowd's backs | grey dawn | one hummed hymn |
| faith | The cart on the shrine path | the shrine road | a cart with sacking on its wheels in the merchant's colours, the doubter grinning | low, from the ditch | moonlight | none |
| faith | The granary door | behind the granary (24, -26) | the whole cast, a crowd with axes | high over the crowd | evening, smoke | drums building |
| guilds | Behind the Flagon | outside the Flagon, the back yard | the Knife, the fence's lamp, two barrels | close, the lamp between them | night | a low fiddle |
| guilds | The back-lane fight | the back-lane cottage (-27.5, 35.5) | the Knife and two men | handheld, tight | no moon, window light on the blade | drums |
| guilds | Noon on the green | the green (-3, -3) | the craftsman on a cart reading the ledger aloud, the crowd | from the cart, out over faces | full sun | a rising chorus |
| wild | The stones at dusk | the standing stones (132, 149) | a white stag, three dead starlings | long lens, the stag between stones | low red light | near silence |
| wild | The mill flood | the mill (-99.5, 20) | the speaker knee-deep with a goat | low at the water line | rain, night | a loud low drone |
| wild | Axe day | the green (-3, -3) | carts of axes, the woodfolk lined silently at the edge | wide, the two lines facing | morning | a tense march |

## What the PC lanes would need (all optional; today the cards carry it)

- A stand-in look per cast role is in each role's `look` (CrowdRig fields); the singer holds `&"lute"` if AiProps has
  it (falls back to empty hands).
- Anchors the writers wished for: the barrow stair (13.5, 17.5), the guild strongbox (29.5, -24), the fence's yard
  (-28, -29), the claimant's camp and the siege lines (today the south road, the stones, the mill and the granary
  stand in). Adding one is a line in `stories.json` and an `at` in the line file.
- Night-only stages (the fence, the back-lane fight): the engine has no hour condition yet; the scene says night.
