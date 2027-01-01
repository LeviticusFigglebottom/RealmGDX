# The same place twice (cloud Y, 1 January 2027)

The lead: a place met twice in one country, or in a second journey, must differ by land and people: place, people, tale and end, not only by name.

## 1. What was the same, before this work
**Counted** (`game/tests/wild/tools/place_people_count.gd`): 20 new journeys, 16 in the country that new journeys have, over all six worlds, and 4 in the wide one; the valley's own places, the design's and the dungeons' mouths; dens and hunting grounds are NOT counted.

| kind | places | in journeys of 20 | twice or more in one | the three tales read alike, word for word | the same form in another people's land (same seed) |
|---|---|---|---|---|---|
| standing stones | 70 | 20 | 18 | 27 to 28 % | 100 % |
| hermit | 68 | 19 | 13 | 16 to 17 % | 74 to 83 % |
| waterfall grotto | 54 | 20 | 20 | 22 to 29 % | 100 % |
| abandoned mine | 53 | 20 | 11 | 33 to 37 % | not measured |
| cave mouth | 50 | 20 | 14 | 18 to 19 % | not measured |
| wayshrine | 45 | 20 | 10 | 67 % | 87 to 94 % |
| sacrificial altar | 44 | 17 | 10 | not measured | not measured |
| hanging tree | 42 | 14 | 6 | not measured | not measured |
| tor | 42 | 17 | 9 | 46 to 57 % | 100 % |
| barrow | 40 | 17 | 10 | 11 to 16 % | not measured |

Alike by words: runs of five words that stand in both tales (the key's own words count too). Alike by form: voxels, the earth under the place counts too, so the figures are on the high side. With ANOTHER seed the grotto is still 70 % and the tor 62 % the same, the other measured ones 9 to 22 %. **For NATURE: grotto and tor are the two whose bodies hardly differ.** The fairy ring (36) is eleventh.

Word for word the same everywhere, whatever the land: the key's words, what people say of the place, the tale, both ends, what one carries away, the town's words. Of the land only the colours changed.
- **A second journey began with the same tale as the first,** at every one of the 88 kinds: the first place always told tale 0.
- **Whoever stood at a place wore the clothes of the town he had last walked in,** not of the land.

## 2. What is changed for all 88 kinds
- The first of the three tales is the journey's own (`PlaceMoments.first_tale`): another for each seed and kind, by chance a third each. After it the one told least in this country. What an older save has told stays as it is.
- Who stands at a place is dressed by the people in whose land it lies (`PoiBodyStand.dressed`), dwellers and the moments' people.
- **A people's own tale** (`peoples` in a kind's file): the first place of the kind in that people's land tells it; the second there tells one of the three. Saved as 100 and up (`peoples` in `_moments.json`: add at the end only, never move one). `as` says which of the three it is played as.
- **The people's mark** (`moment_marks.gd`) beside a place that tells its people's own tale: rune stone, rag thorn, dike lantern, mile stone, guest jar, anvil stone, cairn with a blue cloth, hoop with a pumpkin, carved post. Each in three states: before, and after the one or the other end.
- The Hearthfolk have no own tales: the three of every land are theirs.

## 3. As built
**Hermit** (`hermit_cottage`): nine guides, four ways to be taken there, nine things at the end.
| people | guide and way | what lies there | ends: told / kept |
|---|---|---|---|
| Fjordfolk | musk ox, at a distance | an outlaw's stone, 3 strokes and 26 | inside the law / one more stroke |
| Clans | sheepdog, drives HIM | two cups at a well, of two feuding marks | both go home / the hunt goes on |
| Fenfolk | a bittern nobody sees, calls | 14 pair of clogs, the height of the flood | who opened the sluice / a biscuit |
| Imperials | census mule, goes while he stands | tablets: one soul unaccounted for | he himself / larks, estimated |
| Wellfolk | pale camel, far ahead | a dry well that is not dry | the first water / a fourth day |
| Forgefolk | blind pit mule, drives him | a bridge's link, feared bad | it rings true / nobody looks down |
| Horse Clans | grey mare, fast | an oiled saddle | at a walk / a good house |
| Hedgefolk | cat, goes while he stands | a jar with a name in it | Tobias / nobody's name |
| Canopy Kin | monkey with his button | a half hewn canoe, nine paddles | floods tie no knots / the verse to its end |

