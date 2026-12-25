extends SceneTree
## Cloud U (SPEC_LEDGER G066): a war is felt at the stalls. Fast, no walking: two worlds grown alike, in one a war is declared on
## the realm of the first town (SETUP: Chronicle.debug_declare_war, through the journal as its own ruler would); then both live
## on, and the goods of every town of the realm at war are read as the stall reads them.
##   godot --headless --path game --script res://tests/war/test_war_prices.gd
## Planted fault: no war is declared in either world (U_PRICES_FAULT=1) -> DEARER.

const PRESETS: Array[String] = ["old_empire", "free_cities", "shattered_provinces"]
const DAYS: Array[int] = [15, 30, 60]

var _fails := 0
var _checks := 0


func _initialize() -> void:
	print("== prices in a war ==")
	var felt := 0
	var worlds := 0
	for preset: String in PRESETS:
		for sd in [1, 2, 3]:
			var a := _world(preset, sd)
			var b := _world(preset, sd)
			var pair := _pair(a)
			if pair.is_empty():
				continue
			worlds += 1
			if OS.get_environment("U_PRICES_FAULT") == "":
				b.call(&"debug_declare_war", int(pair[1]), int(pair[0]))
			var line := "  %s %d:" % [preset, sd]
			var most := 0.0
			var done := 0
			for d: int in DAYS:
				for ch: Object in [a, b]:
					ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + (d - done) * 1440)
				done = d
				var pa := _prices(a, int(pair[0]))
				var pb := _prices(b, int(pair[0]))
				var top := ""
				var top_r := 0.0
				for g: String in pa:
					var r := float(pb.get(g, 0.0)) / maxf(0.0001, float(pa[g]))
					if r > top_r:
						top_r = r
						top = g
				most = maxf(most, top_r)
				line += "  day %d %s x%.2f" % [d, top, top_r]
			print(line)
			if most >= 1.15:
				felt += 1
	_ok("DEARER", "in most worlds a war makes something in the realm's towns dearer by a sixth or more within two months", worlds >= 6 and felt * 3 >= worlds * 2, "%d of %d" % [felt, worlds])
	print("war_prices: %d/%d checks pass" % [_checks - _fails, _checks])
	quit(1 if _fails > 0 else 0)


func _world(preset: String, sd: int) -> Object:
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.call(&"set_threads", 2)
	ch.call(&"create_with", DataRoot.preset_path(preset), sd, DataRoot.schema_path(), {"politics.model": "living", "economy.model": "living"})
	ch.call(&"run_years", 10)
	return ch


## [a realm at peace, another at peace to attack it].
func _pair(ch: Object) -> Array:
	var free: Array = []
	for r: Dictionary in ch.call(&"get_realms"):
		if bool(r.get("alive", false)) and int(r.get("leader", 0)) != 0 and int(r.get("wars", 0)) == 0:
			free.append(int(r.id))
	return free.slice(0, 2) if free.size() >= 2 else []


## Mean price of each good over the realm's towns.
func _prices(ch: Object, realm: int) -> Dictionary:
	var out := {}
	var n := 0
	for t: Dictionary in ch.call(&"get_settlements"):
		if int(t.get("owner", 0)) != realm:
			continue
		n += 1
		for g: Dictionary in (ch.call(&"prices", int(t.id)) as Dictionary).get("goods", []):
			var k := String(g.get("theme_id", g.get("core_token", "")))
			out[k] = float(out.get(k, 0.0)) + float(g.get("price", 0.0))
	for k: String in out:
		out[k] = float(out[k]) / maxi(1, n)
	return out


func _ok(gate: String, what: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s [%s] %s%s" % ["PASS" if ok else "FAIL", gate, what, "  (%s)" % detail if detail != "" else ""])
