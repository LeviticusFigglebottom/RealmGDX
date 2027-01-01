# Bosses of the site dungeons (cloud DB item 2)

25 bosses of the site dungeons (and the Sunken Vault's Warden, whose fight stands in his own scene), each a fight on the occupants' own live bestiary (the bodies of the PC monsters lane), with two or three
phases, readable tells, a room that takes part, a weakness that can be learnt before the fight, and, for most, another
way out. Data: `data/dungeons/db/bosses.json` (rules and bosses, theme-neutral numbers keyed by kind, faction and body
id); words: `data/themes/fantasy/dungeons/boss_text.json`; code: `game/world/dungeons/db/`.

## How it works

- **Which boss.** A site plan's boss pack (`occupants.packs[]`, role boss) takes the first boss that fits: its kind is
  listed and its body is one of `bodies`; else its faction is listed and its body is one of `bodies`; else its kind is
  listed and the boss takes `any_body`. The plan is never changed (pack keys are in saves). All 97 boss bodies of
  every faction of today's 13 kinds have a boss (BU2); the 12 new kinds' ids are keyed now and their bosses take any
  body (`any_body`) until the kinds part settles their factions.
- **The fight** (`DbBossLive`, one per mounted level): the boss body (`site_<pack key>#0`) is renamed, its health
  multiplied (`hp_k`) and then kept in the site tier's band (`rules.body_band`), its blow and poise too. Its escort
  waits in the walls (held, idle pose): every boss is met alone first. Each wind-up the bestiary starts is re-timed by `DbBossFight.windup`: every 3rd is the phase's signature
  (`heavy` x1.7 tell, x1.8 blow; `sweep` x1.5 tell, breaks the guard; `gaze` x1.6 tell, hurts whoever faces it when it
  ends, never the one who turned away), bounded to 0.45-2.6 s. A blow on the boss moves its phase by its health; a new
  phase staggers it 1.4 s, says its line, emits its cue and starts its room actions.
- **Named strokes** (optional): a boss with `strokes` shows them in the order its phase lists (`phases[].strokes`)
  instead of a signature every third blow. Each has its own tell (`windup_k`), weight, and answer that the bestiary
  enforces: `guard_break` (no guard holds it), `cone_deg` (it lands only that wide about the line he commits to
  `commit_s` before it lands: step off it), `reach_add_m` (step back out of a short one), `big` (a longer tell for one
  who knows the weakness). A stroke's tell is said once; `rec.stroke` names it for the body that draws it. Lint refuses
  one that has no answer. `DbBossFight.tell_add_s` is what the place adds to every tell. A boss with `host` belongs to
  a scene outside the site plans (`vault_warden`: the Sunken Vault).
  A boss's hall may also be no roster site at all: a plan marked `hosted` (`DbBarrow`, the barrow of the default game,
  HOME_SITE.md) gives `DbBossLive` the same fight; there the boss keeps his seat until somebody comes in, and the
  dwellers of his hall are his household.
- **The room**: `adds` (the held escort steps out), `dark` (the boss room's lights drop to 12% for 12 s in 26, tells
  0.1 s quicker), `collapse` (dust warns 1.8 s, three stones in a ring 1.5-5.5 m round the middle; 16 hurt to whoever
  stands under one, 8% of the boss's health if it does: lure it), `flood` (3 hurt every 3 s except within 2.6 m of the
  dais), `fire` (three patches, warned 1.2 s, burn 5 every 0.5 s for 8 s), `ward` (the boss takes x0.2 until its
  anchors round the room, 3, or 2 when the weakness is known, are broken by the interact key). No room action and no
  gaze takes the last breath (like the site's traps).
- **Fair arena**: `DbBossBook.arena` checks the boss room against `data/dungeons/play_space.json` (`boss_clear` 12 m
  across, `boss_h_min` 4 m, at least 45% of its middle walkable). A tight room keeps the fight but drops `collapse` and
  `fire` (BU8, planted narrow and rubble-filled rooms).
- **Knowing the weakness** (per player slot, saved as `boss_known`): its weak damage type x1.5, blows landed while it
  winds up x1.6 for an `open` weakness, signature tells 0.3 s longer with the answer said, one ward anchor fewer, and
  the endings that need it. Learnt from: a **rumour** (ask any resident "Rumours?": one boss line an ask, this town's
  sites first, learnt over the bus), a **record** (the boss's own written thing in the room next to the boss room,
  `[E] Read ...`) or a **survivor** (in level 0's entry room, `[E] Hear ... out`).
- **Other ways out** (`DbBossEnd`, over the bus `site_dungeon_progress` `boss_end`): bargain, rest, trick, starve,
  spare, free, leave. Checked (known where needed, phase for spare, coin in the one purse), saved for everyone
  (`boss_end`), the boss pack counted dealt with (the site can clear), a forfeited hoard emptied, coin moved through
  `ValleySurfaces`, and recorded: deed history (Worldline), a NoticeFeed deed (`Trade`, `Consecrate`, `Defeat`,
  `Spared`, `Free`), a journal entry, and the town's talk after. A seal (`starve`) waits 3 days; a boss met before then
  is gaunt (x0.55 health); after, the mount records it `starved`.
- **The Chronicle**: a named boss slain is written by name into the deed history and into the one boss engine,
  `BossEncounterSim` (`game/monsters/bosses/`, `record_live_kill`): its Chronicle deed (`submit_deed`), its triumph
  notice and its relic, claimed at once into the slayer's `ItemLedger` with provenance (the boss's name and place). The
  weapon that struck records the boss's name (`record_slay`). BossEncounterSim stays the owner of named bosses and
  relics; the loot part owns hoards (one relic a named boss is all this adds).
- **What `BossEncounterSim` still does beside this** (asked by the PC lead, INBOX_DB 04:10 ET). It is no longer a
  second boss fight anyone meets in the world. It keeps three jobs: (1) the record of named bosses and their
  Chronicle deed, triumph notice and relic (above; DB's live kill enters it by `record_live_kill` under each boss's
  `sim_archetype`); (2) the uniqueness of relic names, through loot's registry (`SiteLoot.claim_unique`); (3) its own
  abstract fight of its three archetypes (`boss_challenge`, `boss_strike`, `boss_parry_telegraph`,
  `boss_cast_counter`), which is reachable only from the ledger's "tactics" card (`game/ui/ledger/ledger_specs.gd`
  verbs `engage`/`strike`, `TacticalCombatModel.engage_boss`). That card fight is the one place a boss can still be
  fought twice (once on the card, once in its dungeon). DB proposes, for the PC UI lane, that the card show the
  named bosses DB has met and offer no fight of its own (drop the two verbs); DB has not changed the card. The live
  fight of every boss is `DbBossFight` / `DbBossLive`, and `bosses.json` stays additive for the Sunken Vault's Warden.
- **The dragon** (`roost_dragon`, `region`): while it lives the town nearest its roost pays x1.12 for grain, meat and
  cloth (x1.14 on its raid day, one in 7; cap x1.15, at most 3 towns), its people talk of it and of its raids; a
  tribute leaves x1.04 and the talk of tribute; slain, the prices return, its news goes in the journal and the deed
  feed, and the town says so (`DbBossRegion`, BU10 with a planted runaway factor).

## Their own bodies

What a creature's own file says of its body rules the fight, by two words that come with the bodies
(`claude/prod-roost-beast`); while they are not there, or say nothing of a body, everything is as it was.

- **Reach** (`MonsterLook.reach(creature)`: {plain, heavy, sweep}, metres from his middle at size 1; read through
  `DbBossBook.of_body`). Each blow hurts as far as it is drawn and a hand's breadth (0.2 m) more; he comes as near as the
  shorter of plain and heavy needs. A named stroke keeps its own `reach_add_m` on top.
  A false stroke of which only a part lands says so in its own data (`feint.reach_m`, `feint.cone_deg`): the rime wight's
  lands 2.41 m to the front, his true sweep 3.14 m all round.
- **An arm lost** (`rec.maimed_s`, set and taken away by the body: the rime wight's false stroke breaks his arm off): while it
  is there he has the plain blow and no signature, named stroke or false one.
- **The faces** (`DungeonBestiary.show_phase(rec, n, 2.6)`). At the start of every later phase, in place of the stagger, a
  body that has the clip `signature` turns to its new face: 2.6 s in which he stands, faces the hero whichever way he goes,
  and winds nothing up. Blows hurt him as they always do, but he does not reel: it is a breath for both. A body without that
  clip is staggered 1.4 s as before. `rec.face` is the phase either way.
- **Halls.** No boss's hall is laid out under 4.0 m high (`DungeonSpace.BOSS_H`; `test_db_kinds` K6 over 25 kinds, six tiers
  and the hand-made ones). A place entered before that keeps its old hall: it reads "low" (so does one lower than the
  `needs.high` of the body that stands in it), `collapse` and `fire` are dropped there, and the fight goes on.

