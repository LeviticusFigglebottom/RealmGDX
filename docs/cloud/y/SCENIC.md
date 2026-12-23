# Scenic places and their stories, by biome (cloud Y, INBOX_Y 2026-12-22 evening, SLICE_PLAN row 3)

74 places, two for each of the 37 biomes, each with a title, a sight, a tale, two acts of its own and a form. No two share a
line, a tale, a form or an outcome (`test_wild_scenic` SC1).

- **Words**: `tools/scenic/places_a.txt`, `places_b.txt`; `build_scenic.py` writes `data/surfacing/scenic.json` from them (`--check` in SC5).
- **Where**: only with the country on (`REALM_REGION=1`). `WildCountry.add_scenic` sets both places of each biome the country has
  once, on that biome's own ground, last of all, so that the roads' rhythm and the dens stay exactly as they were. They
  lie off the roads: a detour. A country shows only the biomes it has.
- **What he does there**: the look tells the tale and marks the nearest place he has not found. One act gives rest, a boon or
  care (a place looked after is spoken of in town); the other is often a taking, with a price: an ill omen, a hurt, or the
  place bare for days. The effects are those the wild places had; nothing new to learn.

## The forms

All 74 are built (`game/world/wild/scenic/`): `scenic_forms_a|b|c.gd`, one function a place, on the nature lane's mesh toolkit (`fine_mesh.gd`, `nature_pieces.gd`) with
`scenic_kit.gd` over it; colours by role from `data/themes/fantasy/lands/scenic_palette.json`. `ScenicView` stands those within 230 m of him, one at a time, built on a
worker, solids too; the open side turns to the nearest road. Forms with open water look for level ground first. 1 900 to 39 400 triangles, 7 to 110 ms to make.

Pictures: `scenic/forms_1.jpg`, `forms_2.jpg`, `forms_3.jpg`, `forms_night.jpg` (**software Vulkan / NOT GPU-verified**, on a bare plane, the grey pillar is 1.75 m high). Make them again:
`godot --path game --script res://world/wild/scenic/tools/scenic_studio.gd -- out=<dir> [only=a,b] [hour=night|low] [side=40]`.

**The lead, look and nature: please judge them in the country.** What to look for first: whether the coloured ground under a form (`patch`) meets the biome's own ground well; whether
tufts and trees of the country grow through a form (nothing clears them yet); the big ones on real slopes (`white_hand`, `singing_slope`, `ladder_town`, `needle_bridge`).

Known to be weak: `widows_benches` (its sea reads as a lake), `horse_poles` and `piano_field` (low, the harpsichord is lost from afar), `moss_king` (the face reads only in profile), `poppy_line`
(ends as a rectangle), `black_mirror` (a painted reflection). Nothing moves: the ring does not breathe, the mill wheel stands, the lamp trees do not pulse. Mist, steam and light shafts want a
translucent material. Sounds wanted (AU): bells (`bell_field`), the blowhole's note, the booming dune, frogs that begin one by one, the harp.