**Altar** (`sacrificial_altar`): nine laws of how those on the floor go when he goes, each board worked out by search (5 to 10 steps).
| people | who | law | ends |
|---|---|---|---|
| Fjordfolk | three gods on runners | slide till something stops them | own up / ask the gods how it was |
| Clans | two and two in plaids | half with him, half against him | "my grandfather began it" / one road down |
| Fenfolk | three men of reeds | always one step late | leave her with them / ask their names |
| Imperials | four of the lost Fifth | all or none, in a square | dismissed with honour / posted home |
| Wellfolk | three with jars | two flags to his one | drink / take it to the next well |
| Forgefolk | two founders of stone | pushed, one at a time | the chord / leave them to their game |
| Horse Clans | four felt mothers | a quarter sunwise of his way | let them stay / carry them along |
| Hedgefolk | four scarecrows | left for right | say nothing / thank it out loud |
| Canopy Kin | five children in bird masks | each where the last one stood | lift the little one out / down the river |

**Ossuary:** the brother who is dead and does not know it has one sign from the first: beside him stands his supper, full to the brim, with a brown leaf on it.

## 4. How one is made
Worked example: the hermit (`hermit_cottage.json` under `peoples`, `.gd`, `_lies.gd`, its walkthrough). Each people's tale differs in the doing (four ways or more over the nine), in what stands there before and after, in tale and ends. Tests: data PD10 (who is told what, and when), PD11 (no more than 22 % alike with any other tale; planted: names alone changed); the stage plays them by name: `test_place_moments_stage.gd -- kinds=hermit_cottage tales=own` (or `fjordfolk,clanfolk`, or `all`), each in its own people's land. Pictures: `moment_shots.gd -- kinds=... views=1 tale=own`. Traps:
- `reads()` counts the file's own `words` too: a default word a tale does not use is set to "" in its row. PD5 wants every word a script says for every tale: a new one needs a default in the file.
- `rule()` takes the row before the file AND before the valley's own `rules`: never put `socket_z` of the standing stones in a row.
- Stone and timber come out nearly black: tone 1.5 to 1.9.
- Items: `tools/moments/moment_items.py --write` after every join.
- A stage takes over 3 GB: three at once on 15 GB, not four.

## 5. Designed, not built: standing stones and tor
**Standing stones.** A row word `goes` in the script, and the three counts as a number `counts`; `standing_stones_lies.gd` for the walker and the thing beside the hole. The number of stones varies by seed: no line may name it. `looks()` follows the camera, so walking backwards while watching works.

| people | how it goes | tale and what stands there | ends: home / loose |
|---|---|---|---|
| Fjordfolk | only while he walks; running loses the stroke | the ring is a ship; a seasick rower; an oar | takes his bench / a sea mark ashore |
| Clans | only while looked at | the bride from over the hill, never counted; a plaid | "You are ours" / where she sees her mother's glen |
| Fenfolk | slides away from him, sinks if left | one stone too many delivered, 400 years of shame; sledge, label | it was a gift / turned to the hills |
| Imperials | read a row's numbers, find the second III | the surveyor's daughter; 19 inspectors: "not yet removed" | entered by name / "could not be found" |
| Wellfolk | pour water, it comes from cup to cup | the last of the caravan, who gave his water away | drinks first / walks behind the caravans |
| Forgefolk | lean left and right in turn | the piece of mountain that came up with the shift | the name One More / goes to see the sun |
| Horse Clans | goes away from him; running makes it sit | an ass among the famous horses; halters | a rope halter beside the silver / to the thistles |
| Hedgefolk | tap her without looking at her | a child still hiding, 112 years | "You have won. Supper." / nobody has found her yet |
| Canopy Kin | the old way, faster and nearer | a childless woman without a name; the spare yellow cloth | Aunt-of-Everybody / minds the children |

