extends SceneTree
## DefeatRules.preview walks the outcome weights in a fixed order before its seeded draw. That order must be the
## outcome names' text order: a bare sort() on StringNames orders them by where they lie in memory, which follows
## which code made each name first (docs/slice/determinism/README.md).
## Run: godot --headless --path game --script res://combat/tests/test_defeat_order.gd   (exit = failed checks)

var fails := 0
var checks := 0
var _held: Array[StringName] = []


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _initialize() -> void:
	# Make every outcome name in reverse text order first, so memory order and text order disagree.
	var res: Dictionary = CombatData.defeat().get("resolution", {})
	var names := {}
	for vk: String in res.get("outcome_weights", {}):
		var t: Variant = res["outcome_weights"][vk]
		if t is Dictionary:
			for k: String in t:
				names[k] = true
	var rev: Array = names.keys()
	rev.sort()
	rev.reverse()
	for n: String in rev:
		_held.append(StringName("%s" % n))
	check(_held.size() >= 4, "outcome names from defeat.json: %s" % [rev])

	var kinds: Array = []
	for vk: String in res.get("outcome_weights", {}):
		if res["outcome_weights"][vk] is Dictionary:
			kinds.append(vk)
	var bad := 0
	var draws := 0
	for vk: String in kinds:
		for s in 400:
			var got := DefeatRules.preview(StringName(vk), {}, [], s)
			var want := _expected(StringName(vk), s)
			draws += 1
			if got.outcome != want:
				bad += 1
				if bad <= 5:
					print("      %s seed %d: got %s, text order gives %s" % [vk, s, got.outcome, want])
	check(bad == 0, "preview picks by the outcomes' text order (%d draws over %d victor kinds, %d differ)" % [draws, kinds.size(), bad])

	var a := DefeatRules.preview(&"bandit", {"greedy": 1.0}, [], 7)
	var b := DefeatRules.preview(&"bandit", {"greedy": 1.0}, [], 7)
	check(a.outcome == b.outcome, "preview repeatable in its seed (%s)" % a.outcome)
	print("DEFEAT ORDER: %d checks, %d failed" % [checks, fails])
	quit(fails)


## The same draw as DefeatRules.preview, walking the weights in text order.
func _expected(vk: StringName, rng_seed: int) -> StringName:
	var w := DefeatRules.weights(vk, {}, [])
	var total := 0.0
	var keys: Array[String] = []
	for k in w:
		total += float(w[k])
		keys.append(String(k))
	keys.sort()
	if total <= 0.0:
		return DefeatRules.FALLBACK
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var r := rng.randf() * total
	for k: String in keys:
		r -= float(w[StringName(k)])
		if r <= 0.0 and float(w[StringName(k)]) > 0.0:
			return StringName(k)
	return DefeatRules.FALLBACK
