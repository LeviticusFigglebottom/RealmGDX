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

## 6. Build and enter a site dungeon level (game/scenes/valley/valley_world.gd, region on only)

**Applied (Stage 3 C3):** game/scenes/valley/valley_site_dungeons.gd (`ValleySiteDungeons`) builds a roster slot's level on
a worker (prefetched when the player nears its mouth) and mounts it where the barrow's copy stood
(`ValleyWorld.site_dungeon_slot`, from `ensure_dungeon`); `dungeon_entry` is its entry room. Mission points go over the
CommandBus (`site_dungeon_progress`) and open blockers are cleared with their collision chunks rebuilt; stairs
rebuild the slot at the other level; at level 0's entry the key is still the way out. Bodies (occupant rows are
planned, not spawned) and a water field for site pools are still to come. Item 5's banner shows on entering each room
(`LivingValley.site_dungeon_room_tick`). Test: scenes/valley/tests/test_valley_site_dungeon_mount.gd.
[NEEDS PC GPU REVIEW] the level's mesh, materials and lights.

The site realizer returns a built dict in the shape `_build_embedded_dungeon` already reads (volume, pal, origin,
rooms, entrance_pos, hero_room_pos, anchors, water_pools, dark_anchors), so the barrow path can carry a site level with
one branch in `_start_dungeon_prefetch` and a few lines after it. Proposed (not applied: valley_world.gd is a PC file):

```gdscript
# _start_dungeon_prefetch, in the worker, instead of BarrowHalls.plan_for + DungeonGrammar.build when the region is on
# and the player walks into a site entrance (dungeon_spec = {site_plan = plan, level = n}):
if dungeon_spec.has("site_plan"):
	var sp: Dictionary = dungeon_spec.site_plan
	var lv := int(dungeon_spec.get("level", 0))
	var built := SiteDungeonBuilder.build_level(sp, lv)
	var save := SiteDungeonSave.of(session)
	for id: String in SiteDungeonPlay.open_blockers(save, String(sp.site_id), built):
		_clear_box(built.volume, built.blockers, id)            # a lock, secret or one-way door already opened
	var w := SiteDungeonWalk.lint(built, sp, lv, {keep_reach = true})
	out[0] = sp
	out[1] = built
	out[2] = w                                                  # has `reach` like DungeonWalkability.lint
	out[3] = SiteDungeonOccupants.plan(sp, lv, built, w.reach)  # packs in their rooms; spawn bodies per occupant
	# the geometry task below is unchanged (build_collision per chunk, build_mesh / build_mesh_merged)
```

- Lights: `SiteDungeonLights.plan(built)` (one OmniLight3D each: `pos * S + d_off`, colour, energy, range,
  attenuation 1.6) in place of the torch loop and the barrow's `lair_lights`; they stay inside the barrow's envelope.
- Bodies: each `SiteDungeonOccupants` row is a species id and a volume-local stand cell: hand them to the bestiary the
  way `DungeonBestiary.plan_data` rows are handed today (species, cell, yaw, room); packs already slain
  (`SiteDungeonSave.site_state(id).packs_slain` has `pack_key`) are not spawned.
- Interactions: each `built.mission_points` entry is an interactable at `pos`; on use call
  `SiteDungeonPlay.use(save, plan, built, slot, point_id, room_of_slot)`; clear the voxel box of every id in
  `opened` (`built.blockers[i].lo .. hi`, `VoxelVolume.fill_box(lo, hi, 0)` or the remesh path MatterSim uses) and
  rebuild that chunk's collision; feed `events` into item 4.
- Stairs between levels: `built.link_points[link_id]` are the stand points of `plan.links`; entering one sets
  `dungeon_spec.level` to the link's other level and rebuilds (the levels are separate volumes; the build of the next
  level can start on a worker as soon as the slot nears the stair).
- The entrance piece in the world (ENTRANCES.md) leads to `plan.links[0]` (level 0's entry room).
- With the region off none of this runs and nothing changes: the barrow and its digests are untouched
  (test_barrow_halls 10/10, shipped_cache_check PASS after the integration 6453f306 merge).
