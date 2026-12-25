extends SceneTree
## What DB's fifteen kinds of place give somebody who rides up without a quest (Y's docs/cloud/y/WORTH.md, the mouths' rows): measured on
## one real place of each kind, one JSON line a kind (WORTH_ROW).
##   road     how the mouth shows: its height over the land, how many metres of road within 600 m a rider sees it from (his eye 2.6 m up,
##            over the bare land every 2 m of the line; woods and houses are not counted), and how far its forecourt is from a road
##   before   what the mouth and the town say of it before anything is done (nothing: the planted check)
##   next     he has cleared it (every pack slain over the CommandBus): what the towns say in the days after
##   week     seven days on: what the place has become, the mouth's words, the first room's
##   load     the same after saving and loading into a new session
##   trophy   the thing its lord leaves
## The scene is not up: nobody walked here, and who speaks in the town is ResidentTalk's (SiteAfterLive.talk_decorate).
## godot --headless --path game --script res://world/dungeons/db/tools/run_db_worth.gd -- [--pois=crypt] [--worlds=200]

const Fifteen := preload("res://world/dungeons/db/tools/run_db_fifteen.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _arg(name: String, def := "") -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % name):
			return a.substr(name.length() + 3)
	return def


## {tall, seen_m, road_m} of the entrance of `site_id` in the country of `world`.
static func shows(world: int, site_id: String) -> Dictionary:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(world)
	var d := RegionDesign.new()
	d.setup(bel, world, RegionDesign.make_plan(world, [], 0, {}), true)
	for e: Dictionary in d.entrances:
		if String(e.plan_site) != site_id:
			continue
		var tall := 0.0
		for st: Dictionary in d.sites:
			if String(st.id) == String(e.id) and not (st.parts as Array).is_empty() and (st.parts[0] as Dictionary).has("spec"):
				for v: Vector3 in SiteMouths.prefab(st.parts[0])["col"]:
					tall = maxf(tall, v.y)
		var c: Vector2 = e.pos
		var top := float(e.y) + tall
		var seen := 0
		var near := INF
		for rd: Dictionary in d.plan.get("roads", []):
			var pts: PackedVector2Array = rd["points"]
			for i in range(1, pts.size()):
				var n := maxi(1, int(pts[i].distance_to(pts[i - 1]) / 10.0))
				for k in n:
					var q := pts[i - 1].lerp(pts[i], float(k) / float(n))
					var far := q.distance_to(c)
					near = minf(near, q.distance_to(e.mouth) - float(rd["half_width"]))
					if far > 600.0:
						continue
					var eye := d.sample_height(q.x, q.y) + 2.6
					var clear := true
					var s := 2.0
					while s < far - 6.0 and clear:
						var p := q.lerp(c, s / far)
						clear = d.sample_height(p.x, p.y) < lerpf(eye, top, s / far)
						s += 2.0
					seen += int(clear)
		return {tall = snappedf(tall, 0.1), seen_m = seen * 10, road_m = snappedf(maxf(near, 0.0), 0.1)}
	return {}


func _run() -> void:
	var pois: Array = Array(_arg("pois").split(",", false)) if _arg("pois") != "" else Fifteen.FIFTEEN.duplicate()
	var got: Dictionary = Fifteen.places(pois, 1, int(_arg("worlds", "200")))
	var knobs := DungeonRoster.resolve_knobs({})
	for poi: String in pois:
		if (got[poi] as Array).is_empty():
			print("WORTH_ROW ", JSON.stringify({poi = poi, none = true}))
			continue
		var rec: Dictionary = got[poi][0][0]
		var world := int(got[poi][0][1])
		var plan := SiteDungeonPlanner.plan(rec, knobs)
		var sid := String(plan.site_id)
		var out := {poi = poi, world = world, kind = String(plan.kind), tier = int(plan.tier), size = String(plan.size), road = shows(world, sid)}
		var vs := ValleySession.new()
		vs.boot({"seed": world, "preset": "old_empire", "jump_in_year": 8, "player_slots": [0]})
		var near: Dictionary = rec.near
		vs.site_dungeon_roster = {source = "region_plan", plans_by_site_id = {sid: plan}, slots_by_site_id = {sid: 1}, near_by_site_id = {sid: near}}
		var town := String(near.get("name", ""))
		out["before"] = [SiteAfterLive.mouth_note(vs, sid), String(SiteAfterLive.news(vs, 0, town).get("text", ""))]
		for pk: Dictionary in (plan.occupants as Dictionary).packs:
			if String(pk.role) != "wander":
				vs.record_site_dungeon_progress(0, sid, "slay", SiteDungeonSave.pack_key(pk))
		var card := DbBossBook.card(plan, near)
		var tid := SiteTrophy.item_for(plan, String(card.get("id", "")))
		out["trophy"] = String((((ThemeData.load_json("dungeons/loot.json") as Dictionary).trophies as Dictionary).get(tid, {}) as Dictionary).get("name", "")).replace("{boss}", String(card.get("name", "")))
		var said: Array = []
		for day in 7:
			vs.chronicle.call(&"advance_days", 1)
			vs.advance_world_days(1)
			var nw := SiteAfterLive.news(vs, 0, town)
			if not nw.is_empty() and not said.any(func(x: Array) -> bool: return x[1] == String(nw.text)):
				said.append([day + 1, String(nw.text)])
		out["next"] = said
		out["week"] = [String(SiteAfterLive.row(vs, sid).get("state", "")), SiteAfterLive.mouth_note(vs, sid), SiteAfterLive.banner_line(vs, sid)]
		var path := ProjectSettings.globalize_path("user://db_worth.rlmsav")
		vs.save_valley(path)
		var vs2 := ValleySession.new()
		vs2.load_valley(path)
		vs2.site_dungeon_roster = {source = "region_plan", plans_by_site_id = {sid: plan}, slots_by_site_id = {sid: 1}, near_by_site_id = {sid: near}}
		out["load"] = [String(SiteAfterLive.row(vs2, sid).get("state", "")), SiteAfterLive.mouth_note(vs2, sid)]
		DirAccess.remove_absolute(path)
		vs.release()
		vs2.release()
		print("WORTH_ROW ", JSON.stringify(out))
	quit(0)