Proof: `test_db_boss_bodies` (the two words put in by the test).

## A save in the middle of the fight

The rule: **a load finds him in the phase the fight had come to, with the health that phase begins at.** He has the right
face and never less health than he was left with, so nothing is won by saving and loading; the most that is lost is the
part of a phase already fought. The room of that phase and the escort begin anew; a ward stands only when it is that phase's
own. Before this he was whole again, which was the harder rule but put a smiling mask on a man in his last phase.

The phase is kept for that fight alone (`boss_phase` in the site's row). Who goes out or in by the mouth, takes a stair, or
falls and is carried out, gives it up: he finds a boss who has rested. So nobody wears him down by a phase a visit.

## Reading a boss: parry, dodge, guard

- Every signature and named stroke says what it asks (`read`), in the words of its tell and in the colour of its
  wind-up: **parry** (`heavy`: a guard holds it at a price, a parry opens the boss 2.2 times as long), **dodge**
  (`sweep`: no guard and no parry holds it; shown in the telegraph's "heavy" colour), **turn** (`gaze`). Lint refuses a
  boss without a parry stroke or without a dodge stroke (`no_parry_read`, `no_dodge_read`). A phase's `sig2` takes
  turns with its `sig`.
- **A gaze** is shown at least 1.2 s (`tell_min_s`), however quick the body and in the dark. Turned away, nothing
  happens; behind a raised guard it takes half the wind and no health; met openly, 20 health too. While it winds up,
  `rec.gaze_until` is the sim time at which it lands, and `gaze_s` in the lock's rows the seconds left. Struck out of it, it ends.
- **A false stroke** (a phase's `feint`): once he has struck `of` in earnest, his next `of` turns into `into`, `turns_s`
  before it lands, and so by turns; the colour, the answer, the reach and the reel are then the second shape's. Only in
  the last phase, never in the dark or at tier 1; the bosses a beginner meets (`beginner`: bandit_captain, goblin_warchief, rat_king, den_mother) have none, and the lint holds it. The lint holds it to 0.6 s.
- The rows' `tell` names the shape now on the body, for whoever draws it.
- No stroke takes more than half of a fit hero's health at any tier (`deal_k_max`; BU15 names one that does).
- **Shot at from where no way leads** (a window, a gap, water, a shut gate): he opens a one-way door that is barred from his own
  side when that makes a way, says so ("a bar is thrown back") and comes; whoever has none leaves the archer's sight for ten seconds
  after the last arrow and comes when there is a way. Arrows hurt as always. The leaving serves every dweller
  (`DungeonBestiary._from_archer`), the door only a boss (`DbBossLive._open_for`). `test_db_archer`.
- The place decides how hard the fight is, not the body's own scale (`body_band`): before, health ran from 11 (a
  gloom moth) to 9600 (a great wyrm). `band_k` adjusts one boss.
- His household comes later and is weaker (`escort`): when a phase calls it (`adds`), else with the first later phase
  that leaves the room alone.
- A boss's blow that finds nobody leaves him open, as a guarded one does; a raised guard takes `guard_k` of his weight.
- No kind shares its boss any more: `house_founder` (crypt) and `forge_thrall` (delve hold) are new.

### Duels

`game/world/dungeons/db/tests/test_db_boss_duels.gd` (registered in CI): each of the 25 is fought in its own room at
tier 2 by the same hero four times. Three readers know the weakness and heed the tells, one by parry, one by dodge, one
by guard (all three dodge what is shown as unguardable); each must win. A stranger who reads nothing and never raises a
guard must lose. It also checks that a won fight passed through every phase, showed a signature, used its room or
offered another way out, and lasted 15 to 240 s. Two planted faults. `-- --only=<ids>` and `--tier=N` narrow it.
These are bots on a sim clock, not a person's hands: they prove the answers work, not that the fight feels right.

### Tier 4, one step past where most are met

The same duels at tier 4 (a hero fit for tier 3: health 109, a steel sword). Before the bands were flattened, two of the
first five bosses felled a reader who dodged, and one stroke could take 78 health. Now all 75 are won and the stranger loses all
25. "Used": draughts and bandages, of seven. Fallen means the reader or the stranger went down.

| boss | body | parry | dodge | guard | stranger |
|---|---|---|---|---|---|
| barrow_king | draugr | 37 s, 74% left, 1 used | 133 s, 84% left, 3 used | 38 s, 49% left, 4 used | fell 5 s, boss 79% |
| bone_lich | lich | 33 s, 66% left, 0 used | 49 s, 77% left, 2 used | 35 s, 77% left, 0 used | fell 13 s, boss 60% |
| bandit_captain | bandit | 42 s, 55% left, 0 used | 91 s, 69% left, 1 used | 41 s, 46% left, 1 used | fell 9 s, boss 62% |
| house_founder | revenant_soldier | 25 s, 67% left, 1 used | 37 s, 56% left, 1 used | 32 s, 58% left, 4 used | fell 6 s, boss 66% |
| forge_thrall | stone_giant | 42 s, 68% left, 0 used | 46 s, 77% left, 0 used | 51 s, 65% left, 1 used | fell 8 s, boss 72% |
| smuggler_queen | wreckers | 46 s, 63% left, 0 used | 84 s, 58% left, 3 used | 46 s, 77% left, 2 used | fell 10 s, boss 62% |
| goblin_warchief | goblin_tribe | 21 s, 100% left, 0 used | 58 s, 70% left, 1 used | 32 s, 68% left, 0 used | fell 7 s, boss 69% |
| pillar_troll | cave_troll | 39 s, 77% left, 0 used | 53 s, 55% left, 1 used | 42 s, 72% left, 1 used | fell 6 s, boss 81% |
| rat_king | rat_king | 28 s, 61% left, 0 used | 81 s, 46% left, 2 used | 48 s, 62% left, 2 used | fell 11 s, boss 81% |
| den_mother | cave_bear | 66 s, 79% left, 0 used | 82 s, 48% left, 3 used | 60 s, 55% left, 3 used | fell 6 s, boss 75% |
| deep_serpent | giant_serpent | 28 s, 45% left, 0 used | 36 s, 60% left, 0 used | 36 s, 53% left, 3 used | fell 12 s, boss 40% |
| naga_oracle | naga | 21 s, 63% left, 0 used | 29 s, 46% left, 0 used | 24 s, 81% left, 1 used | fell 12 s, boss 52% |
| flood_spirit | flood_spirit | 41 s, 64% left, 0 used | 64 s, 75% left, 2 used | 50 s, 51% left, 1 used | fell 6 s, boss 84% |
| obsidian_warden | obsidian_golem | 35 s, 100% left, 0 used | 50 s, 67% left, 1 used | 41 s, 51% left, 0 used | fell 7 s, boss 78% |
| ember_wyrm | magma_wyrm | 64 s, 81% left, 0 used | 70 s, 83% left, 1 used | 80 s, 53% left, 1 used | fell 7 s, boss 78% |
| basilisk | sand_wyrm | 45 s, 55% left, 4 used | 49 s, 21% left, 7 used | 39 s, 52% left, 3 used | fell 6 s, boss 79% |
| bog_hag | hag | 37 s, 56% left, 0 used | 39 s, 100% left, 0 used | 24 s, 53% left, 0 used | fell 12 s, boss 45% |
| roost_dragon | prism_drake | 53 s, 96% left, 0 used | 55 s, 59% left, 0 used | 49 s, 80% left, 1 used | fell 19 s, boss 66% |
| hive_queen | wasp_queen | 20 s, 76% left, 0 used | 38 s, 56% left, 3 used | 20 s, 50% left, 1 used | fell 7 s, boss 64% |
| gaoler | bandit | 31 s, 66% left, 0 used | 85 s, 76% left, 1 used | 35 s, 86% left, 3 used | fell 10 s, boss 62% |
| grey_lady | echo_spirit | 91 s, 92% left, 0 used | 101 s, 48% left, 0 used | 80 s, 49% left, 5 used | fell 34 s, boss 53% |
| rime_wight | frost_wyrm | 43 s, 73% left, 1 used | 64 s, 100% left, 0 used | 55 s, 76% left, 1 used | fell 7 s, boss 81% |
| thorn_queen | leshy | 56 s, 76% left, 1 used | 86 s, 62% left, 3 used | 60 s, 71% left, 2 used | fell 10 s, boss 67% |
| sapper_captain | tyrant_guard | 31 s, 77% left, 0 used | 39 s, 75% left, 1 used | 34 s, 51% left, 2 used | fell 10 s, boss 62% |
| cult_hierophant | bone_cult | 20 s, 64% left, 0 used | 27 s, 66% left, 1 used | 20 s, 61% left, 1 used | fell 9 s, boss 55% |

## Bodies

A row's `body` (`boss_<id>`) is the figure the PC makes for it; until that species exists the plan's borrowed body stands
in (`DbBossBook.own_body`), and that is an existing species of `data/monsters/species.json` (lint-checked). Missing for a proper look: no
dragon body is fielded by today's kinds (the new `dragon_roost` should list `bone_dragon`, `frost_wyrm`, `magma_wyrm`,
`sand_wyrm`, `hearth_drake` as its boss bodies); no survivor or record prop (points only, see below).

## PC look wanted

- Each phase's cue (sound and look ids below) at the moment it is said; the signature wind-ups: heavy (overhead, held),
  sweep (low, wide), gaze (eyes kindle, a cone): `DbBossLive.cue` signal (kind, sound, visual).
- Held escort: today they stand idle in the boss room; they should wait in niches or behind the walls and step out.
- Stones (`hazards`, kind collapse: a dust column at each spot for `warn_s`, then a falling block) and fire patches. **Built on 30 December as stand-ins (`BossSigns`: shadow, grit, the stone; smouldering ground, flames); until then nothing was drawn. A better look is welcome, the times stay.**
- The ward: pale-fire anchors at `points` `anchor:i`; the record (a lectern, slate or bundle) and the survivor (a
  sitting figure) at their points; the dark (the boss room's own lights only).

## With the loot part (`claude/cloud-db-loot`, merged here)

- A lore find whose catalogue row has `book_teaches` (a boss body id) teaches every roster boss of that body as a
  `record` (`DbBossEnd.on_finds`, called right after `SiteLoot.after_progress` in `record_site_dungeon_progress`); its
  line joins the find's lines (BU12).
- The boss hoard is the loot part's (granted on `boss_slain`). An ending that forfeits it marks it taken
  (`SiteLootBook.mark_boss(save, site, -1)`), so a trick that slays the boss gives no hoard (BU12).
- A named boss's relic (BossEncounterSim) is minted only after `SiteLoot.claim_unique(relic name)` says it is free.
  BossEncounterSim's relic prefix "Wyrmbane" (the loot catalogue's dragon-hoard blade) is now "Wyrmsorrow".
- `data/packs/registries.json` lists `dungeons/db/bosses.json`, `themes/*/dungeons/boss_text.json` and the loot
  part's `dungeons/db/loot_rules.json`, `themes/*/dungeons/loot.json` (mod_lint's every-open-data-file test).

