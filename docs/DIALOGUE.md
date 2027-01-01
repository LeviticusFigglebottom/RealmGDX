# REALM: Dialogue, Barks and Generated Text

*Status: v1 draft, 2026-12-10. Implements GAME_PLAN §4.9 "Dialogue (core, starts in M2)" and the narration half of P3 ("an emergent world nobody can read is just noise"). The data lives in `data/dialogue/` (core, theme-neutral) and `data/themes/fantasy/dialogue/` (every word the player reads). Sections 9 and 10 list what this area needs from other owners; nothing outside the dialogue files was edited.*

---

## 1. What this system is for

Dialogue is the main way the simulation becomes perceivable. Every trait, quirk, memory, rumour, price and deed the Chronicle tracks should come out of somebody's mouth, onto a notice board or into a book within about 10 minutes of play (P3). Three rules:

1. **Nothing is said that the world doesn't know.** Every line is built from live state: an Info row, a Relationship edge, a price, a Situation, an Event. Lies are FABRICATED Info rows, so the sim knows about them too. There are no flavour lines that contradict the world.
2. **The same question gets a different answer from a different person** (P4). One menu everywhere, but the answer is coloured by the <!-- count: cultures.traits -->8<!-- /count --> traits, mood, opinion of you, role, quirks and place. The same arson reads as grief, fear, glee, piety or a business opportunity depending on who tells it.
3. **Words never change the sim.** Text is presentation. Attitude outcomes (bribe, threaten, lie, gift) leave the Bubble as journaled **Deeds** (SIM_CONTRACT §10), exactly as the contract already says dialogue acts do.

Tone (owner decision 3): **whimsical voice with dark undertones.** People are funny, warm and specific, and they live next to gallows, plague pits and bad lords. The darkness is in *what* they talk about (a dark place, a dark event), not in a grim global register. STYLE_RULES C2 applies to words too: every dark subject keeps one warm or funny detail. The gravedigger is the most cheerful person in town.

## 2. Files

```
data/dialogue/                      core: tokens, predicates and symbol ids only (no prose)
  _index.json                       registry + lint rules
  context.json                      the context contract: variables, predicate language, expansion syntax, document scopes
  voice.json                        trait / mood / opinion / role / place / knob -> tag weights; transforms; address rules
  topics.json                       Daggerfall-style topic menu, conversation flow, refusals, "Why?"
  attitudes.json                    charm / threaten / bribe / lie / plead / gift checks + haggling model
  deed_surfacing.json               how deeds reach conversation: ladder, framing, hedges, distortion, judgement table
  barks.json                        67 ambient bark triggers with priorities and cooldowns
  documents.json                    14 text generators (chronicles, proclamations, ballads, epitaphs, letters...)
  quirk_hooks.json                  quirk effect tags -> tics, barks, self-descriptions, confessions

data/themes/fantasy/dialogue/       theme: all fantasy words
  lexicon.json                      nouns/verbs for core tokens (roles, deeds, events, goods tags, sites, buildings,
                                    substances, weapon families, bonds, weather, seasons, trait-pole adjectives, quirk args)
  common.json  greeting.json  smalltalk.json  rumour.json  deeds.json  haggle.json  request.json
  refusal.json  threat.json  attitudes.json  barks.json  quirks.json  documents.json
```

**Size of the fantasy pack (v1):** <!-- count: dialogue.symbols -->935<!-- /count --> symbols, about <!-- count: dialogue.fragments -->5,693<!-- /count --> fragments.

