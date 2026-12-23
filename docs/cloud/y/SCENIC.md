# Scenic places and their stories, by biome (cloud Y, INBOX_Y 2026-12-22 evening, SLICE_PLAN row 3)

80 places, two for each of the 40 lands (the 37 of `data/biomes` and the three of `data/world/region_biomes`), each with a title, a sight, a tale, two acts of its own and a form. No two share a
line, a tale, a form or an outcome (`test_wild_scenic` SC1).

- **Words**: `tools/scenic/places_a.txt`, `places_b.txt`, `places_c.txt`; `build_scenic.py` writes `data/surfacing/scenic.json` from them (`--check` in SC5).
- **Where**: only with the country on (`REALM_REGION=1`). `WildCountry.add_scenic` sets both places of each biome the country has
  once, on that biome's own ground, last of all, so that the roads' rhythm and the dens stay exactly as they were. They
  lie off the roads: a detour. A country shows only the biomes it has.
- **What he does there**: the look tells the tale and marks the nearest place he has not found. One act gives rest, a boon or
  care (a place looked after is spoken of in town); the other is often a taking, with a price: an ill omen, a hurt, or the
  place bare for days. The effects are those the wild places had; nothing new to learn.

## The 24 that have a form (2026-12-23)

**First the ten furthest** from anything the game has and from each other: one lone thing a man made, one crowd, one pendulum, one sphere, one farm adrift, one mast of flags, one shop
counter on ice, one drift of colour, one light that beats by night, one thing too small to see. **Then every place a player can meet today**: on the seeds looked at (5 and 11) the
country has six lands (birch hills, highland moor, mixed forest, pine upland, temperate meadow, witchwood), so twelve of the 74 stand in it, and all twelve have a form (marked *).
**Then four more** for lands to come.

| Place | What carries it | What moves | By night |
| --- | --- | --- | --- |
| `door_in_sand` | carved frame, blue leaf, brass ring, a pot of dried paint | a cat beside it | - |
| `one_tree` | a rope fence and a signboard round a tree as high as a knee | the owl on the board | - |
| `scarecrow_wedding` * | twenty guests, a bride, a groom, each dressed for themselves | veil and hems, barley, crows | - |
| `long_swing` | a leaning red fin 11 m tall with a lip | the swing, one breath in six seconds | - |
| `down_moon` | a chalk ball twice a man's height, the groove it rolls in | two sheep | shows white |
| `stray_field` | a raft of logs with beans, cabbages, sunflowers, a hut, a gate | leaves | - |
| `eleven_shirts` * | a mast with four yards | eleven shirts, with the game's own wind | - |
| `returned_things` | seven boulders on stems of ice, laid with what was lost | - | - |
| `glass_shore` | three hundred glass balls on shingle | those afloat ride and knock | - |
| `lamp_trees` | three mangroves on their roots | leaves | fireflies beating as one, and their light |
| `acorn_bank` * | a silver trunk set with hundreds of acorns, a brass plate | a bird | - |
| `gourd_council` * | nineteen carved faces in a ring, no two cut alike, one not cut yet | leaves | all of them lit, flickering |
| `hay_cathedral` * | a shaggy loaf 6 m high under a thatch cap, ladder, nook | two cats, straw | - |
| `borrowed_axe` * | an oak with a lip of bark grown over the iron | the coat | - |
| `letter_trees` * | nine birches in a row with six lines of names each | leaves | - |
| `crooked_house` * | a leaning black cottage on a bird's feet, the furrows behind it | - | its one round window |
| `answering_hollow` * | two rings of white birches with black eyes, a wall with a gap | gold leaves still falling | - |
| `two_crofts` * | one kept house and one ruin back to back on one chimney | a sheep | the window, the embers |
| `stump_school` * | eleven stumps and a tall one, slates, a bell | the bell | - |
| `echo_saw` * | a shingled shed, one pale plank on the bench, two hats | the wheel turns | - |
| `bell_field` | forty bells on a wire between two bent larches | every bell to its own time | - |
| `hour_graves` | a black needle 9 m tall, twelve slabs in half a ring | its shadow, with the game's own sun | - |
| `basket_shop` | a limestone needle 13 m tall with trees for hair | the basket and its rope | - |
| `leashed_stone` | a rock 9 m up on a ship's chain | it rides and tugs, pebbles rise | - |

## The 44 of the second kit (session 5, joined 2026-12-23)

`game/world/wild/scenic/scenic_forms_a|b|c.gd`, one function a place, on `scenic_kit.gd` over the nature lane's toolkit, in the woods' own material: butter_hole, chamois_stair, clock_house, dew_mirror, drowned_light, elephants_road,
ember_nursery, frog_choir, glass_footprints, glow_stair, horse_poles, judges_baobab, kings_picnic, ladder_tree, last_garden, listening_heads, long_table, moss_king, needle_bridge, organ_cave, palm_of_debts, petal_weir,
piano_field, poppy_line, post_office, puffin_parliament, rose_window, salt_widow, sauna_for_the_dead, sharing_stone, ship_of_birds, silt_library, singing_slope, sky_drum, slow_drop, staircase_house, stilt_shrine,
sulphur_garden, the_waltz, tide_chapel, tuning_field, upside_down_boat, widows_benches, wolf_mother. Nothing of these moves yet. Known to be weak: `widows_benches` (its sea reads as a lake), `horse_poles` and `piano_field`
(low, the harpsichord is lost from afar), `moss_king` (the face reads only in profile), `poppy_line` (ends as a rectangle). None of them stands in a land the country shows today (seeds 5 and 11), so none was tried live.

Pictures: `scenic/forms_kit_1.jpg`, `forms_kit_2.jpg` (**llvmpipe / NOT GPU-verified**, on a bare floor, not in their lands).

**The last six** (session 5, `scenic_forms_d.gd`): agate_log, combed_gold, flowering_boots, hand_wall, lace_lady, red_thread; picture `scenic/forms_six.jpg`.

Pictures: `scenic/forms_first.jpg` (llvmpipe / NOT GPU-verified, on a bare floor; the white pegs are where a living beast stands).

Code: `game/world/wild/places/scenic_forms.gd` and `scenic_forms_b.gd` (the shapes, on workers), `scenic_stand.gd` (up within 260 m, gone beyond 330 m), shades in
`data/themes/fantasy/lands/scenic_palette.json`, shader `scenic_form.gdshader`. The woods keep off their ground (`NaturePlaces.hold`). They turn
their open side to the nearest road, stand on the most level ground there is, follow what slope is left, and are found from as far off as they are tall and strange (60 to 170 m).
Either kit is stood up by `scenic_stand.gd`. To look at them: `scenic_studio.gd` (its head says how).

