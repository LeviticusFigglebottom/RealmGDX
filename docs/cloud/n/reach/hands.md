# Lane N: hired hands

Order: INBOX_N 2026-12-23 00:00 ET, (1)a. Branch `claude/cloud-n-hands`, on `claude/cloud-z-next2` `54f6bdec`. Linux headless; NOT GPU-verified.

## What a player meets

**The bench.** By the farm's barn stands a hiring bench ("The hiring bench", `farmland_barn` + (-7, -7)). From six to eleven
in the morning up to three neighbours who want work sit there; the faces change with the week. The card says who each is, whose
kin, what they say of themselves and what folk say of them. Who has no strip, no animals and no stall is told so.

**Six people**, by name, kin to somebody of the town (`data/ai/valley_hands.json`). The first time one is met he becomes a
person of the town's store with his traits, and what he is like at work comes from those traits: Wat Marsh is slow and
honest, Pell Crake quick and light-fingered, Joan Marsh good and dear, Tibb timid, Nan with a temper and a head for coin,
Osk not one to run from anything.

**The work.** At most two for the strip and the pen, one for the stall. A hand has his own hours: at the strip from seven to
noon, at the pen from one to five, at the counter from eight to six; E speaks with him there, or at the bench when he is not at
work. Each day he feeds and gathers, waters, cuts, turns and sows, as far as his pace allows; what he does not finish he goes on
with the next day. What he brings in lies in the shed (24 measures at most) until the player takes it by the strip's card. The
one at the stall fills the counter from the shed, then from the market with the till's own coin while a sale still pays.
He does his work on every day that passes, also while the player travels.

**The wage.** 52 to 70 a week, and what he laid out for seed and fodder. Due on the seventh day. Two days late it begins to
sour him; on the eleventh he says so; on the fifteenth he goes, and his kin hear of it.

**He notices how he is treated**: the wage on its day, something over, a word of praise or a sharp one, a wound tended, the
wage stopped while he is laid up. Content, he works faster and speaks for a cousin, who comes for less. Ill treated, he slows
down, says once that he will look elsewhere, and goes; his cousin then "looks past you".

**Count what is put by.** A light-fingered hand keeps a measure now and then, likelier the worse he is treated. A neighbour drops
a word. Counting shows it; then it can be passed over (he is ashamed and stops), docked (he minds), or he can be sent away.

**Raiders.** A host at the town's walls, or, while their captain lives, the outlaws of the crag (about once in five weeks). He
asks the day before. Told to stay in, he is safe and nothing gets done; sent out, he may be hurt for four to nine days, and half
the shed is gone. Killing the crag's captain ends the outlaws' visits. When the danger is past he goes back of himself.

## Proof

| Test | What | Result |
| --- | --- | --- |
| `test_n_hands_unit` | pace and honesty from the traits, wage, mood, theft, bench, save, words; three planted faults | 17/17 |
| `test_n_hands_e2e` | New Journey: bench, hire, a crop with nobody else touching it, wage, F5/F9, shed, count, siege, leaving. Planted: `N_HANDS_PLANT=idle` | see STATUS_N |
| `test_n_month_e2e` | the month with a hand for the land and one for the stall (`N_HANDS=0`: without) | see STATUS_N |

## Shared files touched

`livelihoods_session.gd` (`before_day`, one call at the head of `advance_slot_day`), `homestead_business.gd` (`hire_staff`: a
wage of 0 is taken as said; the week's wage is paid by hand), `docs/SAVES.md`. No edit in `living_valley.gd`: the hands are
places of `ValleyLand`.

## Bounds

Three hands, one strip, one pen, one stall; the shed's 24 measures; the glut takes the rest (what they bring is sold at the same
buyer). Draws: `RealmRng` by the hands' own day count.

## For the PC to photograph

1. New Journey, rent the strip, next morning at seven: the bench with three people, and its card (three paragraphs: does it
   fit at 16:9 and 21:9?).
2. A hand at the strip at nine (hoeing) and at the pen at two (tending); the same face as on the bench.
3. The hand's card with all its rows on the seventh day.
