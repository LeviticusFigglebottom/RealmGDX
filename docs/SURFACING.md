# Surfacing: how every deed and world event reaches the player

`data/surfacing/channels.json` maps every Deed kind, every Situation stage and every world Event kind to the places
where a player can notice it. `tools/surfacing_lint` checks that nothing is left out.

## Why

GAME_PLAN §7.1 ranks **"emergent ≠ noticed"** as risk 1: a rich simulation that nobody can read is the same as no
simulation. Pillar P3 says a simulation variable may exist only if the player can perceive it within about ten
minutes of play.

Until now the only defined route from a deed to the player was dialogue (`data/dialogue/deed_surfacing.json`). That
reaches a player only if they talk to the right person on the right day. No build had a notice feed, a toast or an
event log. News on arrival (`docs/M8_SCALE_TRAVEL.md`) and the Chronicle Book (`docs/M4_QUESTS.md`) exist only in
headless spike projects.

This table is the contract the game's UI builds against. **Every entry must have at least one channel that is not
dialogue.**

## What the table covers

| Block | One entry per | Source of the list |
|---|---|---|
| `deeds` (`deed.Kill`, …) | DeedKind | SIM_CONTRACT §10.1 enum, plus every `judgement.deeds` key in `dialogue/deed_surfacing.json` |
| `situations` (`shortage` → `stages` → `simmer`, …, plus `closed`) | stage of each Situation kind's clock ladder, and its close | `quests/situation_kinds.json` and the ladders in `quests/clocks.json` |
| `world_events` (`event.Famine`, …) | EventKind | SIM_CONTRACT §6.12 enum |

Three EventKinds are `covered_elsewhere`: `Deed` (by `deeds`), `SituationOpened` and `SituationClosed` (by
`situations`). One is `not_surfaced` with a reason: `DebugNudge`, a developer tool. `major_world_events` lists the
events the job named (price shock, famine, raid, succession, war and peace, founding and annexation, burning and
rebuilding, lost caravans, plague). The lint requires each of them and uses the list as its event source if the
contract ever loses its EventKind enum.

`notice_only_events` names events the game raises in the notice feed alone, with no EventKind and no Chronicle
digest behind them, each with the reason (who raises it). They are mapped in `world_events` like any event. Today:
`BanditCaptainSlain`, raised by `ValleySession.perform_deed` for `kill_bandit_captain`.

Each entry has `channels`, `urgency`, `example` (one or two sentences of what the player actually sees, in the
game's voice) and, for `now` entries, `toast_when` (when the on-screen notice fires).

## The channels

| Channel | What it looks like in the game |
|---|---|
| `dialogue` | Someone brings it up when you talk to them. Always welcome, **never enough on its own**. |
| `rumour` | Talk you overhear without starting it: street and tavern barks, the market crier, and the journal's rumour list. It travels hop by hop, loses certainty and can be wrong. |
| `notice_board` | Paper on the board at the gate, the market or the tavern: proclamations, wanted posters, bounties, missing and seizure notices. Papers yellow as a clock runs. You can tear one down. |
| `price_board` | The market slate of the basic goods with arrows, plus the prices shopkeepers actually quote. |
| `chronicle_page` | Written history that reads the same each time it is opened: the Chronicle Book at the inn, history books, your journal and its Legend page, and the Why? panel. |
| `news_on_arrival` | "News since you left" when you reach a settlement after time away: at most five items, most important first, anything you caused last with a nudge line. |
| `on_screen_notice` | A short line at the edge of the screen, right now, then into the journal. Only for things you did, saw, or are standing in. |
| `voxel_change` | The world itself changes and stays changed: charred beams, a breached wall, new banners, a gibbet, empty stalls, fresh graves, pale new timber. |
| `npc_behaviour` | People act differently without saying why: guards follow you, doors bar, refugees fill the road, thin faces queue for soup, someone stands you a drink. |
| `map_marker` | A pulsing or badged mark on the valley and world map (`ValleyMap`, per clock ladder `map.marker_pulse`): crisis rings around settlements in trouble, smoke plumes over burned or besieged towns, crossed blades for raids and battles, broken-wheel icons for lost caravans, and fresh flags for founded or rebuilt places. |

Example: an arson you were seen committing reads *"You were seen."* on screen; the granary stays a charred shell for a
season, bread doubles on the price board, a poster describes a soot-handed stranger, and the chronicle names the
year of the fire.

## Urgency

| Urgency | Meaning | Rule the lint enforces |
|---|---|---|
| `now` | An on-screen notice the moment it happens, if `toast_when` holds. Otherwise it is treated as `next_visit`. | Has `on_screen_notice`; nothing else may have it. |
| `next_visit` | Queued for the place: shown in the arrival digest next time the player comes, and posted on its board. | Has `news_on_arrival` or `notice_board`. |
| `background` | No feed item. The player finds it by looking and listening. | none |

Today's table: 58 `now`, 67 `next_visit`, 84 `background` entries.

## Building one notice feed (for the PC)

Build **one** feed from this table. Do not give each system its own popup.

1. **Read the table at boot.** Key the entries by `deed.<DeedKind>`, `event.<EventKind>`, and
   `(situation kind, stage)`. A Situation's stage change and its close are the feed's triggers for situations.
2. **On each new Event in the player's view** (`events_since`, per player slot): look up its entry (a `Deed` event
   uses its `deed_kind`).