Sounds wanted (AU): shirts beating, the swing's rope, glass knocking on glass, crows at the wedding; later bells (`bell_field`), the blowhole's note, the
booming dune, frogs that begin one by one.

## The three lands of `data/world/region_biomes` (2026-12-23)

`scenic_forms_c.gd`: pointing_arm, long_race (cactus scrub); fog_harp, forty_parasols (laurel cloudwood); runaway_wheel, noon_awning (olive terraces).

| Place | What carries it | What moves |
| --- | --- | --- |
| `pointing_arm` | a fluted cactus 10 m tall, one arm level and lashed to a pole, nine lidded wells, a tenth with a sweep | a wren |
| `long_race` | a striped awning over three benches, two lanes, two tortoises 31 years into it | the awning's hem |
| `fog_harp` | a harp frame 9 m tall, forty beaded strings, seven jars | bearded moss, wisps |
| `forty_parasols` | forty open umbrellas round a small stone | - |
| `runaway_wheel` | five terraces with one gap through them all, a millstone a hand from a blue door | olives, a cat |
| `noon_awning` | a square canvas on four poles, an old hollow olive, the ring nine villages wore | the canvas |

Pictures: `scenic/forms_lands3.jpg`, `forms_lands3_dusk.jpg` (llvmpipe / NOT GPU-verified, on a bare floor).

## The table: each place in one line