## The bosses

### `barrow_king`

- **Kinds:** `barrow`, `catacomb`, `crypt`; factions: restless_dead; **bodies:** `barrow_wight`, `draugr`, `mummy`, `kurgan_guardian`
- **Who:** named (BossEncounterSim archetype `barrow_wight`; e.g. "Hrodgar the Barrow-King"); health x3.4 of the body, poise 70.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `heavy` every 3rd wind-up; room: none). Line: "{name} rises from the high seat, the grave-gold still on his brow. "Who comes to my hall unbidden?"" Tell: "{name} lifts the old blade high over his head with both hands." Answer (known): "His ring hand is open now: strike before it falls." Cue: sound `iron_scrape_on_stone`, look `frost_creeping_from_feet`.
- **Phase 2** (from 66% health; wind-ups x0.92, blows x1.15; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: adds). Line: ""Rise, my hearth-men. Rise and hold the hall!" The niches in the walls are full of moving bones." Tell: "{name} drags the blade back low along the flagstones: it will sweep." Answer (known): "Step in under it; the old oath-ring leaves his left side bare." Cue: sound `horn_call_muffled`, look `niche_dust_bursts`.
- **Phase 3** (from 33% health; wind-ups x0.85, blows x1.30; signature `heavy` every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: dark). Line: "{name} pinches out the grave-candles with his fingers. "In the dark I am king still."" Tell: "{name} lifts the old blade high over his head with both hands." Answer (known): "His ring hand is open now: strike before it falls." Cue: sound `candle_hiss_out`, look `eyes_kindle_blue`.
- **Weakness:** `heat` blows x1.5; blows while it winds up x1.6; signature tells +0.3 s with the answer named; learnt from record, survivor.
  - record: "a grave-warden's tally, wrapped in oilcloth" in the room next to the boss room: "The grave-warden's tally says: "He was burned once and did not rise for a hundred years. And mark this: when he lifts his blade his ring hand opens, and he is open with it.""
  - survivor: "a delver with a bandaged hand" in the entry room of level 0: ""He let me live to tell it. Fire, he hates fire. And watch his hand, the one with the ring: when it opens, go in.""
- **Other way out `rest`** (rest, result gone, needs the weakness known, the boss hoard is forfeit): "[E] Speak his name and lay him to rest" -> "You speak his name, {given}, and the names of his fathers. He sits back down in the high seat and is still. You leave his grave-gold where it lies." Town after: "They say the old king under {place} sleeps again. Someone said his name to him." Deed: "laid {name} to rest in {place}"
- **Slain:** "{name} falls among his hearth-men, and the hall is quiet at last."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

### `bone_lich`

- **Kinds:** `catacomb`, `spire`, `vault_library`, `cult_shrine`, `crypt`; factions: cult, restless_dead; **bodies:** `lich`
- **Who:** named (BossEncounterSim archetype `barrow_wight`; e.g. "Morvayne the Unburied"); health x3.2 of the body, poise 50.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x0.80; signature `heavy` every 3rd wind-up; room: none). Line: "{name} turns a page without looking up. "A visitor. How rare. How brief."" Tell: "{name} draws the cold out of the air into one closed fist." Answer (known): "A crushing blow will shatter what it holds together; strike with weight." Cue: sound `page_turn_and_whisper`, look `breath_frost_in_fist`.
- **Phase 2** (from 60% health; wind-ups x0.95, blows x0.90; signature `gaze` every 3rd wind-up; room: ward). Line: "{name} speaks a word and the stones about the room wake with a pale fire. A ward closes round it." Tell: "{name}'s eye-lights swell and fix on you: look away!" Answer (known): "Turn your back; it cannot hold a gaze that will not meet it." Cue: sound `stone_hum_rising`, look `ward_stones_pale_fire`.
- **Phase 3** (from 30% health; wind-ups x0.88, blows x1.00; signature `sweep` and `heavy` by turns, every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: collapse). Line: ""Enough." {name} lifts both hands to the roof, and the roof answers." Tell: "{name} spreads its fingers and the air before it bends: it will sweep the room." Answer (known): "Get behind it while it spreads its hands." Cue: sound `roof_groan`, look `dust_from_ceiling`.
- **Weakness:** `crush` blows x1.5; signature tells +0.3 s with the answer named; learnt from record.
  - record: "a scholar's commonplace book" in the room next to the boss room: "In the margin, in a cramped hand: "Its bones are old and dry. A hammer undoes it where a blade only scratches. And it is hungry, always, for what it has not read: it would bargain for a book.""
- **Other way out `bargain`** (bargain, result gone, needs the weakness known, the boss hoard is forfeit): "[E] Offer it the book you found" -> "{name} takes the book in its long fingers and reads. When it looks up again it has forgotten you. It goes down into the dark to finish the reading." Town after: "The thing under {place} was paid in words, they say. It has gone deeper." Deed: "bargained with {name} for passage"
- **Slain:** "{name} comes apart in a slither of bone and dust, and the pages it held blow out across the floor."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

### `bandit_captain`

- **Kinds:** `ruin_hideout`, `siege_tunnel`, `mine`; factions: bandits, grave_robbers; **bodies:** `bandit`, `deserters`, `raiders`, `grave_robbers`
- **Who:** named (BossEncounterSim archetype `troll_matriarch`; e.g. "Garret One-Ear"); health x3.0 of the body, poise 55.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `heavy` every 3rd wind-up; room: none). Line: "{name} kicks a stool out of the way. "Well. You've come a long way to die in my house."" Tell: "{name} sets the back foot and brings the blade up over the shoulder." Answer (known): "That bad knee buckles when the weight goes back: hit now." Cue: sound `boot_scrape`, look `weight_shift_back_foot`.
- **Phase 2** (from 65% health; wind-ups x0.92, blows x1.10; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: adds). Line: "{name} puts two fingers to the mouth and whistles: the side doors bang open." Tell: "{name} drops low and swings the blade out wide: it will cut through your guard." Answer (known): "Go in on the bad-knee side, the left; the swing cannot follow." Cue: sound `two_finger_whistle`, look `side_doors_bang_open`.
- **Phase 3** (from 30% health; wind-ups x0.85, blows x1.25; signature `heavy` every 3rd wind-up; room: fire). Line: "{name} kicks the lamp over into the straw. "If I burn, you burn."" Tell: "{name} sets the back foot and brings the blade up over the shoulder." Answer (known): "That bad knee buckles when the weight goes back: hit now." Cue: sound `lamp_smash_whoomph`, look `straw_catching`.
- **Weakness:** blows while it winds up x1.6; signature tells +0.3 s with the answer named; learnt from survivor, rumour.
  - survivor: "a deserter of the band, tied to a post" in the entry room of level 0: ""I rode with that lot. The captain took a crossbow bolt in the knee two winters back and never says so. When the weight goes on the back foot, that knee gives.""
  - rumour: town talk ("Rumours?"): "They say {name} limps when it rains. An old wound in the knee. Hit low and hit when the weight shifts, if you're fool enough to go up there."
