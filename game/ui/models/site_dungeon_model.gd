class_name SiteDungeonModel
extends SessionCardsModel
## Cloud K Site Dungeons Explorer & Delve Ledger Model, headless (WIRING.md items 1-5).
##
## Binds live to `ValleySession` (`ensure_site_dungeon_roster`, `SiteDungeonSave`, `SiteDungeonStory`)
## and routes errand/progress verbs strictly through `ValleySession.submit_sim_command(&"site_dungeon_progress")`.

const FORMAT := "realm-site-dungeon-model/1"


func _init(p_session: Object, p_slot: int = 0, p_strings: UiStrings = null) -> void:
	super(p_session, p_slot, p_strings)


func _roster() -> Dictionary:
	if session == null or not session.has_method(&"ensure_site_dungeon_roster"):
		return {}
	var r: Variant = session.call(&"ensure_site_dungeon_roster")
	return r as Dictionary if r is Dictionary else {}


func site_cards(limit: int = 32) -> Array:
	var out: Array = []
	var r := _roster()
	var plans: Dictionary = r.get("plans_by_site_id", {})
	var nears: Dictionary = r.get("near_by_site_id", {})
	var save := SiteDungeonSave.of(session) if session != null else null
	var ids := plans.keys()
	ids.sort()
	for id_v: Variant in ids:
		if out.size() >= limit:
			break
		var sid := String(id_v)
		var plan: Dictionary = plans[sid]
		if not SitePreset.heard_of(session, player_slot, plan):
			continue                      # nobody has spoken of it to him, and he has not seen it
		var near: Dictionary = nears.get(sid, {})
		var title := SiteDungeonStory.title_name(plan, near)
		var stage := save.stage(player_slot, sid) if save != null else ""
		var st_shared: Dictionary = save.site_state(sid) if save != null else {}
		var st_slot: Dictionary = save.slot_state(player_slot, sid) if save != null else {}
		var cleared := int(st_shared.get("cleared", 0)) != 0
		var boss_slain := int(st_shared.get("boss_slain", 0)) != 0
		var levels_n := (plan.get("levels", []) as Array).size()
		var tier := int(plan.get("tier", 1))
		var lines: Array = [
			t("dungeon.depth_line", {"levels": levels_n, "tier": tier}),
			SiteDungeonStory.kind_line(plan),
		]
		var near_name := String(near.get("name", ""))
		if near_name != "":
			lines.append(t("dungeon.near_line", {"place": near_name}))
		lines.append(SiteDungeonStory.notice(plan, near))
		lines.append(t("dungeon.progress_line", {
			"locks": (st_shared.get("locks_opened", []) as Array).size(),
			"secrets": (st_slot.get("secrets_found", []) as Array).size(),
			"slain": (st_shared.get("packs_slain", []) as Array).size(),
		}))
		lines.append(t("dungeon.boss_slain") if boss_slain else t("dungeon.boss_lives"))
		if SiteTrophy.is_open(session, sid):
			lines.append(t("dungeon.trophy_open"))   # cloud DB: what its slain master left still lies there
		var st := status("info", "dungeon.stage.untaken")
		if cleared or stage == "done":
			st = status("ready", "dungeon.cleared_badge")
		elif stage == "open":
			st = status("active", "dungeon.stage.open")
		var c := card("site_dungeon.%s" % sid, title, lines, st, true)
		c["site_id"] = sid
		c["stage"] = stage
		c["cleared"] = cleared
		c["boss_slain"] = boss_slain
		c["levels"] = levels_n
		c["tier"] = tier
		c["near_settlement_id"] = int(near.get("settlement_id", 0))
		c["rumours"] = SiteDungeonStory.rumours(plan, near)
		c["era_lines"] = SiteDungeonStory.era_lines(plan, near)
		out.append(c)
	return out


## WIRING.md item 5 helper: readable room name & level era history for the 3D scene HUD.
func room_banner(site_id: String, room_id: String, level: int = 0) -> Dictionary:
	var r := _roster()
	var plans: Dictionary = r.get("plans_by_site_id", {})
	if not plans.has(site_id):
		return {}
	var plan: Dictionary = plans[site_id]
	var near: Dictionary = (r.get("near_by_site_id", {}) as Dictionary).get(site_id, {})
	var eras := SiteDungeonStory.era_lines(plan, near)
	var era_line := String(eras[mini(level, eras.size() - 1)]) if not eras.is_empty() else ""
	return {
		"site_id": site_id,
		"title": SiteDungeonStory.title_name(plan, near),
		"room_label": SiteDungeonStory.room_label(plan, room_id),
		"era_line": era_line,
		"entrance_line": SiteDungeonStory.entrance_line(plan),
	}


func take_errand(site_id: String) -> Dictionary:
	return submit("site_dungeon_progress", {"site_id": site_id, "action": "take_errand"})


func record_progress(site_id: String, action: String, arg: Variant = "") -> Dictionary:
	return submit("site_dungeon_progress", {"site_id": site_id, "action": action, "arg": arg})


func snapshot() -> Dictionary:
	return {
		"format": FORMAT,
		"slot": player_slot,
		"sites": site_cards(),
	}
