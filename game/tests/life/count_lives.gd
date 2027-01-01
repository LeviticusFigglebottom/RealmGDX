extends SceneTree
## Cloud X (docs/cloud/x/OWN_LIFE.md): what is true on the first morning of a life one takes over, counted over the six worlds. A tool,
## NOT a CI test; no valley. One row a life: for the first `towns` towns of the menu's list, the first person of each role.
##   godot --headless --path game --script res://tests/life/count_lives.gd -- --seeds=4 --towns=3

const PF := preload("res://tests/pr/pr_first_seeds.gd")
var ages := {}      # role -> the age of the one a way to begin would take (the first of the list)
const ROLES := ["ruler", "heir", "noble", "official", "priest", "merchant", "artisan", "guard", "beggar"]


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _go() -> void:
	var seeds := 4
	var towns := 3
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="): seeds = int(a.get_slice("=", 1))
		if a.begins_with("--towns="): towns = int(a.get_slice("=", 1))
	var menu := await PF.menu_of(self, "count_lives")
	var pick := M6SpawnPicker.new()
	var sum := {}
	for p: String in (FirstSeeds.doc()["worlds"] as Dictionary).keys():
		for sd in range(1, seeds + 1):
			PF.morning(menu, p, sd)
			var ch: Object = menu.watch_mode.ch
			var who := {}
			for n: Dictionary in ch.call(&"get_notables", 0):
				who[int(n["id"])] = n
			var realm := {}
			for r: Dictionary in ch.call(&"get_realms"):
				realm[int(r["id"])] = r
			var towns_by := {}
			for s: Dictionary in ch.call(&"get_settlements"):
				towns_by[int(s["id"])] = s
			var k := 0
			for t: Dictionary in menu._start_roster():
				k += 1
				if k > towns:
					break
				var sid := int(t["id"])
				var st: Dictionary = towns_by[sid]
				var all := pick.takeover_everyone(ch, sid, 0)
				for role: String in ROLES:
					for c: Dictionary in all:
						if String(c["role"]) == role and String(c.get("station", "")) != "servant":
							_note(sum, role, p, ch, c, who, realm, st)
							break
					_add(sum, role, "towns")
			await process_frame
		print("  .. ", p)
	for role2: String in ROLES:
		print("LIFE %-9s %s" % [role2, JSON.stringify(sum.get(role2, {}))])
	print("AGES ", JSON.stringify(ages))
	quit(0)


func _add(sum: Dictionary, role: String, k: String, n := 1) -> void:
	var d: Dictionary = sum.get_or_add(role, {})
	d[k] = int(d.get(k, 0)) + n


func _note(sum: Dictionary, role: String, p: String, ch: Object, c: Dictionary, who: Dictionary, realm: Dictionary, st: Dictionary) -> void:
	var a := func(k: String, yes: bool) -> void:
		if yes:
			_add(sum, role, k)
	a.call("lives", true)
	a.call("first_of_role_over_60", int(c.get("age", 0)) > 60)
	(ages.get_or_add(role, []) as Array).append(int(c.get("age", 0)))
	var sp := int(c.get("spouse", 0))
	a.call("spouse", who.has(sp))
	a.call("spouse_here", who.has(sp) and int(who[sp]["residence"]) == int(st["id"]))
	a.call("house_kin", c.has("common") and int(c.get("size", 1)) > 1)
	var others := who.values().filter(func(n: Dictionary) -> bool: return int(n["residence"]) == int(st["id"]) and int(n["id"]) != int(c["id"]) and String(n["role"]) != "child" and int(n["age"]) >= 16)
	a.call("a_notable_here", not others.is_empty())
	a.call("an_official_here", others.any(func(n: Dictionary) -> bool: return String(n["role"]) == "official"))
	a.call("a_guard_here", others.any(func(n: Dictionary) -> bool: return String(n["role"]) in ["guard", "soldier"]))
	var r: Dictionary = realm.get(int(st["owner"]), {})
	a.call("realm", not r.is_empty())
	a.call("war", int(r.get("wars", 0)) > 0)
	a.call("siege", bool(st["besieged"]))
	a.call("famine", bool(st["famine"]))
	a.call("bread_under_30_days", float(st["food_days"]) < 30.0)
	a.call("realms_enemy_or_claim", not (r.get("claims", PackedInt64Array()) as PackedInt64Array).is_empty())
	a.call("plague", bool(st["plague"]))
	a.call("burnt", int(st["ruined"]) > 0)
	a.call("unrest", float(st["unrest"]) > 0.35)
	a.call("two_claimants", int(r.get("crisis_claimant", 0)) != 0)
	if who.has(int(c["id"])):
		var pl: Dictionary = ch.call(&"plot_state", int(c["id"]))
		a.call("plot_in_realm", int(pl.get("plot", 0)) != 0)
		a.call("in_plot", bool(pl.get("in_plot", false)))
	var why := TownReasons.rows(ch, int(st["id"]))
	a.call("a_reason_of_60_days", not why.is_empty())
	var mine := false
	for s: Dictionary in ch.call(&"get_active_situations", int(st["id"])):
		_add(sum, role, "sit:" + String(s.get("kind", "?")))
		mine = mine or str(s).contains(str(int(c["id"])))
	a.call("he_is_in_a_situation", mine)
	a.call("nothing_at_all", int(r.get("wars", 0)) == 0 and why.is_empty() and not mine and not bool(st["famine"]))
