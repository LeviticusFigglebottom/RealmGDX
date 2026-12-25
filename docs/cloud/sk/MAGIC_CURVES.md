# Magic against steel: the first ten hours, measured

The aim, in the lead's words: "different, neither better". The bench is `game/tests/sk/sk_duel_rig.gd` (the field, the lives,
the player) and `game/tests/sk/test_sk_balance.gd` (nine gates in under three minutes; the wide sweep behind an argument). Every number that
was tuned is in `data/magic/walked.json`.

## What was found

1. **A bolt cost next to nothing.** Flame off the staff asked 3 of 74 Will, and a caster may go 37 into debt: 37 bolts, nine outlaws' worth,
   before he was ever short. The price came from the matter a spell moves, which is right for a cottage and says
   nothing about a man.
2. **Learning made him worse.** By the same rule a written fan cost 19, a line 21 to 26 and a wall 27 to 32. A Flame caster of three
   hours, using the fan he had paid for, lost twice the blood against three outlaws that a beginner with the free bolt lost.
3. **The known bolt was stronger than any written one** (about 26 against 22 before the school's share), broke more poise and
   threw down every raised shield, which is Stone's own gift.
4. **Frost was too weak to win**: half a minute for one outlaw, more than a minute for three.
5. **Sanctity's mending was free**: 22 health for 2 Will.
6. **Rot asked its blood and gave little back** where the foe wore no mail.
7. **The live game teaches far slower than the bench assumes.** `bots.json` gives 1200 to 1500 points of practice an hour. The live hooks stop at 60 casts
   a skill a game day (`sk_hooks_lore.gd` `CAST_DAY_CAP`) and at two steps a day for a weapon (`weapon_skills.gd` `LIVE_DAY_MAX_STEPS`), a day being
   72 minutes. Played by those caps, ten hours make a fighter of level 34 with 2 perks and a caster of level 40 with 3, not 68 and 61.
   The hour 10 rows below are therefore the generous case. By the caps, at hour 10: fighters won 100 % and lost 18 a fight, casters 96 % and 15; over the
   day 36 against 61 (two seeds). The answer is the same. The curves were not touched.

## What was changed (`data/magic/walked.json`)

| Number | Before | After | Why |
| --- | --- | --- | --- |
| `will` (new): a shape's price x the school's | by the matter it moves: bolt 2-9, fan 4-28, line 14-25, wall 3-32 | touch 7, bolt 13, fan 16, line 16, sigil 12, wall 14, mantle 14; heat 1, cold 0.8, charge 1.1, water 0.5, earth 1.1, rot 0.9, sanctity 1.6 | findings 1, 2, 5. A foe's bolt costs him 10 to 12: the same rules now |
| `bodies.known_bolt` (new) | damage x1, poise 22, breaks a guard | damage x0.75, poise 14, a shield stops it | finding 3 |
| cold `hurt` | 0.6 | 0.95 | finding 4 |
| burning `raw` | 3 each half second | 2 | half of what Flame did to a man was the burning |
| rot `hurt`; rotted `deal` | 0.55; arm x0.7 | 0.75; arm x0.55 | finding 6. Its price, 6 health a cast, stands |
| sanctity `mend` | touch 22, wall 3 a second | touch 16, wall 2 | finding 5. Its price, twelve seconds without Will, stands |

The skill trees' curves, the lesson prices, the foes and the fighters' numbers were not touched. A beginner still has
six bolts to an empty pool and nine to the bottom of the debt; one outlaw takes about five.

## Before and after

Each cell: fights won · seconds with foes on the field · health lost of 100, mean ± spread over builds and seeds (a man who falls has lost 100; a fight that runs out its two minutes is not won, and counts the blood it cost).
`day` is one outlaw, the wolves and the three, half a minute apart, with nothing eaten or bound between.
Fighters: sword and shield, great axe, spear, mace and shield. Casters: one build a school (the schools not yet learned at hour 0 are left out).

| hour | who | one | three | wolves | mail | bones | caster | day | all fights: won, blood | Will at the end |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | fighters | 100 % · 4 s · 7±6 | 100 % · 14 s · 38±20 | 100 % · 8 s · 12±9 | 100 % · 6 s · 22±20 | 75 % · 21 s · 63±26 | 100 % · 5 s · 0±0 | 100 % · 28 s · 58±22 | 96 %, 29 |  |
| 0 | casters before | 100 % · 5 s · 3±4 | 100 % · 19 s · 22±19 | 100 % · 5 s · 0±0 | 100 % · 5 s · 3±9 | 100 % · 19 s · 0±0 | 100 % · 2 s · 0±0 | 100 % · 30 s · 23±12 | 100 %, 7 | 0.57 |
| 0 | casters after | 100 % · 12 s · 11±10 | 100 % · 30 s · 37±20 | 100 % · 5 s · 0±0 | 100 % · 7 s · 7±12 | 100 % · 19 s · 0±0 | 100 % · 3 s · 0±0 | 78 % · 63 s · 79±19 | 97 %, 19 | 0.04 |
| 1 | fighters | 100 % · 4 s · 5±4 | 100 % · 14 s · 27±15 | 100 % · 8 s · 11±9 | 100 % · 6 s · 17±18 | 75 % · 21 s · 63±26 | 100 % · 5 s · 0±0 | 92 % · 27 s · 62±24 | 95 %, 26 |  |
| 1 | casters after | 100 % · 11 s · 8±9 | 100 % · 37 s · 46±23 | 100 % · 7 s · 5±9 | 100 % · 8 s · 3±7 | 100 % · 15 s · 2±4 | 100 % · 7 s · 6±10 | 57 % · 62 s · 79±28 | 94 %, 21 | 0.00 |
| 3 | fighters | 100 % · 4 s · 4±4 | 100 % · 13 s · 31±19 | 100 % · 10 s · 19±18 | 100 % · 5 s · 15±16 | 75 % · 21 s · 64±26 | 100 % · 4 s · 0±0 | 100 % · 27 s · 50±22 | 96 %, 26 |  |
| 3 | casters before | 100 % · 6 s · 4±5 | 100 % · 29 s · 35±22 | 100 % · 7 s · 4±10 | 100 % · 6 s · 1±3 | 100 % · 15 s · 2±4 | 100 % · 4 s · 3±5 | 95 % · 45 s · 44±23 | 99 %, 13 | 0.55 |
| 3 | casters after | 100 % · 10 s · 6±7 | 100 % · 31 s · 34±24 | 100 % · 8 s · 5±10 | 100 % · 7 s · 3±7 | 100 % · 15 s · 2±4 | 100 % · 5 s · 3±5 | 67 % · 58 s · 64±29 | 95 %, 17 | 0.12 |
| 6 | fighters | 100 % · 5 s · 5±10 | 100 % · 14 s · 24±19 | 100 % · 8 s · 15±12 | 100 % · 6 s · 11±14 | 100 % · 27 s · 27±13 | 100 % · 4 s · 0±0 | 92 % · 25 s · 35±31 | 99 %, 17 |  |
| 6 | casters after | 100 % · 10 s · 5±5 | 100 % · 31 s · 28±15 | 100 % · 7 s · 5±9 | 100 % · 7 s · 3±8 | 100 % · 15 s · 2±4 | 100 % · 5 s · 3±4 | 76 % · 62 s · 61±30 | 97 %, 15 | 0.13 |
| 10 | fighters | 100 % · 4 s · 5±10 | 100 % · 14 s · 25±17 | 100 % · 8 s · 14±12 | 100 % · 6 s · 16±16 | 100 % · 27 s · 27±13 | 100 % · 4 s · 0±0 | 92 % · 26 s · 30±28 | 99 %, 17 |  |
| 10 | casters before | 100 % · 6 s · 4±6 | 100 % · 27 s · 25±18 | 100 % · 7 s · 5±12 | 100 % · 6 s · 2±6 | 100 % · 15 s · 2±4 | 100 % · 4 s · 3±4 | 95 % · 45 s · 39±22 | 99 %, 11 | 0.56 |
| 10 | casters after | 100 % · 9 s · 5±5 | 100 % · 30 s · 24±15 | 100 % · 8 s · 5±10 | 100 % · 7 s · 3±8 | 100 % · 15 s · 2±4 | 100 % · 5 s · 3±4 | 86 % · 56 s · 55±28 | 98 %, 14 | 0.15 |

Hours 1 and 6 were not run on the old numbers.

### Hour 3, build by build, after

| build | one | three | wolves | mail | bones | caster | day | blood, all |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sword | 100 % · 5 s · 2±2 | 100 % · 14 s · 27±8 | 100 % · 6 s · 5±3 | 100 % · 5 s · 0±0 | 100 % · 30 s · 60±4 | 100 % · 5 s · 0±0 | 100 % · 25 s · 22±3 | 16 |
| axe | 100 % · 3 s · 0±0 | 100 % · 12 s · 11±13 | 100 % · 7 s · 9±2 | 100 % · 5 s · 16±8 | 100 % · 33 s · 71±4 | 100 % · 5 s · 0±0 | 100 % · 23 s · 54±24 | 23 |
| spear | 100 % · 4 s · 11±3 | 100 % · 15 s · 50±19 | 100 % · 17 s · 49±6 | 100 % · 6 s · 29±21 | 0 % · 14 s · 100±0 | 100 % · 4 s · 0±0 | 100 % · 33 s · 69±8 | 44 |
| mace | 100 % · 5 s · 5±0 | 100 % · 13 s · 34±5 | 100 % · 8 s · 11±1 | 100 % · 7 s · 14±11 | 100 % · 5 s · 28±0 | 100 % · 4 s · 0±0 | 100 % · 26 s · 56±1 | 21 |
| flame | 100 % · 6 s · 6±4 | 100 % · 26 s · 34±18 | 100 % · 5 s · 0±0 | 100 % · 7 s · 0±0 | 100 % · 3 s · 0±0 | 100 % · 7 s · 14±1 | 33 % · 42 s · 84±23 | 20 |
| frost | 100 % · 12 s · 0±0 | 100 % · 48 s · 45±37 | 100 % · 10 s · 3±2 | 100 % · 9 s · 0±0 | 100 % · 33 s · 0±0 | 100 % · 4 s · 0±0 | 67 % · 87 s · 54±7 | 15 |
| storm | 100 % · 16 s · 8±7 | 100 % · 34 s · 34±13 | 100 % · 6 s · 1±2 | 100 % · 8 s · 0±0 | 100 % · 28 s · 0±0 | 100 % · 3 s · 0±0 | 100 % · 65 s · 55±24 | 14 |
| tide | 100 % · 19 s · 13±12 | 100 % · 26 s · 27±10 | 100 % · 6 s · 3±4 | 100 % · 6 s · 10±14 | 100 % · 28 s · 0±0 | 100 % · 3 s · 0±0 | 67 % · 52 s · 49±37 | 15 |
| stone | 100 % · 5 s · 0±0 | 100 % · 37 s · 47±32 | 100 % · 7 s · 1±2 | 100 % · 7 s · 0±0 | 100 % · 4 s · 0±0 | 100 % · 8 s · 0±0 | 33 % · 61 s · 82±25 | 19 |
| rot | 100 % · 7 s · 8±2 | 100 % · 24 s · 31±9 | 100 % · 14 s · 27±7 | 100 % · 8 s · 6±0 | 100 % · 5 s · 12±0 | 100 % · 4 s · 6±0 | 67 % · 57 s · 89±13 | 26 |
| sanctity | 100 % · 7 s · 6±4 | 100 % · 24 s · 20±16 | 100 % · 5 s · 0±0 | 100 % · 7 s · 5±7 | 100 % · 4 s · 0±0 | 100 % · 3 s · 0±0 | 100 % · 43 s · 36±9 | 9 |

### Hour 3, the casters before

| build | one | three | wolves | mail | bones | caster | day | blood, all |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| flame | 100 % · 5 s · 6±4 | 100 % · 23 s · 32±16 | 100 % · 5 s · 0±0 | 100 % · 6 s · 0±0 | 100 % · 3 s · 0±0 | 100 % · 5 s · 14±1 | 100 % · 39 s · 55±10 | 15 |
| frost | 100 % · 10 s · 0±0 | 100 % · 52 s · 64±10 | 100 % · 8 s · 0±0 | 100 % · 10 s · 0±0 | 100 % · 33 s · 0±0 | 100 % · 4 s · 0±0 | 67 % · 90 s · 77±21 | 20 |
| storm | 100 % · 4 s · 2±3 | 100 % · 36 s · 30±21 | 100 % · 5 s · 0±0 | 100 % · 6 s · 0±0 | 100 % · 28 s · 0±0 | 100 % · 2 s · 0±0 | 100 % · 39 s · 30±13 | 9 |
| tide | 100 % · 6 s · 7±9 | 100 % · 21 s · 24±14 | 100 % · 5 s · 0±0 | 100 % · 4 s · 0±0 | 100 % · 28 s · 0±0 | 100 % · 2 s · 0±0 | 100 % · 39 s · 43±26 | 10 |
| stone | 100 % · 5 s · 0±0 | 100 % · 35 s · 57±11 | 100 % · 7 s · 1±2 | 100 % · 7 s · 0±0 | 100 % · 4 s · 0±0 | 100 % · 8 s · 0±0 | 100 % · 53 s · 34±15 | 13 |
| rot | 100 % · 7 s · 9±2 | 100 % · 20 s · 26±8 | 100 % · 14 s · 29±6 | 100 % · 6 s · 6±0 | 100 % · 5 s · 12±0 | 100 % · 4 s · 6±0 | 100 % · 32 s · 48±9 | 19 |
| sanctity | 100 % · 6 s · 6±4 | 100 % · 15 s · 10±7 | 100 % · 5 s · 0±0 | 100 % · 6 s · 3±4 | 100 % · 4 s · 0±0 | 100 % · 2 s · 0±0 | 100 % · 26 s · 20±7 | 5 |

### Hour 10, build by build, after

| build | one | three | wolves | mail | bones | caster | day | blood, all |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| sword | 100 % · 3 s · 1±2 | 100 % · 11 s · 19±7 | 100 % · 6 s · 5±5 | 100 % · 4 s · 0±0 | 100 % · 30 s · 22±0 | 100 % · 4 s · 0±0 | 100 % · 22 s · 9±7 | 8 |
| axe | 100 % · 3 s · 0±0 | 100 % · 12 s · 23±6 | 100 % · 7 s · 7±2 | 100 % · 5 s · 16±8 | 100 % · 33 s · 29±2 | 100 % · 4 s · 0±0 | 100 % · 22 s · 17±4 | 13 |
| spear | 100 % · 7 s · 20±9 | 100 % · 18 s · 51±4 | 100 % · 13 s · 32±10 | 100 % · 8 s · 36±11 | 100 % · 42 s · 47±5 | 100 % · 3 s · 0±0 | 67 % · 36 s · 73±21 | 37 |
| mace | 100 % · 5 s · 0±0 | 100 % · 13 s · 7±6 | 100 % · 8 s · 13±1 | 100 % · 7 s · 14±11 | 100 % · 5 s · 11±0 | 100 % · 3 s · 0±0 | 100 % · 25 s · 21±15 | 9 |
| flame | 100 % · 6 s · 5±4 | 100 % · 26 s · 29±14 | 100 % · 5 s · 0±0 | 100 % · 7 s · 0±0 | 100 % · 3 s · 0±0 | 100 % · 7 s · 12±1 | 100 % · 47 s · 65±19 | 16 |
| frost | 100 % · 12 s · 0±0 | 100 % · 51 s · 30±17 | 100 % · 10 s · 3±2 | 100 % · 9 s · 0±0 | 100 % · 33 s · 0±0 | 100 % · 4 s · 0±0 | 67 % · 81 s · 58±32 | 13 |
| storm | 100 % · 12 s · 7±6 | 100 % · 27 s · 25±17 | 100 % · 6 s · 1±2 | 100 % · 8 s · 0±0 | 100 % · 28 s · 0±0 | 100 % · 3 s · 0±0 | 67 % · 57 s · 58±30 | 13 |
| tide | 100 % · 16 s · 7±6 | 100 % · 24 s · 21±13 | 100 % · 6 s · 3±4 | 100 % · 6 s · 9±13 | 100 % · 28 s · 0±0 | 100 % · 3 s · 0±0 | 100 % · 52 s · 36±23 | 11 |
| stone | 100 % · 5 s · 0±0 | 100 % · 38 s · 25±17 | 100 % · 7 s · 1±2 | 100 % · 7 s · 0±0 | 100 % · 4 s · 0±0 | 100 % · 8 s · 0±0 | 100 % · 71 s · 52±18 | 11 |
| rot | 100 % · 7 s · 8±1 | 100 % · 22 s · 25±5 | 100 % · 14 s · 27±7 | 100 % · 8 s · 6±0 | 100 % · 5 s · 12±0 | 100 % · 4 s · 6±0 | 67 % · 49 s · 86±13 | 24 |
| sanctity | 100 % · 7 s · 5±4 | 100 % · 23 s · 12±11 | 100 % · 5 s · 0±0 | 100 % · 6 s · 9±13 | 100 % · 4 s · 0±0 | 100 % · 3 s · 0±0 | 100 % · 36 s · 28±5 | 8 |

Three seeds a cell and build, so a build's own cell is rough (its spread is shown; one lost day is 33 %); a side's cell holds nine to 21 fights.

## What the numbers say

- **The fighter's ground:** a crowd (13 to 14 s against 30 to 37 s, for about the same blood), a whole day without rest, and never running dry.
  At hour 3 a day costs the fighter 50 and the caster 64, and one caster in three does not finish it. It is the Will that fails, not the
  damage: every caster ends the three outlaws in debt.
- **The caster's ground:** wolves, mail and the dead, for a fraction of the blood. Mace and shield is the one weapon that is quick against the dead.
- **Neither is better overall:** single fights and day averaged, the caster loses less blood (17 against 26 at hour 3, 14 against 17 at hour 10) and
  the fighter wins a little more (96 % against 95 %, 99 % against 98 %). Before, the caster had both, 13 and 99 %, with half the Will left.
- **The gap closes with the hours** as perks and mail come to the fighter: 26 against 17, 17 against 15, 17 against 14.
- **Schools:** Flame and Stone are quickest on one man, Flame, Stone, Rot and Sanctity on the dead, Tide on mail, Rot, Sanctity and Tide on the crowd. Frost is slow and, a crowd apart,
  hardly bleeds. Rot is quick and pays with blood (26 a fight, the most of any school). Sanctity bleeds least of all (9): its price is the
  hush after a mending and the dearest Will, which these fights show only in part. It is the school to watch.
- **The caster's weak hour is the first to the third:** at hour 1 the coin has gone to the school and its shapes, not to a cap, and 57 % of
  the days are finished against 92 %. Every single fight is still won.
- **The spear is the weakest weapon by far** (44 a fight at hour 3) and loses to the dead until mail comes: they take 0.4 of a thrust. This is
  the fighters' data and was left alone.

## How both are played (assumptions)

One bot plays both, so a difference is the weapon's. It is a fair player, not a good one.

- **Eyes and hands.** He sees four wind-ups in five, 0.25 to 0.45 s after they begin. A heavy blow he rolls from; any other he meets
  with his guard (shield, blade or staff), raised 0.05 to 0.35 s before it lands, so some are parries. He walks out of a bolt's way. He
  starts nothing that would still be winding up when a blow he can see lands. Three blows or spells, then half a second to
  0.9 s of rest. He turns at 9 rad/s.
- **Feet.** Half the time (in turns of 1.2 s) he gives ground when he is not striking: the fighter between bursts and when winded, the caster
  whenever a foe is nearer than 6 m. The caster may run for it 1.1 s every 6 s. Nobody leaves a circle of 10 m.
- **Aim.** The shot goes to the foe's body, as the lock-on does it in third person; no lead is taken, so a moving foe can be missed. Third
  person tables, simple style, guard stance.
- **Spells.** Each caster build leans on its own school by a short list of rules in the rig (`BUILDS`): Tide before Frost
  or Storm, the fan for two or more close by, a sigil when nobody is near, Rot once a man and not when badly hurt himself. A change of spell
  costs him 0.22 s a press of Tab. With no Will left he uses the wood.
- **Where a fight begins.** On the road 3 to 5 m apart (the toll-takers' card), wolves from 13 m, the dead from 7 m.
- **What an hour brings.** Skills by `bots.json` (warrior or mage; the build's own skill in the first place), perks by the path's lean. 130 cp
  at the start and 60 cp an hour for both: a forge shift a game day and one road fight with three outlaws an hour
  (their purses only). He buys in a fixed order: the caster lessons and ink first, then gambeson, bracers, cap, jerkin; the fighter
  cap, bracers, mail shirt, greaves, helm. Lessons take game minutes, shown below.

## What is only modelled

- The ground is flat and bare: no trees, walls, water, doorways, town or law. No camera: a real player loses foes behind
  his back that the bot keeps in mind.
- `xp_per_hour`, the coin an hour, the order of buying and the bot itself.
- No food, dressings, potions, companions, band, bow or horse; the short blades (their trick is the stab in the back, which
  the bot does not try); no flourishes, though the levels allow them from about hour 2.
- Real, called as the game calls it: the hero's swing, staff bolt, touch and written casts, parry window, hit-stop, riposte and armour
  (`LivingValley`, `DungeonFight`, `RigActor`), the foes' brains, bodies and blows (`ValleyCombatEncounters`, `FoeCaster`,
  `DungeonBestiary`), what a spell does (`SpellField`), Will, lessons, ink, coin and prices (`ValleySpellCaster`, `SpellCraft`,
  `ItemLedger`), levels and perks (`SkillBook`, `WeaponSkills`).
- The step is the game's 1/60 s, run faster than the clock. The same fights at the clock's own speed gave the same winner and, but for
  one blow in the fight against three, the same blood.

## What each has by then

| build | hour 0 | hour 1 | hour 3 | hour 6 | hour 10 |
| --- | --- | --- | --- | --- | --- |
| sword | level 15, 0 perks, 0/130 cp, 0 min, turns 28 % | level 21, 0 perks, 99/190 cp, 0 min, turns 28 % | level 34, 1 perks, 99/310 cp, 0 min, turns 28 % | level 50, 4 perks, 455/490 cp, 0 min, turns 72 % | level 68, 4 perks, 455/730 cp, 0 min, turns 72 % |
| axe | level 15, 0 perks, 0/130 cp, 0 min, turns 28 % | level 21, 0 perks, 99/190 cp, 0 min, turns 28 % | level 34, 1 perks, 99/310 cp, 0 min, turns 28 % | level 50, 4 perks, 455/490 cp, 0 min, turns 72 % | level 68, 4 perks, 455/730 cp, 0 min, turns 72 % |
| spear | level 15, 0 perks, 0/130 cp, 0 min, turns 28 % | level 21, 0 perks, 99/190 cp, 0 min, turns 28 % | level 34, 1 perks, 99/310 cp, 0 min, turns 28 % | level 50, 4 perks, 455/490 cp, 0 min, turns 72 % | level 68, 4 perks, 455/730 cp, 0 min, turns 72 % |
| mace | level 15, 0 perks, 0/130 cp, 0 min, turns 28 % | level 21, 0 perks, 99/190 cp, 0 min, turns 28 % | level 34, 1 perks, 99/310 cp, 0 min, turns 28 % | level 50, 4 perks, 455/490 cp, 0 min, turns 72 % | level 68, 4 perks, 455/730 cp, 0 min, turns 72 % |
| flame | level 10, 0 perks, 0/130 cp, 0 min, turns 0 % | level 16, 0 perks, 118/190 cp, 270 min, turns 0 % | level 32, 2 perks, 257/310 cp, 270 min, turns 22 % | level 44, 3 perks, 435/490 cp, 270 min, turns 42 % | level 61, 5 perks, 435/730 cp, 270 min, turns 42 % |
| frost | - | level 16, 0 perks, 123/190 cp, 270 min, turns 0 % | level 32, 2 perks, 262/310 cp, 270 min, turns 22 % | level 44, 3 perks, 440/490 cp, 270 min, turns 42 % | level 61, 5 perks, 440/730 cp, 270 min, turns 42 % |
| storm | level 10, 0 perks, 0/130 cp, 0 min, turns 0 % | level 16, 0 perks, 133/190 cp, 270 min, turns 0 % | level 32, 2 perks, 272/310 cp, 270 min, turns 22 % | level 44, 3 perks, 450/490 cp, 270 min, turns 42 % | level 61, 5 perks, 450/730 cp, 270 min, turns 42 % |
| tide | level 10, 0 perks, 0/130 cp, 0 min, turns 0 % | level 16, 0 perks, 113/190 cp, 270 min, turns 0 % | level 32, 2 perks, 252/310 cp, 270 min, turns 22 % | level 44, 3 perks, 430/490 cp, 270 min, turns 42 % | level 61, 5 perks, 430/730 cp, 270 min, turns 42 % |
| stone | - | level 16, 0 perks, 113/190 cp, 270 min, turns 0 % | level 32, 2 perks, 252/310 cp, 270 min, turns 22 % | level 44, 3 perks, 430/490 cp, 270 min, turns 42 % | level 61, 5 perks, 430/730 cp, 270 min, turns 42 % |
| rot | - | level 16, 0 perks, 143/190 cp, 240 min, turns 0 % | level 32, 2 perks, 282/310 cp, 240 min, turns 22 % | level 44, 3 perks, 460/490 cp, 240 min, turns 42 % | level 61, 5 perks, 460/730 cp, 240 min, turns 42 % |
| sanctity | - | level 16, 0 perks, 123/190 cp, 330 min, turns 0 % | level 32, 2 perks, 262/310 cp, 330 min, turns 22 % | level 44, 3 perks, 440/490 cp, 330 min, turns 42 % | level 61, 5 perks, 440/730 cp, 330 min, turns 42 % |

`turns` is the share of a blow the armour keeps off; cp are spent of earned; minutes are game minutes in lessons.

## How far the answer hangs on the player

Hour 3, three builds a side (sword, axe, mace; flame, storm, stone), three seeds; `feet` is the share of the time the bot gives ground. Won · health lost.

| gives ground | fighters, single fights | casters, single fights | casters, three outlaws | fighters, a day | casters, a day |
| --- | --- | --- | --- | --- | --- |
| never | 100 % · 16 | 98 % · 13 | 21 s · 62 | 100 % · 46 | 89 % · 73 |
| half the time (the tables above) | 100 % · 16 | 100 % · 8 | 32 s · 38 | 100 % · 44 | 56 % · 74 |
| always | 100 % · 17 | 100 % · 1 | 42 s · 3 | 100 % · 46 | 78 % · 8 |

This is the largest doubt in the whole measurement. The fighter's result does not hang on his feet; the caster's hangs on little else. One who
always backs away on open ground hardly bleeds, takes three times as long over a crowd as a fighter, and (Stone above all) still fails to finish some days.
So "neither better" holds for a player of middling footwork. On a bare field a careful caster is safer than any fighter, and one
who stands still is worse off against a crowd. Prices of Will do not mend that: what would is a foe that closes faster or shoots more, which is
the foes' data and was not touched. Real ground, with walls and a camera, should make backing away harder; that is not measured.

## Running it again

`test_sk_balance` alone runs the gates. `SK_BALANCE="hours=0,1,3,6,10;seeds=3;out=<file>"` in the environment runs the sweep (one JSON line a
fight; about an hour and a half); its other words are in the suite's header, among them `walked=<file>` (another set of
numbers), `set=will.forms.bolt:10` (one number) and `hear=1` (every blow told).

## Measured again, 24 December, on next6 (eight seeds a fight, hour 3, six builds, 240 fights)

| who | one | three | mail | bones | day | mean of the five |
| --- | --- | --- | --- | --- | --- | --- |
| fighters (sword, axe, mace), blood lost | 4 | 32 | 10 | 53 | 34 | 27 |
| casters (Flame, Storm, Stone), blood lost | 4 | 29 | 2 | 0 | 48 | 17 |

As it was at hour 3 (26 and 17): the ground, the weather and the foes' new water moved nothing. Everybody won every fight but Stone, one day
of eight. A single fight of three at once spreads by 20 blood, so the gate meets three and the day five times; its limits
(12 blood apart, the day cheaper for the fighter) are the old ones. The gap of 10 is mostly the bones: a blade on the dead loses 58 to 73,
a mace 28, a spell nothing.

## A day of fights, set right on 24 December, evening

On next6 0515da930 a day of three fights had come to cost both sides the same (hour 3, eight seeds a build), which is not what a day is for:

| a day, blood lost | sword | axe | mace | fighters | Flame | Storm | casters |
| --- | --- | --- | --- | --- | --- | --- | --- |
| touch 6, bolt 12, fan and line 15 | 27 | 54 | 47 | **43** | 37 | 48 | **43** |
| **touch 7, bolt 13, fan and line 16 (now)** | | | | 43 | 38 | 57 | **48** |
| touch 7, bolt 14, fan and line 17 | | | | 43 | 64 | 59 | 62 |

One Will more a bolt is felt at the third fight, two are too many. The touch follows so that mending stays no cheaper than a bolt (BL7). Storm lost one day of eight.
