# How the game speaks (VOICE)

The game has one voice. It is a careful local telling you what you need: **plain, warm, dry, exact.** It is never
modern, never shouting, never a system printing its state. This sheet is binding for every line a player can read:
notices, cards, prompts, quests, people's speech and the character sheet. `tools/voice_lint` checks the part that can
be counted (section 7); the rest is judged by reading.

## 1. The one rule

**A sentence says what happened and what one can do.** Lead with the event in the world, then the cost or the
consequence, then the next step if there is one. Nothing else.

| Not this | This |
| --- | --- |
| `COUNTERFEIT DETECTED (Eastgate): seized=12 coins, fine=40 cp, crime_id=7` | The watch found false coins on you at Eastgate. They took 12 and fined you 40 coppers. |
| `INFAMY [oath_broken_degradation]!` | Word spreads that you broke your oath. People trust you less. |
| `Skill up! smithing 12 -> 13` | Your smithing improves (13). Heavier work at the forge pays a little more. |
| `next draw in 1 day(s)` | Next draw tomorrow. / Next draw in 3 days. |

## 2. Tone

- **Plain**: short sentences, common words, active voice. One idea per sentence. A notice is one or two sentences.
- **Warm**: people are people. Name them, say what they did. A loss is said kindly and directly, never mocked.
- **Dry**: understatement over excitement. No exclamation marks in notices or cards; a person may use one when they
  would really shout ("Thief!").
- **Exact**: numbers when the player acts on them (price, hours, days, standing). No numbers that only a system uses.
- **In period**: no modern words (OK, system, mechanic, buff, stats, XP, cooldown, spawn, NPC, quest log, loot table),
  no SI or lab units (°C, Hz, cents, kg, km, %), no element symbols (Cu-Sn, Sn-Pb). Heat is "warm", "hot", "white-hot";
  distance is paces, a short walk, an hour's walk; shares are "a third", "most", "half".
- **British spelling**: colour, armour, traveller, grey, honour, favour, centre.

## 3. Never

- ALL CAPITALS for emphasis or titles (an acronym that a person would say is fine: none exist in the valley yet).
- Raw ids, slugs or class names: `oath_broken_degradation`, `cottage_ne`, `RoyalMintSim`, `[faction:3]`. Say the
  thing's name in words.
- Lazy plurals: `(s)`, `%d day%s` built by hand. Use `VoiceWords.count(n, "day")`.
- A hard-coded key in text (`[E]`, `[T]`): the prompt takes the key from the binder (`InputBinder.get_binding_display`).
- A second word for a thing that has a word (section 4).

## 4. One word for each thing

| Thing | The word | Never |
| --- | --- | --- |
| Money | **copper / coppers** ("1 copper", "12 coppers", "no coppers"); in code always `VoiceWords.money(n)`, which reads the theme's lexicon (`currency.major`) | cp, coin(s) as a sum, silver, pence, penny, crowns as money, gold as money. "Coin" stays only as the object ("a false coin") or in idiom ("free with coin") |
| Time of day | the clock as `06:00`, or words: dawn, morning, noon, afternoon, dusk, evening, night | ticks, game minutes, 6 AM |
| Lengths of time | hours, days (`VoiceWords.count`); "tomorrow", "after dawn" | turns, ticks, cycles |
| The realm | **the realm** (the polity); its ruler by title and name; the valley is **the valley**; towns by name | kingdom/state/nation interchangeably, "faction" in player text |
| Groups a player joins | by their own name ("the Wardens", "the Smiths' Hall"); in general **company** | faction, guild-id |
| Ranks | the group's own title in words (Warden, Elder) and "rank" in general | tier, level, grade |
| Standing | **standing** with a group or town ("your standing with the watch") | reputation score, rep, fame points |
| Skill growth | "your smithing improves (13)"; perks are **knacks** in speech, by their name on the sheet | level up, XP, skill points |
| Companions | **companions**; following you is "travelling with you" | party members, followers (in text) |
| The watch and law | the watch, a warrant, a fine, the assize, the lock-up | police, ticket, jail |
| The player's home | **home**, or the house by its name ("Eastgate Cottage") | property, asset |

## 5. Kinds of text

- **Notices (toasts)**: past tense, what happened and the consequence. One or two sentences, no greeting, no "!".
  "You worked a 6-hour shift at the smithy: 18 coppers. The forge is yours again after dawn (06:00)."
- **Prompts**: verb first, what it does and what it costs: "Work at the smithy (6 hours, about 18 coppers)". When
  refused, why and when: "Worked today: again after dawn (06:00)".
- **Cards and panels**: a title in title case, a line of plain sentence case, then numbers the player acts on.
  Buttons are verbs ("Pay the fine", "Hear her out", "Leave").
- **Quests and notices on boards**: who wants it, what, where, the reward in coppers, how long it stands.
- **People**: speak in their own person, present tense, contractions allowed, by mood and station. A guard is clipped,
  a priest gentle, a drunk loose. They never say numbers a person would not know, never ids, never system words.
  No one says the same line to the player twice in one day; a pool with one line is a bug (section 6).
- **The character sheet**: name the thing, its number, and one line on what it does in play.

## 6. Names and variety

