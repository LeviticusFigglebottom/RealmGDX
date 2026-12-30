class_name GraphicsAuto
extends RefCounted
## The first run's graphics: reads the machine (graphics card, its memory, processor threads, screen), picks a preset and
## a resolution scale from data/config/graphics_auto.json, and says so in plain words. GraphicsMeter then measures the
## valley itself and moves the choice a rung at a time. The answer is kept in user://graphics_auto.json with a print of
## the hardware, so another card or screen asks afresh; Settings' "Detect Again" forgets it.
## The choosing (choose, verdict, parse_video_mb) is pure: no display, no files (game/polish/tests/test_graphics_auto.gd).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const DATA_REL := "config/graphics_auto.json"
const STORE := "user://graphics_auto.json"
const TIERS: Array[String] = ["low", "medium", "high", "ultra"]

static var _rules := {}


static func rules() -> Dictionary:
	if _rules.is_empty():
		var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(DataRoot.path(DATA_REL)))
		_rules = v if v is Dictionary else {}
	return _rules


# ------------------------------------------------------------------ the machine

## {gpu, discrete, integrated, video_mb (0 = not known), threads, ram_mb, screen: Vector2i, hz}. Asks Windows' registry
## for the card's memory (Godot does not tell it), some 0.1 s: once a detection, never in play.
static func read_machine() -> Dictionary:
	var t := RenderingServer.get_video_adapter_type()
	var name := RenderingServer.get_video_adapter_name()
	var win := DisplayServer.window_get_current_screen()
	var hz := DisplayServer.screen_get_refresh_rate(win)
	return {"gpu": name, "discrete": t == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU, "integrated": t == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU,
		"software": t == RenderingDevice.DEVICE_TYPE_CPU, "video_mb": _video_mb(name), "threads": OS.get_processor_count(),
		"ram_mb": int(int(OS.get_memory_info().get("physical", 0)) / 1048576), "screen": DisplayServer.screen_get_size(win), "hz": hz if hz > 0.0 else 60.0}


static func _video_mb(gpu: String) -> int:
	if OS.get_name() == "Windows":
		var out: Array = []
		OS.execute("reg", ["query", "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Class\\{4d36e968-e325-11ce-bfc1-08002be10318}", "/s"], out)
		return parse_video_mb(String(out[0]) if not out.is_empty() else "", gpu)
	for k in 4:
		var p := "/sys/class/drm/card%d/device/mem_info_vram_total" % k
		if FileAccess.file_exists(p):
			return int(int(FileAccess.get_file_as_string(p).strip_edges()) / 1048576)
	return 0


## The memory of the display adapter called `gpu` in the text of a `reg query /s` of the display class (0 = not there).
static func parse_video_mb(text: String, gpu: String) -> int:
	var desc := ""
	var mb := 0
	for raw: String in text.split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("HKEY_"):
			if desc == gpu and mb > 0:
				return mb
			desc = ""
			mb = 0
		elif line.begins_with("DriverDesc"):
			desc = line.get_slice("REG_SZ", 1).strip_edges()
		elif line.begins_with("HardwareInformation.qwMemorySize"):
			mb = int(line.get_slice("REG_QWORD", 1).strip_edges().hex_to_int() / 1048576)
	return mb if desc == gpu else 0


## Whether anything is detected in this run: not headless, and not under a tool's --script, whose pictures and times are
## the same on every machine, as they were (GraphicsQuality._chosen_before).
static func in_play() -> bool:
	return DisplayServer.get_name() != "headless" and not OS.get_cmdline_args().has("--script") and not OS.get_cmdline_args().has("-s")


static func fingerprint(m: Dictionary) -> String:
	return "%s|%d|%d|%dx%d" % [m["gpu"], m["video_mb"], m["threads"], (m["screen"] as Vector2i).x, (m["screen"] as Vector2i).y]


# ------------------------------------------------------------------ choosing

static func _lower(a: String, b: String) -> String:
	return a if TIERS.find(a) <= TIERS.find(b) else b


## The rung of the ladder a machine starts on.
static func choose(m: Dictionary, r: Dictionary) -> int:
	var tier := String(r["most"])
	if bool(m["software"]) or bool(m["integrated"]):
		tier = String(r["integrated"])
	elif int(m["video_mb"]) <= 0:
		tier = String(r["discrete_unknown"])
	else:
		for row: Array in r["by_video_mb"]:
			if int(m["video_mb"]) < int(row[0]):
				tier = String(row[1])
				break
	if int(m["threads"]) <= int(r["few_threads"]):
		tier = _lower(tier, String(r["few_threads_most"]))
	if int(m["ram_mb"]) > 0 and int(m["ram_mb"]) < int(r["little_ram_mb"]):
		tier = _lower(tier, String(r["little_ram_most"]))
	var s: Vector2i = m["screen"]
	var mp := float(s.x) * float(s.y) / 1.0e6
	var scale := clampf(sqrt(float(r["megapixels"][tier]) / maxf(mp, 0.1)), 0.5, 1.0)
	var ladder: Array = r["ladder"]
	var best := 0
	for i in ladder.size():               # the highest rung of this tier that is not finer than the screen allows
		if String(ladder[i][0]) == tier and (float(ladder[i][1]) <= scale + 0.03 or String(ladder[best][0]) != tier):
			best = i
	return maxi(best, floor_of(m, r))


