extends SceneTree
## Cloud PR: what happens in each of the six worlds in his first sixty days, by kind of event, near and far. A tool, NOT a CI
## test: the second month's lines (docs/cloud/INBOX_LEAD.md, 30 December) are drawn from these events. No valley, no player.
##   godot --headless --path game --script res://tests/pr/pr_news_probe.gd [-- --days=60 --preset=dark_age]

const F := preload("res://tests/pr/pr_first_seeds.gd")
## What a waiting line takes for its cause, wherever it happens.
const WAITS := {"war": ["WarDeclared", "SiegeLaid", "Battle", "SettlementCaptured", "Sacked"], "faith": ["Famine", "PlagueDeath", "Death", "MissingPresumedDead"],
	"wild": ["MonsterRaid", "ThreatEscalated", "CaravanLost"]}
const PRESETS := ["daggerfall_classic", "old_empire", "shattered_provinces", "free_cities", "frontier_colonies", "dark_age"]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var days := 60
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--days="):
			days = int(a.trim_prefix("--days="))
		if a.begins_with("--preset="):
			only = a.trim_prefix("--preset=")
	var menu := await F.menu_of(self, "news_probe")
	for p: String in PRESETS:
		if only != "" and p != only:
			continue
		F.morning(menu, p, maxi(1, FirstSeeds.seed_for(p)))
		_world(p, menu.watch_mode.ch, int((menu._start_roster()[0] as Dictionary)["id"]), days)
		await process_frame
	quit(0)


func _world(p: String, ch: Object, home: int, days: int) -> void:
	var t0 := int(ch.call(&"get_tick"))
	var n0 := int(ch.call(&"event_count"))
	var realm := 0
	var folk := {}
	for t: Dictionary in ch.call(&"get_settlements"):
		if int(t["id"]) == home:
			realm = int(t.get("owner", 0))
			print("WORLD %s: %s, %d people, food %s days, prosperity %s, realms %d" % [p, t["name"], t["population"], t.get("food_days"), t.get("prosperity"), (ch.call(&"get_realms") as Array).size()])
	ch.call(&"run_to_tick", t0 + days * 1440)
	for n: Dictionary in ch.call(&"get_notables", 0):
		folk[int(n["id"])] = int(n.get("settlement", n.get("residence", 0)))
	var by := {}          # kind -> [here, his realm, elsewhere, days, sample]
	var evs: Array = ch.call(&"events_since", n0, 0.0, false)
	for e: Dictionary in evs:
		if bool(e.get("secret", false)):
			continue
		var k := String(PeopleEnums.EVENT_KINDS[int(e["kind"])]) if int(e["kind"]) < PeopleEnums.EVENT_KINDS.size() else str(e["kind"])
		var row: Array = by.get_or_add(k, [0, 0, 0, [], "", 0.0])
		var here: bool = int(e.get("place", 0)) == home or int(e.get("home", 0)) == home
		var ours: bool = Array(e.get("realms", [])).has(realm)
		row[0 if here else (1 if ours else 2)] += 1
		row[5] = maxf(row[5], float(e["importance"]))
		var named: Array = (e.get("actors", []) as Array).filter(func(a: Dictionary) -> bool: return folk.has(int(a["id"])))
		if here or ours:
			(row[3] as Array).append((int(e["tick"]) - t0) / 1440)
			if String(row[4]) == "" or not named.is_empty() and not String(row[4]).begins_with("*"):
				row[4] = ("*" if not named.is_empty() else "") + String(e["text"]).left(110)
	for line: String in WAITS:
		var all: Array = evs.filter(func(e: Dictionary) -> bool: return not bool(e.get("secret", false)) and String(PeopleEnums.EVENT_KINDS[int(e["kind"])]) in (WAITS[line] as Array))
		var near: Array = all.filter(func(e: Dictionary) -> bool: return Array(e.get("realms", [])).has(realm) or int(e.get("place", 0)) == home)
		var of := func(a: Array) -> Array: return a.map(func(e: Dictionary) -> int: return (int(e["tick"]) - t0) / 1440)
		print("  WAITS %s: anywhere on days %s; his town or realm %s" % [line, of.call(all), of.call(near)])
	var ks := by.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return by[a][0] * 1000 + by[a][1] > by[b][0] * 1000 + by[b][1])
	print("  %d events in %d days; kind: here / his realm / elsewhere, most weight, days (here and his realm), an example (* = a living notable acts)" % [evs.size(), days])
	for k: String in ks:
		var r: Array = by[k]
		var ds: Array = r[3]
		print("  %-22s %4d /%4d /%5d  %.2f  %s | %s" % [k, r[0], r[1], r[2], r[5], str(ds.slice(0, 14)), r[4]])