- **Other way out `pay_off`** (bargain, result gone, cost 60): "[E] Offer {cost} for the band to go" -> "{name} counts the coin twice and spits. "Fair. We were done with this hole anyway." By morning the band has gone up the road." Town after: "{name} took a purse and rode off with the whole band. Paid off, they say. Better than burying folk." Deed: "paid {name} and the band to leave {place}"
- **Other way out `spare`** (spare, result gone, from phase 3): "[E] Lower your blade and let {given} yield" -> "{name} drops the blade. "You'll not see me in this country again." And you do not." Town after: "{name} yielded and was let go. Some say that was mercy. Some say it was foolish." Deed: "spared {name} at {place}"
- **Slain:** "{name} goes down on the bad knee, and does not get up."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

### `smuggler_queen`

- **Kinds:** `sewer`, `smugglers_cove`; factions: smugglers; **bodies:** `smugglers`, `wreckers`, `pirates`
- **Who:** named (BossEncounterSim archetype `troll_matriarch`; e.g. "Sabine of the Low Tide"); health x3.0 of the body, poise 45.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: none). Line: "{name} sets down the ledger. "You're not the watch. That's worse for you, or better. Shall we see which?"" Tell: "{name} flicks the hook-chain round once, low: it will take your feet." Answer (known): "She always turns on the left foot first; go right." Cue: sound `chain_rattle_whirl`, look `hook_chain_circle`.
- **Phase 2** (from 60% health; wind-ups x0.92, blows x1.15; signature `heavy` every 3rd wind-up; room: flood). Line: "{name} hauls on the sluice chain and the sea comes in across the floor." Tell: "{name} reverses the cutlass and steps in close." Answer (known): "She steps in blind on her bad eye side: meet her there." Cue: sound `sluice_gate_groan`, look `water_sheet_across_floor`.
- **Phase 3** (from 30% health; wind-ups x0.86, blows x1.25; signature `sweep` and `heavy` by turns, every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: adds). Line: ""Lads! Earn your share!" Her crew come out of the dark with hooks." Tell: "{name} flicks the hook-chain round once, low: it will take your feet." Answer (known): "She always turns on the left foot first; go right." Cue: sound `crew_shout`, look `hooks_in_lantern_light`.
- **Weakness:** blows while it winds up x1.6; signature tells +0.3 s with the answer named; learnt from rumour.
  - rumour: town talk ("Rumours?"): "Sailors say {name} lost an eye to a gaff and won't own it. She always turns the same way first. Watch which, and go the other."
- **Other way out `take_a_cut`** (bargain, result gone, pays you 40, the boss hoard is forfeit): "[E] Take a cut and look the other way" -> "{name} laughs and tosses you a purse. "A partner. I knew you had sense." The goods keep moving under {place}." Town after: "Funny how the watch never finds anything under {place}. Someone's been paid." Deed: "took a cut from {name}"
- **Slain:** "{name} goes down in the black water, and the ledger floats away with her."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

### `goblin_warchief`

- **Kinds:** `warren`, `mine`, `cave`, `delve_hold`; factions: goblins; **bodies:** `goblin_tribe`, `hedge_goblin`
- **Who:** named (BossEncounterSim archetype `troll_matriarch`; e.g. "Gnashgut the Big Boss"); health x3.4 of the body, poise 40.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `heavy` every 3rd wind-up; room: none). Line: "{name} bangs a ladle on a pot-helm. "Big one! Big one comes to {name}! Good! More meat!"" Tell: "{name} jumps up on the drum and lifts the cleaver." Answer (known): "Up there his belly is bare; a spear-point or an arrow takes him." Cue: sound `pot_helm_clang`, look `jump_onto_drum`.
- **Phase 2** (from 65% health; wind-ups x0.90, blows x1.10; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: adds, fire). Line: "{name} beats the war drum and the burrows boil over; torches fly into the bedding." Tell: "{name} spins round once with the chain-flail out." Answer (known): "Duck and stab: he cannot see past the spin." Cue: sound `war_drum_fast`, look `torches_thrown`.
- **Phase 3** (from 30% health; wind-ups x0.82, blows x1.20; signature `heavy` every 3rd wind-up; room: none). Line: "{name} throws the pot-helm away and comes on screaming." Tell: "{name} jumps up on the drum and lifts the cleaver." Answer (known): "Up there his belly is bare; a spear-point or an arrow takes him." Cue: sound `scream_rising`, look `helm_thrown_away`.
- **Weakness:** `pierce` blows x1.5; blows while it winds up x1.6; signature tells +0.3 s with the answer named; learnt from rumour.
  - rumour: town talk ("Rumours?"): "The goblin chief under {place} likes to jump up and show off. Stick something pointy in him while he's up there. That's how my uncle did it, near enough."
- **Other way out `tribute`** (bargain, result gone, cost 30, the boss hoard is forfeit): "[E] Throw down {cost} as tribute" -> "{name} snatches the coin and bites it. "Good! Big one pays! Big one walks!" The warren leaves the road alone after that." Town after: "The goblins under {place} are paid off now. The road's quieter. For how long?" Deed: "paid tribute to {name}"
- **Slain:** "{name} squeals once and lies still on the drum, and the warren goes quiet."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

### `pillar_troll`

- **Kinds:** `cave`, `mine`, `lair`, `beast_nest`, `delve_hold`; factions: goblins, great_beast; **bodies:** `cave_troll`, `hill_troll`, `stone_giant`
- **Who:** unnamed ("the great {body} of {place}"); health x2.8 of the body, poise 90.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `heavy` every 3rd wind-up; room: none). Line: "Something huge stirs on a bed of bones and sniffs the air. It is the {body}, and it has smelled you." Tell: "The {body} raises both fists high, grunting." Answer (known): "Fire under it now: it flinches from the heat and drops its guard." Cue: sound `deep_grunt_breath`, look `fists_raised_high`.
- **Phase 2** (from 60% health; wind-ups x0.95, blows x1.10; signature `heavy` every 3rd wind-up; room: collapse). Line: "The {body} roars and puts its shoulder into a pillar. The roof cracks." Tell: "The {body} raises both fists high, grunting." Answer (known): "Fire under it now: it flinches from the heat and drops its guard." Cue: sound `pillar_crack`, look `pillar_shudder_dust`.
- **Phase 3** (from 30% health; wind-ups x0.90, blows x1.20; signature `sweep` and `heavy` by turns, every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: collapse). Line: "Half-blind with rage, the {body} pounds the walls and the roof comes down all round." Tell: "The {body} wrenches a stone loose and swings it round." Answer (known): "Lure it under the cracked roof: the stones fall on it too." Cue: sound `roof_tremble`, look `stones_falling_shadow`.
- **Weakness:** `heat` blows x1.5; signature tells +0.3 s with the answer named; learnt from rumour, record.
  - rumour: town talk ("Rumours?"): "They say the thing under {place} can't abide fire. And that the old roof there would come down on it, if anyone were mad enough to bring it."
  - record: "a miner's warning cut into a prop-timber" in the room next to the boss room: "Scratched into a timber by the miners: "It hates fire. Brand it and it backs off. The roof by the old pillars is cracked: bring it down on the brute if you dare.""
- **Other way out `bring_the_roof`** (trick, result slain, needs the weakness known, the boss hoard is forfeit): "[E] Knock the last pillar out from under the roof" -> "You strike the cracked pillar and run. The roof comes down with a roar and buries the {body}, and whatever lay in its den with it." Town after: "Someone brought the roof down on the brute in {place}. It's dead, and so is whatever it hoarded." Deed: "brought the roof down on the {body} of {place}"
- **Other way out `seal_it_in`** (starve, result sealed): "[E] Wedge the way shut and leave it to starve" -> "You wedge timbers across the way in. The {body} will not get out, and it will not eat. Come back in a few days." Town after: "They've shut the brute in {place} and are waiting for it to starve." Deed: "sealed the {body} into {place}"
- **Slain:** "The {body} topples like a felled oak and the floor shakes under it."

### `rat_king`

