# Cloud SK reach: magic, part law

What the town makes of a spell. Code: `game/magic/magic_law.gd` (`MagicLaw`, static, no state of its own); numbers:
`data/magic/walked.json` "law"; words: `data/themes/fantasy/magic/walked.json` "law"; the warning and the licence are
`SpellCraft`'s (per slot, saved). Tests: `test_sk_magic_law.gd` (live, New Journey, ML0..ML12), `test_sk_magic_law_rules.gd`
(no valley, LR0..LR8). Every check is headless: nothing here has been seen on a screen.

## What works

- **Regime per school.** The journey's `magic.legality` knob, unless it is "culture"; else the settlement's culture. In
  Belorgard Flame, Frost and Storm are by licence, Rot is banned, the rest is free.
- **What counts.** Inside the town (62 m), before eyes. The witnesses are the ones every crime has; a spell is seen no
  farther than its own witness radius, so a quiet one has fewer eyes. A touch, a ward or a mantle of a licensed school
  harms nobody and needs no licence (a wall of flame does). The training yard excuses a missing licence, not Rot. A foe
  who is on the caster makes any spell a defence.
- **Answer.** The first unlicensed spell seen: one warning in words from the nearest who saw it, kept in the save. The
  next: one IllegalCasting deed, 25 coppers. Rot: a deed at once, 40 coppers, a cry, a second voice over another
  head, and opinions fall. The watch comes for both as for any crime.
- **Licence.** At the assize, 50 coppers for 90 days. The card says how long it runs. Refused while a charge stands.
  Buying one wipes the warning, so when it runs out the town warns again before it charges.
- **Finding out first.** The writing table's card has "Read the town's rule on magic"; its hint is the short answer
  and its page has a line for each school.
- **The composer's page** marks each school as the town holds it.

## Choices made here, for review

- `legality.json` calls Frost "utility"; the brief wants it licensed. Which schools and shapes can hurt is therefore
  the "law" block's own (`harmful_schools`, `feared_schools`, `mild_forms`), on top of the composer's destructive class.
- Step 1 of `legality.json` also names a ruler's magic policy (magic_ban, magic_license). That is not read.
- `npc_penalty` is not multiplied in. Forbidden magic has its own row in `deed_surfacing.json` instead (base -30).
- Defence means a fight is on and a foe stands within 18 m. Whether the spell was aimed at that foe is not asked.
- A spell that sets a cottage alight before witnesses can be both arson and casting without a licence: two crimes, one
  deed each. The bridge itself makes no deed while the town's law judges it.

## Results (Linux, headless)

| Test | Result |
| --- | --- |
| `test_sk_magic_law` | 13 checks, 0 failed |
| `test_sk_magic_law_rules` | 9 checks, 0 failed |
| `test_fix_crime` | 13/13 |
| `test_life_law` | 20/22: LW10 and LW21 fail |
| `test_valley_spell_deed`, `test_valley_m9_spell_composer_backend`, `test_sk_magic_core` | exit 0 |
| `test_sk_magic_places` | 6 checks, 0 failed |
| `test_config_live_wave6_reach`, `test_panel_models`, `test_m7_screens` | exit 0 |

`test_life_law`: LW21 (heat after a night at the inn) fails the same way on `claude/cloud-sk-magic-core` without this part.
LW10 passed in that one run. It asks for a purse under 150, a journey now starts with about 205, and how much is left
depends on how many thefts the test needs before somebody sees one (one on that run, four on this one: 156 coppers).

Planted faults, each put into the code and taken out again: LR1..LR8 each failed its own gate. Live, in two runs, ML1,
ML2, ML3, ML4, ML5, ML7, ML8, ML10 and ML12 each failed on its own fault; ML6, ML9 and ML11 failed on the same faults.
Several faults were in the code together, so a later gate may have failed because of an earlier one.

## Not proved

- **Defence** is played live in `test_sk_magic_town` (MD1, MD2): toll-takers fought on the road follow him in. They are put
  there by the test; whether a fight comes into the town by itself in ordinary play was not measured.
- The **second voice** over a head, and everything else on screen: headless only.
- The hood: a hooded caster nobody can name is ValleyLaw's own path, not played with a spell.
- A licence running out after 90 days, and any journey knob but "culture" live.

## For cloud session X

`IllegalCasting` is now in `DeedJudge.CRIMES`, so it posts a bounty through `ValleyLaw.on_deed` like any crime, with
subkind `casting.unlicensed` (25) or `casting.forbidden` (40). `ValleyLaw._crime_word` asks `MagicLaw.crime_word` for its
words. The assize card has one call before its `_present` (`MagicLaw.on_court_card`) and one branch in `_on_choice`
(`buy_licence`), which must stay above the fall-through to `stand_trial`. The `Charges` line on that card is written
exactly as on your branch. A trial merge with `cloud-x-crime2` gives the same list of conflicting files with this
part as without it. `ValleyDeeds.record` is unchanged: observers beyond a spell's radius are handed over as not awake, so
your farther search for a guard still finds them; keep reading `awake` for witnesses only.

## For the PC to photograph

1. The writing table's card, with "Read the town's rule on magic" and its hint; then the rule's page (eight lines).
2. A Flame bolt in the square by day: the warning on the feedback line. The same again: "saw you cast without a licence".
3. The guard's arrest card with "casting without a licence", 25 coppers.
4. The assize card three times: the licence offered, refused under a charge, and "runs 90 more days".
5. Rot cast in the square before several people: the cry on the feedback line and the second voice over a head.
6. The Crime screen (U) with "Forbidden magic", and the spell composer's page with Flame by licence and Rot unlawful.

The four `test_sk_magic_*` tests were run on the final code, after the last merge of `claude/cloud-sk-magic-core`; the others
before that merge, which changed only the beginner's hint, its count in the save and a place test. When the town warns or
charges a cast, the beginner's hint waits for the next one, so a cast never gets both lines.