- No two living people in one valley share a first name. Names are spelled as in `data/names/canon.json`
  (the realm's capital is **Belorgard**).
- Names are names, not job-puns (no "Orin Forge" the smith, "Maelis Coin" the factor).
- Every bark, greeting and companion pool a player meets more than once a day has at least four lines, chosen by
  mood, weather, what just happened and who is speaking, and a line is not repeated to the player within a day.

## 7. What the lint checks (`tools/voice_lint`, in data_tools_ci)

Over player-facing text in the walked world (the valley's scenes and sims, life, data dialogue, notices, items,
creator), minus what `data/ui/out_of_play.json` hides (CT's list): (V01) three or more all-caps words; (V02) a raw id or
class name in a literal; (V03) units °C, Hz, cents, element symbols; (V04) the old money words in a sum (`%d cp`,
pence, silver/crowns as money, "coin" after a number); (V05) twin first names among the valley's living people and
names off the canon list; (V06) `(s)` plurals and hard-coded `[E]`-style keys; (V07) a one-line pool for a bark,
greeting or companion line. It holds a baseline per file that can only go down, like theme_lint, and each rule has a
planted fault that it catches.

## 8. Slips found in play, and why they happened (AUDIT_2 #9; `test_voice_slips`)

- **A noun that brings its own article** ("a sack of flour") never follows "the" in a template: say `{item_name}`, or
  `{item_the}` once it has been named ("You pay and stow the sack of flour.").
- **A Chronicle line is a record, not speech.** Pass it through `ChronicleFormat.told(raw)`: no tag, no state word, no
  raw date, a full stop. A tag the build has no label for (ARMY, LEAGUE, OFFICE...) is dropped, never shown.
- **A date** goes through `PlayerWords.date_words` ("Ciderfall, Year 5").
- **People are missed only by one who met them**: the leaving of a road party is told only after its card was opened.
- **A price is the sum charged.** The decrees quote `cost` from the Chronicle's `directive_check` / `war_targets`
  (`directive_cost`, the figure the applier takes), never a number reckoned in the card.
- **"[@interact]"** was not on the screen at the muster, the sellswords, the stable, the land or Maud: QA's driver
  prints `ValleyHUD.prompt_text()`, the raw prompt by design, and those five were the first to use the marker. The cap
  did show "@interact" when no key is bound, and "@mouse_middle" for a mouse button: both mended.
- **The healer who only talks** (Edyth, hp 30): the needs' places, she among them, are offered only with
  `player.needs` = full, and QA's fighter played the default. Lane N has the fix on `claude/cloud-n-rv-audit2`
  (`healer_open`, `wants_healer`); not repeated here.

## 9. One afternoon, everybody asked (ledger P33, P34, V126; `test_life_lines`)

What the player meets: he goes round Belorgard, asks each of them everything, and hears each in their own words. The
smith talks of hinges, the clerk of his columns, the children of the frog; the weather they speak of is the one overhead.

- **The measure.** Nineteen people, everything their talk offers but threats, bribes, trade and farewells, 13:00 to
  about 16:00. Every sentence of 15 letters or more counts, with names masked ("I like Harl." and "I like Odile." are
  one). On the base 104 of 278 sentences came from two mouths or more (0.37). The limit is one in ten.
- **What is remembered.** `DialogueMemory.spoken` keeps today's sentences and who said them, whatever pool they came
  from. `TextGrammar.realise` draws a line again (six times at most) when somebody else has said a sentence of it; what
  need not be said at all (`or_silent`: a second remark, a price tip) is then left out. A pool that is spent begins
  again with what was heard longest ago. Saved with the people, cleared each day, one memory for each player.
- **Facts may be repeated, in other words.** So a fact has its pool too: the lost wagons, the figures of a price
  (`prices.figures`), the notice (`request.board`), a rumour he holds already (`retell_other`; "As I told you" only
  from the one who told him).
- **A trait comes with its reason (V126).** Never "is loyal", but what he did or does. `people.known.<key>` has six lines
  for each of the town's own, and each holds only while the trait, the quirk or the rival it speaks of is theirs
  (`has:subject.poles:loyal`). Anybody else: a deed the speaker knows of (`subject.deed`), else a habit.
  A new resident in `valley_cast.json` should get such a pool.
- **One trade each.** `{speaker.trade|noun}` is the word for the person's own job (`jobs` in the lexicon). Do not write
  `{speaker.role|noun}` of a speaker: a role has several nouns, and Marta was a chandler and a trader by turns.
- **Wants of their own.** `people/data/wants.json`: only Lyra, Orin and Marta are after the guild seat, and each says so with
  the name of another of them; the smith, the clerk and the carter want what a smith, a clerk and a carter would.
  (Cloud MQ's `TownMatters.ambition` has the same words and takes over when its branch is in.)
- **No courting of kin.** Not a line but seen in the same talk: an heir's own parent was offered as "Court Orin". The
  heir plays on in the same Person, and the record of the marriage was emptied. `ValleyFamily.is_kin` now reads the family
  record; the parent is kin to the heir and no longer calls them husband or wife (`test_n_family_unit`, KIN).
- **Lines for a speaker** carry `speaker.job`, `speaker.role` or `speaker.age_band` in `when` and a weight of 3 (a child's
  12). Do not let a priest say what a shopkeeper would: "How's trade?" is asked out of doors only of those who trade.
- **One way into a sentence**: a line gets one oath, hedge or "Truth is," at most.
- **Speech (P32).** Charm's odds read the player's charm from the skill page: 30 with none, 100 at charm 200 (before, 30
  for everybody). The listener's traits count as before: the vain are easier, the honest harder.

For the PC to look at: the longer talk lines in the panel at the largest text size (Marta and Orin at noon), and a guard's
barks at the gate in the evening.