- **Kinds:** `sewer`, `warren`, `oubliette`; factions: vermin; **bodies:** `rat_king`, `giant_rat`
- **Who:** unnamed ("the {body} of {place}"); health x3.0 of the body, poise 30.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: adds). Line: "The heap in the corner is not a heap. It breathes, and it has a hundred tails knotted together." Tell: "The {body} bunches and lashes the knot of tails round." Answer (known): "Fire scatters the tails; burn them as they come." Cue: sound `squealing_swell`, look `rats_from_cracks`.
- **Phase 2** (from 50% health; wind-ups x0.90, blows x1.15; signature `heavy` every 3rd wind-up; room: dark). Line: "The {body} drags itself across the lanterns and snuffs them one by one." Tell: "The {body} heaves itself up high and falls forward." Answer (known): "A torch thrust into the knot makes it shrink back." Cue: sound `lantern_tipping`, look `lights_snuffed_one_by_one`.
- **Weakness:** `heat` blows x1.5; signature tells +0.3 s with the answer named; learnt from rumour, survivor.
  - rumour: town talk ("Rumours?"): "The rat-catchers say the thing under {place} is many rats grown together, and all rats fear fire. Burn its stores and it'll starve."
  - survivor: "a rat-catcher's boy, hiding in a drain" in the entry room of level 0: ""Fire. I had a torch and it would not come near me. When the torch went out, it came.""
- **Other way out `burn_the_stores`** (starve, result sealed): "[E] Fire the grain it hoards, and seal the drains" -> "The hoarded grain goes up in a choking smoke. You seal the drains behind you. In a few days there will be nothing left to eat down there." Town after: "Someone burned the rats' hoard under {place}. The streets stink of smoke, but they say the thing will starve." Deed: "starved the {body} of {place}"
- **Slain:** "The knot comes apart into a hundred dead rats."

### `den_mother`

- **Kinds:** `cave`, `lair`, `beast_nest`; factions: beasts; **bodies:** `cave_bear`, `dire_boar`, `lion`, `werewolf`
- **Who:** unnamed ("the {body} of {place}"); health x2.7 of the body, poise 80.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `heavy` every 3rd wind-up; room: none). Line: "A great {body} rises between you and the back of the den. Behind her something small cries out." Tell: "The {body} rears up onto her hind legs." Answer (known): "Up on her hind legs her chest is bare: strike now." Cue: sound `huff_and_jaw_pop`, look `rearing_up`.
- **Phase 2** (from 45% health; wind-ups x0.85, blows x1.30; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: adds). Line: "She rears up and roars, and her young come snarling out of the dark beside her." Tell: "The {body} drops her head and swings it, low and wide." Answer (known): "Go over it or back; she cannot turn while she swings." Cue: sound `roar_echo`, look `young_from_dark`.
- **Weakness:** blows while it winds up x1.6; signature tells +0.3 s with the answer named; learnt from survivor.
  - survivor: "a trapper with his arm in a sling" in the entry room of level 0: ""She's only angry for the young. When she rears she's all chest and no guard. Or back away slow and leave her be: she won't follow past the mouth.""
- **Other way out `leave_her_be`** (leave, result gone, the boss hoard is forfeit): "[E] Back away slowly and leave her be" -> "You lower your eyes and step back, and back again. She watches you all the way to the mouth of the den, and does not follow." Town after: "Someone met the {body} in {place} and walked away, and left her to her young. There'll be more of them by spring." Deed: "left the {body} of {place} in peace"
- **Slain:** "The {body} sinks down in front of her den."

### `deep_serpent`

- **Kinds:** `lair`, `sunken_temple`, `flooded_depth`, `beast_nest`, `smugglers_cove`; factions: beasts, great_beast, drowned; **bodies:** `giant_serpent`, `swamp_croc`, `crocodile`, `sea_serpent`, `pike_monster`
- **Who:** unnamed ("the {body} of {place}"); health x2.9 of the body, poise 60.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x0.80; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: none). Line: "The black water bulges, and the {body} lifts its head out of it, and keeps lifting." Tell: "The {body} draws its whole length back in a curve." Answer (known): "It strikes slow in the cold; a frost spell freezes the coil." Cue: sound `water_rushing_back`, look `body_curve_drawn`.
- **Phase 2** (from 60% health; wind-ups x0.92, blows x0.90; signature `heavy` every 3rd wind-up; room: flood). Line: "The {body} thrashes against the old walls; the water comes in after it." Tell: "The {body} rises high and opens its jaws wide." Answer (known): "Cold makes it sluggish: strike with frost as it rises." Cue: sound `wall_crack_water`, look `water_rising`.
- **Phase 3** (from 30% health; wind-ups x0.86, blows x1.00; signature `sweep` and `heavy` by turns, every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: none). Line: "Wounded, the {body} coils tight in the middle of the room." Tell: "The {body} draws its whole length back in a curve." Answer (known): "It strikes slow in the cold; a frost spell freezes the coil." Cue: sound `hiss_low`, look `coil_tightening`.
- **Weakness:** `cold` blows x1.5; signature tells +0.3 s with the answer named; learnt from rumour.
  - rumour: town talk ("Rumours?"): "Fishermen say the thing in {place} goes slow in the cold. They wait for frost before they pass it."
- **Other way out:** none (a fight only).
- **Slain:** "The {body} slides back into the black water and does not rise."

### `naga_oracle`

- **Kinds:** `sunken_temple`, `cult_shrine`, `flooded_depth`; factions: drowned, cult; **bodies:** `naga`, `siren`, `serpent_cult`
- **Who:** named (BossEncounterSim archetype `ashwing_wyrm`; e.g. "Ssethra the Oracle"); health x3.1 of the body, poise 45.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `gaze` and `heavy` by turns, every 3rd wind-up; room: none). Line: "{name} uncoils from the altar. "You come to ask me something. Everyone does. Few like the answer."" Tell: "{name}'s eyes go wide and gold: look away!" Answer (known): "Turn your back to her and wait out the song." Cue: sound `low_choir_hum`, look `eyes_widen_gold`.
- **Phase 2** (from 60% health; wind-ups x0.94, blows x1.10; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: ward). Line: "{name} sings, and the idols round the walls answer in a hum; a ward closes over her." Tell: "{name} draws her tail back in a slow arc." Answer (known): "Lightning stops her heart for a moment; strike with the storm." Cue: sound `idols_answer`, look `ward_shimmer`.
- **Phase 3** (from 30% health; wind-ups x0.86, blows x1.20; signature `gaze` and `heavy` by turns, every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: flood). Line: "{name} breaks the altar-basin and the drowned sea floods in." Tell: "{name}'s eyes go wide and gold: look away!" Answer (known): "Turn your back to her and wait out the song." Cue: sound `basin_crack_rush`, look `sea_flooding_in`.
- **Weakness:** `shock` blows x1.5; signature tells +0.3 s with the answer named; learnt from record.
  - record: "a temple record on a lead tablet" in the room next to the boss room: "A temple record: "The serpent-oracle is undone by the storm. When the sky-fire struck the temple she lay still for a night. She takes offerings: gold laid on the altar buys her silence.""
- **Other way out `offering`** (bargain, result gone, cost 50): "[E] Lay {cost} on her altar" -> "{name} curls round the coin and closes her eyes. "Take what you came for. Ask me nothing."" Town after: "The oracle under {place} took a gift and let them pass. She'll want more, next time." Deed: "made an offering to {name}"
- **Slain:** "{name} slides from the altar into the water, and the song stops."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

### `flood_spirit`

- **Kinds:** `flooded_depth`, `sunken_temple`, `sewer`; factions: drowned; **bodies:** `flood_spirit`, `nixie`, `kelpie`, `marsh_kelpie`, `drowned_dead`
- **Who:** unnamed ("the {body} of {place}"); health x2.8 of the body, poise 35.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: flood). Line: "The water in the room stands up and takes a shape, and the shape is angry." Tell: "The {body} draws all its water back into itself, like a wave before it breaks." Answer (known): "Fire boils it back; and the old sluice would let it out, if you knew where." Cue: sound `wave_drawing_back`, look `water_pulled_into_shape`.
- **Phase 2** (from 50% health; wind-ups x0.90, blows x1.15; signature `heavy` every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: dark). Line: "The {body} rolls over the lamps and drowns them." Tell: "The {body} towers up to the roof." Answer (known): "Heat it as it towers and it falls apart." Cue: sound `lamps_drowned_hiss`, look `darkness_with_wet_glints`.
- **Weakness:** `heat` blows x1.5; signature tells +0.3 s with the answer named; learnt from record.
  - record: "the sluice-keeper's book" in the room next to the boss room: "The sluice-keeper's book: "The water in the low hall is held, not trapped. Open the old sluice and it will go out to the river and be glad of it. Until then, fire drives it back.""
- **Other way out `open_the_sluice`** (free, result gone, needs the weakness known): "[E] Open the old sluice" -> "The sluice groans open. The {body} pours past you, out and away to the river, almost gently. The room drains." Town after: "The river ran high and clear for a day, and then the water under {place} was gone. Freed, they say." Deed: "freed the {body} of {place}"
- **Slain:** "The {body} falls apart into a spreading puddle."

### `obsidian_warden`

