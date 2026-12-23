extends SceneTree
const Rig := preload("res://tests/sk/sk_duel_rig.gd")

var opt := {}
var known_was := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for kv: String in OS.get_environment("SK_BALANCE").split(";", false):
		opt[kv.get_slice("=", 0)] = kv.get_slice("=", 1)
	_run.call_deferred()


func _list(key: String, all: Array) -> Array:
	return Array((opt[key] as String).split(",")) if opt.has(key) else all


func _run() -> void:
	if opt.has("walked"):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(opt.walked))
		SpellCraft._rules = d
	if opt.has("spells"):
		for row: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string(opt.spells)) as Dictionary).spells:
			known_was[String(row.id)] = row
	var rig = Rig.new()
	var t0 := Time.get_ticks_msec()
	var err: String = await rig.setup(self, float(opt.get("k", "100")))
	print("setup %d ms %s" % [Time.get_ticks_msec() - t0, err])
	if err != "":
		quit(1)
		return
	for id: String in known_was:
		rig.lv._valley_spells().data.spells[id] = known_was[id]
	var out := FileAccess.open(opt.out, FileAccess.WRITE) if opt.has("out") else null
	for h: String in _list("hours", ["0", "1", "3", "6", "10"]):
		for b: String in _list("builds", Rig.FIGHTERS + Rig.CASTERS):
			var life: Dictionary = rig.become(b, float(h))
			print("LIFE ", h, " ", b, " ", life)
			if out != null:
				out.store_line(JSON.stringify({"life": life, "h": float(h), "b": b}))
			for f: String in _list("fights", Rig.FIGHT_IDS):
				for s in int(opt.get("seeds", "4")):
					t0 = Time.get_ticks_msec()
					var r: Dictionary = await rig.fight(f, s + int(opt.get("from", "1")), {"sees": float(opt.get("sees", "0.8")), "feet": float(opt.get("feet", "0.5"))})
					r["ms"] = Time.get_ticks_msec() - t0
					if out != null:
						r.merge({"h": float(h), "b": b, "f": f, "s": s})
						out.store_line(JSON.stringify(r))
						out.flush()
					else:
						print("  ", f, " ", s, " ", r)
	print("COST a tick, us: ", rig.cost.slice(0, 4).map(func(c: int) -> int: return c / maxi(1, rig.cost[4])), " over ", rig.cost[4])
	rig.close()
	quit(0)
