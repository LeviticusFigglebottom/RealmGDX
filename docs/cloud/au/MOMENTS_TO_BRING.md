# For DUNGEONS: rooms with their own air, and the staged moments (30 December)

Nobody has listened to any of this: it is measured and counted.

## Rooms: nothing new is asked of you
`claude/cloud-au-b12-rooms` gives 51 rooms and great things of the composed barrow, cove and mine an air of their own (`airs` in
`data/audio/places.json`); eleven of 62 sound as their kind, on purpose. Please keep two calls of `ValleySiteDungeons`:
`room_at(slot, w) -> String` and `state(slot)` with `site_id`, `level`, `plan`. We read `name`, `shapes` and `features` of
`plan.levels[level].rooms[id]`, and the label by `SitePreset.room_word`. A renamed room falls back to its great thing, then to its
kind; a new one gets an air by a row under its label. At a join take our `places.json` whole: yours is older. It was tried on
9f2ddb4d19 with the real composer (three seeds a place), not yet walked through in the living valley.

## The staged moments are not on `claude/prod-dungeons-r29`
Neither `claude/cloud-au-calls-moments` e9ed5b5a78 nor `claude/prod-moments-one` under it is in 9f2ddb4d19. All 49 sound rows have their files
on your line already; what is missing is what plays them.
- **Files:** `moments.json`, `site_moments.gd`, `site_stage.gd`, `site_stage_rooms.gd`, `test_site_moments.gd`, `moment_film.gd`.
- **Calls in files both sides changed:** `valley_site_dungeons.gd` (`SiteMoments.lay`, `crew_rows`, `after_plan` and the tide's water in `prepare`;
  `SiteStage.make` in `_commit`; the `m|` points in `nearest_use`, `use_prompt`, `use_point`; `moment:` tags in `open_ids`; bodies of their
  own in `sync_blockers`, `_rebuild_chunks`), `valley_site_dungeon_fx.gd` (`dim`, `dim_soft`), `valley_session.gd` (progress `moment`),
  `site_dungeon_save.gd` (`mark_moment`, `moment_tags`), `site_dungeon_play.gd` (the `moment` blocker), `site_dungeon_builder.gd` (`bridges`),
  `dungeon_bestiary.gd` (`ids` of `lie_dormant` and `wake_dormant`, `unseen`).
- **Easy to lose in a merge by hand:** `SiteStage._sound` plays a row that ends in `"loop"` through `LoopVoice.at`; `_set_rings` calls
  `_sound("turn", ...)` when the rings turned already at the load; `_kindle_tick` compares `low + 0.001`, else the lamps of the library and the
  hollow never sound.

Which moments the composed rooms still want is yours to choose (the lead: "take those that the composed rooms do not have").