- **Kinds:** `delve_hold`, `spire`, `vault_library`, `lava_depth`; factions: constructs; **bodies:** `obsidian_golem`, `crystal_golem`, `chalk_giant`
- **Who:** unnamed ("the {body} warden of {place}"); health x3.1 of the body, poise 120.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `heavy` every 3rd wind-up; room: none). Line: "The {body} by the far wall turns its head with a grinding of stone. An old command still moves it: no one passes." Tell: "The {body} draws back one great arm; light leaks from its cracks." Answer (known): "Cold cracks it while it glows; and it stands open as it draws back." Cue: sound `stone_grind`, look `cracks_glow`.
- **Phase 2** (from 60% health; wind-ups x0.95, blows x1.15; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: fire). Line: "Cracks in the {body} glow; the vents in the floor breathe fire." Tell: "The {body} turns its whole body slowly, arms out." Answer (known): "Go under the arms while it turns." Cue: sound `vent_roar`, look `fire_vents`.
- **Phase 3** (from 30% health; wind-ups x0.90, blows x1.25; signature `heavy` every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: collapse). Line: "The {body} slams the walls; the roof shakes loose." Tell: "The {body} draws back one great arm; light leaks from its cracks." Answer (known): "Cold cracks it while it glows; and it stands open as it draws back." Cue: sound `slam_and_rumble`, look `roof_dust`.
- **Weakness:** `cold` blows x1.5; blows while it winds up x1.6; signature tells +0.3 s with the answer named; learnt from record.
  - record: "the makers' rule, carved on a slate" in the room next to the boss room: "The makers' rule: "The warden kneels to the word. Speak it plainly and it will stand aside for ever. Cold cracks its glass; it is open when it draws back to strike.""
- **Other way out `command_word`** (trick, result gone, needs the weakness known): "[E] Speak the command word" -> "You speak the word. The {body} goes down on one knee and stays there, a statue again. It will guard {place} for whoever comes next." Town after: "Someone spoke to the stone warden of {place}, and now it kneels. Folk go and look at it." Deed: "stilled the warden of {place} with a word"
- **Slain:** "The {body} cracks through and falls in pieces."

### `ember_wyrm`

- **Kinds:** `lava_depth`; factions: elementals, great_beast; **bodies:** `magma_wyrm`, `salamander_drake`, `fire_elemental`, `hearth_drake`
- **Who:** unnamed ("the {body} of {place}"); health x3.0 of the body, poise 70.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: none). Line: "Heat rolls out of the dark ahead of it. The {body} drags itself up out of the glowing rock." Tell: "The {body} goes down flat, one foot shut under it: it will roll over that flank." Answer (known): "Get out from beside it before it rolls; water and frost dull its scales." Cue: sound `rock_sizzle`, look `roll_over_flank`.
- **Phase 2** (from 60% health; wind-ups x0.92, blows x1.15; signature `heavy` every 3rd wind-up; room: fire). Line: "The {body} rakes the floor and the rock splits into fire." Tell: "The {body} rears and its throat brightens." Answer (known): "Cold into its throat as it rears." Cue: sound `floor_split_roar`, look `fire_cracks`.
- **Phase 3** (from 30% health; wind-ups x0.86, blows x1.25; signature `sweep` and `heavy` by turns, every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: fire, collapse). Line: "The {body} beats the walls in fury; fire and stone come down together." Tell: "The {body} goes down flat, one foot shut under it: it will roll over that flank." Answer (known): "Get out from beside it before it rolls; water and frost dull its scales." Cue: sound `stone_rain`, look `ember_rain`.
- **Weakness:** `cold` blows x1.5; signature tells +0.3 s with the answer named; learnt from rumour, record.
  - rumour: town talk ("Rumours?"): "Smiths say you'd need cold, a lot of it, to hurt the thing in {place}. Fire only feeds it."
  - record: "a smelter's log" in the room next to the boss room: ""The fire-worm's scales go dull and soft in water. We drove it off with the cistern once.""
- **Other way out:** none (a fight only).
- **Slain:** "The {body} cools, and darkens, and is still."

### `basilisk`

- **Kinds:** `lair`, `beast_nest`, `ruin_hideout`; factions: great_beast; **bodies:** `basilisk`, `sand_wyrm`
- **Who:** unnamed ("the {body} of {place}"); health x2.8 of the body, poise 60.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x0.85; signature `heavy` every 3rd wind-up; room: none). Line: "Statues stand about the room. They were people. In the middle, the {body} turns its head toward you." Tell: "The {body} gathers itself to lunge." Answer (known): "It shuts its eyes as it lunges: that is your moment." Cue: sound `dry_rattle`, look `crouch_gather`.
- **Phase 2** (from 60% health; wind-ups x0.95, blows x0.95; signature `gaze` and `sweep` by turns, every 3rd wind-up; room: none). Line: "The {body} lowers its head and its eyes begin to kindle." Tell: "The {body}'s eyes kindle: turn away, now!" Answer (known): "Back to it until the glow fades." Cue: sound `rising_whine`, look `eyes_kindle_green`.
- **Phase 3** (from 30% health; wind-ups x0.90, blows x1.05; signature `gaze` and `sweep` by turns, every 3rd wind-up, false: `sweep` that turns into `heavy` 0.8 s before it lands; room: collapse). Line: "The {body} batters the walls blind with rage, staring wildly." Tell: "The {body}'s eyes kindle: turn away, now!" Answer (known): "Back to it until the glow fades." Cue: sound `wall_battering`, look `stone_dust`.
- **Weakness:** blows while it winds up x1.6; signature tells +0.3 s with the answer named; learnt from survivor.
  - survivor: "a half-turned man, stone to the knee" in the entry room of level 0: ""It shuts its eyes when it lunges. I saw it, and that's why I'm not stone. Don't look at it when the eyes glow.""
- **Other way out:** none (a fight only).
- **Slain:** "The {body}'s eyes go dull, and the statues are only statues."

### `bog_hag`

- **Kinds:** `cult_shrine`, `haunted_manor`, `fey_hollow`, `sunken_temple`; factions: cult; **bodies:** `hag`, `bog_hag`
- **Who:** named (BossEncounterSim archetype `barrow_wight`; e.g. "Mother Grissel of the Reeds"); health x3.1 of the body, poise 40.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `gaze` and `sweep` by turns, every 3rd wind-up; room: none). Line: "{name} looks up from the kettle and smiles with too many teeth. "Come for a wish, dearie? Everyone pays."" Tell: "{name}'s eyes catch the light like a cat's: look away!" Answer (known): "Turn your back to her and let the glamour pass." Cue: sound `kettle_bubble`, look `cat_eyes`.
- **Phase 2** (from 60% health; wind-ups x0.92, blows x1.10; signature `heavy` every 3rd wind-up; room: dark). Line: "{name} blows out the candles with one breath. "Dark's better, dearie."" Tell: "{name} lifts the ladle and something in it boils." Answer (known): "Fire, she fears fire: burn her as she lifts it." Cue: sound `one_breath_candles`, look `dark_falls`.
- **Phase 3** (from 30% health; wind-ups x0.86, blows x1.20; signature `gaze` and `sweep` by turns, every 3rd wind-up, false: `sweep` that turns into `heavy` 0.8 s before it lands; room: adds). Line: "{name} calls her children out of the mud." Tell: "{name}'s eyes catch the light like a cat's: look away!" Answer (known): "Turn your back to her and let the glamour pass." Cue: sound `mud_suck`, look `shapes_from_mud`.
- **Weakness:** `heat` blows x1.5; signature tells +0.3 s with the answer named; learnt from rumour.
  - rumour: town talk ("Rumours?"): "Grandmother said the old woman in {place} fears fire more than anything, and she'll strike a bargain for coin. Never meet her eyes."
- **Other way out `her_price`** (bargain, result gone, cost 40): "[E] Pay her {cost}" -> "{name} bites the coin. "Done, dearie. Take what you like, and go before I change my mind."" Town after: "Someone paid the old woman in {place}. She's still there. She'll be paid again, by someone." Deed: "paid {name}'s price"
- **Slain:** "{name} shrieks and falls into her own kettle, and the fire under it goes out."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

### `roost_dragon` (region event)

