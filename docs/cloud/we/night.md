# The country by night, and who gives way on the road (25 December)

Asked for by the lead after AUDIT_8 (section 4): three nights ridden, 24 hours in the dark, nothing met; families on the road at eleven;
a cart and a rider nose to nose.

## The wood by night
One rule with PR's hungry night: `game/world/wild/night/hungry_night.gd`, words and numbers in `data/surfacing/hungry_night.json`.
Where the world's rules make the night hungry (Dark Age), all is as PR built it, up to three meetings a night. Everywhere else the data's
`wood` holds:

| | |
| --- | --- |
| who | wolves, a boar, a bear, a black dog: by the land (`lands`), and only where wild beasts are allowed (`monsters.pressure`) |
| how often | one a night at most; in two nights of ten nothing at all, and where the ride has little wood; only metres walked in the dark **under trees** count, one off the road as three |
| before it | the first night somebody tells him through a barred door; each time it is heard while it is still some 60 m off, out of his sight |
| he keeps to the road | it stands beside it among the trees and watches; in 3 of 10 times (winter 5.5) it goes for him, else he hears it go back |
| he leaves the road | it hunts him |
| ways out | a torch or a lantern (E, and it is not used up here), a fire, a horse, the lamps of any town, daylight, his sword |

Every market has torches and a lantern now. The meeting is in the slot's record `night`, so a save made before the wolves opens before
the wolves. A world without any wild beasts has silent woods.

### Ten nights ridden by keys
The Old Empire, seed 1, on horseback at a trot and a canter, 27 to 30 km in all, nine in the evening till about five (`we_ten_nights.gd`):

| night | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| | wolves, let him by | wolves, let him by | nothing | black dog, only heard | black dog, let him by | boar, let him by | wolves, outridden | wolves, outridden | nothing | wolves, only heard |

Something in eight of ten, never two in one night, no health lost: on a horse and on the road it is a scare. On foot under the trees it bites
(`test_we_wood_night` WN6: 20 of 100 gone at the first meeting). With the first numbers (quiet 30 %, 260 to 900 m) it was four of nine.

## Who gives way
`game/ai/road_traffic.gd`, `data/ai/road_traffic.json` `player.meet`. A cart or a mule train that is met turns out to its right from 26 m on,
as far as he needs (at most 1.8 m) and as far as the verge bears (no water, no bank, nothing solid); it slows and does not stop, and
the carter speaks. Is he on its right hand already, it goes to the left. One who stands in the road stops it for ten seconds; then it goes round him.
By night 15 of 100 of the valley's own walkers and carts are about (30 before), each with a lantern.

## Tests
`test_we_wood_night` (by keys, F5/F9, each way out, the old silence planted), `test_road_meet` (numbers, the old rule planted),
`test_we_road_meet_e2e` (on foot and in the saddle by keys, the old rule planted). `tests/we/we_ten_nights.gd` is no gate: it rides ten nights by keys and counts.

## What the PC must look at (nothing was drawn here)
- The wolves beside the road at 13 m, at eleven at night with and without a torch: does one see eyes, or nothing at all? The words say eyes.
- The boar and the bear among real trunks: do they walk through trees?
- A lantern in a walker's left hand and the sack in his right; a cart turning out, its wheels and mule together.

## The place first, then the land
Coming out of a dungeon two greetings came at one moment and the land's word wiped out the place's (`test_region_entrances` N1). A sign of the sky
(`ValleyOpenSky._sign`) waits now while anybody else's word is up, and comes after it. The place's name is kept for its whole time
(`ValleyHUD.show_toast(..., keep)`): whatever comes meanwhile stands beside it, and its time begins when the ground is there and he can read.