| File | Symbols | Fragments | Covers |
|---|---|---|---|
| documents.json | <!-- count: dialogue.file.documents.symbols -->162<!-- /count --> | <!-- count: dialogue.file.documents.fragments -->543<!-- /count --> | chronicle entries for <!-- count: dialogue.children.chron.entry -->58<!-- /count --> event kinds, <!-- count: dialogue.children.chron.frame -->13<!-- /count --> author-bias frames, book titles, proclamations (<!-- count: dialogue.children.procl.heading -->5<!-- /count --> governments x <!-- count: dialogue.children.procl.decree -->11<!-- /count --> decree kinds, penalties by law harshness), wanted notices, ballads (<!-- count: dialogue.children.ballad.couplet -->4<!-- /count --> moods), epitaphs (<!-- count: dialogue.children.epitaph.body -->10<!-- /count --> causes), letters (<!-- count: dialogue.children.letter.body -->6<!-- /count --> kinds), diaries, ledgers, almanacs, sermons, digests, epithets |
| barks.json | <!-- count: dialogue.file.barks.symbols -->111<!-- /count --> | <!-- count: dialogue.file.barks.fragments -->723<!-- /count --> | fire (alarm, bucket chain, chain leader, firebreak, belongings, panic, thanks, blame, contained, aftermath, rebuild), crime, combat, guards, crier, hawkers, dark events, morphology, situations, weather, tavern, temple, wild, children, <!-- count: dialogue.children.bark.idle -->20<!-- /count --> role idles, companions |
| smalltalk.json | <!-- count: dialogue.file.smalltalk.symbols -->28<!-- /count --> | <!-- count: dialogue.file.smalltalk.fragments -->482<!-- /count --> | weather, seasons, festivals, biome ambience, **one true folk saying for every biome quirk in the registry (<!-- count: dialogue.cases.lore.quirk -->111<!-- /count -->)**, places and directions, dark-site warnings, self, faith |
| rumour.json | <!-- count: dialogue.file.rumour.symbols -->47<!-- /count --> | <!-- count: dialogue.file.rumour.fragments -->407<!-- /count --> | rumour framing and bodies by event kind, <!-- count: dialogue.cases.rumour.situation -->12<!-- /count --> situation kinds, people talk by bond and opinion, trait gossip (now in people.json), politics, news, "Why?" |
| deeds.json | <!-- count: dialogue.file.deeds.symbols -->84<!-- /count --> | <!-- count: dialogue.file.deeds.fragments -->385<!-- /count --> | the deed line parts: <!-- count: dialogue.children.deeds.when -->5<!-- /count --> freshness rungs, <!-- count: dialogue.children.deeds.source -->4<!-- /count --> source framings, <!-- count: dialogue.children.deeds.sure -->4<!-- /count --> certainty hedges, <!-- count: dialogue.children.deeds.what -->40<!-- /count --> deed kinds, <!-- count: dialogue.children.deeds.distort -->5<!-- /count --> distortion operators, <!-- count: dialogue.children.deeds.react -->15<!-- /count --> reactions, morphology remarks |
| greeting.json | <!-- count: dialogue.file.greeting.symbols -->63<!-- /count --> | <!-- count: dialogue.file.greeting.fragments -->441<!-- /count --> | menu labels, <!-- count: dialogue.children.address -->18<!-- /count --> forms of address, greetings by acquaintance, hostility, fire, dying words, farewells |
| common.json | <!-- count: dialogue.file.common.symbols -->25<!-- /count --> | <!-- count: dialogue.file.common.fragments -->211<!-- /count --> | hedges, curses, pious and profane oaths, liar's tells, asides, similes |
| quirks.json | <!-- count: dialogue.file.quirks.symbols -->53<!-- /count --> | <!-- count: dialogue.file.quirks.fragments -->243<!-- /count --> | tics, self-descriptions and confessions for every quirk effect tag |
| request.json | <!-- count: dialogue.file.request.symbols -->44<!-- /count --> | <!-- count: dialogue.file.request.fragments -->264<!-- /count --> | hooks, <!-- count: dialogue.children.request.kind -->13<!-- /count --> situation kinds, urgency ladder, rewards, the <!-- count: dialogue.children.request.beat -->16<!-- /count --> beat templates, accept, decline, moot, thanks |
| haggle.json | <!-- count: dialogue.file.haggle.symbols -->24<!-- /count --> | <!-- count: dialogue.file.haggle.fragments -->220<!-- /count --> | haggling by offer band, fencing, scarcity, item histories, price talk with causes |
| attitudes.json | <!-- count: dialogue.file.attitudes.symbols -->25<!-- /count --> | <!-- count: dialogue.file.attitudes.fragments -->137<!-- /count --> | responses to charm, threaten, bribe, lie, plead and gift; the player's lie claims |
| refusal.json | <!-- count: dialogue.file.refusal.symbols -->29<!-- /count --> | <!-- count: dialogue.file.refusal.fragments -->193<!-- /count --> | refusal by reason (<!-- count: dialogue.refusal_reasons -->12<!-- /count --> reasons) |
| threat.json | <!-- count: dialogue.file.threat.symbols -->31<!-- /count --> | <!-- count: dialogue.file.threat.fragments -->182<!-- /count --> | vows, guard warnings and arrests, hold-ups, mobs, rival notables, defeat |
| town.json | <!-- count: dialogue.file.town.symbols -->128<!-- /count --> | <!-- count: dialogue.file.town.fragments -->750<!-- /count --> | the walked town naming its troubles (TownStory stages, TownTalk) and the Chronicle's town news |
| people.json | <!-- count: dialogue.file.people.symbols -->22<!-- /count --> | <!-- count: dialogue.file.people.fragments -->198<!-- /count --> | lines by trade, trait and mood: **trait gossip in <!-- count: dialogue.cases.people.trait_gossip -->23<!-- /count --> cases**, one memory across mouths, the reason for a trait |