<!-- LIST -->
| Biome | Place | Its form, as ordered |
| --- | --- | --- |
| alpine | **the field of bells** `sc:bell_field` | Two bent larches 9 m apart on a flower slope, a slack wire between them, forty bronze bells from thimble to bucket size, each swinging on its own time; gentians below, a grey peak behind |
| alpine | **the chamois stair** `sc:chamois_stair` | A pale limestone cliff with eight narrow grass ledges in a zigzag, a hollow of polished white rock salt at the top, hoof-worn edges, swallows under it |
| archipelago | **the chapel the sea keeps** `sc:tide_chapel` | A white stone cell 3 m across on a black rock in turquoise shallows, a stepping causeway of flat stones, green weed on the lower half in a clean line, a brass cross gone the colour of the sea |
| archipelago | **the puffin parliament** `sc:puffin_parliament` | A green-capped sea stack, turf riddled with burrows, hundreds of puffins with orange beaks turning their heads together, thrift in pink cushions, surf far below |
| ashlands | **the footprints in the ash** `sc:glass_footprints` | A flat sheet of pale grey tuff 14 m long among black cinders, two lines of bare footprints pressed 4 cm deep, the larger line deeper in its second half, low sun raking across them |
| ashlands | **the yellow garden** `sc:sulphur_garden` | A warm black hollow with thirty small sulphur chimneys and crusts shaped like asters and coral, lemon to orange, thin steam lit from beneath, one real clay pot half buried |
| badlands | **the listening heads** `sc:listening_heads` | Eleven hoodoos 4 to 7 m tall in bands of rose, cream and ash green, dark caprocks like hats, all leaning towards a bare circle 5 m wide, cracks in the clay running to the same point |
| badlands | **the ribs in the hillside** `sc:giants_cradle` | Eight brown fossil ribs 5 m high curving out of a cream and red clay bank, a second skeleton no longer than a cart curled inside them, soft dust floor, a hawk's nest of white sticks |
| birch_hills | **the hollow that answers** `sc:answering_hollow` | A round grassy hollow 40 m across, a double ring of slender white birches with black eyes in the bark, gold leaves drifting in the still middle, a low wall with a gap across it |
| birch_hills | **the trees with letters on** `sc:letter_trees` | Nine old birches in a row along a rise, bark crowded with stretched dark letters and hearts, some names underlined, a rusty knife left in a fork, yellow leaves on moss |
| blighted_land | **the one green garden** `sc:last_garden` | A dry-stone square 8 m wide holding bright beans, marigolds and one apple tree, ash-violet soil up to the wall's very foot, a crooked hut, a striped cat |
| blighted_land | **the house where it is four o'clock** `sc:clock_house` | A leaning farmhouse with violet veins in its walls, one clean lit window: a laid table, five chairs, a steaming loaf, a clock with a still pendulum; grey dust thick everywhere else |
| blossom_vale | **the weir of petals** `sc:petal_weir` | A low mossy timber weir in a clear brook, a slow raft of pink and white petals a hand deep behind it, cherry boughs meeting overhead, petals still falling, a duck's wake through them |
| blossom_vale | **the table under the trees** `sc:long_table` | A 6 m trestle table in white cloth under old blossoming apple trees, thirteen places, mismatched silver and wooden cups, candles burning in daylight, one chair pulled out, no footprints in the petals |
| chalk_downs | **the mirror pond** `sc:dew_mirror` | A perfect 12 m disc of still water on a bare chalk ridge, white rim, short turf, the sky doubled in it, three sheep at the edge, nothing else to the horizon |
| chalk_downs | **the white hand** `sc:white_hand` | A 40 m open hand cut through green turf to bright chalk on a steep slope, crisp edges but for one blurred finger, wooden pegs, seen whole only from across the valley |
| coastal_cliffs | **the cliff that sings** `sc:organ_cave` | A bucket-wide blowhole in clifftop turf ringed with pink thrift, spray puffing out with each swell, the grass combed flat around it, a line of sea light below |
| coastal_cliffs | **the bench at the end of the land** `sc:widows_benches` | A grey stone bench 2 m long at a cliff's edge, three smooth hollows in the seat, sea pinks in the cracks, initials cut in the back, sunset straight ahead over open water |
| crystal_barrens | **the window with no church** `sc:rose_window` | A translucent rose and blue crystal sheet 4 m tall and a hand thick, fractured into petals, standing alone on grey rock, its coloured caustics spread over 8 m of ground |
| crystal_barrens | **the tuning field** `sc:tuning_field` | Sixty knee-high blue and rose crystal spires in loose rows on grey rock, faint glow pulsing in turn down each row, a small iron hammer on a flat stone, dust jumping in ring patterns |
| deepwood | **the well of light** `sc:drowned_light` | A single hard shaft of sun 6 m wide in near-black mossy forest, a riot of foxgloves and grasses inside the bright circle only, motes and butterflies, a fallen giant's root plate at the edge |
| deepwood | **the sleeper under the moss** `sc:moss_king` | A reclining giant 12 m long under a coat of deep moss, features just readable, ferns for eyebrows, a birch between stone fingers, one shoulder rising out of the ground like a hill |
| desert_dunes | **the dune that booms** `sc:singing_slope` | A clean 30 m crescent dune, razor crest, steep lee face in fine ripples with one long slide mark, sand smoking off the top, violet shade on one side *Best: dusk.* |
| desert_dunes | **the door in the sand** `sc:door_in_sand` | A blue painted door in a carved frame standing alone on rippled sand, brass knocker, worn sill, a pot of dried paint and a brush in its shade, endless dunes behind |
| fen | **the lanterns nobody lights** `sc:lantern_row` | Eleven leaning tarred posts in a curve over still black water, an iron lantern on each with a small green flame that has no wick, mist at knee height, rotten planks between them |
| fen | **the bog's larder** `sc:butter_hole` | A round inky pool 3 m wide in ochre sphagnum, twenty short pegs with tarred twine running down into it, a wooden ladle on a post, cotton grass in white tufts |
| fungal_forest | **the ring that breathes** `sc:breathing_ring` | A ring of seven teal caps 2 m wide on pale stems, lamellae glowing faintly, all swelling and settling in one slow rhythm, blue motes puffing out on the outbreath, soft dark loam |
| fungal_forest | **the stump where it knows things** `sc:post_office` | A broad dead stump furred with glowing white mycelium, threads fanning 10 m across black soil like roots of light, small pulses running inwards along them, tiny orange cups on the rim |
| glacier | **the blue hall in the ice** `sc:blue_nave` | A smooth meltwater arch 5 m high and 20 m deep in glowing blue ice, scalloped walls with bubbles in lines, a carved bench tilted by the ice's movement, one clear drip |
| glacier | **the dancers in the ice** `sc:the_waltz` | A snow-swept window of clear ice 3 m across, two figures frozen in mid-turn a metre below, a red skirt fanned out, hair loose, faint bubbles in a spiral, blue dark beneath |
| highland_moor | **the cairn that grows** `sc:cairn_of_names` | A rough cone of grey stones 5 m high on a bare heather ridge, one white stone near the top, a dark handhold worn round it at waist height, mist lying below |
| highland_moor | **the wall between two hearths** `sc:two_crofts` | Two low turf-roofed stone crofts joined at one squat chimney, one kept and one roofless, both hearths back to back with embers in each, purple heather to the door, a ram's skull on the lintel |
| jungle | **the tree with three weathers** `sc:ladder_tree` | An emergent kapok 45 m high with buttress roots like walls, three distinct belts of light, epiphyte gardens, orchids and lianas as ladders, macaws crossing the middle |
| jungle | **the pool of small bells** `sc:frog_choir` | A square basin of carved mossy stone 5 m wide swallowed by roots, giant lily pads, dozens of tiny jewel-coloured frogs, a cracked stone serpent spouting a thread of water |
| karst | **the thread between two towers** `sc:needle_bridge` | Two green-capped limestone pinnacles 30 m tall, a living bridge of braided fig roots sagging between their shoulders, handrails of thinner roots, moss, mist and swiftlets far below |
| karst | **the hole where the river goes** `sc:river_goes_home` | A clear stream 4 m wide sliding over a smooth lip into a round black shaft hung with ferns, a rainbow in the spray, a carved warning post, wet stone polished like a shoulder |
| lakeland | **the house that was a boat** `sc:upside_down_boat` | A tarred clinker hull 7 m long upturned on a reedy bank, a round-topped door, a crooked iron chimney, geraniums in a bailer, washing to a willow, mirror lake behind |
| lakeland | **the island of grey judges** `sc:heron_court` | An islet 15 m across crowned with three bare white-streaked trees, big stick nests, thirty grey herons on one leg facing the same way, lilies all round, a plank for the plaintiff |
| mangrove | **the trees that beat like a heart** `sc:lamp_trees` | Three great mangroves on arched stilt roots over still brown water, fireflies in every leaf pulsing in perfect time after dark, doubled in the channel, a boat-pole worn smooth *Best: night.* |
| mangrove | **the grandmother on stilts** `sc:stilt_shrine` | A gable-roofed doll-size shrine on four 3 m bamboo legs over green water, a thin ladder, steaming rice in a coconut shell, a clay figure smoking a pipe, faded ribbons, a broad saucer on a lower step |
| mixed_forest | **the school of stumps** `sc:stump_school` | A sunny forest clearing with eleven low mossy oak stumps in rows facing a tall one, slates with ghost chalk marks, an iron bell in a branch, ferns coming up between |
| mixed_forest | **the axe in the oak** `sc:borrowed_axe` | A thick oak with an iron axe head swallowed by a lip of living bark, polished ash handle sticking out, one moth-eaten coat hung on it, a flat stone and crumbs beneath |
| necropolis_plain | **the street where they are at home** `sc:street_of_lamps` | A straight 40 m lane between twenty small mausoleums built like cottages, doorsteps, shutters and iron lamps, some lit, long shadows under a low violet sun, swept gravel |
| necropolis_plain | **the barrow with the long view** `sc:kings_picnic` | A small neat round barrow 2 m high among giants, worn seat on its crown, a ring of kitchen herbs gone wild, an iron ladle upright as a headstone, nine vast mounds beyond in purple dusk |
| oasis | **the stone with a hundred notches** `sc:sharing_stone` | A waist-high basalt pillar in turquoise water cut with fine notches and tiny signs, brass cups on chains, six little channels fanning out under date palms, blue tiles at the rim |
| oasis | **the tree hung with knots** `sc:palm_of_debts` | A huge leaning date palm with hundreds of coloured knotted cords hanging from its crown like rain, one red silk one, a ladder of pegs, tiled bench round the trunk, white doves |
| obsidian_fields | **the glass that is slow** `sc:black_mirror` | A vertical sheet of flawless black volcanic glass 3 m high in a jagged flow, a perfect dark reflection of the sky and a thin orange seam at its foot, a razor and a dry bowl on a ledge |
| obsidian_fields | **the warm crack** `sc:ember_nursery` | A glowing orange fissure as long as a man in mirror-black glass, twenty clay pots round it from bare earth to full bloom to withered, red light under the petals, heat shimmer |
| pine_upland | **the saint in the pine** `sc:resin_saint` | A massive old pine with a fall of clear golden resin 2 m tall over a hollow, a little wooden figure and a bee held inside, sun coming through from behind, needles and pale granite |
| pine_upland | **the sawmill with no saw** `sc:echo_saw` | A small shingled mill over a clear granite stream, turning wheel, an empty saw bench with one flawless pale plank on it, two hats on two pegs, sawdust gone to moss, pine light through gaps |
| redrock_canyon | **the town with the ladders drawn up** `sc:ladder_town` | A sandstone alcove 30 m up a banded red cliff holding two dozen neat square houses with dark windows, ladders hanging just out of reach, corn cobs on a sill, a ribbon of green river below |
| redrock_canyon | **the two stones that lean** `sc:the_kiss` | Two banded sandstone fins 25 m tall curving to within a hand of each other at the top, a sliver of blue sky, kite tails caught in the gap, warm bounced light on cream sand below |
| river_delta | **the tower that stands in the river** `sc:drowned_bell` | A tiled bell stage standing 3 m clear of a wide brown channel, a green bronze bell, swallows' nests under every beam, roof ridges just visible under the water, papyrus on both banks |
| river_delta | **the library of mud** `sc:silt_library` | A long open reed hall on a mud bank with twelve tiers of clay tablets thumb-pressed with signs, a wet trough and reed pens, the lowest shelf half dissolved, green channels all around |
| salt_marsh | **the ship full of birds** `sc:ship_of_birds` | Sixteen weed-hung oak ribs 4 m tall curving from silver mud, thousands of white and black waders packed between them, mirror pools, samphire turning purple, a leaning stern post with a name |
| salt_marsh | **the woman made of salt** `sc:salt_widow` | A life-size figure in glistening white salt with a basket on her arm, worn smooth at the sleeve and cheek, crystals at the hem, square salt pans like windows full of sky, a rake beside her |
| savanna | **the hollow tree with a door** `sc:judges_baobab` | A vast grey baobab 9 m through with a low wooden door in its trunk, a round hollow lit from a hole high above, a polished earthen bench circling it, one big clay jar, bats asleep like fruit |
| savanna | **the road made by elephants** `sc:elephants_road` | A smooth trench 3 m wide and waist deep through red soil and gold grass, running straight to the skyline, giant round prints in dried mud, marula stones, a polished rubbing boulder beside it |
| skyshard_reach | **the rain that goes up** `sc:rain_from_below` | A still round pool 6 m wide from which slow bright drops rise in columns to a floating rock overhead trailing roots, a tin cup inverted on a tall pole, rings on the water closing inwards |
| skyshard_reach | **the stairs to somebody's garden** `sc:staircase_house` | Fourteen slowly bobbing flat stones rising in a curve to an isle 15 m wide and 20 m up, one gap bridged by a fresh plank, an apple tree, a goat looking over the rim, dangling roots with drops |
| steppe | **the row of poles where horses waited** `sc:horse_poles` | Nine weathered hitching poles in an exact row on endless silver grass, halter grooves and horsehair caught in the splinters, short-cropped turf in nine half circles, one blue silk scarf |
| steppe | **the drum left out for the thunder** `sc:sky_drum` | A horsehide drum 2.5 m wide on carved legs atop a lone low rise, painted sun and horses faded by hail, dents all over it, ribbons, storm light and a huge flat horizon |
| taiga | **the bath house kept hot** `sc:sauna_for_the_dead` | A squat sooty log cabin half under snow with a red glow in one tiny window, steam from the eaves, a hole cut in the ice and a ladder, bare footprints in the snow going one way |
| taiga | **the spruce with a cradle in it** `sc:wolf_mother` | A towering near-black spruce under snow with a birch-bark cradle hung 3 m up on leather straps, grey fur lining, a ring of deep wolf tracks, the trunk polished at shoulder height |
| temperate_meadow | **the gate that stays where it was** `sc:hedge_door` | A silver-grey five-bar gate alone in deep hay, three trodden paths meeting at it and parting beyond, a worn latch, buttercups, a robin, thatch and elm trees far off |
| temperate_meadow | **the last haystack** `sc:hay_cathedral` | A golden haystack 6 m high shaped like a loaf with a thatched cap, a ladder, a hollow on top, a cat in a nook at its foot, swallows, a mown field in stripes under a big evening sky *Best: dusk.* |
| tundra | **the forest** `sc:one_tree` | A carved driftwood signboard and a rope fence round one gnarled willow 50 cm tall, lichen in pinks and greys to a ruler-straight horizon, a huge pale sky, a snowy owl |
| tundra | **the harp for the lights** `sc:aurora_strings` | Twelve curved mammoth ribs 3 m tall in a fan on bare tundra strung with pale gut, little stone weights turning, snow in the strings, green curtains of light above after dark *Best: night.* |
| underdeep | **the stars under the ground** `sc:glow_stair` | A cavern dome 12 m high covered in blue-green glow-worms in drifts like constellations, silk threads with beads of light, a black still floor pool doubling them, a rusty lamp set down neatly |
| underdeep | **the stone that is nearly touching** `sc:slow_drop` | A pale banded stalactite and stalagmite each 3 m long, tips a finger apart, one shining drop, a small carved child-size chair facing them with a cushion of moss, tally marks along the wall |
| warscar | **the harpsichord in the mud** `sc:piano_field` | A warped gilded harpsichord propped on a drum amid craters and broken pikes, poppies through the pedals, one ivory key worn clean, crows on a snapped flagpole, thin rain light |
| warscar | **the line where the poppies stop** `sc:poppy_line` | A dead straight border across a rolling scarred field, dense scarlet poppies on one side and plain green grass on the other, rusted helmets half sunk along it, one spade upright |
| witchwood | **the council of lanterns** `sc:gourd_council` | Nineteen carved orange gourd lanterns with very different faces in a ring under crooked black trees, warm flickering light on fallen orange leaves, a blank gourd, a small bright knife, a stool *Best: night.* |
| witchwood | **the house that has moved** `sc:crooked_house` | A bent black timber cottage 5 m tall leaning over a leaf-strewn track, bird-like root feet tucked under its porch, one round lit window like an eye, drag marks behind it, smoke in a question mark |
<!-- /LIST -->

## Not proved

- Not seen on a GPU, nor in the country at all: only in the studio.
- Played by keys: see STATUS_Y for which place, on which seed. The others are proved by rule: that they stand, on fit ground
  of their own biome, and that each act does what its data says.
- `underdeep` and `warscar` have places, but no country page is of those biomes today, so they are not met yet; the same holds for
  any biome a region does not lay out.