3. **`now`:** if `toast_when` holds for this player (they are the agent and were seen, they are in the settlement,
   and so on), push an `on_screen_notice` toast drawn from `themes/<theme>/dialogue/notices.json` (keyed by
   `deed.<Kind>`, `event.<Kind>`, or `situation.<kind>.<stage>`). Rate-limit to one toast every few seconds and merge
   repeats ("Fire in Ashford" ×3 is one toast). If `toast_when` fails, fall through to step 4.
4. **`next_visit`:** append the event to a per-settlement, per-slot queue. When the player next enters that settlement,
   the `news_digest` generator (`dialogue/documents.json`) takes the top five by importance, with player-linked items
   last. Entries that list `notice_board` also post their document (proclamation, wanted notice) to that board.
5. **`background`:** add nothing to the feed. The channels listed (price board, rumours, voxels, behaviour) already
   show it if their systems read the sim.
6. **Everything goes in the journal.** Toasts disappear; the journal log keeps every `now` and `next_visit` item the
   player has seen, linked to the Why? panel.

Every queue and log is keyed by player slot (MULTIPLAYER_READY.md). Nothing here is a singleton.

## Running the lint

```
PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -q -p no:cacheprovider tools/surfacing_lint/tests
python3 -I tools/surfacing_lint/surfacing_lint.py --data data --contract docs/SIM_CONTRACT.md --out /tmp/surf.md --strict
```

Python 3.11+, standard library only (pytest for the tests). It reads only; it never writes into `data/`.

| Option | Meaning |
|---|---|
| `--data DIR` | data root (default `data`) |
| `--contract PATH` | `docs/SIM_CONTRACT.md`, for the DeedKind and EventKind enums |
| `--out PATH` | write the Markdown report |
| `--json PATH` | also write findings, per-channel counts and unfed channels as JSON |
| `--strict` | exit 1 on any error |

Exit codes: 0 report written (and, with `--strict`, no errors); 1 `--strict` with errors; 2 inputs could not be
loaded (missing or malformed JSON, missing contract).

**Errors** (fail `--strict`): E01 an item with no entry · E02 an id no source defines (an event alias such as
`Arson` is pointed to `deeds`) · E03 no non-dialogue channel · E04 unknown channel · E05 invalid urgency · E06 no
example · E07 `now` without a toast, or a toast that is not `now` · E08 `next_visit` with nowhere to queue · E09 a
required channel or urgency not declared · E10 a bad `covered_elsewhere` or `not_surfaced` row · E11 a `now` entry
missing valid toast text in `themes/*/dialogue/notices.json` (or a theme dialogue pack missing `notices.json`) · E12 a
`notice_only_events` row that names a real EventKind or has no reason.

**Warnings** (never fail): W01 a channel nobody feeds · W02 a channel listed twice in one entry · W03 a `now`
entry with no `toast_when` · W04 an entry in `themes/*/dialogue/notices.json` that does not match any `now` entry in
`channels.json`.

**Info**: I01 lists each `not_surfaced` exemption with its reason. I04 is an id that cannot be checked because
`--contract` was not given or lacks the enum (the run is then lenient, not strict). The report also lists places
where the table promises written text that the theme does not have yet. I02
is a `chronicle_page` event with no `chron.entry.<Kind>` in `themes/*/dialogue/documents.json`, so it falls back to
the generic line. I03 is a Situation kind on the notice board with no notice or proclamation text in
`themes/*/quests/text_kinds.json`. These are for the data owners and never fail a run.

The report lists coverage per channel (how many deeds, situation stages and events feed it) and names any channel
nobody feeds.

## Adding things

- **A new DeedKind, EventKind, Situation kind or ladder stage:** the lint fails until it has an entry. Add one with
  at least one non-dialogue channel and an example of what the player sees.
- **A new channel** (for example an audio sting): add it to `REQUIRED_CHANNELS` in the lint and to `channels` in the
  table, with a `looks_like` line.

## CI

Add these two gates to `tools/ci/data_tools_ci.sh`, after the m4_check gates:

```
gate "surfacing_lint tests"                                       pytest_suite tools/surfacing_lint/tests
gate "surfacing_lint coverage (--strict)"                         $PY -I -B tools/surfacing_lint/surfacing_lint.py --data data --contract docs/SIM_CONTRACT.md --out "$OUT/surfacing.md" --json "$OUT/surfacing.json" --strict
```