## 3. The text grammar (`realm-grammar/1`)

Tracery-like, with conditions and voice tags. A theme file is `{format, theme, area, symbols{}}`. All theme dialogue files share **one symbol namespace**.

A **fragment** is a string, or `{t, w, tags, when, once}`:

```json
{"t": "Rain's good for one thing: nobody's setting fires.",
 "when": ["place.weather in [rain, downpour]", "settlement.burned_recent > 0"], "tags": ["dark"]}
```

| Syntax | Meaning |
|---|---|
| `#sym#`, `#sym.cap#` | expand a symbol; modifiers `cap capall a s pos lower ed` |
| `{path}` | insert a context value; token values go through the lexicon |
| `{path\|form}`, `{path\|form.cap}`, `{path\|cap}` | lexicon form (`noun plural adj verb_past verb_ing title address`) and/or modifier |
| `[key:#sym#]` | bind once, reuse as `#key#` within the line |
| `(?text?)` | optional clause, kept with probability `verbosity_keep` (`dialogue.verbosity`) |
| `when: [...]` | all predicates must hold; trait poles are readable directly: `cruel >= 40`, `has:speaker.quirks:habit(hum)` |

The full variable list (`speaker`, `listener`, `rel`, `place`, `settlement`, `fact`, `price`, `situation`, `offer`, `subject`, `route`, `politics`, `quirk`, `refusal`, plus document scopes `author ev book procl wanted ballad ep letter ledger sermon`) is in `data/dialogue/context.json`. That file is the contract the GDScript `TextRealiser` implements against read-only Chronicle views (SIM_CONTRACT §17.2).

**Dispatcher pattern.** Entry symbols such as `greet.open`, `request.kind`, `refusal.any`, `bark.idle` and `quirk.tic` are lists of `{"t": "#sub.symbol#", "when": [...]}` with a plain fallback last. This keeps the core files ignorant of how many sub-symbols a theme defines.

**Lint (proposed `tools/dialogue_lint.py`; a working prototype was run on this pack):** JSON parses; no duplicate symbols; every `#ref#` resolves; every symbol has at least one unconditioned fragment (so no filter combination can leave a symbol empty); every symbol id named in a core file exists in the theme; fragment keys are limited to `t w tags when once`. Current pack: **0 errors.** Still to add: parsing `when` against context.json, and a check that core files contain no theme nouns.

## 4. Voice: how personality shapes lines

Line choice is a weighted pick: `weight = w × Π(tag multipliers)`. The multipliers stack from six sources (`voice.json`):

| Source | Example |
|---|---|
| **<!-- count: cultures.traits -->8<!-- /count --> trait poles** (|t| ≥ 20, scaled linearly by strength) | Timid: `nervous` ×2.2, `menacing` ×0.3. Cruel: `menacing` ×1.9, `dark` ×1.6. Greedy: `greedy` ×2.1. Pious: `pious` ×2.3, `profane` ×0.2. Hot: `curt` ×1.7. Calm: `formal` ×1.3, `chatty` ×1.2. |
| **Mood bands** | mood ≥ 50 doubles `merry`; ≤ −50 doubles `gloomy` and `weary` |
| **Opinion of you** | ≥ 70 `warm`, `flatter`, `romantic`; ≤ −70 `cold`, `menacing`, `sneer`, and most topics become refusals |
| **Role** | gravedigger `merry` ×1.5 (C2); executioner `humble`, never gleeful; child `gore_*` ×0 (never, at any setting) |
| **Place** | tavern `gossip` ×1.6; temple `crude` ×0.3; crypt/jail/gallows `dark` ×1.8; eerie biomes `nervous`; town on fire `curt` ×2, `chatty` ×0.2 |
| **Knobs** | `content.whimsy` scales `whimsy`; `content.gore` gates `gore_low` / `gore_full`; `dialogue.verbosity` |

Then **transforms** decorate the realised line, so personality shows even in short lines: Timid speakers hedge, stutter and trail off; Hot speakers exclaim and curse (unless Pious); Pious and Profane speakers swear their own oaths; **Deceitful speakers over-assure** ("Honestly,", "Hand on heart,"). That is a learnable liar's tell, the only way to catch a FABRICATED rumour before it is contradicted. Drunks slur. Elders ramble about the old lord. Children ask if your sword is real.

**Quirks** (P4: visible within 30 s). Every quirk effect tag (`habit`, `vice`, `fear`, `love`, `hate`, `secret`, `collector`, `vanity`, `curious`, `phobia_place`, `oath`, `appetite`) has a tic, a bark, a self-description and, for secrets, a confession. The first line of a first meeting with a notable always carries a tic. Gifts matching a `love`, `collector` or `appetite` quirk get a special delighted line and a bigger opinion gain, which rewards players for listening.

