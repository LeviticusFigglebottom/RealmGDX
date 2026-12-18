# Site dungeons: live wiring proposals (for the lead)

Nothing below is applied: these files are outside lane K's edit rights. Each item is the exact change proposed.
The pieces it uses are in STORY.md.

## 1. Register the save adapter (game/scenes/valley/valley_session.gd)

In `_rebuild_subsystems`, after line 127 (`DungeonBarrowSave.register(self)`):

```gdscript
	SiteDungeonSave.register(self)    # site dungeons: per site + per slot state (DUNG "site_dungeons")
```

GameSession then writes it into `DUNG` (255 and per-slot sections) and reads it back on load; nothing else is
needed for Continue, the quick save or the autosave ring.

## 2. Build the roster with the region (game/world/valley_world.gd)

Where the region plan is ready (beside the DungeonRoster use, if any; else where `region` is assigned):

```gdscript
var site_roster := SiteDungeonRoster.from_region_plan(region.plan, DungeonRoster.resolve_knobs(session.knob_overrides()))
```

Keep `site_roster` on the world (no player state in it). When Chronicle exports dungeon sites (RECORDS.md v2
`get_sites`), switch to `SiteDungeonRoster.from_chronicle_sites(session.chronicle, chronicle.get_sites("dungeon") +
chronicle.get_sites("lair"), knobs, {realms = chronicle.get_realms(), settlements = chronicle.get_settlements(),
year = chronicle.get_year()})`.

## 3. Notices and rumours (NoticeFeed)

Once per site when the roster is built, and for each slot on `join_slot`:

```gdscript
for id in site_roster.plans_by_site_id:
	var h := SiteDungeonStory.hooks(site_roster.plans_by_site_id[id], site_roster.near_by_site_id[id])
	if int(h.settlement_id) == 0:
		continue
	for slot in session.game_session.notice_feed.slot_ids():
		var c: Dictionary = h.notice.ctx.duplicate()
		c.tick = chronicle_tick
		session.game_session.notice_feed.push_situation(slot, h.notice.situation_kind, h.notice.stage, c)
```

Rumours: `h.rumours` are three ready lines for that settlement's rumour pool (`SettlementReasons.news_for` is the
natural reader; it is in game/world/settlement and read only for lane K).

## 4. Journal and deeds (in the dungeon scene, per player slot)

When a slot takes the errand (talks to the notice board or the near settlement's giver):
`SiteDungeonSave.of(session).set_stage(slot, site_id, "open")` and
`surfaces.submit(slot, &"add_journal", h.journal.open.args)`.

Each `SiteDungeonSave` mutator returns `events`; for each event, send the matching `h.deeds` records:
`boss_slain` -> `push_deed(slot, "Defeat", ctx)` + journal; `cleared` -> `push_event(slot, "SiteCleared", ctx)` +
`push_situation(slot, situation, "closed", ctx)` + journal `done` + `set_stage(slot, site_id, "done")`; `looted` and
`secret_found` -> journal only (until `event.TreasureFound` exists, STORY.md "New entry kinds"). Fill `tick`,
`now_ms`, `event_id` and `witnessed` in each ctx as BossEncounterSim._make_notice_ctx does.

## 5. Room labels and history in the place

The dungeon builder (SiteDungeonBuilder, when it lands) can name a room on entry with
`SiteDungeonStory.room_label(plan, room_id)` and show one `era_lines` line at the first room of each level (the
builder line at level 0, a breach line at the breach level).