- **Kinds:** `dragon_roost`; factions: any (keyed by kind); **bodies:** `bone_dragon`, `frost_wyrm`, `magma_wyrm`, `sand_wyrm`, `hearth_drake`, `canyon_wyvern`, `prism_drake`, `river_drake` (or any body the plan fields: `any_body`)
- **Who:** named (BossEncounterSim archetype `ashwing_wyrm`; e.g. "Vyrthax the Burner"); health x4.0 of the body, poise 140.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: none). Line: "Bones and coins crunch underfoot. Above you, on the heaped hoard, {name} opens one eye. "Thief."" Tell: "{name} gathers its tail behind it like a whip." Answer (known): "Under the left wing there is an old wound, unhealed: go in there as the tail goes round." Cue: sound `coin_slide_and_breath`, look `tail_gathered`.
- **Phase 2** (from 66% health; wind-ups x0.94, blows x1.15; signature `heavy` every 3rd wind-up; room: fire, collapse). Line: "{name} rears and breathes; the roof cracks in the heat and the floor runs with fire." Tell: "{name} rears, wings wide, and its chest glows." Answer (known): "The old wound under the wing is open when it rears: strike it." Cue: sound `deep_inhale_roar`, look `chest_glow_wings_wide`.
- **Phase 3** (from 33% health; wind-ups x0.88, blows x1.30; signature `sweep` and `heavy` by turns, every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: dark, fire). Line: "Smoke fills the roost. Through it {name} comes on, burning." Tell: "{name} gathers its tail behind it like a whip." Answer (known): "Under the left wing there is an old wound, unhealed: go in there as the tail goes round." Cue: sound `smoke_roar`, look `smoke_fills_roost`.
- **Weakness:** blows while it winds up x1.6; signature tells +0.3 s with the answer named; learnt from rumour, record, survivor.
  - rumour: town talk ("Rumours?"): "Old Tam swears his father speared {name} under the wing, years back, and it never healed. Ask him. He tells it every night."
  - record: "an old dragon-hunter's account" in the room next to the boss room: "A hunter's account: "I put a spear in it under the left wing, forty years gone. That wound never closed. When it rears, the wound is there.""
  - survivor: "a shepherd who was carried off and dropped" in the entry room of level 0: ""I was in the roost. I saw it rear, and under the wing the scales were gone: an old wound, black and raw.""
- **Other way out `tribute`** (bargain, result gone, cost 120, the boss hoard is forfeit): "[E] Offer {cost} a season as tribute" -> "{name} considers you, and the coin. "Bring it each season, little thief, and I will hunt elsewhere."" Town after: "{name} is paid off. Paid by us, in every loaf. Still: the flocks come home." Deed: "bought peace from {name} with tribute"
- **Slain:** "{name} falls across its hoard and the roost shakes. It is over."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

### `hive_queen`

- **Kinds:** `insect_hive`; factions: any (keyed by kind); **bodies:** `wasp_queen`, `giant_termite`, `giant_spider`, `ettercap`, `gloom_moth` (or any body the plan fields: `any_body`)
- **Who:** unnamed ("the {body} of {place}"); health x2.8 of the body, poise 35.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: adds). Line: "The walls are paper and wax, and they hum. At the heart of the hive the {body} turns toward you." Tell: "The {body} draws back on its legs, wings buzzing up." Answer (known): "Fire and smoke drive it back; burn the comb." Cue: sound `hum_rising`, look `workers_pour`.
- **Phase 2** (from 50% health; wind-ups x0.88, blows x1.20; signature `heavy` every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: dark). Line: "The {body} tears the wax from the lamps; the hive goes dark and loud." Tell: "The {body} curls its sting forward." Answer (known): "Smoke slows the sting; strike as it curls." Cue: sound `wax_tearing`, look `lamps_out`.
- **Weakness:** `heat` blows x1.5; signature tells +0.3 s with the answer named; learnt from rumour.
  - rumour: town talk ("Rumours?"): "Beekeepers know: smoke a hive and the queen sickens. Seal the hive at {place} and smoke it, and wait."
- **Other way out `smoke_it_out`** (starve, result sealed): "[E] Stuff the vents with smouldering brush and seal them" -> "The hive fills with smoke. The hum falters. In a few days it will be silent." Town after: "Someone smoked the hive at {place}. It's going quiet." Deed: "smoked out the hive of {place}"
- **Slain:** "The {body} falls, and the hum dies with it."

### `gaoler`

- **Kinds:** `oubliette`; factions: any (keyed by kind); **bodies:** `bandit`, `revenant_soldier`, `tyrant_guard`, `deserters`, `rot_hulk` (or any body the plan fields: `any_body`)
- **Who:** named (BossEncounterSim archetype `troll_matriarch`; e.g. "Harl the Turnkey"); health x3.0 of the body, poise 70.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `heavy` every 3rd wind-up; room: none). Line: "{name} jangles the great ring of keys. "Another one for the pit. Go easy, and I'll give you a cell with a window."" Tell: "{name} swings the key-ring back for a blow." Answer (known): "The keys are heavy and slow: step in as they go back." Cue: sound `keys_jangle`, look `key_ring_back`.
- **Phase 2** (from 60% health; wind-ups x0.92, blows x1.10; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: adds). Line: "{name} rings the alarm-chain: the turnkeys come running." Tell: "{name} sweeps the chain out at your legs." Answer (known): "Jump the chain; he overreaches every time." Cue: sound `alarm_chain`, look `turnkeys_running`.
- **Phase 3** (from 30% health; wind-ups x0.86, blows x1.20; signature `heavy` every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: dark). Line: "{name} kicks the brazier into the pit; the cells go dark." Tell: "{name} swings the key-ring back for a blow." Answer (known): "The keys are heavy and slow: step in as they go back." Cue: sound `brazier_tumble`, look `cells_dark`.
- **Weakness:** blows while it winds up x1.6; signature tells +0.3 s with the answer named; learnt from survivor.
  - survivor: "a prisoner, thin as a rake, at the grating" in the entry room of level 0: ""He swings slow with those keys. And the cells: if you open them, we will help you. Every one of us.""
- **Other way out `open_the_cells`** (free, result slain, needs the weakness known): "[E] Throw open the cells" -> "You drag the cell bolts back one after another. The prisoners come out of the dark and go for {name} with their bare hands." Town after: "The pit at {place} was opened. The ones who came out are thin and strange, and they talk of {name}, who is dead." Deed: "freed the prisoners of {place}"
- **Slain:** "{name} goes down, and the key ring rolls away across the stones."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

### `grey_lady`

- **Kinds:** `haunted_manor`, `crypt`; factions: any (keyed by kind); **bodies:** `restless_ghost`, `shard_wraith`, `echo_spirit`, `revenant_soldier` (or any body the plan fields: `any_body`)
- **Who:** named (BossEncounterSim archetype `barrow_wight`; e.g. "Lady Elswyth the Grey Lady"); health x2.8 of the body, poise 30.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `gaze` and `heavy` by turns, every 3rd wind-up; room: none). Line: "A woman in grey stands at the window that looks out on nothing. "Is it you? At last? No. No, it is not you."" Tell: "{name} turns her face to you: do not look at it!" Answer (known): "Turn away and say nothing; she only wants to be seen." Cue: sound `sob_breath`, look `face_turning`.
- **Phase 2** (from 60% health; wind-ups x0.92, blows x1.10; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: dark). Line: "{name} weeps, and the candles go out one by one." Tell: "{name} draws her grey sleeves back, wide." Answer (known): "A blessing scatters her; and her ring would let her go." Cue: sound `candles_one_by_one`, look `dark_gallery`.
- **Phase 3** (from 30% health; wind-ups x0.86, blows x1.20; signature `gaze` and `heavy` by turns, every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: adds). Line: ""Stay with me!" The portraits on the walls step down out of their frames." Tell: "{name} turns her face to you: do not look at it!" Answer (known): "Turn away and say nothing; she only wants to be seen." Cue: sound `frames_creak`, look `portraits_step_down`.
- **Weakness:** `sanctity` blows x1.5; signature tells +0.3 s with the answer named; learnt from record.
  - record: "a bundle of letters tied in faded ribbon" in the room next to the boss room: "Her letters, tied in ribbon: "My love, I wait with your ring on my finger. I will not rest until it is in your hand again." The last one is unanswered."
- **Other way out `return_the_ring`** (rest, result gone, needs the weakness known): "[E] Take the ring from the letters and give it to her" -> "You hold out the ring. {name} looks at it a long time, and smiles, and is gone. The house is only a house." Town after: "The grey lady of {place} is gone. Someone gave her back her ring, they say." Deed: "laid {name} to rest"
- **Slain:** "{name} comes apart like mist in the morning."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

### `rime_wight`

- **Kinds:** `ice_cavern`; factions: great_beast, beasts; **bodies:** `ice_wight`, `frost_giant`, `yeti`, `wendigo`, `frost_wyrm` (or any body the plan fields: `any_body`)
- **Who:** unnamed ("the {body} of {place}"); health x3.0 of the body, poise 80.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `heavy` every 3rd wind-up; room: none). Line: "Your breath freezes before your face. In the blue heart of the cavern the {body} stands up out of the ice." Tell: "The {body} lifts a fist of ice." Answer (known): "Fire, it melts: strike with flame as it lifts." Cue: sound `ice_creak`, look `breath_frost_halo`.
- **Phase 2** (from 60% health; wind-ups x0.92, blows x1.15; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: collapse). Line: "The {body} roars; the icicles in the roof shiver loose." Tell: "The {body} draws back and breathes in the cold." Answer (known): "Burn the ice it breathes; get behind it." Cue: sound `icicles_ring`, look `icicles_falling`.
- **Phase 3** (from 30% health; wind-ups x0.86, blows x1.25; signature `heavy` every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: dark). Line: "A whiteout fills the cavern; the {body} is somewhere in it." Tell: "The {body} lifts a fist of ice." Answer (known): "Fire, it melts: strike with flame as it lifts." Cue: sound `wind_howl`, look `whiteout`.
- **Weakness:** `heat` blows x1.5; signature tells +0.3 s with the answer named; learnt from rumour.
  - rumour: town talk ("Rumours?"): "Trappers say the cold thing in {place} goes soft by a fire. Take a torch, take two."