**Traits are also audible second-hand.** Under *people*, a speaker who knows the subject well describes the subject's most extreme pole ("frightened of their own shadow, and the shadow's frightened back"). You can learn the duke is Cruel before you meet him.

**Worked example: the same Info row, three speakers.** The fact: the player's Arson at the granary, hops 1, distortion 80.
- *Kind, Timid baker (opinion −20):* "Only yesterday Nell told me you set fire to the granary at Harrowmere, and they say it was with dragon fire. Please - I don't want any trouble."
- *Cruel, Hot smith (who hated the granary's owner):* "Ha! Wish I'd seen it. Serves them right. They had it coming for years."
- *Greedy, Deceitful fence:* "Honestly, word is the fire at Harrowmere was your doing. If you've got anything that needs selling quietly, I know a fellow. I'm the fellow."

## 5. Topics and the conversation

`topics.json` defines the menu: **rumours, people, places, work, your deeds, prices, news, self, rulers, faith, small talk, trade, farewell**, the follow-up **Why?**, and the attitude verbs. Each topic declares when it is offered, its data source and its symbols.

**Opening sequence:** a greeting (dispatched on acquaintance, absence, hostility, fire, dying), then at most **one deed hook** (§6), the first-meeting quirk tic, and, if the speaker wants something urgent, a request hook. That is three unprompted lines at most.

**Busy states take over the conversation.** In a burning town people shout you towards the well (owner decision 8, made visible). The dying give last words. Hostile people only accept attitudes.

**Why?** (GAME_PLAN §4.2's causal "Why?" link, spoken.) After any line built from a fact with a cause, the player can ask why. If the speaker holds an Info row for `causes[0]` they explain it, then the enabling cause. If they don't, they guess **in character**: the Pious blame sin, the Profane blame lords, the Greedy say follow the money, the Timid refuse to guess. If the Worldline walk (≤ 12 hops) reaches a `PLAYER_INVOLVED` event the speaker knows of, they say so: *"Funny thing. It all traces back to what you did at Oxbridge."* This makes the butterfly effect felt.

**Prices explain themselves.** Price talk always tries to name the cause of the largest PriceShock ("bread's up 40% since the granary burned"). If the cause was the player, the speaker says so.

**Refusals carry content.** <!-- count: dialogue.refusal_reasons -->Twelve<!-- /count --> refusal reasons. Under harsh law (`politics.law_harshness` ≥ 1.4), Timid people who dislike the ruler won't complain; they say *"I love the Duke. Please go away."* The law is heard in what people won't say.

### 5.1 A quest's scene (`StoryScene`)

How a quest speaks: somebody has something to say, says it, the talk ends by itself, and a card tells only what nobody said. "Wilkin's
Wagon" is built this way (`valley_orientation.gd`, `data/quests/talks/wilkin_*.json`); any quest can be.

1. **Write the talk as a file**, `data/quests/talks/<scene>.json`: `id`, `who` (the person's key), `owner` (the quest's name),
   `starts_when` (what must hold), and `nodes`, each with what the person `says` and at most six `rows` in whole sentences. A row
   `ends` the scene, leads `to` another node, or does something (`do`). `TalkScenes.problems` says what is wrong with a file.
   Somebody asked "why", "how far" or "by when" must have an answer: cause, size and term stand in the talk, not in the card.
2. **Who comes to him, and who waits.** With `speaks_first` the person calls when he comes within five metres and speaks when he
   stands before them. That is for what cannot wait, or for whoever sent for him. Everybody else gets a row on their usual page
   (`keep`): he asks, and nobody who passes by is handed a quest.
3. **Answer for it.** One object of the quest has `talk_fact(slot, name, person)` (what holds, and the {words} in a sentence) and
   `talk_act(slot, name, person)` (what a row does). Facts are kept and saved by the quest; the scene's own place is saved for you.
4. **Drive it**: `var st := StoryScene.new(valley, "<owner>", self)`, and a few times a second `st.keep(...)`, `st.overtaken([...])`
   and `st.tick([people])`. `st.heard` fires when a scene is opened, and again when he answers. **What he has heard counts, not how
   the talk closed**: a goal set only by a row stands still for whoever pressed Escape.
5. **The card**: `StoryScene.tell(valley, title, what_is_new, next_aim, kind)`, kind `begun`, `moved`, `done` or `lost`. It waits
   until no talk, page or fight has his eyes. It is only for what nobody tells him: a leader is dead, a letter is read, the term has
   run out. What somebody has just said to his face is never told a second time; the aim on the screen and the journal keep it.
6. **Every way round**: he finds it before he is asked, the person is dead, he says no, he goes without asking, the term runs out.
   Each needs its own words or its `overtaken`, and an end that somebody tells and that can be seen in the town.

Only one great matter speaks first at a time: `OneVoice.held(valley)` is true while the first line of the journey still has his ear.
The guided line itself belongs to the guided beginning; a life taken over or an open world starts from its own circumstances.

## 6. Deeds in conversation, the next day

This answers the question "how do my deeds come back to me?" (P1 → P3). The sim already turns a Deed into an Event plus Info rows and spreads them nightly (SIM_CONTRACT §9.4, §10). `deed_surfacing.json` decides how those rows are *spoken*.

**Timeline (default `people.rumor_speed`):**
- **Day 0:** witnesses (hops 0) bark immediately ("I saw you light it!").
- **Night:** `PPL_Rumour` runs in taverns and markets.
- **Day 1:** ordinary townsfolk open conversations with it. The market crier reads it at dawn. A proclamation or wanted notice goes up if a faction reacts.
- **Days 2–7:** news. Travellers carry it to neighbouring towns, and price talk cites it.
- **Days 8–30:** talk. Shorter mentions, more distortion, epithets start to form.
- **Later:** only legends and epithets. Chronicle books record it if `base_importance` clears `chronicle.importance_threshold`.

**A deed line** = `[when] [source] what [hedge]. reaction`, where:
- *when* comes from the freshness ladder ("Only yesterday" … "In the old stories");
- *source* comes from hops: 0 "I saw you", 1 "**Nell told me**" (a real person you can go and find), 2–3 "word is", 4+ "travellers say";
- *hedge* comes from confidence ("- I'd not swear to it");
- *what* is the deed kind (<!-- count: dialogue.children.deeds.what -->40<!-- /count -->), with **distortion operators** applied as distortion rises: inflate numbers → dramatic instrument ("with dragon fire") → false motive ("for the Duke's gold") → monstrous agent ("they say you've smoke for breath") → merged with an older legend. Three or more hops away, strangers describe you **by your look** (soot-black hands, a faint glow, scars, clanking armour), because morphology is reputation.

**Judgement.** `J = base + Σ pole weights + victim term + beneficiary term`, per deed kind (<!-- count: dialogue.core.judged_deeds -->38<!-- /count --> kinds). Killing someone the speaker hated is approved; harming a bandit, monster or rival flips the sign; harming the speaker's kin doubles it. <!-- count: dialogue.children.deeds.react -->Fifteen<!-- /count --> **reactions** are chosen by rules: grief, vengeful, thank, disbelief, complicit, greedy interest, pious outrage, blessing, amused, fear, admire, approve, condemn, gossip, lied-to. A grieving kinsman with Bold and Hot vows revenge on the spot, and the sim's own feud logic may follow.

**Mention rules:** at most one deed hook per conversation. It is gated by `salience × confidence` scaled by `dialogue.deed_talk`, and it is always mentioned if the speaker is the victim, a beneficiary or kin of either. A `[local]` said-set stops the same person repeating it to you. Guards with a TRACED crime against you skip the gossip and go straight to arrest.

## 7. Attitudes and haggling

`attitudes.json` gives each verb a score built from player skills and attributes and the speaker's traits, then `p = clamp(0.5 + score/200)`, divided by `dialogue.persuasion_difficulty`.
- **Charm:** Speech and Presence. Honest people see through flattery; the vain melt.
- **Threaten:** Might, infamy, a drawn weapon, heavy armour, your band, being visibly bloodied. Bold speakers resist. Hot ones escalate to a brawl, Timid ones flee to the guard, and guards try to arrest.
- **Bribe:** scaled by coin relative to the speaker's daily income. Greedy +, Honest −, Loyal − if the bribe works against their liege, harsh law −. Honest people report the attempt.
- **Lie:** the player picks a claim, which becomes a FABRICATED Info row the speaker may spread. Familiar people and clever people catch lies. A lie exposed later becomes a "you lied to me" memory.
- **Plead** and **gift** cover sympathy and kindness.

Every outcome is a Deed (`Bribe`, `Threaten`, `Lie`, `Gift`) with witnesses, so a threat in a crowded inn becomes tomorrow's rumour. Three failed attempts end the conversation and are remembered.

**Haggling** is a short game of nerves. Markup comes from Greed, opinion, Trade skill, your infamy (they price in the risk), love of the good (appetite quirk) and scarcity. Patience comes from Calm and opinion, minus Hot. Offers fall into <!-- count: dialogue.core.offer_bands -->five<!-- /count --> bands (insult, lowball, counter, fair, overpay), and an Honest seller refunds an overpayment. Unique items are pitched by their Event history ("the blade that killed King Aldo"), which a Deceitful seller may invent.

## 8. Barks

There are <!-- count: dialogue.core.bark_triggers -->67<!-- /count --> triggers with priorities (fire > crime > combat > dark events > crier > player-directed > situations > weather > idle), cooldowns per speaker and per symbol, a hearing radius and at most 2 audible at once.

**Fire is loud on purpose** (owner decision 8): an alarm, the bucket chain ("Full ones forward, empties back!"), the Bold chain leader, firebreak crews ("Sorry, Martha! It's your shed or the street!"), the Timid saving belongings ("Where's the cat?"), panic, asking the player for help, thanking or blaming the player, containment, aftermath and rebuild. Fire roles come from SIM_CONTRACT §12, and the barks make them readable.

Other groups: crime and witnesses, combat, guards, the market crier, hawkers, price shocks, dark events (execution crowds, plague carts, funerals, passing the gallows, crypt nerves, NPCs cleaning event gore), reactions to the player's morphology, fame and infamy, situation pressure, weather, night, festival, tavern, temple, eerie or fair wilderness, children, an idle for each of the <!-- count: dialogue.core.idle_roles -->20<!-- /count --> roles, quirk tics, and companion approval, disapproval and leaving.

### 8.1 The town's troubles (cloud P)

The walked town says what it feels (`game/dialogue/town_talk.gd`, `game/people/town_story.gd`,
`data/themes/<theme>/dialogue/town.json` for `fantasy` and `prehistoric`). `TownStory` follows each TownPressure
matter (siege, famine, fire, ruins, war, hunger, unrest, want, plenty) through four stages: **coming** (TownPressure
`looming`: a realm at war fears a siege, a thin larder fears hunger), **here**, **easing** (5 days after it lifts) and
**over** (21 days more, "since the fire..."). Plenty and want ease and drop, and after 10 days of them the town is back
to its quiet talk. `TownTalk` picks what each speaker talks of: here over coming over easing over over, worst first,
weighted by role (a guard and the siege, a merchant and hunger), temper (the timid of what is coming, the bold of what
is here) and losses (kin dead in the last 60 days, named in the line). The lines name the Chronicle's settlement,
realm, ruler, the realm it is at war with and the burned building (`town.*` context); a line needing a name the town
lacks is skipped.

| Symbol | Said by | Where |
|---|---|---|
| `town.bark.<reason>.<stage>`, `town.bark.quiet` | passers-by, short enough for a caption | `ValleyDeeds.town_bark` through `ValleyResidents.town_line_fn`; BarkDirector idle barks |
| `town.<reason>.<stage>`, `town.quiet` | a resident greeting the player, the "How are things here?" topic | `DialogueService._open`, `_topic_town` |
| `town.price.<reason>` | a shopkeeper, before the price board | `DialogueService._topic_prices` |
| `town.notice.<reason>.<stage>`, `town.notice.title.<reason>` | the notice board, when a stage begins (once a week at most) | `ValleyDeeds._post_town_notice` |
| `town.deed.<key>` | whoever knows (an Info row) what the player did: fought_fire, rebuilt, set_fire, brought_grain, stole_in_need, gave, left | greetings and the town topic |

Symbol names are the localisation keys. Lines say it the way a person would, never a status code; guard and
merchant lines are role-gated (`when`) and weighted up. The player's DialogueMemory keeps a line from coming back
within its window. A quiet town adds nothing to a conversation (no town line, no town topic).

## 9. Documents

All <!-- count: dialogue.core.document_generators -->14<!-- /count --> generators draw from Events. They use a **planner-side** stream so a book reads the same every time it is opened. An author bias makes traits readable centuries later:

| Author pole | Frame |
|---|---|
| Pious | disasters as divine judgement |
| Profane | omens dismissed as weather |
| Loyal | the faction's atrocities as "order was restored, firmly" and the enemy's as wickedness |
| Deceitful | omits, or shifts blame to a scapegoat |
| Cruel | relishes executions (gore-gated) |
| Kind | laments |
| Greedy | counts the cost |
| Ambitious | flatters the patron |
| Hot | indignant |
| Timid | "or so it is said" |
| Honest | cites sources |
| Content | "There was cake." |

Two chronicles of the same war written by authors from opposite factions must read differently (proposed golden test).

**Proclamations** cover <!-- count: dialogue.children.procl.heading -->5<!-- /count --> government headings and <!-- count: dialogue.children.procl.decree -->11<!-- /count --> decree kinds, with a penalty clause scaled by `politics.law_harshness` (fine → stocks → branding → rope → rope and burning). They are posted on boards and read by the crier, so policy has a surface (GAME_PLAN §4.5).

**Wanted notices** describe the subject as witnesses saw them, so soot-handed players are recognisable from the poster. The other generators:
- ballads in <!-- count: dialogue.children.ballad.couplet -->four<!-- /count --> moods (heroic, tragic, murder, comic), with rhyming couplets and refrains that entertainers bark in taverns;
- epitaphs by cause of death and quirk ("Hummed to the end.");
- letters (love, debt, plot, family, confession, warning), which name real people;
- diaries, written from the owner's own memories, so a dead man's diary reveals his traits;
- ledgers, so you can read that grain tripled the week the granary burned;
- almanacs, whose sayings are true biome quirks;
- sermons, which preach about real recent sins, including yours;
- the "news since you left" digest;
- book titles and epithets, with distorted epithets far from home ("the Ash Witch").

## 10. Tone, gore and safety rules

- `content.gore` (display only, SIM_CONTRACT §14.4) gates fragments tagged `gore_low` and `gore_full`. Off removes both, low allows implication ("the crows have had his eyes"), and full allows explicit lines. Every symbol keeps an untagged fragment, so no setting empties it.
- **Children never say gore at any level.** The role multiplier is ×0, and children's grammar only touches dark *subjects* the way children do ("Let's play hangings!", only where gallows exist).
- `content.whimsy` scales whimsy-tagged lines, so 0 gives a plainer world. Dark lines are weighted up only by dark places, dark events, night, eerie biomes and Cruel speakers. They are never a global filter.
- Executions, plague and massacres are always reported, at every gore level. Only the wording changes.

## 11. Determinism and where randomness lives

| What | Stream | Side | Why |
|---|---|---|---|
| line choice in conversation | `dialogue.lines` (new) | local | seeded `mix64(speaker ^ topic ^ day ^ event)`: the same person gives the same answer all day (no fishing for lines) and a new one tomorrow |
| attitude rolls | `dialogue.persuasion` (new) | local | the outcome leaves as a journaled Deed, so replays are exact |
| barks | `bubble.local` (existing) | local | contract already names "bark choice" |
| documents, notices, epithets, ballads | `content.text` (new, constant `CNT_Text`) | planner | plan_seed from the Item, Event or Site owner and `plan_rev`, so a book is stable |
| rumour spread, lies, distortion | `rumor.spread`, `people.deceit` (existing) | sim | dialogue only renders the numbers the sim produced |

## 12. Requests to other owners (not done here)

**Config knobs** (schema owner). All are group `dialogue` (a new group) unless noted. Each needs `tier`, `range`, `supported_range` and `doc`.

| Key | Type / range | Default | Tier | Read by | Doc |
|---|---|---|---|---|---|
| `dialogue.verbosity` | enum terse / normal / chatty | normal | basic, **live** | dialogue, ui | Optional clauses kept; terse suits fast players. |
| `dialogue.variety` | float 0.0–2.0 | 1.0 | advanced | dialogue | Flattens or sharpens line weights; 0 = each person repeats their most characteristic lines. |
| `dialogue.quirk_tics` | float 0.0–2.0 | 1.0 | advanced | dialogue | How often quirks interrupt speech (the first-meeting tic stays guaranteed). |
| `dialogue.deed_talk` | float 0.0–3.0 (tested 0.5–2.0) | 1.0 | advanced | dialogue | How readily people bring up your deeds. |
| `dialogue.bark_rate` | float 0.0–3.0 | 1.0 | advanced, **live** | dialogue | Ambient bark frequency. |
| `dialogue.persuasion_difficulty` | float 0.25–3.0 | 1.0 | advanced | dialogue, player | Divides attitude success chances. |
| ~~`dialogue.chronicler_bias`~~ | — | — | — | — | Merged into `history.chronicler_bias` (CULTURES.md; one knob slants era names AND book text). Do not add a dialogue copy. |

**Schema `systems`:** add `"dialogue": "GDScript TextRealiser, topics, attitudes, barks"` and `"content.text": "GDScript document planner (books, notices, ballads, epitaphs)"`. Add `dialogue` to `read_by` of `content.gore`, `content.whimsy`, `politics.law_harshness` and `chronicle.importance_threshold`. Add `content.text` to `read_by` of `chronicle.importance_threshold`, `content.gore` and `politics.law_harshness`.

**RNG registry (`schema.json → rng_streams`, SIM_CONTRACT §4.3 / §13.3):**
- `dialogue.lines`, side `local`, knobs `dialogue.variety`, `dialogue.verbosity`, `dialogue.quirk_tics`, `dialogue.deed_talk`.
- `dialogue.persuasion`, side `local`, knob `dialogue.persuasion_difficulty`.
- `content.text`, side `planner`, a new append-only constant **`CNT_Text = 0x0B0B`**, knobs `history.chronicler_bias`, `content.variety`. The salt domain stays `cnt`.
- Add `dialogue.bark_rate` to the knob list of the existing `bubble.local`.

**Contract and sim (SIM_CONTRACT owners):**
1. A journaled Inbox command **`LearnFact {holder=player, event, source, confidence, distortion}`**, so a rumour heard in conversation becomes a real player Info row. This is how talk surfaces quests.
2. The Event kinds used here that are not yet in the §6.12 list (consolidated with the other areas in docs/DESIGN_DATA_INDEX.md): `FireFought`, `FirebreakCut` (named in §12 but not in the kind list), `PeaceMade`, `PolicyEnacted`, `PolicyRepealed`, `BountyPosted`, `ExecutionScheduled`, `Harvest`. The grammar degrades to the generic entry if any are absent.
3. A `[local]` per-person **said-set** (event IDs already told to the player) and a per-settlement **town said-set** (symbol + fragment index realised today in the player's hearing; other speakers avoid them that day, so one rumour body is never repeated verbatim across a town) in the `BUBL` chunk. See `voice.json → selection.town_said_set`.
4. Deed judgement weights (`deed_surfacing.json → judgement`) are now the **one canonical table** for the design-data track (reconciled 2026-12-10): quests approaches, combat yield/finish, magic IllegalCasting and companion approval all judge through it, and it covers the 10 new Deed kinds (Accuse, Recruit, Escort, Mediate, Inform, Betray, Bewitch, IllegalCasting, Defeat, Yield) plus flags (dishonour, false_accusation, aiding_fugitive, public, self_defence). The sim's reputation/opinion update should read the same table; if the people area takes ownership, it moves unchanged.

**Theme alignment:**
- Quirk args used in `lexicon.quirk_args` (water, fire, dark, cats, buttons, spoons…) should match the theme quirk registry (`quirks/*.json`) when it lands.
- Policy tags used in grammars are the registry in `data/cultures/_shared.json → policy_tags` (reconciled 2026-12-10: `toll→tolls`, `tithe→tithes`, `harsh_justice→public_execution`; `magic_ban` and `alms` were added to the registry). Lint: every `place.policies:` / `procl.policy ==` value is a registry tag.
- Goods nouns override `goods_tags_fallback`.

**Tooling:** add `tools/dialogue_lint.py` (§3) to CI. The prototype lint is not in the repo.

## 13. Milestone slicing

- **M2 "One Evening at the Inn":** greet, rumours, people, self, small talk, prices, farewell; tavern, idle and quirk barks; charm and bribe; haggling. One full deed chain (theft or brawl → next-day mention).
- **M4 "The Village Remembers":** full deed surfacing (ladder, framing, distortion, judgement), fire barks and remediation lines, the crier, proclamations, wanted notices, the news digest, "Why?".
- **M5:** request grammar with beats and urgency, threats, refusals, letters.
- **M7:** companions' barks, chronicle books with author bias, ballads, epitaphs, epithets, sermons, diaries, ledgers.
- **M10 (second-theme gate):** a prehistoric pack needs only a new `lexicon.json` and grammar files. The core `data/dialogue/` must not change; if it does, the boundary was wrong.

## Reconciliation notes (2026-12-10)

- **Text ownership.** `request.kind.*` (here) is the giver's spoken ask; `themes/fantasy/quests/text_kinds.json` owns per-kind rumours by stage, barks, notices and proclamations, and `rumour.situation` only frames those. `request.beat.<id>` uses the quest template ids exactly (`lying_giver`, `third_party_opposes`, `trap_reward`, `doesnt_want_found`, ...); templates without one fall back to the template's own first beat line in `text_templates.json`. The clock surfaces `request.deadline_named` and `request.giver_pleads` now exist (<!-- count: dialogue.symbol.request.deadline_named -->8<!-- /count --> forms each).
- **Fragment floor.** Symbols heard more than once a session expand to at least 8 surface forms: every `bark.idle.<role>`, `bark.combat.taunt`, `bark.fire.lead`, `rumour.situation`, `request.offer` and every `request.kind.*` (with its helpers `request.reward`, `request.urgency` and `ballad.refrain`) reaches 8; guard patrol 16, hawker 12. Lint rule and the town said-set are in `voice.json → selection`.
- **Policy tags** are the registry in `data/cultures/_shared.json` (see §9 item on policy tags).
- **One chronicler knob**: `history.chronicler_bias`.

