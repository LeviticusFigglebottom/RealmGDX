extends SceneTree
const Rig := preload("res://tests/sk/sk_duel_rig.gd")

var opt := {}
var rig: Rig


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


static func _opts(text: String) -> Dictionary:
	var out := {}
	for kv: String in text.strip_edges().split(";", false):
		out[kv.get_slice("=", 0)] = kv.get_slice("=", 1)
	return out


func _list(key: String, all: Array) -> Array:
	return Array((opt[key] as String).split(",")) if opt.has(key) else all


func _run() -> void:
	opt = _opts(OS.get_environment("SK_BALANCE"))
	rig = Rig.new()
	var err: String = await rig.setup(self, float(opt.get("k", "100")))
	if err != "":
		print("FAIL setup ", err)
		quit(1)
		return
	if opt.has("serve"):
		await _serve(String(opt.serve))
	else:
		await _sweep()
	rig.close()
	quit(0)


## Takes one job after another out of a directory (a file holding the options), until there has been none for ten minutes.
func _serve(dir: String) -> void:
	var idle := 0
	while idle < 1500:
		var jobs := Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.ends_with(".job"))
		jobs.sort()
		if jobs.is_empty():
			idle += 1
			OS.delay_msec(1000)
			await process_frame
			continue
		idle = 0
		opt = _opts(FileAccess.get_file_as_string(dir + "/" + String(jobs[0])))
		DirAccess.remove_absolute(dir + "/" + String(jobs[0]))
		await _sweep()


func _sweep() -> void:
	if opt.has("walked"):
		SpellCraft._rules = JSON.parse_string(FileAccess.get_file_as_string(opt.walked))
	else:
		SpellCraft._rules = (JSON.parse_string(FileAccess.get_file_as_string("res://../data/magic/walked.json")) as Dictionary)
	for kv: String in String(opt.get("set", "")).split("|", false):       # set=will.forms.bolt:9|bodies.known_bolt.poise:10
		var d := SpellCraft.rules()
		var parts := kv.get_slice(":", 0).split(".")
		for i in parts.size() - 1:
			d = d[parts[i]]
		d[parts[-1]] = str_to_var(kv.get_slice(":", 1))
	rig.hear = opt.has("hear")
	rig.live_caps = opt.get("practice", "") == "live"
	var out := FileAccess.open(opt.out, FileAccess.WRITE) if opt.has("out") else null
	for h: String in _list("hours", ["0", "1", "3", "6", "10"]):
		for b: String in _list("builds", Rig.FIGHTERS + Rig.CASTERS):
			var life: Dictionary = rig.become(b, float(h))
			_tell(out, {"life": life, "h": float(h), "b": b})
			for f: String in _list("fights", Rig.FIGHT_IDS):
				for s in int(opt.get("seeds", "4")):
					var t0 := Time.get_ticks_msec()
					var r: Dictionary = await rig.fight(f, s + int(opt.get("from", "1")), {"sees": float(opt.get("sees", "0.8")), "feet": float(opt.get("feet", "0.5"))})
					r.merge({"h": float(h), "b": b, "f": f, "s": s, "ms": Time.get_ticks_msec() - t0})
					_tell(out, r)
	_tell(out, {"done": true, "cost_us": rig.cost})


func _tell(out: FileAccess, d: Dictionary) -> void:
	if out == null:
		print(JSON.stringify(d))
	else:
		out.store_line(JSON.stringify(d))
		out.flush()
