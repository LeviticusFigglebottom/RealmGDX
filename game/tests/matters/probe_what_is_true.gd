extends SceneTree
## Cloud MQ, "the world draws him in": what is true round the walked town over a player's first thirty days, day by day, with
## nobody touching the world. The ground for docs/cloud/mq/DRAWN_IN.md. A tool, not a gate.
##   godot --headless --path game --script res://tests/matters/probe_what_is_true.gd [-- days=30]

const PE := preload("res://people/people_enums.gd")


func _initialize() -> void:
	var days := 30
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("days="):
			days = int(a.trim_prefix("days="))
	for preset: String in ["old_empire", "shattered_provinces", "frontier_colonies"]:
		for sd: int in [7, 11, 13]:
			_world(preset, sd, days)
	quit()


func _world(preset: String, sd: int, days: int) -> void:
	var s := ValleySession.new()
	var b := s.boot({"seed": sd, "preset": preset, "player_slots": [0], "opening_start": true})
	if not bool(b.get("ok", false)):
		print("W %s %d BOOT %s" % [preset, sd, str(b)])
		return
	var ch: Object = s.chronicle
	var home := int(s.valley_map.hub_settlement_id())
	var realm := 0
	for st: Dictionary in ch.call(&"get_settlements"):
		if int(st["id"]) == home:
			realm = int(st.get("owner", 0))
	var t0 := int(ch.call(&"get_tick"))
	var ev0 := int(ch.call(&"event_count"))
	var bands := {}
	var sits := {}
	var states := {}
	for d in days:
		ch.call(&"run_to_tick", t0 + (d + 1) * 1440)
		for g: Dictionary in (ch.call(&"get_settlement_prices", home) as Dictionary).get("goods", []):
			var k := "%s:%s" % [g.get("theme_id", "?"), g.get("band", "?")]
			bands[k] = int(bands.get(k, 0)) + 1
		for q: Dictionary in ch.call(&"get_active_situations", home):
			var k := "%s/%s" % [q.get("kind_token", q.get("kind", "?")), str(q.get("id", 0))]
			sits[k] = int(sits.get(k, 0)) + 1
		for r: Dictionary in ch.call(&"get_realms"):
			if int(r["id"]) != realm:
				continue
			for k: String in ["at_war", "army", "crisis"]:
				var on: bool = not (r.get("enemies", []) as Array).is_empty() if k == "at_war" else (int(r.get("army", 0)) != 0 if k == "army" else int(r.get("crisis_claimant", 0)) != 0)
				if on:
					states[k] = int(states.get(k, 0)) + 1
			if d == days - 1:
				print("  R %s" % str({"name": r.get("name"), "leg": r.get("legitimacy"), "tre": r.get("treasury"), "tax": (ch.call(&"get_realm_policy", realm) as Dictionary).get("tax_rate"),
					"heir": r.get("heir"), "enemies": (r.get("enemies", []) as Array).size()}).left(300))
	var here := {}
	var ours := {}
	for e: Dictionary in ch.call(&"events_since", ev0, 0.0, false):
		var nm := String(PE.EVENT_KINDS[int(e["kind"])]) if int(e["kind"]) < PE.EVENT_KINDS.size() else str(e["kind"])
		if int(e.get("place", 0)) == home:
			here[nm] = int(here.get(nm, 0)) + 1
		elif realm in (e.get("realms", []) as Array):
			ours[nm] = int(ours.get(nm, 0)) + 1
	var odd := {}
	for k: String in bands:
		if not (k.ends_with(":fair") or k.ends_with(":normal") or k.ends_with(":steady")):
			odd[k] = bands[k]
	print("W %s %d | days true: %s | bands %s | situations %s | events here %s | in the realm %s" % [preset, sd, states, odd, sits, here, ours])
	s.release()
