# Things to decide below: prices, posts, fires, and what a den asks (cloud DB)

Branch `claude/cloud-db-posts`. Code in `game/world/dungeons/db/`: `site_posts.gd` (the deal, from the finished plan),
`site_posts_live.gd` (places, prompts, what a press does), `post_hold.gd` (how a body sleeps, watches and shoots),
`site_posts_save.gd` (the save), `delve_bot_posts.gd` (the proof bots). Numbers: `data/dungeons/db/posts.json`. Words:
`data/themes/fantasy/dungeons/posts_text.json`. Tests: `test_db_posts` (unit), `test_db_posts_e2e` (valley scene).

Generated dungeons only: a place laid out by hand gets none. The deal is made once, on the finished plan, by the planner's one
call `SitePosts.apply(p)` before `p.digest`, and is kept in the plan (`plan.posts`, mark `rev`): an entered place keeps its plan
in the save (`SiteKept`), so what it asks does not change under the player. A plan without the mark is an older one: nothing is
laid over it (PO2). The planner's other parts, its packs and its rooms are only read.

## What a player meets

| where | what | what it costs, said on the prompt before the key is pressed |
|---|---|---|
| hold (1), delve (2), deep delve (3) | **A side room with a price** | see below; the prize is one meant thing for certain (`SiteLootRoller`, inside the site's caps) |
| a level with another way round | **A room that is held** | arrows, for whoever comes by the front |
| delve, deep delve: every second level | **A fire** | three hours, and the next watch |
| every den | **One question before the boss** | one try |

**The price** is one of three, no two alike in a dungeon until all three are used:
- *A sleeper* lies against the chest. Low (crouch) the lid comes out from under him; upright he wakes. The prompt changes with
  the stance. A first blow on a sleeper counts double. Waking is `DungeonBestiary.rouse_keeper`, unchanged.
- *A plate* across the room holds the lid shut and wants a weight: the prompt names the thing of the pack that would stay there
  (the least valued of 0.4 kg or more; never what is worn, on the quick bar, one of a kind, a tool or a keepsake).
- *A dish* wants a light: every fire of the level goes out for good. Wind-ups are seen later (x 0.88, never under the telegraph
  floor), and he is noticed later too (x 0.75).
- Plate and dish can be had for nothing by prying: up to three sleepers within 30 m hear it and come; they look for 25 s, or until he falls.

**A held room**: its pack goes no step outside it. One body with hands for it has a bow: a wind-up of 1.1 s on the HUD, an arrow
worth 0.7 of its blow that a wall stops, a raised guard holds and a roll escapes. When it first sees him he is told that there
is another way in. They watch the front door and hear one who comes low behind them only from 1.2 m. Shot at twice where they
cannot answer, they come out after all. The room is chosen only where the finished plan has a second way into it, without a key,
a hidden wall or a one-way door (`SitePosts.way_round`, the rule of `SiteContent.ways` with locked doors left out as well);
a level that has none has no held room.

**The fire** says the hour it is and the hour it will be. The hours pass by `ValleyOrientation` / `ValleyPassage`, the one way
time is passed on purpose, so the Chronicle and the sky agree. It gives back 0.7 of full health. Then the watch comes: one to
three bodies of the level's own kind, by tier and delve setting, from the next room. A fire burns twice. Not while somebody is up
within 14 m.

**A den** asks one of three: *round* (a crawl from the room before to behind the boss: a first blow that counts double, or his
hoard lifted low while he watches the door), *trap* (a stone hung over the hall, let go from the door: a quarter of his health and 2 s
on the floor if he stands under it, nothing if not), *riddle* (a question, three stones, one try: right, and he goes and leaves
his hoard; wrong, and he comes; only for those who would keep their word).

## Hooks outside these files

`ValleySiteDungeons` (prepare, commit, nearest_use, use_prompt, use_point, _rouse_keeper), `LivingValley.site_dungeon_interact`
(one call, `after_use`), `DungeonBestiary` (wake_radius, _step_one, _move_clamped, _cur_windup, _resolve_special: one look at a
field each), `DbBossLive` (a boss who has not noticed is not met yet; its book keeps off these points),
`ValleySession.record_site_dungeon_progress` (action `post`), `SiteLootRoller.manifest` (priced rooms), `SiteAfterLive._act`.

## The proof bots

Skills in `bots.json` `posts`: `creep`, `pay`, `round`, `rest_at` (share of health), `den`, `riddle` (chances). A row lists
what the bot did in `posts`. `run_db_bots.gd --posts=0` plays the same places without any of this: the row before.

## Measured, before and after (2026-12-23, wayfarer, seeds 11 and 12, plans of the old planner: holds of 5 to 7 rooms)

Dens and holds: mine, ruin_hideout, lair, cave. Delves: mine, warren. The bots draw their decisions apart from their luck in a
fight, so both runs of a place roll alike until something is decided. Shares: walk / fight / solve / look / the rest.

| size | skill | | runs | minutes (median) | shares of the seconds, % | cleared | falls | chests |
|---|---|---|---|---|---|---|---|---|
| den | looker | before | 8 | 1.4 | 19 / 39 / 8 / 20 / 15 | 8 | 0 | 1 |
| den | looker | after | 8 | 1.1 | 22 / 33 / 7 / 25 / 14 | 8 | 0 | 2 |
| den | steady | before | 8 | 1.1 | 22 / 50 / 7 / 0 / 20 | 8 | 0 | 1 |
| den | steady | after | 8 | 0.9 | 29 / 44 / 8 / 0 / 20 | 8 | 0 | 2 |
| hold | looker | before | 8 | 3.8 | 25 / 18 / 15 / 30 / 12 | 8 | 2 | 9 |
| hold | looker | after | 8 | 3.7 | 24 / 18 / 15 / 30 / 13 | 8 | 0 | 12 |
| hold | steady | before | 8 | 2.5 | 39 / 27 / 15 / 0 / 20 | 8 | 2 | 11 |
| hold | steady | after | 8 | 2.7 | 39 / 25 / 15 / 0 / 20 | 8 | 3 | 15 |
| delve | looker | before | 4 | 17.1 | 38 / 17 / 13 / 19 / 12 | 3 | 5 | 14 |
| delve | looker | after | 4 | 26.2 | 47 / 15 / 10 / 15 / 12 | 3 | 7 | 15 |

Delves, one by one (looker):

| kind | before | after | what he did |
|---|---|---|---|
| mine | 18.0 min, 0 falls, cleared | 32.4 min, 3 falls, gave up | sleeper:low, rest, sleeper:up, rest |
| mine | 26.4 min, 5 falls, gave up | 32.0 min, 3 falls, cleared | sleeper:low, rest, held:round, plate:paid, rest |
| warren | 14.9 min, 0 falls, cleared | 15.0 min, 0 falls, cleared | rest, light:paid, sleeper:up |
| warren | 16.2 min, 0 falls, cleared | 20.4 min, 1 falls, cleared | sleeper:up, sleeper:up, rest |

What it says, plainly:
- **It adds decisions, not minutes.** A hold is as long as it was. A den is shorter: a stone or a crawl shortens its one fight. The
  targets of the size table are not met by this; rooms and riddles are the other lanes' halves.
- **A delve gets longer where he falls**, and much of that is walking back. Four rows are too few to say whether the watch is too
  strong: play mine seed 11 (won without a fall before) by hand.
- Most lookers find the sleeper awake (`sleeper:up`): the bot walks once round every room upright before it decides anything.
- A bot's run ends when the place is cleared, so what lies beyond is not in its row (a prize it had not reached yet).
- **Held rooms are rare on the old planner**: 9 of 150 holds, 44 of 150 delves, 18 of 25 deep delves have a level with one. They
  come with the ways round of `claude/prod-content`, with no change here. None was met in the hold rows above.

## What the PC must look at

[NEEDS PC GPU REVIEW] All drawn things are plain boxes (`SitePostsLive.LOOKS`): plate, dish, fire, crawl, hung stone, riddle
stones, a prize where the plan had no chest, the arrow. The bowman draws no bow: he plays his common wind-up. A sleeper plays
`rest`. A level whose light was given: every fire hidden, the rest at 0.45.