Seventeen of the first 74 were too near to something we have or to each other, and were written anew on 2026-12-23: a second lone
door, three rows of ribs, two drowned churches, two bird parliaments, two pairs of stones that nearly touch, two things held in clear
matter, three rows of lamps, two mirrors, and ten that a POI kind already was (chalk hill figure, ice cave, cliff dwellings, sinkhole,
mausoleum row, upward falls, drowned village, dragon's bones, fairy ring, tor). "Nearest kin" names what is closest now: (1) a cousin, (2) mind it when
building: another outline, another act. `make_doc.py --check` fails when two are seen alike from afar.

<!-- LIST -->
| Biome | Place | From afar | What one finds | Whose story | What it gives | Nearest kin |
| --- | --- | --- | --- | --- | --- | --- |
| alpine | **the field of bells** `bell_field` | a glitter on a wire between two bent trees, and a sound | Forty cowbells hang from a wire between two larches, each a different size. There is not a cow in sight. | a herdsman's | *ring*: light feet; *hang*: care, spoken of | - |
| alpine | **the chamois stair** `chamois_stair` | a white scar at the top of a zigzag of green ledges | Ledges go up the cliff like a stair for something with four small feet. The rock at the top is licked as smooth as a bowl. | the hunters' | *sit*: rest; *chip*: twist of salt, a risk | cliff_dwellings (1) |
| archipelago | **the chapel the sea keeps** `tide_chapel` | a white cube on a black rock with a green waterline | A chapel no bigger than a boat stands on a rock that is dry for part of the day. Weed hangs from the lintel like a curtain. | a hermit's | *bail*: care, spoken of; *shell*: pearl from the drowned altar, an ill omen | sunken_temple (1) |
| archipelago | **the puffin parliament** `puffin_parliament` | a green cap on a sea stack that will not keep still | The turf on top of the stack is full of holes, and beside each hole stands a small bird in a black coat, looking as if you were late. | drowned debtors' | *listen*: rest; *eggs*: dozen eggs, a risk | tor (1) |
| ashlands | **the footprints in the ash** `glass_footprints` | nothing; a pale sheet among black cinders | Two sets of footprints cross a sheet of grey stone that was once hot mud. One is large. One is small. Half way across, the small ones stop. | someone who was carried | *walk*: humble heart; *sweep*: care, spoken of | - |
| ashlands | **the yellow garden** `sulphur_garden` | a yellow patch that steams | Little chimneys of yellow crystal hiss and spit in a hollow. Nothing here is alive, and all of it looks like flowers. | a potter's widow's | *warm*: warm bones; *break*: bag of charcoal, a risk | sulfur_vent (2) |
| badlands | **the listening heads** `listening_heads` | eleven tall hats leaning together | Rain has cut the clay into a crowd. Eleven striped heads on thin necks lean towards one empty patch of ground. | nobody's; they are listening | *speak*: a true answer; *knock*: fossil bone, an ill omen | standing_stones (1) |
| badlands | **the log that would not burn** `agate_log` | a fallen trunk that flashes red | A great tree lies in drums on the clay, sawn as neatly as if for the winter. The cut ends are red and yellow and blue, and shine. | a settler's boy's | *count*: patience; *chip*: crystal core, a risk | fossil_bed (1) |
| birch_hills | **the hollow that answers** `answering_hollow` | a ring of white trunks round a bowl of grass | White trunks stand round a bowl in the hill as if in church. Whatever you say comes back a breath later, and a little kinder. | two sisters' | *call*: clear head; *insult*: light feet | n:blossom_ring (1) |
| birch_hills | **the trees with letters on** `letter_trees` | nine birches in a row, too dark for birches | Names, hearts and dates are cut in the white bark, as high as a man can reach. The oldest have grown so wide that they can hardly be read. | conscripts' | *under*: quiet dead; *carve*: fair meeting | - |
| blighted_land | **the one green garden** `last_garden` | one square of green in a violet waste | Beyond the wall everything is the colour of a bruise. Within it are beans, and marigolds, and a cat asleep on a spade. | an old woman who had just put the beans in | *water*: care, spoken of; *beans*: deep roots, for 2 copper | beehive_garden (1) |
| blighted_land | **the house where it is four o'clock** `clock_house` | a single clean lit window | The table is laid for five. The bread is still soft. The clock on the wall says four, and has said so for thirty years. | a family of five's | *clock*: quiet dead; *bread*: pinch of grave dust, an ill omen | haunted_manor (2) |
| blossom_vale | **the weir of petals** `petal_weir` | a pink line across a brook | The stream brings down the whole valley's blossom and leaves it at one old weir, knee deep, pink and white, turning very slowly. | girls', and now the old's | *ask*: a small wish; *clear*: care, spoken of | fishing_weir (1) |
| blossom_vale | **the table under the trees** `long_table` | a long white cloth under blossom, with candles by day | A long table stands among the apple trees, laid for thirteen, with wine poured. There are twelve chairs taken by nobody, and one pulled out. | the thirteenth guest's | *eat*: rest, fey luck; *spoon*: dead man's purse and ring, an ill omen | - |
| cactus_scrub | **the cactus that points** `pointing_arm` | a green giant with one arm out, like a signpost | A cactus four times your height has one arm held straight out, and tied to a pole. Nine dry wells lie round it in a curve. The arm points at the tenth. | a well digger's | *draw*: water, deep roots; *untie*: coil of vine rope, an ill omen | - |
| cactus_scrub | **the long race** `long_race` | a striped awning and empty benches, and nothing that runs | Two lanes marked with white stones, a ribbon at one end, and three benches under a striped awning. The runners are both on the course. They are tortoises. | the holders of two old bets | *bet*: patience, for 2 copper; *stakes*: outlaws' spoil, an ill omen | - |
| chalk_downs | **the mirror pond** `dew_mirror` | a piece of sky lying on a hilltop | On top of the bare hill, where no water should be, lies a round pond as flat as a coin. There is more sky in it than overhead. | the shepherds' | *drink*: rest, water; *mend*: care, spoken of | waterhole (1) |
| chalk_downs | **the moon on the down** `down_moon` | the moon, resting on the ridge | A white ball stands on the top of the ridge, twice as high as a man, so round that you took it for the moon coming up. | two villages' | *lime*: care, spoken of, the downs' favour; *push*: light feet, a risk | - |
| coastal_cliffs | **the cliff that sings** `organ_cave` | puffs of spray out of the turf | There is a hole in the turf, no wider than a bucket, a long way from the edge. The sea breathes in it. When the swell is right it holds a note. | a wrecker's | *sing*: storm sense; *lower*: salvage from the hold, a risk | sinkhole (1) |
| coastal_cliffs | **the bench at the end of the land** `widows_benches` | a small bench with the whole sea behind it | A stone bench faces the open sea. There are three hollows worn in the seat, side by side, and the one in the middle is a child's. | three widows' | *wait*: rest, safe harbour; *coin*: fair meeting, for 1 copper | - |
| crystal_barrens | **the window with no church** `rose_window` | a sheet of coloured light standing on edge | A thin pane of rose crystal stands upright in the bare rock, twice your height. The sun comes through it and lies on the ground in pieces. | travellers of four faiths' | *stand*: warm bones; *flake*: crystal core, a risk | geode_grotto (1) |
| crystal_barrens | **the tuning field** `tuning_field` | rows of small blue lights going on and off | Spires no taller than a child stand in rows. Each hums on its own, too low to hear. You feel them in your back teeth. | a deaf bell founder's | *play*: glass chime; *sleep*: rest | resonance_spire (2) |
| deepwood | **the well of light** `drowned_light` | one pillar of sun in a black wood | One oak has fallen out of the roof of the forest, and through the hole comes the sun, all of it, in one piece. Every flower for a mile has moved here. | the charcoal burners' | *stand*: rest, deep roots; *seed*: care, spoken of | - |
| deepwood | **the sleeper under the moss** `moss_king` | a hill with a shoulder | What seems a green bank has a nose. It has a brow, and a hand with a birch growing between the fingers. It is stone, surely. It is very well made. | the foresters' | *whisper*: ancestors' nod; *beard*: rest, an ill omen | giant_grave (2) |
| desert_dunes | **the dune that booms** `singing_slope` | a smoking crest on the tallest dune | This dune has a sound in it. Step on the crest and the whole hill hums under you like a ship's rope. | two armies' | *slide*: light feet; *still*: the way to 1 more | - |
| desert_dunes | **the door in the sand** `door_in_sand` | a blue upright stroke on bare sand | A door stands upright on the open sand, frame and all, painted blue. There is no wall. The paint is fresh. | a daughter's | *knock*: guest right; *sill*: horse-lord's ornament, an ill omen | - |
| fen | **the boots that stayed** `flowering_boots` | a straggling yellow line across black mud | Boots stand in the black mud, forty or so, singly and in pairs, all of them going the same way. Marsh marigolds are growing out of them. | those who let go of their boots | *unlace*: safe passage; *pull*: stack of peat, a risk | - |
| fen | **the bog's larder** `butter_hole` | an ink spot in ochre moss with pegs round it | Pegs with twine on them stand all round a small deep pool. People keep butter here. Some of the pegs are very old. | a family's, and their great-great-grandmother's | *put*: patience, for 1 copper; *pull*: slab of wax comb, an ill omen | peat_cuttings (1) |
| fungal_forest | **the lady in lace** `lace_lady` | a white bell of lace twice a man's height, with a light in it | One mushroom stands apart from the others, twice your height, and from under its cap a white net falls all the way to the ground, as fine as anything in a church. | a lacemaker's | *inside*: rest, clear head; *learn*: humble heart | mushroom_hollow (1) |
| fungal_forest | **the stump where it knows things** `post_office` | roots of light running to one stump | White threads thin as hair run into this stump from every side, and across the path, and up into the trees. They twitch when you come near. | the aunt's | *ask*: the way to 2 more; *tell*: safe passage | spore_shrine (1) |
| glacier | **the counter of lost things** `returned_things` | grey tables on blue stems, laid with odds and ends | Flat rocks stand on stems of blue ice, like tables, and on each somebody has laid things out in a row: a ladder, a kettle, one snowshoe, a hat. | everyone who ever dropped anything | *claim*: frost ward; *lay*: care, spoken of, humble heart | - |
| glacier | **the dancers in the ice** `the_waltz` | a dark window in the snow, with red in it | There are two of them, an arm's length down and clear as in glass. He has one hand at her back. Her skirt is still swinging. | two dancers' | *tune*: fair meeting; *brooch*: horse-lord's ornament, an ill omen, a hurt | - |
| highland_moor | **the eleven shirts** `eleven_shirts` | white signals flying from a mast, on a moor | A tall post with four crossbars stands alone on the ridge, like a ship's mast. Eleven white shirts are flying from it. There is no house. | whoever is wet | *change*: rest, warm bones; *sew*: care, spoken of | - |
| highland_moor | **the wall between two hearths** `two_crofts` | two huts and one smoke | Two crofts stand back to back and share a chimney. One has been empty for a lifetime. Its hearth is warm. | two brothers' | *peat*: care, spoken of, guest right; *warm*: rest | shepherd_hut (1) |
| jungle | **the tree with three weathers** `ladder_tree` | a tree that stands out of the forest's roof | At the foot it is evening and dripping. Half way up it is noon and full of wings. From the top comes a wind that smells of the sea. | a boy's who went up | *first*: far sight, a risk; *root*: rest | giant_tree (2) |
| jungle | **the pool of small bells** `frog_choir` | a square of carved stone in the roots, full of sound | The pool in the old carved basin is green with leaves, and each leaf has a frog on it the size of a thumbnail, bright as a boiled sweet. | the priests', and the frogs' | *hush*: rest, patience; *gold*: venom sac, a hurt | overgrown_ziggurat (1) |
| karst | **the thread between two towers** `needle_bridge` | a green thread between two stone towers | Two stone towers stand a stone's throw apart with nothing between them but air, and one bridge, which is alive. | a grandfather's | *weave*: care, spoken of; *cross*: careful step, a risk | natural_arch (1) |
| karst | **the shop on a rope** `basket_shop` | a stone needle with trees for hair and a rope down its face | A basket hangs from a rope at the foot of a stone needle. The rope goes up, and up, into the leaves at the top. There is a slate with prices. | a man's who wished to be alone | *buy*: pot of honey, for 3 copper; *letter*: road news | - |
| lakeland | **the house that was a boat** `upside_down_boat` | a black hull, keel up, with a chimney | A boat lies keel up on the bank, with a door cut in its side and a chimney through its bottom. A line of washing goes from it to a willow. | a man's who was told he would drown | *fire*: rest; *row*: humble heart | shipwreck (1) |
| lakeland | **the bay of glass balls** `glass_shore` | a bay that glints in three colours | The whole of the little bay is full of glass balls, green and blue and amber, thousands of them, knocking together as the water breathes. | a glass blower's, and his daughter's | *hold*: far dream; *keep*: river pearl, fair meeting | - |
| laurel_forest | **the harp that drinks the cloud** `fog_harp` | a grey harp frame on a foggy ridge, dripping | A harp as tall as a house stands in the fog on the ridge. Every string runs with water, and at its foot seven jars are filling, each with its own note. | a harper's who was fined | *drink*: water, clear head; *string*: coil of vine rope, an ill omen | sc:bell_field (1) |
| laurel_forest | **the forty umbrellas** `forty_parasols` | a crowd of coloured domes on a black forest floor | Red, yellow and blue, they stand open in the moss under the black trees, forty of them, handles in the ground. There is one small stone in the middle. | an umbrella mender's | *borrow*: wayfarer's grace; *right*: care, spoken of | n:mushroom_ring (1) |
| mangrove | **the trees that beat like a heart** `lamp_trees` | three trees that blink together | By day these are three trees standing in brown water on their toes. By night every leaf on them goes on and off at once. | the boatmen's | *beat*: rest, patience; *crab*: string of fish, a risk | - |
| mangrove | **the grandmother on stilts** `stilt_shrine` | a doll's house on long legs, with washing-line colours | A house for a doll stands on four tall legs in the creek. There is rice in it, still steaming, and a saucer for the crocodile. | the first to build on legs | *feed*: guest right, for 2 copper; *saucer*: care, spoken of, safe passage | stilt_village_ruin (1) |
| mixed_forest | **the school of stumps** `stump_school` | rows of stumps, facing one | Eleven stumps stand in three rows before one taller one. There is a slate on each, and moss on the slates. | eleven pupils' | *teach*: care, spoken of, humble heart; *read*: the way to 1 more | n:stump_ring (2) |
| mixed_forest | **the axe in the oak** `borrowed_axe` | a coat hanging on a tree by nothing | An axe stands in an oak at the height of your chest, sunk to the eye. The tree has healed round it like a mouth round a spoon. | a girl's who was hungry | *hang*: rest; *pull*: deep roots, a hurt | - |
| necropolis_plain | **the family of the hours** `hour_graves` | a black needle, and its shadow going round | A thin black needle of stone stands on the plain, with twelve graves round it in half a ring. Its shadow is lying across one of them. | a clockmaker's household | *wait*: rest, quiet dead; *gild*: grave goods, an ill omen | mausoleum_row (1) |
| necropolis_plain | **the barrow with the long view** `kings_picnic` | the one small green mound among the giants | The kings lie under hills. This one is no higher than a haycock. There is a flat place on top, where the grass is worn away by sitting. | a cook's | *eat*: rest, ancestors' nod; *herbs*: bundle of witch herbs | barrow (2) |
| oasis | **the stone with a hundred notches** `sharing_stone` | brass winking on a stone in turquoise water | A black stone stands in the spring with notches down one side. When the water is at your notch, it is your turn. Nobody has ever moved it. | two tribes at war | *wait*: water, guest right; *sneak*: water, an ill omen | waterhole (1) |
| oasis | **the tree hung with knots** `palm_of_debts` | a palm with coloured rain hanging from it | Hundreds of cords hang from one old palm, each with knots in it. The camel men will not walk under it without counting. | everyone who owes | *untie*: fair meeting, for 6 copper; *tie*: clear head | - |
| obsidian_fields | **the golden hair** `combed_gold` | yellow hair blowing along black rock | Something lies along the black rock in the lee of every edge, yellow as straw and as fine as hair. It stirs when you breathe. | a bride's who could not sit down | *gather*: black glass blade, a hurt; *comb*: glass chime | glass_garden (1) |
| obsidian_fields | **the warm crack** `ember_nursery` | an orange seam with flower pots round it | In all this black glass there is one crack where the light is orange, and round it, in a ring, somebody has set flower pots. | a woman's who has seen more springs than anyone | *plant*: rest, deep roots; *coal*: bag of charcoal, warm bones | lava_tube (1) |
| olive_terraces | **the wheel that ran away** `runaway_wheel` | the same notch in every terrace wall, and a white cube below | Every wall on the hillside has the same gap in it, one under the other, all the way down. At the bottom a millstone taller than you stands on its edge, a hand from somebody's door. | a bride's with pins in her mouth | *door*: careful step; *wall*: care, spoken of | windmill (1) |
| olive_terraces | **the tax collector's shade** `noon_awning` | a square sail over an old silver tree | A white sail stands on four poles over one old olive tree, and round the tree the ground is worn in a ring. There is a pillow on the bench. | nine villages' | *lie*: rest; *strike*: fair meeting | - |
| pine_upland | **the bank of acorns** `acorn_bank` | a silver trunk that looks as though it had been knitted | A dead pine stands silver in the sun, and from the root to the broken top it is set with acorns, each knocked into a hole of its own. | savers' | *deposit*: patience; *withdraw*: black feather, a risk | giant_tree (1) |
| pine_upland | **the sawmill with no saw** `echo_saw` | a mill wheel turning beside a silent shed | There is a mill wheel on a cold stream, and it is turning. In the shed there is no saw. There is only one long, clean plank, on the bench. | a sawyer's partner's | *stop*: quiet dead; *grease*: care, spoken of | windmill (2) |
| redrock_canyon | **the wall of hands** `hand_wall` | a rust-coloured overhang that seems to be waving | Under the overhang the red rock is covered with hands, white and black and yellow, hundreds of them, the lowest no higher than your knee. | somebody's who came back forty times | *press*: ancestors' nod; *find*: rest, humble heart | cliff_dwellings (1) |
| redrock_canyon | **the long swing** `long_swing` | two pale lines from the sky, and something going to and fro | Two ropes come down out of the sky, from the lip of the red rock, and there is a board between them. It is moving, a little. | a rope maker's daughter's | *swing*: rest, light feet, a risk; *splice*: care, spoken of | - |
| river_delta | **the field that came with the flood** `stray_field` | sunflowers behind a fence, on a mud bank, crooked | A bean field lies on the mud bank, a little crooked, with its fence, its gate and its row of sunflowers. It was not here before the flood. | a farmer's who woke in another parish | *hoe*: care, spoken of, deep roots; *rope*: safe harbour | - |
| river_delta | **the library of mud** `silt_library` | a long reed roof with shelves instead of walls | Under a reed roof stand shelves and shelves of mud bricks, and every one of them has writing on it. They are letters. None of them was ever sent. | whoever wrote one | *write*: clear head; *take*: road news | drowned_village (1) |
| salt_marsh | **the ship full of birds** `ship_of_birds` | the ribs of a ship, and every rib alive | Sixteen black ribs stand out of the mud where a ship lay down. Between the ribs is a cargo of birds, thousands of them, all talking. | a town's that watched the grain go | *wade*: rest, patience; *nails*: salvage from the hold, a risk | shipwreck (2) |
| salt_marsh | **the woman made of salt** `salt_widow` | a white woman looking down the road | At the edge of the pans stands a woman of white salt, with a basket. She has no face any more. People have been taking pinches for luck. | a joke of the salters' | *mend*: care, spoken of, fair meeting; *pinch*: twist of salt, a small wish | - |
| savanna | **the hollow tree with a door** `judges_baobab` | a grey tree as wide as a house, with a door | The tree is as wide as a barn and has a door in it. Inside there is a round room, cool as a jug, and a bench all the way round the wall. | two who came out engaged | *sit*: rest; *settle*: a true answer | giant_tree (2) |
| savanna | **the road made by elephants** `elephants_road` | a dead straight trench to the skyline | A road goes through the red earth, dead straight, worn waist deep, and nobody made it but them. It goes to where the water used to be. | the oldest cow's | *follow*: water, deep roots; *tusk*: length of ivory, an ill omen | - |
| skyshard_reach | **the stone on a leash** `leashed_stone` | a rock in the sky, on a chain | A ship's chain comes up out of the ground and goes straight into the air. At the other end of it a rock as big as a barn is pulling, like a dog that has seen something. | a village's that bought some shade | *stay*: rest, stone calm; *walk*: light feet, a risk | skyshard_isle (1) |
| skyshard_reach | **the stairs to somebody's garden** `staircase_house` | stones rising in a curve to an apple tree in the air | Steps of floating stone go up, each no bigger than a tray, to an island with an apple tree on it. The third one is missing. There is a plank. | an old woman's with goats | *climb*: the way to 3 more, a risk; *apple*: rest, light feet | skyshard_isle (2) |
| steppe | **the row of poles where horses waited** `horse_poles` | nine posts in a row on empty grass | Nine poles stand in a line on the bare grass, each with a groove worn in it by a halter. There is no camp and no track. The grass round them is cropped short. | nine riders' who were asked to wait | *tie*: care, spoken of, safe passage; *sleep*: rest, the way to 1 more | - |
| steppe | **the drum left out for the thunder** `sky_drum` | a round table on a low rise, which is a drum | A drum as wide as a cart stands on the only rise for thirty miles. There is no stick. It is for the hail. | the tents' | *question*: storm sense; *strike*: clear head, a risk | - |
| taiga | **the bath house kept hot** `sauna_for_the_dead` | a red spark under the eaves, and steam | A small log house, black with smoke, stands by the frozen water. The stones are hot. There are birch twigs, and a towel, and a second towel. | the dead's, on the shortest day | *bathe*: rest, warm bones; *wood*: care, spoken of | hot_spring (1) |
| taiga | **the spruce with a cradle in it** `wolf_mother` | the blackest spruce, with something small hung in it | A cradle hangs in a black spruce, higher than a wolf can jump. There is fur in it. All the lower bark is worn away by something rubbing past. | a child's who smelt of wolf | *meat*: safe passage, for 3 copper; *fur*: wolf pelt, an ill omen | - |
| temperate_meadow | **the scarecrows' wedding** `scarecrow_wedding` | a crowd in its best clothes, standing in the barley | Two rows of scarecrows stand in the barley in their best clothes, all turned one way. The two at the front are holding hands. | a bride's whose hay was lost | *toast*: fair meeting; *restuff*: care, spoken of | - |
| temperate_meadow | **the last haystack** `hay_cathedral` | a golden loaf as high as a house | One haystack has been left standing, as big as a church, with a ladder to it. There is a dent in the top the size of two people. | whoever would rather not sleep at home | *night*: rest; *fork*: care, spoken of | - |
| tundra | **the forest** `one_tree` | a signboard and a rope fence, round nothing | There is a sign, in good carved letters: THE FOREST. Behind it stands one willow, as high as your knee. | the people's who are proud of it | *walk*: careful step; *shelter*: care, spoken of | - |
| tundra | **the red thread** `red_thread` | one red line ruled to the horizon | A red woollen line runs over the grey ground on knee-high pegs, straight as a rule, out to where the sky begins. It is tied with a bow. | a woman's who was ten steps from her door | *follow*: careful step; *mend*: care, spoken of | - |
| underdeep | **the stars under the ground** `glow_stair` | stars, where there cannot be any | The roof of this hall is out of reach of your torch. Put it out, and there are stars. They are very close, and some of them are moving. | a miner's who lay down to die | *dark*: rest, far dream; *name*: a small wish | cave_mouth (1) |
| underdeep | **the stone that is nearly touching** `slow_drop` | two pale points about to meet, and a child's chair | One spike of stone comes down from the roof and one comes up from the floor. There is room between them for a coin on its edge. | whoever will be there | *hold*: patience; *tally*: care, spoken of | cave_mouth (1) |
| warscar | **the harpsichord in the mud** `piano_field` | something gilded, with its lid up, among pikes | A harpsichord stands in the middle of the battlefield on three legs and a drum. It has been rained on for years. One key is clean. | a boy's who played for as long as he could | *key*: quiet dead; *wire*: rusted blade, an ill omen | battlefield (1) |
| warscar | **the line where the poppies stop** `poppy_line` | a red field that stops as if at a wall | The poppies come right up to a certain line and stop, as straight as a ruler. On the far side of it there is only grass. | a gardener's, or nobody's | *carry*: care, spoken of, humble heart; *helmet*: rusted blade, a risk | battlefield (1) |
| witchwood | **the council of lanterns** `gourd_council` | a ring of orange faces under black trees | Nineteen gourds with faces sit in a circle on the leaves. They are lit. There is one more place, and a knife, and a gourd with no face. | a witch's who outlived her friends | *carve*: ancestors' nod; *gossip*: the way to 2 more | witch_hut (1) |
| witchwood | **the house that has moved** `crooked_house` | a house nearer to the road than it was | A crooked little house stands across the path. There is a gap in the trees, a little way back, exactly the shape of it. It is out of breath. | the house's own | *in*: rest; *pot*: care, spoken of, witch's charm | witch_hut (2) |
<!-- /LIST -->

## The forms

<!-- FORMS -->
| Place | Its form |
| --- | --- |
| sc:bell_field | Two bent larches 9 m apart on a flower slope, a slack wire between them, forty bronze bells from thimble to bucket size, each swinging on its own time; gentians below, a grey peak behind |
| sc:chamois_stair | A pale limestone cliff with eight narrow grass ledges in a zigzag, a hollow of polished white rock salt at the top, hoof-worn edges, swallows under it |
| sc:tide_chapel | A white stone cell 3 m across on a black rock in turquoise shallows, a stepping causeway of flat stones, green weed on the lower half in a clean line, a brass cross gone the colour of the sea |
| sc:puffin_parliament | A green-capped sea stack, turf riddled with burrows, hundreds of puffins with orange beaks turning their heads together, thrift in pink cushions, surf far below |
| sc:glass_footprints | A flat sheet of pale grey tuff 14 m long among black cinders, two lines of bare footprints pressed 4 cm deep, the larger line deeper in its second half, low sun raking across them |
| sc:sulphur_garden | A warm black hollow with thirty small sulphur chimneys and crusts shaped like asters and coral, lemon to orange, thin steam lit from beneath, one real clay pot half buried |
| sc:listening_heads | Eleven hoodoos 4 to 7 m tall in bands of rose, cream and ash green, dark caprocks like hats, all leaning towards a bare circle 5 m wide, cracks in the clay running to the same point |
| sc:agate_log | A stone tree trunk 14 m long and 1.3 m thick lying on grey clay, broken into eleven drums, bark of brown stone, polished cut faces ringed in scarlet, honey yellow, violet and white crystal that catch the sun, a scatter of bright chips |
| sc:answering_hollow | A round grassy hollow 40 m across, a double ring of slender white birches with black eyes in the bark, gold leaves drifting in the still middle, a low wall with a gap across it |
| sc:letter_trees | Nine old birches in a row along a rise, bark crowded with stretched dark letters and hearts, some names underlined, a rusty knife left in a fork, yellow leaves on moss |
| sc:last_garden | A dry-stone square 8 m wide holding bright beans, marigolds and one apple tree, ash-violet soil up to the wall's very foot, a crooked hut, a striped cat |
| sc:clock_house | A leaning farmhouse with violet veins in its walls, one clean lit window: a laid table, five chairs, a steaming loaf, a clock with a still pendulum; grey dust thick everywhere else |
| sc:petal_weir | A low mossy timber weir in a clear brook, a slow raft of pink and white petals a hand deep behind it, cherry boughs meeting overhead, petals still falling, a duck's wake through them |
| sc:long_table | A 6 m trestle table in white cloth under old blossoming apple trees, thirteen places, mismatched silver and wooden cups, candles burning in daylight, one chair pulled out, no footprints in the petals |
| sc:pointing_arm | A ribbed green column cactus 10.5 m tall with three arms raised and one level arm 4 m long lashed to a propped pole, pink and yellow flowers on its crowns, a curve of nine small stone well heads with plank lids and notched sticks, a tenth with a sweep and bucket, blue agaves on pale ground |
| sc:long_race | Two lanes 14 m long edged with white pebbles on pale ground, a red ribbon between two painted posts at one end, a tortoise with a red number eleven steps from it and one with a blue number asleep among flowers, a red and white awning over three stepped benches, a slate of odds, a jar of stakes on a stool, flat prickly pears |
| sc:dew_mirror | A perfect 12 m disc of still water on a bare chalk ridge, white rim, short turf, the sky doubled in it, three sheep at the edge, nothing else to the horizon |
| sc:down_moon | A perfect ball of limewashed chalk 3.4 m across on the crown of a bare green ridge, faint rings where old coats have flaked, a groove of worn turf leading away on either side, a lime bucket and a long brush, wedges under it |
| sc:organ_cave | A bucket-wide blowhole in clifftop turf ringed with pink thrift, spray puffing out with each swell, the grass combed flat around it, a line of sea light below |
| sc:widows_benches | A grey stone bench 2 m long at a cliff's edge, three smooth hollows in the seat, sea pinks in the cracks, initials cut in the back, sunset straight ahead over open water |
| sc:rose_window | A translucent rose and blue crystal sheet 4 m tall and a hand thick, fractured into petals, standing alone on grey rock, its coloured caustics spread over 8 m of ground |
| sc:tuning_field | Sixty knee-high blue and rose crystal spires in loose rows on grey rock, faint glow pulsing in turn down each row, a small iron hammer on a flat stone, dust jumping in ring patterns |
| sc:drowned_light | A single hard shaft of sun 6 m wide in near-black mossy forest, a riot of foxgloves and grasses inside the bright circle only, motes and butterflies, a fallen giant's root plate at the edge |
| sc:moss_king | A reclining giant 12 m long under a coat of deep moss, features just readable, ferns for eyebrows, a birch between stone fingers, one shoulder rising out of the ground like a hill |
| sc:singing_slope | A clean 30 m crescent dune, razor crest, steep lee face in fine ripples with one long slide mark, sand smoking off the top, violet shade on one side *Best: dusk.* |
| sc:door_in_sand | A blue painted door in a carved frame standing alone on rippled sand, brass knocker, worn sill, a pot of dried paint and a brush in its shade, endless dunes behind |
| sc:flowering_boots | Some forty old leather boots of all sizes sunk to the ankle in glossy black mud in a straggling line 20 m long, tops full of yellow marsh marigolds and moss, laces trailing, one very small red pair side by side, brown water between |
| sc:butter_hole | A round inky pool 3 m wide in ochre sphagnum, twenty short pegs with tarred twine running down into it, a wooden ladle on a post, cotton grass in white tufts |
| sc:lace_lady | A pale stalk 3.5 m tall under a small green-brown pitted cap, a white lace skirt of open hexagons hanging from it to the ground in a bell 3 m wide, faint light inside, dark loam and small orange cups at the hem, slow flies |
| sc:post_office | A broad dead stump furred with glowing white mycelium, threads fanning 10 m across black soil like roots of light, small pulses running inwards along them, tiny orange cups on the rim |
| sc:returned_things | Seven flat grey boulders each balanced on a waisted stem of clear blue ice 0.8 to 1.6 m tall, set about in dirty snow, on them a broken ladder, a kettle, a snowshoe, a red hat, a fiddle without strings, a boot, a row of buttons; meltwater trickling between |
| sc:the_waltz | A snow-swept window of clear ice 3 m across, two figures frozen in mid-turn a metre below, a red skirt fanned out, hair loose, faint bubbles in a spiral, blue dark beneath |
| sc:eleven_shirts | A weathered post 5 m tall with four crossbars like a ship's yards on a bare heather ridge, eleven white shirts streaming level from it, each beating at its own time, wooden pegs, a smooth stone to stand on, low cloud behind |
| sc:two_crofts | Two low turf-roofed stone crofts joined at one squat chimney, one kept and one roofless, both hearths back to back with embers in each, purple heather to the door, a ram's skull on the lintel |
| sc:ladder_tree | An emergent kapok 45 m high with buttress roots like walls, three distinct belts of light, epiphyte gardens, orchids and lianas as ladders, macaws crossing the middle |
| sc:frog_choir | A square basin of carved mossy stone 5 m wide swallowed by roots, giant lily pads, dozens of tiny jewel-coloured frogs, a cracked stone serpent spouting a thread of water |
| sc:needle_bridge | Two green-capped limestone pinnacles 30 m tall, a living bridge of braided fig roots sagging between their shoulders, handrails of thinner roots, moss, mist and swiftlets far below |
| sc:basket_shop | A limestone needle 13 m tall and hardly 3 m thick, streaked grey and rust with ferns in its cracks, a green mop of trees on its head, a rope and pulley at the rim, a wide wicker basket at the foot beside a chalked slate, a bell on a string |
| sc:upside_down_boat | A tarred clinker hull 7 m long upturned on a reedy bank, a round-topped door, a crooked iron chimney, geraniums in a bailer, washing to a willow, mirror lake behind |
| sc:glass_shore | A pebble cove 12 m wide heaped with hollow glass balls from fist to head size in sea green, cobalt and amber, piled at the back and thinning to the waterline, each with a hard glint and a coloured shade, one wrapped in old net, a small hut's smoke across the water |
| sc:fog_harp | A harp frame 8.8 m tall of three grey laurel trunks on a mossy ridge, forty pale strings beaded with drops, bearded moss blowing from its neck, a hollowed log along the slanting foot leading to seven clay jars that grow in size, a stone basin brim full, tree ferns round it |
| sc:forty_parasols | Forty open umbrellas of oiled cloth in red, yellow, blue, plum and cream, waist high to head high, standing by their handles in deep moss in three loose rings round a small grey stone with an open umbrella carved on it, a gap in the rings towards the path, four blown over, ferns and fallen red camellias |
| sc:lamp_trees | Three great mangroves on arched stilt roots over still brown water, fireflies in every leaf pulsing in perfect time after dark, doubled in the channel, a boat-pole worn smooth *Best: night.* |
| sc:stilt_shrine | A gable-roofed doll-size shrine on four 3 m bamboo legs over green water, a thin ladder, steaming rice in a coconut shell, a clay figure smoking a pipe, faded ribbons, a broad saucer on a lower step |
| sc:stump_school | A sunny forest clearing with eleven low mossy oak stumps in rows facing a tall one, slates with ghost chalk marks, an iron bell in a branch, ferns coming up between |
| sc:borrowed_axe | A thick oak with an iron axe head swallowed by a lip of living bark, polished ash handle sticking out, one moth-eaten coat hung on it, a flat stone and crumbs beneath |
| sc:hour_graves | A slender four-sided obelisk of black stone 9 m tall with a gilt tip, twelve low white slabs laid round it in a half circle 14 m across, each with a number and a name, one long hard shadow like a clock hand across pale violet gravel |
| sc:kings_picnic | A small neat round barrow 2 m high among giants, worn seat on its crown, a ring of kitchen herbs gone wild, an iron ladle upright as a headstone, nine vast mounds beyond in purple dusk |
| sc:sharing_stone | A waist-high basalt pillar in turquoise water cut with fine notches and tiny signs, brass cups on chains, six little channels fanning out under date palms, blue tiles at the rim |
| sc:palm_of_debts | A huge leaning date palm with hundreds of coloured knotted cords hanging from its crown like rain, one red silk one, a ladder of pegs, tiled bench round the trunk, white doves |
| sc:combed_gold | Drifts of hair-thin golden volcanic glass up to a metre deep, combed by the wind into long parallel strands against jagged black glass, tufts streaming from every spike, a wooden comb and one torn glove on a ledge |
| sc:ember_nursery | A glowing orange fissure as long as a man in mirror-black glass, twenty clay pots round it from bare earth to full bloom to withered, red light under the petals, heat shimmer |
| sc:runaway_wheel | Five dry-stone terraces stepping up a hillside with silver olives on them, all five walls broken by one straight gap 1.6 m wide with the stones lying where they fell, a grey millstone 2.1 m across standing on edge at the foot, its rut behind it, one hand from the blue door of a small whitewashed house with a tiled roof |
| sc:noon_awning | A very old hollow olive with a trunk like wrung cloth and a round whitewashed bench about it, a square white canvas 5 m wide on four long poles beside it, a ring of bare red earth worn round the tree, a folding desk with an open ledger, a pen and an ink pot, a blue pillow, nine pairs of sandals in a row |
| sc:acorn_bank | A barkless silver pine trunk 9 m tall and 1.2 m through, covered in thousands of brown acorns fitted flush in rows like studs, a tarnished brass plate at eye level, chips and old cups heaped round its foot |
| sc:echo_saw | A small shingled mill over a clear granite stream, turning wheel, an empty saw bench with one flawless pale plank on it, two hats on two pegs, sawdust gone to moss, pine light through gaps |
| sc:hand_wall | A leaning red sandstone wall 9 m long and 4 m high under an overhang, crowded with some three hundred stencilled handprints in white, charcoal and ochre, small ones low and large ones high, clay bowls of dried paint on a ledge, warm bounced light |
| sc:long_swing | A leaning red sandstone fin 11 m tall with a jutting lip, two pale ropes hanging 9 m from it to a worn plank seat that swings in a slow wide arc, a scuffed hollow in the cream sand below, ropes spliced in many colours of new and old hemp |
| sc:stray_field | A raft of logs and packed reeds 9 m long, aground and tilted by a hand's breadth, black soil on top with bean poles, cabbages in rows and a line of tall sunflowers, a wattle fence, a painted gate, roots hanging over the edge into the mud |
| sc:silt_library | A long open reed hall on a mud bank with twelve tiers of clay tablets thumb-pressed with signs, a wet trough and reed pens, the lowest shelf half dissolved, green channels all around |
| sc:ship_of_birds | Sixteen weed-hung oak ribs 4 m tall curving from silver mud, thousands of white and black waders packed between them, mirror pools, samphire turning purple, a leaning stern post with a name |
| sc:salt_widow | A life-size figure in glistening white salt with a basket on her arm, worn smooth at the sleeve and cheek, crystals at the hem, square salt pans like windows full of sky, a rake beside her |
| sc:judges_baobab | A vast grey baobab 9 m through with a low wooden door in its trunk, a round hollow lit from a hole high above, a polished earthen bench circling it, one big clay jar, bats asleep like fruit |
| sc:elephants_road | A smooth trench 3 m wide and waist deep through red soil and gold grass, running straight to the skyline, giant round prints in dried mud, marula stones, a polished rubbing boulder beside it |
| sc:leashed_stone | A mossy boulder 6 m across hanging 9 m up, straining at a taut ship's chain that slants from a great iron ring in the bedrock, slow tugs running down the links, dust and pebbles drifting upwards from it, a faded ribbon, a round cold shade on the grass |
| sc:staircase_house | Fourteen slowly bobbing flat stones rising in a curve to an isle 15 m wide and 20 m up, one gap bridged by a fresh plank, an apple tree, a goat looking over the rim, dangling roots with drops |
| sc:horse_poles | Nine weathered hitching poles in an exact row on endless silver grass, halter grooves and horsehair caught in the splinters, short-cropped turf in nine half circles, one blue silk scarf |
| sc:sky_drum | A horsehide drum 2.5 m wide on carved legs atop a lone low rise, painted sun and horses faded by hail, dents all over it, ribbons, storm light and a huge flat horizon |
| sc:sauna_for_the_dead | A squat sooty log cabin half under snow with a red glow in one tiny window, steam from the eaves, a hole cut in the ice and a ladder, bare footprints in the snow going one way |
| sc:wolf_mother | A towering near-black spruce under snow with a birch-bark cradle hung 3 m up on leather straps, grey fur lining, a ring of deep wolf tracks, the trunk polished at shoulder height |
| sc:scarecrow_wedding | Twenty-two straw figures 1.6 m tall in faded good coats, hats and skirts, two rows either side of a trodden aisle in ripe barley, bride and groom at the head with stuffed gloves pinned together, her veil lifting in the wind, a crow on most shoulders |
| sc:hay_cathedral | A golden haystack 6 m high shaped like a loaf with a thatched cap, a ladder, a hollow on top, a cat in a nook at its foot, swallows, a mown field in stripes under a big evening sky *Best: dusk.* |
| sc:one_tree | A carved driftwood signboard and a rope fence round one gnarled willow 50 cm tall, lichen in pinks and greys to a ruler-straight horizon, a huge pale sky, a snowy owl |
| sc:red_thread | A taut red wool line at knee height on two dozen driftwood pegs running dead straight across grey and rust lichen, frayed ends blown all one way, a bow at the near post, a basket of red balls under a flat stone, nothing else in sight |
| sc:glow_stair | A cavern dome 12 m high covered in blue-green glow-worms in drifts like constellations, silk threads with beads of light, a black still floor pool doubling them, a rusty lamp set down neatly |
| sc:slow_drop | A pale banded stalactite and stalagmite each 3 m long, tips a finger apart, one shining drop, a small carved child-size chair facing them with a cushion of moss, tally marks along the wall |
| sc:piano_field | A warped gilded harpsichord propped on a drum amid craters and broken pikes, poppies through the pedals, one ivory key worn clean, crows on a snapped flagpole, thin rain light |
| sc:poppy_line | A dead straight border across a rolling scarred field, dense scarlet poppies on one side and plain green grass on the other, rusted helmets half sunk along it, one spade upright |
| sc:gourd_council | Nineteen carved orange gourd lanterns with very different faces in a ring under crooked black trees, warm flickering light on fallen orange leaves, a blank gourd, a small bright knife, a stool *Best: night.* |
| sc:crooked_house | A bent black timber cottage 5 m tall leaning over a leaf-strewn track, bird-like root feet tucked under its porch, one round lit window like an eye, drag marks behind it, smoke in a question mark |
<!-- /FORMS -->
## Not proved

- **Frames: llvmpipe / NOT GPU-verified.** The shapes were looked at in a software render, alone, under a plain sun; never in the country, never on a GPU.
- Which places were reached by keys, on foot, in the saddle and by night: STATUS_Y. The others are proved by rule: that they stand, on fit ground
  of their own biome, and that each act does what its data says.
- `underdeep` and `warscar` have places, but no country page is of those biomes today, so they are not met yet; the same holds for
  any biome a region does not lay out.