**Tor.** A second end, `left`, last in the list so that saves keep theirs: a card while his arm is still inside (`take` gives `reached`, `leave` gives `left`); the three general tales need it too (a coin pushed in beside the tooth; a glove left to the adders; the list pushed back unread). A row word `way`; `tor_lies.gd`, drawn on the stone so that it rocks with it (its local -z is his side).

| people | way | tale and what stands there | ends: reached / left |
|---|---|---|---|
| Fjordfolk | slow swing, 5 pushes | oath rings of two brothers who no longer speak | each on the other's gate / his own regret left there |
| Clans | knock once, rest, twice (the pattern stands in the key's words) | two old women over a feud: "the kettle's on" | carries the kettle over / knocks good night |
| Fenfolk | hold against it until it stands | the dead watchman's wedge; clay pipe | wedge in, they sleep / to a new watcher |
| Imperials | carry up 3 lead weights | petitions to the god; a boy's about ducks | ducks for him at 71 / all stamped SEEN |
| Wellfolk | sit still opposite an old man | forty years' lawsuit, the other has died | tells her side / gets down first |
| Forgefolk | twice, rest, once | hammers of smiths who gave it up, one unused | to the baker / struck once and put back |
| Horse Clans | stamp at the foot, be up before it stops nodding | the race on foot; an old woman's rag | rag below hers / above hers |
| Hedgefolk | one push to each swing | a fairy mother awake 300 years | rocks till morning / shows her how |
| Canopy Kin | carry up 2 gourds, running spills them | Old Frog, whom everybody only asks for rain | asks for rain / asks how he is |

## 6. Begun: the abandoned mine (`claude/cloud-y-twice-b`, WIP, never compiled)
Six ways by the row's `work`: code, echo, beat, draw, weigh, still; everything drawn (`abandoned_mine_lies.gd`). Words written for four: Fjordfolk (draw; a table for two with one bowl; the horn blew for dinner / it was war), Clans (echo; two stakes with plaids; one rope to each / tied back to back), Fenfolk (beat; a trestle under sacking; laid out / sunk again), Imperials (weigh; bronze weights; PAID IN FULL / the weight was false). To write: Wellfolk (still; salt and a burnt loaf), Forgefolk (code 1 up, 2 down, 3 hold; the sister's boots), Horse Clans (draw, runs at the bell; the man hiding from the sky), Hedgefolk (echo, one fewer; the OPEN sign), Canopy Kin (beat, the fourth is the frog's; the unclaimed grandmother). The walkthrough knows only the code yet; it must also check `WORDS[way]`, for the data test does not see `line("...")`.

## 7. Designed: the cave mouth
Ways: `fit` in order of rank (Imperials), `walk` (the outline sets off and he keeps his shadow in it: Fjordfolk, Wellfolk, Horse Clans; Forgefolk by growing), `shape` (the key changes his shadow's figure: Clans, Canopy Kin), `back` (they move only behind his back: Fenfolk, Hedgefolk). Tales: the one who stayed home with a cough and outlived his shipmates; the "hag" who frightened hunters off a hidden child was the grandmother; a dead husband writes that the gutter wants doing; general and servant had changed places for Misrule; three thirsty men leave one another the last cup; a father measured his daughter too tall; the riderless mare won; a shadow that ran off to dance; a dead grandmother's name that may only be danced. (Order: Fjordfolk, Clans, Fenfolk, Imperials, Wellfolk, Forgefolk, Horse Clans, Hedgefolk, Canopy Kin.)

## 8. Begun: the barrow (`claude/cloud-y-twice-c`, WIP, never compiled, used by nothing)
`barrow_game.gd` has nine games with a board each; `tools/moments/barrow_boards.py` solves eight by search, `barrow_sleepers.py` (on `cloud-y-twice`) the Hedgefolk's. The Wellfolk's limit of 12 goes is not in the Python. Next: compile; wire into `barrow.gd` by the row's `game`; `barrow_lies.gd`; rows; a walkthrough that searches each board, with a planted one that cannot be solved.
| people | game (fewest steps) | tale | ends |
|---|---|---|---|
| Fjordfolk | raiders close in, out only at the corners (8) | the housecarl who never learned whether his jarl got away | "he got out" / stand as the third in his row |
| Clans | drive two cows into the fold (12) | stolen for a daughter's dowry, from the bridegroom's father | say whose they were / say nothing |
| Fenfolk | each stone sinks behind him (16) | the night of his fever his wife walked his dike, and never said so | "she went" / "somebody will have" |
| Imperials | guards turn a quarter with each step (8) | they guard an empty tomb | dismiss them / sign the rota |
| Wellfolk | as many stones as the cups say (8) | a caravan mistress whose son would be a baker | the road has inns / his star loaf is still baked |
| Forgefolk | an ember that lives five steps (15) | an apprentice relit the one fire with a flint | tell the hold / "a fire is a fire" |
| Horse Clans | goes like a horse, four cloths (8) | she led, and turned back for a boy who had fallen | "you won" / who the boy was |
| Hedgefolk | sleepers under the stones, each stone says how many lie beside it (12) | a nurse with nine children just dropped off | he sits up for her / wake them and play |
| Canopy Kin | across on canoes that drift (8) | two sisters, each says it is the other's turn to come | take her across / wave the yellow cloth |

## 9. Designed: the waterfall grotto
All counted in the existing `heard`; first the numbers (`steps_m`, `every_s` ...) must come from the row, then a file `waterfall_grotto_ways.gd`. Fjordfolk: stand still under the fall; he takes back his oath that he does not fear the sea. Clans: from side to side to whoever speaks; two old women, each with half a song. Fenfolk: catch what drifts down; a daughter sends her dead father what he forgot. Imperials: queue until called; a clerk of complaints with one of his own. Wellfolk: carry handfuls in the order of the law; a water seller whom nobody ever served. Forgefolk: strike five bars, find the false one; it is the master's own. Horse Clans: stand still so that a colt comes out that has never seen the sky. Hedgefolk: back to the voice; it gives back what he lost as a child. Canopy Kin: repeat the order in which the frogs light up; they keep the song that a song keeper is forgetting.

## 10. Begun: the wayshrine (`claude/cloud-y-twice-d`, WIP, never compiled; it also changes the code behind the three old tales and the salt pans' glowing hand)
Ten ways of losing the light by the row's `way`; `hold`, `held_at`, `other_light` in `place_moments.gd`; the shrine that takes the light tells the end, with a `{brought}` line of the tale it came in. `wayshrine_lies.gd` is an empty stub. No rows yet; then a stage test with two shrines of two peoples.
Fjordfolk: coals in an ox horn, die when he stands; soup kept for a boat lost 19 winters ago. Clans: the burning cross, must be run; "Against whom?" "Nobody." There is ale. Fenfolk: a rush light, a second light leads him aside; a watchman nobody relieved in 60 years. Imperials: a lantern on loan, neither run nor stand; the clerk wrote "Burning" for eleven years, and now it is true. Wellfolk: a brimming bowl, spills at corners; one jar short of a hundred. Forgefolk: an iron pan, stand to let it cool; two brothers who quarrelled over a hinge. Horse Clans: a horsehair wick, not into the wind; grandfather "covering the rear". Hedgefolk: the lamplighter walks behind, do not look round; he left because he was thanked. Canopy Kin: a coconut husk, walk crooked; Old Tiri blows the lamps out so that she is still wanted in the boat.

## 11. Designed: the hanging tree
A row's `way`, `hangs` (what hangs from the bough), `figure` (the shape of his shadow), one thing beside the tree in three states.
Fjordfolk: the shadow shakes as he walks under the right one; he swore falsely to save his brother / what his dog was called. Clans: count four knots; the piper's tune without its end. Fenfolk: stand still, and only his goes on swinging; the baker who sold short so that there was bread for 136. Imperials: cut in order, one to six, by the tags; the acquittal came a day late / the mice had the file. Wellfolk: the old timing, slower, on silk; hanged for his guest. Forgefolk: pull a chain, see which shadow jumps; the smith who used a dead man's mark. Horse Clans: as the Fjordfolk, like a horse lifting its head; he freed the Khan's mare. Hedgefolk: the shortest rope; a scarecrow hanged in a man's place: "It helped". Canopy Kin: tug a vine, see who jumps; he told the soldiers about a fish and so saved the village.