## The rung below which this machine is never put, by the choice or by the measurement: a card with the memory for it draws
## the full picture, all its grass, flowers and shadows at full resolution, as it did before anything was detected.
static func floor_of(m: Dictionary, r: Dictionary) -> int:
	if bool(m["software"]) or bool(m["integrated"]) or int(m["video_mb"]) < int(r["full_from_video_mb"]) \
			or int(m["threads"]) <= int(r["few_threads"]) or (int(m["ram_mb"]) > 0 and int(m["ram_mb"]) < int(r["little_ram_mb"])):
		return 0
	return (r["ladder"] as Array).find(r["full"])


## What a measurement says: the rung to try next and whether to stop there. `gpu_ms` and `cpu_ms` are the slowest-tenth
## frames' work, `moved` the rungs moved so far (its sign the direction). It never climbs back after stepping down.
static func verdict(rung: int, gpu_ms: float, cpu_ms: float, moved: int, r: Dictionary, least := 0) -> Dictionary:
	var budget := 1000.0 / float(r["frame_target_hz"])
	var top := (r["ladder"] as Array).size() - 1
	if gpu_ms > budget * float(r["over"]):
		if moved <= 0 and rung <= least and least > 0:
			return {"rung": least, "done": true, "why": "kept"}
		if rung > least and absi(moved) < int(r["max_moves"]) and moved <= 0:
			return {"rung": rung - 1, "done": false, "why": "too_slow"}
		return {"rung": rung - 1 if moved > 0 else rung, "done": true, "why": "stepped_back" if moved > 0 else "lowest"}
	if cpu_ms > budget and cpu_ms > gpu_ms:
		return {"rung": rung, "done": true, "why": "processor"}
	if gpu_ms < budget * float(r["under"]) and moved >= 0 and rung < top and moved < int(r["max_moves"]):
		return {"rung": rung + 1, "done": false, "why": "room"}
	return {"rung": rung, "done": true, "why": "fits"}


# ------------------------------------------------------------------ words

static func machine_words(m: Dictionary) -> String:
	var s: Vector2i = m["screen"]
	var mem := ScreenWords.w("graphics.memory", {"gb": roundi(float(m["video_mb"]) / 1024.0)}) if int(m["video_mb"]) > 0 else ScreenWords.w("graphics.memory_unknown")
	return ScreenWords.w("graphics.machine", {"gpu": m["gpu"], "memory": mem, "threads": m["threads"], "w": s.x, "h": s.y})


static func rung_words(rung: int, r: Dictionary) -> String:
	var row: Array = r["ladder"][rung]
	var res := ScreenWords.w("graphics.full_resolution") if float(row[1]) >= 0.999 else ScreenWords.w("graphics.part_resolution", {"percent": roundi(float(row[1]) * 100.0)})
	return ScreenWords.w("graphics.rung", {"quality": String(row[0]).capitalize(), "resolution": res})


static func result_words(res: Dictionary, r: Dictionary) -> String:
	if res.is_empty():
		return ScreenWords.w("graphics.not_detected")
	var out := ScreenWords.w("graphics.chosen", {"machine": res["machine"], "choice": rung_words(int(res["rung"]), r)})
	if not res.has("gpu_ms"):
		return out + " " + ScreenWords.w("graphics.not_measured")
	out += " " + ScreenWords.w("graphics.measured", {"ms": "%.1f" % res["gpu_ms"], "budget": "%.1f" % (1000.0 / float(r["frame_target_hz"])), "hz": int(r["frame_target_hz"])})
	match String(res.get("why", "")):
		"processor": out += " " + ScreenWords.w("graphics.processor", {"ms": "%.1f" % float(res.get("cpu_ms", 0.0))})
		"lowest": out += " " + ScreenWords.w("graphics.lowest")
		"kept": out += " " + ScreenWords.w("graphics.kept")
	return out


# ------------------------------------------------------------------ kept answer

static func load_result() -> Dictionary:
	if not FileAccess.file_exists(STORE):
		return {}
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORE))
	var d: Dictionary = v if v is Dictionary else {}
	var top := (rules().get("ladder", []) as Array).size()
	return d if d.has("rung") and int(d["rung"]) >= 0 and int(d["rung"]) < top and d.has("print") else {}


static func store_result(res: Dictionary) -> void:
	var f := FileAccess.open(STORE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(res, "\t"))


static func forget() -> void:
	if FileAccess.file_exists(STORE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STORE))


## The rung in force: the kept answer when it is of this machine, else a fresh choice (kept, not yet measured).
static func detect() -> Dictionary:
	var kept := load_result()
	var s := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	if not kept.is_empty() and String(kept["print"]).begins_with(RenderingServer.get_video_adapter_name() + "|") and String(kept["print"]).ends_with("|%dx%d" % [s.x, s.y]):
		return kept
	var m := read_machine()
	var res := {"rung": choose(m, rules()), "print": fingerprint(m), "machine": machine_words(m), "least": floor_of(m, rules())}
	store_result(res)
	return res
