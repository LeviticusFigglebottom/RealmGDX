# Bots play the great lines (cloud MQ)

`game/tests/stories/test_story_bots.gd`, run on `claude/cloud-mq-frame` (headless Linux, a real Chronicle per preset,
llvmpipe not involved: no frames). 14/14 checks, 0 SCRIPT ERROR, about 7 minutes for three presets.

How the bots play: one plan per choice of every stage (each side of every check and fight, and doing nothing
until a clock runs out), each plan from the start to that choice and then the shortest way to an ending; plus one
play per adapt rule (the role killed in the Chronicle after the first meeting, or the world event fired). Between
meetings the Chronicle runs (a stage's wait, and a day on every other step). Every fourth play is saved and loaded in
the middle (a new engine from the saved dicts: digest equal); the first play of every line kills a cast member
(`DEED_KILL_BANDIT_CAPTAIN`) mid-line and checks the line answers. "Forced" counts the times a bot gave itself what a
hidden choice needs (the life it needs, a fact it had not learned on the shortest path, renown).
All plays share one world per preset, so the year-later line shows every ending of every line applied to one town at
once (much more than one player could do): it is the stress case for the bounds, not a likely world.

## Results

- Every play ends (an ending, a refusal or a put-aside): 717 plays, 0 stuck, 0 choices refused.
- Every choice taken: 279/279 edges. Every ending reached: 41 endings over the seven lines.
- Saves mid-line: 165/165 exact. Cast killed mid-line: 72/72 answered (recast, the line's rule, or its orphan ending).
- A year later the stories' terms stay inside their caps (mood within +-30, price within +-25%, 12 songs, 64 endings).

## Length and choices (old_empire seed 11; the other presets differ by a few choices)

- below: 27 plays, 4.7 choices and 3 days a play, endings { "forgotten": 14, "refused": 1, "sealed": 9, "bargained": 1, "destroyed": 1, "opened": 1 }, killed elder(Sigurd of Torormund) -> done/forgotten
- crown: 40 plays, 3.6 choices and 144 days a play, endings { "torn": 5, "iron": 14, "refused": 1, "crowned": 6, "passed": 8, "old_king": 4, "council": 2 }, killed claimant(Brana of Torunholt) -> done/torn
- faith: 33 plays, 6.1 choices and 3 days a play, endings { "church": 25, "refused": 1, "starved": 2, "broken": 1, "absorbed": 1, "opened": 1, "fraud": 1, "martyred": 1 }, killed cleric(Petra of Vararthas) -> done/church
- guilds: 38 plays, 4.4 choices and 3 days a play, endings { "knife_rules": 21, "refused": 1, "guild_rules": 7, "justice": 4, "commune": 3, "yours": 2 }, killed master(Brana of Galaeford) -> done/knife_rules
- past: 29 plays, 5.8 choices and 3 days a play, endings { "reckoned": 13, "refused": 1, "betrayed": 1, "named": 5, "answered": 4, "gone": 3, "buried": 1, "unsaid": 1 }, killed elder(Ulf of Rosenfell) -> done/reckoned
- war: 43 plays, 5.0 choices and 16 days a play, endings { "fallen": 12, "deserter": 11, "refused": 1, "sacked": 6, "endless": 5, "yielded": 1, "turncoat": 2, "peace_made": 4, "paper_peace": 1 }, killed captain(Emeric of Yriwick) -> done/fallen
- wild: 29 plays, 5.4 choices and 3 days a play, endings { "revenge": 14, "refused": 1, "plough": 8, "kept": 3, "warden": 1, "covenant": 1, "reclaimed": 1 }, killed buyer(Njal of Torafell) -> done/revenge

"Choices a play" is the shortest way through after the chosen branch; a player who meets every scene takes 8-12
meetings (the line's stages) over 1-4 weeks of game time (waits and marches).

## A year later

- old_empire a year later: ruler Yvain of Keliford -> Wynn of Quenostead; wars [] -> [360287970189639687]; Belorgard pop 515 prosperity 0.98 unrest 0.25; story mood 4, price +1000 bp, 12 songs, 64 endings; marks 39
- dark_age a year later: ruler Dagna of Elugard -> Fulk of Norofell; wars [] -> []; Belorgard pop 409 prosperity 0.91 unrest 0.01; story mood 4, price +1000 bp, 12 songs, 64 endings; marks 39
- frontier_colonies a year later: ruler  -> Dagna of Ashiawick; wars [] -> []; Belorgard pop 241 prosperity 0.89 unrest 0.08; story mood 4, price +1000 bp, 12 songs, 64 endings; marks 39

Rulers changed in all three presets: the crown line's "crowned" ending kills the king in the Chronicle (a real
succession) and the war line's "sacked" kills the enemy captain. In old_empire a war began during the year (the
Chronicle's own). Belorgard grew in every preset. The market carries +10% from the stories (the cap is 25%) and the
mood term +4 (endings pull both ways).

## Full output

```
REPORT
  == old_empire seed 11
  below: 27 plays, 4.7 choices and 3 days a play, endings { "forgotten": 14, "refused": 1, "sealed": 9, "bargained": 1, "destroyed": 1, "opened": 1 }, killed elder(Sigurd of Torormund) -> done/forgotten
  crown: 40 plays, 3.6 choices and 144 days a play, endings { "torn": 5, "iron": 14, "refused": 1, "crowned": 6, "passed": 8, "old_king": 4, "council": 2 }, killed claimant(Brana of Torunholt) -> done/torn
  faith: 33 plays, 6.1 choices and 3 days a play, endings { "church": 25, "refused": 1, "starved": 2, "broken": 1, "absorbed": 1, "opened": 1, "fraud": 1, "martyred": 1 }, killed cleric(Petra of Vararthas) -> done/church
  guilds: 38 plays, 4.4 choices and 3 days a play, endings { "knife_rules": 21, "refused": 1, "guild_rules": 7, "justice": 4, "commune": 3, "yours": 2 }, killed master(Brana of Galaeford) -> done/knife_rules
  past: 29 plays, 5.8 choices and 3 days a play, endings { "reckoned": 13, "refused": 1, "betrayed": 1, "named": 5, "answered": 4, "gone": 3, "buried": 1, "unsaid": 1 }, killed elder(Ulf of Rosenfell) -> done/reckoned
  war: 43 plays, 5.0 choices and 16 days a play, endings { "fallen": 12, "deserter": 11, "refused": 1, "sacked": 6, "endless": 5, "yielded": 1, "turncoat": 2, "peace_made": 4, "paper_peace": 1 }, killed captain(Emeric of Yriwick) -> done/fallen
  wild: 29 plays, 5.4 choices and 3 days a play, endings { "revenge": 14, "refused": 1, "plough": 8, "kept": 3, "warden": 1, "covenant": 1, "reclaimed": 1 }, killed buyer(Njal of Torafell) -> done/revenge
  old_empire a year later: ruler Yvain of Keliford -> Wynn of Quenostead; wars [] -> [360287970189639687]; Belorgard pop 515 prosperity 0.98 unrest 0.25; story mood 4, price +1000 bp, 12 songs, 64 endings; marks 39
    stats { "plays": 239, "choices": 1246, "forced": 61, "diverted": 6, "refused": 0, "saves": 55, "saves_ok": 55, "kills": 24, "kills_answered": 24, "stuck": 0, "steps": 0, "days": 0, "adapt_plays": 31, "_ev_done": true }
  == dark_age seed 7
  below: 27 plays, 4.7 choices and 3 days a play, endings { "forgotten": 14, "refused": 1, "sealed": 9, "bargained": 1, "destroyed": 1, "opened": 1 }, killed elder(Leofric of Belemund) -> done/forgotten
  crown: 40 plays, 4.0 choices and 13 days a play, endings { "torn": 5, "iron": 16, "refused": 1, "crowned": 8, "passed": 3, "old_king": 5, "council": 2 }, killed claimant(Petra of Feniastead) -> done/torn
  faith: 33 plays, 6.1 choices and 3 days a play, endings { "church": 25, "refused": 1, "starved": 2, "broken": 1, "absorbed": 1, "opened": 1, "fraud": 1, "martyred": 1 }, killed cleric(Edda of Evorven) -> done/church
  guilds: 38 plays, 4.4 choices and 3 days a play, endings { "knife_rules": 21, "refused": 1, "guild_rules": 7, "justice": 4, "commune": 3, "yours": 2 }, killed master(Brana of Dunimund) -> done/knife_rules
  past: 29 plays, 5.8 choices and 3 days a play, endings { "reckoned": 13, "refused": 1, "betrayed": 1, "named": 5, "answered": 4, "gone": 3, "buried": 1, "unsaid": 1 }, killed elder(Frey of Loriamere) -> done/reckoned
  war: 43 plays, 5.0 choices and 17 days a play, endings { "fallen": 12, "deserter": 11, "refused": 1, "sacked": 6, "endless": 5, "yielded": 1, "turncoat": 2, "peace_made": 4, "paper_peace": 1 }, killed captain(Ulf of Evenwick) -> done/fallen
  wild: 29 plays, 5.4 choices and 3 days a play, endings { "revenge": 14, "refused": 1, "plough": 8, "kept": 3, "warden": 1, "covenant": 1, "reclaimed": 1 }, killed buyer(Odo of Evilthas) -> done/revenge
  dark_age a year later: ruler Dagna of Elugard -> Fulk of Norofell; wars [] -> []; Belorgard pop 409 prosperity 0.91 unrest 0.01; story mood 4, price +1000 bp, 12 songs, 64 endings; marks 39
    stats { "plays": 239, "choices": 1267, "forced": 62, "diverted": 6, "refused": 0, "saves": 55, "saves_ok": 55, "kills": 24, "kills_answered": 24, "stuck": 0, "steps": 0, "days": 0, "adapt_plays": 31, "_ev_done": true }
  == frontier_colonies seed 5
  below: 27 plays, 4.7 choices and 3 days a play, endings { "forgotten": 14, "refused": 1, "sealed": 9, "bargained": 1, "destroyed": 1, "opened": 1 }, killed elder(Sigurd of Variaford) -> done/forgotten
  crown: 40 plays, 3.6 choices and 339 days a play, endings { "passed": 9, "iron": 14, "refused": 1, "crowned": 6, "old_king": 4, "torn": 4, "council": 2 }, killed claimant(Bertha of Moreholt) -> done/passed
  faith: 33 plays, 6.1 choices and 3 days a play, endings { "church": 25, "refused": 1, "starved": 2, "broken": 1, "absorbed": 1, "opened": 1, "fraud": 1, "martyred": 1 }, killed cleric(Ansel of Quenilmere) -> done/church
  guilds: 38 plays, 4.4 choices and 3 days a play, endings { "knife_rules": 21, "refused": 1, "guild_rules": 7, "justice": 4, "commune": 3, "yours": 2 }, killed master(Thora of Rosiric) -> done/knife_rules
  past: 29 plays, 5.8 choices and 3 days a play, endings { "reckoned": 13, "refused": 1, "betrayed": 1, "named": 5, "answered": 4, "gone": 3, "buried": 1, "unsaid": 1 }, killed elder(Corwin of Varorven) -> done/reckoned
  war: 43 plays, 4.9 choices and 359 days a play, endings { "fallen": 12, "deserter": 11, "refused": 1, "sacked": 6, "endless": 5, "yielded": 1, "turncoat": 2, "peace_made": 4, "paper_peace": 1 }, killed captain(Frey of Alorstead) -> done/fallen
  wild: 29 plays, 5.4 choices and 3 days a play, endings { "revenge": 14, "refused": 1, "plough": 8, "kept": 3, "warden": 1, "covenant": 1, "reclaimed": 1 }, killed buyer(Edda of Kelodor) -> done/revenge
  frontier_colonies a year later: ruler  -> Dagna of Ashiawick; wars [] -> []; Belorgard pop 241 prosperity 0.89 unrest 0.08; story mood 4, price +1000 bp, 12 songs, 64 endings; marks 39
    stats { "plays": 239, "choices": 1241, "forced": 61, "diverted": 6, "refused": 0, "saves": 55, "saves_ok": 55, "kills": 24, "kills_answered": 24, "stuck": 0, "steps": 0, "days": 0, "adapt_plays": 31, "_ev_done": true }
SUMMARY 14/14
```
