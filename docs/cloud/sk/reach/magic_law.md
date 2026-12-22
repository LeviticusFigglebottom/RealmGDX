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
