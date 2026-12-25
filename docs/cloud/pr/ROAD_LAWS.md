# The guided road against the laws of every world

Asked for after AUDIT_9: in Dark Age the yard's last lesson was a crime. The question for every step of "The Road In":
does it order something the realm punishes? Answered by `game/tests/pr/test_guided_road_laws.gd` (rules only, six worlds x
eleven peoples x four hands a newcomer can come with), and walked by keys in Dark Age by `game/tests/pr/test_yard_dark_age.gd`.

## Magic: the only law that caught anybody

The town's law on a bolt of flame, and the lesson the yard gives there now.

| world | law | lesson | in a town of |
|---|---|---|---|
| Dark Age | feared (a crime) | **javelin** | every people |
| Free Cities | by licence, the yard excuses it | spell | every people |
| Old Empire, Shattered Provinces, Frontier Colonies, Wide Country (daggerfall_classic) | feared (a crime) | **javelin** | canopy, fen and hedge folk |
| the same four | free | spell | clan, fjord and forge folk, goblins, steppe riders |
| the same four | by licence, the yard excuses it | spell | hearth folk, imperial, well folk |

So it was not Dark Age alone: **a start among hedge, fen or canopy folk in the Old Empire had the same trap** (12 of the 44
combinations of people and hand in each of the four worlds). The law is asked each time (`MagicLaw.forbids`), there is no list of worlds.

A second hole beside it: the yard's leave to practise without a licence reached eight metres from its middle, measured at the
caster. Who stood back on the line and cast at the straw man was in the street by the law, in the Old Empire too: warned, then
charged. The yard now reaches to the line (16 m) for a spell aimed at what stands in it.

## The other laws

| law | what the road orders | verdict |
|---|---|---|
| curfew (22 to 5, where the ruler keeps one) | inn from 15, bed from 18, yard 8 to 13 | outside it. Who is late may say "I am going in": the first stop costs nothing |
| the watch's sheet (theft, assault, killing, trespass, ...) | the outlaws of the crag | no charge: filed as self-defence (`ValleyDeeds.bandit_slain`) |
| striking Ser Aldric | guard and parry in his bout | no charge in a bout. Cut after cut outside one is an assault, as before, and he says so first |
| kept hunting grounds, forest law | nothing | no step and no errand asks for game; the bow lesson is on straw |
| healing art | nothing | no step orders it; a mild touch is no crime where magic is feared, any spell is where it is banned |
| weapon carried in town | blade, bow, javelin in the yard | **there is no such law in the game.** The row is empty, not passed: if one is written, `test_guided_road_laws` needs its column |
| tolls, tithes, well penny, guild | grain at the market, a bed | a price, never a crime |

**Prehistoric theme:** the guided road and the yard do not run there (`ThemeTown.runs`), so nothing is ordered.

## What was changed

- `orientation.json` step `yard`: `instead` (spell -> throw where forbidden, at most two throws), lesson `throw` with its reason in one sentence.
- He lends two javelins there, and no staff. What was thrown goes back to him as well.
- Whoever casts in the yard all the same is warned once. Aldric never reports a pupil from the yard; anybody else who sees the second one may.
- A lesson already learnt stays learnt; a save in the middle of the yard changes over.
- A new step without a row in the test's table is red.