- **Other way out:** none (a fight only).
- **Slain:** "The {body} shatters like a frozen pond."

### `thorn_queen`

- **Kinds:** `fey_hollow`; factions: any (keyed by kind); **bodies:** `huldra`, `leshy`, `green_man`, `redcap`, `woodwose`, `pixie_swarm`, `vine_horror` (or any body the plan fields: `any_body`)
- **Who:** named (BossEncounterSim archetype `troll_matriarch`; e.g. "Briar of the Hollow Hill"); health x2.9 of the body, poise 40.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `gaze` and `heavy` by turns, every 3rd wind-up; room: none). Line: "Roots part like a curtain. {name} sits in a chair of living thorn. "A guest. Will you play, or will you bleed?"" Tell: "{name}'s eyes turn green as new leaves: look away!" Answer (known): "Look away: she cannot take what is not given." Cue: sound `leaves_rustle_laugh`, look `eyes_green`.
- **Phase 2** (from 60% health; wind-ups x0.92, blows x1.10; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: adds). Line: "{name} laughs, and her children come out of the roots." Tell: "{name} sweeps her thorn-train round." Answer (known): "A clean cut parts the thorns; go through." Cue: sound `roots_creak`, look `children_from_roots`.
- **Phase 3** (from 30% health; wind-ups x0.86, blows x1.20; signature `gaze` and `heavy` by turns, every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: dark). Line: "The light of the hollow goes out like a blown candle; only her eyes remain." Tell: "{name}'s eyes turn green as new leaves: look away!" Answer (known): "Look away: she cannot take what is not given." Cue: sound `candle_blown`, look `only_eyes_glow`.
- **Weakness:** `cut` blows x1.5; signature tells +0.3 s with the answer named; learnt from rumour, record.
  - rumour: town talk ("Rumours?"): "My gran said the lady in the hollow hill loves a riddle. Answer hers right and she'll let you go. And a clean blade parts her thorns."
  - record: "a tinker's song-sheet" in the room next to the boss room: "A tinker's song-sheet, the last verse: "Ask the Thorn her riddle back / what grows the more you take away? / Say 'a hole', and she will laugh / and let you go upon your way.""
- **Other way out `answer_the_riddle`** (trick, result gone, needs the weakness known): "[E] Answer her riddle" -> ""A hole," you say. {name} claps her hands with delight. "Clever guest! Take your prize, and come again."" Town after: "Someone answered the riddle of the hollow hill. The fair folk are pleased, and the milk doesn't sour." Deed: "answered the riddle of {name}"
- **Slain:** "{name} withers into a heap of dry thorns."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

### `sapper_captain`

- **Kinds:** `siege_tunnel`; factions: any (keyed by kind); **bodies:** `deserters`, `revenant_soldier`, `raiders`, `bandit`, `tyrant_guard` (or any body the plan fields: `any_body`)
- **Who:** named (BossEncounterSim archetype `troll_matriarch`; e.g. "Captain Brann of the Old Siege"); health x3.0 of the body, poise 60.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `heavy` every 3rd wind-up; room: none). Line: "{name} looks up from a map nailed to the timbers. "The war's over? No one told me. No one tells sappers anything."" Tell: "{name} lifts the mattock in both hands." Answer (known): "His old wound pulls him short: step in as he lifts." Cue: sound `mattock_lift_grunt`, look `mattock_high`.
- **Phase 2** (from 60% health; wind-ups x0.92, blows x1.10; signature `sweep` and `heavy` by turns, every 3rd wind-up; room: collapse). Line: "{name} puts a match to a fuse: the tunnel roof is coming down." Tell: "{name} swings the lantern pole round." Answer (known): "Duck under the pole; he swings high." Cue: sound `fuse_hiss`, look `sparks_along_fuse`.
- **Phase 3** (from 30% health; wind-ups x0.86, blows x1.20; signature `heavy` every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: adds). Line: ""Up, lads! Up and at them!" His sappers come at you from the side galleries." Tell: "{name} lifts the mattock in both hands." Answer (known): "His old wound pulls him short: step in as he lifts." Cue: sound `shouts_in_galleries`, look `lanterns_in_side_tunnels`.
- **Weakness:** blows while it winds up x1.6; signature tells +0.3 s with the answer named; learnt from survivor.
  - survivor: "an old sapper who deserted him" in the entry room of level 0: ""He took a sword in the side at the breach and it never mended right. He swings short. He'd yield, I think, if he thought it honourable.""
- **Other way out `spare`** (spare, result gone, from phase 3): "[E] Offer {given} honourable terms" -> "{name} looks at you for a long while, then lays the mattock down. "Honourable terms. At last." He walks out into daylight for the first time in years." Town after: "The old siege is finally over. {name} came out of the tunnels and asked the way home." Deed: "took the surrender of {name}"
- **Slain:** "{name} falls among the tunnel props, and the old siege ends with him."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

### `cult_hierophant`

- **Kinds:** `cult_shrine`, `spire`, `catacomb`, `ruin_hideout`; factions: cult; **bodies:** `bone_cult`, `serpent_cult`, `plague_lord`
- **Who:** named (BossEncounterSim archetype `barrow_wight`; e.g. "Brother Aulus the Voice Below"); health x3.1 of the body, poise 50.
- **Phase 1** (from 100% health; wind-ups x1.00, blows x1.00; signature `heavy` every 3rd wind-up; room: none). Line: "{name} spreads both arms before the altar. "You come at the hour of the rite. That is no accident."" Tell: "{name} raises the rite-knife over the head." Answer (known): "A blessing burns the rite out of them: strike holy as the knife goes up." Cue: sound `chant_swell`, look `knife_raised`.
- **Phase 2** (from 60% health; wind-ups x0.92, blows x1.10; signature `gaze` every 3rd wind-up; room: ward). Line: "{name} chants and the standing stones round the room kindle: a ward closes about the altar." Tell: "{name}'s eyes roll white: look away!" Answer (known): "Turn your back to the trance." Cue: sound `stones_kindle`, look `ward_ring`.
- **Phase 3** (from 30% health; wind-ups x0.86, blows x1.20; signature `sweep` and `heavy` by turns, every 3rd wind-up, false: `heavy` that turns into `sweep` 0.8 s before it lands; room: adds, dark). Line: "{name} calls the faithful from the cells and snuffs the sanctuary lamps." Tell: "{name} sweeps the censer round on its chain." Answer (known): "Go in under the chain while it swings out." Cue: sound `lamps_snuffed`, look `faithful_from_cells`.
- **Weakness:** `sanctity` blows x1.5; blows while it winds up x1.6; signature tells +0.3 s with the answer named; learnt from record, rumour.
  - record: "a confession scratched on a cell wall" in the room next to the boss room: "A confession found in a cell: "The rite cannot bear a blessing. When the Voice raises the knife it is open, all its mind on the rite.""
  - rumour: town talk ("Rumours?"): "They say the cult under {place} can't abide a holy word, and their leader's eyes go blind in the rite."
- **Other way out `spare`** (spare, result gone, from phase 3): "[E] Offer {given} mercy" -> "{name} lets the knife fall. "There is no rite without the faithful." They go out of {place} in a silent line." Town after: "The cult left {place}. {name} walked at the front, saying nothing." Deed: "showed mercy to {name}"
- **Slain:** "{name} falls across the altar, and the rite is broken."; the deed history names it, BossEncounterSim records the kill (Chronicle `submit_deed`) and mints its relic

## Duels are best of three (2026-12-23)

One duel is a draw of the hall and of who calls whom when. With the new layouts the readers lost 7 of 75; eight bosses over
three other halls each: 69 of 72 won, the three lost by three different bosses. So `test_db_boss_duels` fights a duel that
goes the wrong way twice more, in other halls and with other draws, and most of the three decide, for the readers and for the
one who reads nothing alike (`--shift=N` for a run in other halls). Under that rule: 72 of 75 readers at first, then
hive_queen `band_k` 0.7 to 0.95 and thorn_queen 0.85 to 1.05 (won in 13 s, under the 15 the band asks), flood_spirit and
sapper_captain 1.0 to 0.88 (four halls each: 24 of 24 won). Open: barrow_king by guard, with the PC weapons lane.
