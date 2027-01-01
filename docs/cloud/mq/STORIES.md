# The story engine and the great lines (cloud MQ)

Code: `game/world/stories/` (`story_engine.gd` the pure model, `story_cast.gd` casting, `valley_stories.gd` the
`ValleyLife` provider "stories"). Data: `data/stories/stories.json` (shared words, anchors, figures) and one file per
line in `data/stories/lines/<id>.json`. Save: `LAIR` mixed, subsystem `stories` (section 255 shared marks, endings,
songs; each slot's section its runs). Tests: `game/tests/stories/`.

## How a line reaches the player

1. **A lead, not a list.** Each day the engine offers at most one new line to a slot (lowest `lead.priority` first,
   `LEAD_GAP_DAYS` = 2 after the last was taken up or turned down, never more than `MAX_ACTIVE` = 3 open). The lead
   is a person standing at the start stage's anchor; the HUD says "[E] Speak with <name>". Nothing is in the journal
   until the player says yes.
2. **Meetings.** Every stage is a meeting: a cast member (`who`) at an anchor (`at`) of the walked valley. The card
   shows who, where, the purse, the clock if one runs, what happened since you last spoke (the world's notes), the
   scene, the choices with their costs and odds, "Put this business aside" and "Not now".
3. **The journal** (J screen, Active): the quest `story:<line>`, objective "Title: who, where. why", one note per
   stage; settled with the ending's title and text; moot when put aside.
4. **The hour.** A stage may keep `hours` (a span of `stories.json` `hours`: `dawn` 5-8, `morning` 7-12, `day`
   8-18, `noon` 11-14, `dusk` 17.5-21, `night` 21-5, `midnight` 23-2, game hours on the Chronicle's clock). Outside
   them the person is not at the anchor and there is no prompt; the card's When row and the journal say it ("the
   mill, after dark"). Every stage whose words are set at night, dawn, dusk or noon keeps the matching span; waits
   and clocks count days as before (a clock of 4 days gives four nights). `market` is the town's market day (by day, the day
   the valley's clock keeps: `ValleyClock.is_market_day`): the meeting waits for the next one, and missed it is the one after.
5. **The first hour** (AUDIT1_ORDERS item 7). For `FIRST_HOUR_MIN` = 2880 game minutes from a slot's first day in
   the stories (one real hour at the default 30-minute day) no lead is offered except a line whose `lead` says
   `"first_hour": true` (only "Your own past"), so nothing of the other lines speaks (no notice, rumour,
   proclamation, song or pin), until the player asks: "Anyone need a hand?" at the innkeeper (ValleyTalk row
   `stories:ask`, `StoryEngine.ask`) ends the quiet and offers a lead at once (past `LEAD_GAP_DAYS`, never past
   `MAX_ACTIVE`); the innkeeper names who and where. The slot's `quiet_until` and `asked` are saved; a save from
   before this rule has no quiet hour.
   Asked again while that lead stands untouched, she names another, each once before the first comes round (`ask_again`); nothing
   is refused by it, and the one left aside goes off the map.
6. **Waits and clocks.** `wait_days` holds a meeting back (a march, a week in camp). A waiting stage may have an `along`
   (`{text, note}`): the card that names it then offers two ways, his own time first ("Go your own way until then"), then to go
   with them. That row says what passes at once (the rest of the day, the night, a night and a day) and names what of his own
   runs out meanwhile (`ValleyStories.along_words`, `lapses`); the hours pass behind the loading card, they feed him, and he
   stands before the one he is to meet (`ValleyStories.go_along`). Nobody is gone longer than `ALONG_DAYS_MAX` = 1 day behind one
   card: a longer way has a **halt** between, an evening he lives (`"halt": true`, at most `HALTS_MAX` = 3 a line, beside the 8 to
   12 stages): a stage like any other, with an `along` and a `clock` of a day, after which they go on without him. A `clock` moves the story on
   without the player after so many days, to a worse stage, never to a dead end: failure goes on.
7. **The living world answers.** Every day each run checks its cast: a dead cast person is recast by the same rule
   (journal note "X is dead. Y stands where they stood.") unless the line's `adapt` says otherwise or the role is
   `no_recast`, in which case the line ends in its `orphan` ending. `town_fallen` (the valley's town ruined or taken),
   `war` / `peace` (with the cast `enemy_realm`), `ruler_changed` (the realm's leader changed) fire the line's
   `adapt` rule if it has one (`goto` a stage, `end` in an ending, a `note`, `effects`; `not_at`: stages from which the
   `goto` or `end` is not taken, only told).
8. **Endings change the world** for good: shared `marks` (`"<line>.ending"` is set automatically), the town's mood
   term (TownPressure "story", within +-30), the market's price term (+-25%), songs sung at the Flagon's porch,
   and the Chronicle (deeds, a death, trait nudges, R's plot desk).

## Line file (`schema: "realm-story-line/1"`)

```json
{
  "schema": "realm-story-line/1",
  "id": "crown",
  "title": "The Crown",
  "summary": "one line for the doc",
  "lead": {"priority": 20, "first_hour": false},
  "requires": [],
  "material": "forge_iron",
  "orphan": "<an ending id used when a no_recast role dies>",
  "args": {"extra_word": "text usable as {extra_word}"},
  "roles": {
    "king":     {"rule": "realm_ruler", "fallback": "figure:ruler", "label": "the king", "no_recast": false,
                 "look": {"role": "noble", "gear_kit": "noble", "wealth": "rich"}, "pose": "idle_look", "holds": ""},
    "enemy":    {"rule": "enemy_realm", "fallback": "figure:officer"}
  },
  "start": "s1",
  "stages": {
    "s1": {
      "act": 1, "at": "flagon", "who": "king", "wait_days": 0, "hours": "night", "prompt": "optional custom HUD words",
      "title": "...", "body": "... {king} ... {home} ...", "task": "ask {king} about the raids",
      "journal": "why you are going there",
      "choices": [
        {"id": "yes", "text": "...", "hint": "...", "result": "what happens, said once", "next": "s2",
         "cost": 30, "needs": {"var": {"k": v}, "var_min": {"k": 1}, "not_var": {"k": v}, "renown": 2, "mark": {"crown.ending": "x"}},
         "hidden": true, "set": {"k": v}, "effects": [ ... ]},
        {"id": "dice", "text": "...", "check": {"base": 0.4, "vars": {"men": 0.1}, "win": "s3", "lose": "s3b"}},
        {"id": "duel", "text": "...", "fight": {"role": "champion", "hp": 80, "damage": 12, "win": "s4", "lose": "s4b"}},
        {"id": "wait", "text": "Not yet", "stay": true},
        {"id": "no", "text": "...", "next": "end:refused"}
      ],
      "clock": {"days": 6, "next": "s2b", "text": "what the world did meanwhile", "effects": []}
    }
  },
  "endings": {
    "crowned": {"title": "...", "text": "...", "later": "what a year later looks like",
                "morning": {"at": "green", "who": "claimant", "title": "...", "body": "the day after, for three days: somebody comes because of what he did (a world's own story, with `lead.settles`, must have it, and two town words)"},
                "after": {"at": "hall", "who": "claimant", "title": "...", "body": "a week later, one of the cast has a word for you"},
                "effects": [ ... ]}
  },
  "adapt": [
    {"when": "dead:claimant", "goto": "s7"},
    {"when": "ruler_changed", "note": "...", "effects": []},
    {"when": "peace", "end": "truce"},
    {"when": "dead:king", "recast": true}
  ]
}
```

`task` is the deed the goal line names: what he is to do there and with whom, in plain words, no more than 60 letters. The line
adds the title, the place (`anchors.<id>.spot`: "on the green") and the hour by itself: "One Short: ask Old Fennick who is missing, by the watch fire, day
or night." Every stage has one, in both themes; the validator refuses a stage without it, or one that does not name the speaker. (A pack's story may leave it out: "speak with ...")

Rules the validator (`StoryEngine.validate_line`, run by `tests/stories/test_story_lines.gd`) enforces: 8-12 stages;
3 or more endings besides `refused`/`left`; the start stage offers `end:refused`; every choice has exactly one of
`next`/`check`/`fight` (or `stay`); every target exists; every stage reachable from the start and able to reach an
ending; every ending reachable; every `who` a role; every `at` an anchor in `stories.json`; every `{placeholder}` a
role, an `args` key or one of `home realm you days cost`; effects of known kinds naming known roles; `hours` a span of `stories.json` `hours` with from, to and words; a
`first_hour` lead true/false and its first stage keeping no hours.

Every run's vars start with `past` (sellsword, pilgrim, hedge_witch, smuggler, nobody or ""), `tie` (kin, debt_owed,
debt_due, rival, mentor, heirloom, liege, counsel) and `family` from the character creator: a `hidden` choice with
`needs: {"var": {"past": "sellsword"}}` is an option only that life has.

### Casting rules (`StoryCast`)

People (real Chronicle notables of the valley's realm, residents of the town preferred, ties by id):
`realm_ruler`, `realm_heir`, `claimant` (the public succession crisis claimant, else the most ambitious-disloyal
noble), `enemy_ruler`, `enemy_captain` (the enemy army's leader), `army_captain` (our army's leader), `noble`,
`loyal_noble`, `schemer`, `official`, `cleric`, `zealot`, `doubter`, `scholar`, `healer`, `merchant`,
`honest_merchant`, `artisan`, `criminal`, `guard_captain`, `soldier`, `hard_soldier`, `farmer`, `woodfolk`, `miner`,
`labourer`, `singer`, `gravedigger`, `elder` (the oldest adult). `past`: the creator's tie person (journey opening
partner) when alive, else a figure from `figures.past_<family>`.

Places: `home`, `realm`, `enemy_realm` (at war with us, else a claim either way, else the nearest realm),
`enemy_town`, `near_town`, `deep_site` (dungeon, burial, ruin, lair), `faith_site`, `wild_site`, `battlefield`,
`lair`, `grave_site`.

Every role falls back (`fallback`, default `figure:townsfolk`) to a figure: a named person of the story's own
(`stories.json` `figures.<key>`), never in the Chronicle, never dies there. So every line casts in every preset.

### Effects (`{"do": kind, ...}`)

Kept by the engine: `mark` `{key, value}` (lasting shared world state; use `"<line>.<key>"`), `mood` `{by}`,
`price` `{by}` (basis points), `song` `{text}`, `renown` `{by}`, `var` `{set}` or `{add: {k: n}}` (a counter).
Carried out by the provider: `purse` `{by}`, `deed` `{kind: ACCUSE|BRIBE|GIFT|BETRAY|DEFEAT|FREE|IMPRISON|RESCUE|HEAL|
MEDIATE|INFORM|THREATEN|LIE|DESECRATE|CONSECRATE|RECRUIT|ESCORT|SPARED|YIELD|POISON|ARSON|THEFT|ASSAULT|..., on: role}`,
`kill` `{on: role}` (the Chronicle person dies: DEED_KILL_BANDIT_CAPTAIN; a ruler's death brings a real succession),
`nudge` `{on: role, trait: bold|kind|honest|greedy|pious|ambitious|loyal, by}`, `bounty` `{by, crime}`, `rumour`
`{text}`, `notice` `{text}`, `proclaim` `{text, title}`, `pin` `{at: anchor, label}`, `plot` `{act: start|join|revolt}`, `crown` `{on: role}` (the
Chronicle's succession by claim, SIM_CONTRACT §20.13: the named claimant takes their realm's seat, the old ruler
exiled if alive; refused with the Chronicle's reason - `dead`, `rules`, `player`, `not_sworn` - or `figure` when the
role fell back to a story figure; `ValleyStories.last_seat` keeps the answer). "The Crown"'s `crowned` ending kills
the king, then crowns the claimant it names. `item` `{thing: id}` hands him a book of magic (`data/magic/walked.json` `tomes`).

A `check` says which way it fell there and then: `won` and `lost` (words), or the choice has a `result`; the validator
refuses silent dice. A meeting that is due holds the goal line before the guided road's errand (`ValleyStories.due_goal`).

## One strong thing at a time

The lines, the town's matters and the roads' threads all come to him of themselves. `OneVoice` (`game/world/stories/one_voice.gd`)
keeps them from coming at once to a man in a great line: a day of his line's is his line's (`StoryEngine.story_day`); on
another day while a line is open one of the other two; without a line each bounds itself. A sitting he is involved in does
not wait. One greeting holds one of the three. What is held back comes another day; nothing is lost but a quarrel whose
day passes.

## Writing

Short, spoken, each voice distinct. Humour where it fits, dark where it fits. Every big choice has an honest
reason on both sides and a cost you can see coming if you look (put it in the `hint`). Results come back later:
in faces (the cast's words), prices, ruins and songs. No good/evil meter; no lecture. A line can always be
refused at the start and put aside later.

## Theme words (`data/themes/<theme>/stories/`)

A theme other than the default re-words the lines without touching their structure. `StoryEngine.themed(base, sub)`
(called once per file when `words()` / `lines()` load; the caches drop when `ThemeData.active_id()` changes) reads
`data/themes/<active>/stories/stories.json` and `.../stories/lines/<id>.json` and lays their words over the base with
`StoryEngine.over_words`. A theme with no such file: the base as it is. The default theme never reads one.

- **Keyed like the base, words only.** A line file holds `title`, `summary`, `args` words, `roles.<id>.label`, and per
  stage `prompt` / `title` / `body` / `journal`, `choices.<choice id>.{text, hint, result}`, `clock.text`, and
  `effects.<index>.{text, title}` (rumour, notice, proclaim, song); `endings.<id>.{title, text, later, after: {title, body}, effects}`;
  `adapt.<when>.note`. Choices are keyed by `id`, adapt rules by `when`, effects by their index in the base list.
- **Only words move.** In a line, only strings under the word fields (`StoryEngine.WORD_FIELDS`) and under `args` are
  taken; `next`, `check`, `needs`, `cost`, odds, effects' kinds and numbers, roles' rules, anchors' places always stay
  the base's, whatever the theme file says. A word the theme leaves out stays the base's.
- **stories.json**: any shared word, `anchors.<id>.name`, `site_names`, and whole `figures` lists (same length).
- **Placeholders are ids.** `{king}`, `{home}`, `{realm}` are role and argument ids; a theme keeps them and changes
  only the role's `label`.
- **Checked** by `game/tests/stories/test_story_theme_words.gd` for every theme that ships `stories/`: every key names a
  real word of its base, the themed lines pass `validate_line`, every word of every line is covered, no fantasy-only
  word (the theme's `forbidden_fantasy_terms` and a list in the test), the engine serves it and returns to the base.

The prehistoric theme ("Age of Ochre & Mammoth") words all eight lines: a raid-war between clans and a hill-fort
palisade; the chief's staff, a rival claimant and the chief's hard hunter; an old thing in the deepest cave; a
barefoot dreamer and a hungry camp; the Flint Ring and the Knife at the trading ground; the wood against the axe and
the first fields; the name you had before the clan took you in. Shells for coin, the long hearth for the Flagon,
the fish weir for the mill, the drying racks for the granary.

## How a line comes to him in ordinary play

Every line but the first evening's has a `hook` (the validator refuses one without): `{call, town: [2 or 3], told?}`. From the day somebody
asks for him, a townsman has a word about the trouble in his own talk (`town`, one a day, `StoryEngine.town_line`), and the one
who asks calls out the first time he comes within 11 m (`call`; `told`: nobody says it, it is only told). Leads come at least
`LEAD_GAP_DAYS` apart, so the hooks do.

## A matter of the town itself (cloud PR, `lines/halls.json`)

"Two Halls, One Town" is the first line of its kind: a quarrel of two guilds, over within three days, offered on the first evening
and only where the world is such (`requires: ["guild_town"]`: the realm is a free city or a council, and `factions.guilds` is many).

- `sets`: `[{"id", "good", "args"}]`, one of which this world has (by its seed; `run.set`): the two guilds, the matter, both cases, the
  proof, who was behind it and the good whose price it moves. Every set names the same words. A theme words them by `id`.
- `lead.notice` `{title, text, objective}`: the lead hangs on the notice board (`StoryEngine.board`), first, and is taken up there.
- `lead.settles` `{days, end}`: a lead nobody took up, or only off the board, ends by itself. `town_talk: true`: the townsfolk speak of it, open and for
  `TALK_DAYS` after (`town_facts`, `TownWorld` facts `quarrel*`, pools `world.quarrel.open` / `.settled`).
- Effects: `price` with a `good` moves that good only (`good_bp`, saved; absent in older saves); `standing` `{deed, by}` is heard by the
  realm (FactionLedger); `expose` `{on}` puts the watch after a villain (VillainRoll). Role rule `trade_master`: the guild master the
  villains cast, so story and wanted post name one man; while a story meets him, nobody sits at his table.

Two more of the kind (cloud PR, 25 December): `lines/petition.json`, "In Answer to Yours" (`requires: ["vast_realm"]`: one realm holds half the
towns or more; The Old Empire), and `lines/beams.json`, "Twelve Beams" (`requires: ["young_town"]`: nobody rules, or a colony; Frontier Colonies). Both go once out into the
open country (the quarry, the deepwood trail), end on the third or fourth day, and end without him if he does nothing.
And two more of the same day: `lines/count.json`, "One Short" (`requires: ["hungry_land"]`: the roads are walked by night, `TownWorld.is_hungry`; Dark Age): somebody is
missing at the dusk count, and it is about whose log is on the fire. `lines/drum.json`, "Nine to a File" (`requires: ["feuding_land"]`: many small lords; Shattered
Provinces): the town's own file is one short, the drum beats on the second morning, both hands are up at the bridge and somebody throws a stone. It has nothing to do with
enlisting (lane U): no roll, no host, no state of the war is read or moved. A hungry land goes before every other rule, as in the square, so a town has one such story, never two.

New in the form (all four):

- `lead.beside: true`: the line hangs on the board beside whatever lead a person has for him. It takes nobody's turn, holds no lead back, has no
  mark on the map and calls to nobody until he takes the notice down (`StoryEngine.beside`). So "Your own past" is still the first to ask for him.
- `endings.<id>.abroad` `["...", ...]`: what the other places of the country have heard, said once in each, by the first he speaks with there, from the day
  after for `TALK_DAYS` (`StoryEngine.abroad_line`, called by `settlement_talk.gd`; the places it was said in are kept in the run, as text).
- What stands in the town's square may answer to an ending (`towns/sights.json`, `story`: `{line, said: {ending: [..]}, gone}`; `TownSights.ended`).

## A week later, and a year later

An ending has four echoes the player meets without looking for them (`StoryEngine._step_after`):

- **`after`** (every ending has one; the validator refuses a line without): `AFTER_DAYS` (7) after the ending, one of
  the cast who lives with it waits at an anchor with a few words, for `AFTER_LASTS_DAYS` (21). The map has a mark
  ("X has a word for you"), it is told once, and it is never on the goal line. A speaker who has died has none. Saved
  in the run as `after` (`waiting`, `met`, `passed`); a save from before this rule passes over what is long ended.
- **`town`** (every ending; the validator refuses one without): what townspeople say of it in their own talk, from the day
  after for `TOWN_DAYS` (12): one line a day, each once (`StoryEngine.town_line`, `town_told`; saved in the run as `town_n`,
  `town_day`). Nobody speaks of himself, and nobody speaks of one who has died since as if he lived; a role whose death
  made the ending is listed under `gone`. Say a price only where the ending has a `price` effect of that sign.
- **`mark`** (every ending): a thing left to be seen, for good: `{at: anchor, off: [x, z] metres, prop: an AiVoxelModels model,
  prompt, title, look}`. One a line, the last ending's, for everybody (from the shared record of endings). The interact key looks
  at it after anybody who stands there. `tests/stories/test_story_marks.gd -- find` prints an `off` on open ground.
- **An ending that falls with the last blow of a fight, or by the clock,** is told to him once on a card as soon as he is out of the fight (`untold`).
- **`later`**: `LATER_DAYS` (360) after, the words go round as a rumour in the journal and a notice. (Until
  2026-12-22 they were written and checked, and shown nowhere.)
