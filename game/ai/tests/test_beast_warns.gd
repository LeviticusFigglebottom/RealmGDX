extends SceneTree
## Gates for beasts that warn before they fight (WildBestiary `warn`, data/monsters/wilds.json `warns`), and for a beast of
## the herds that turns on the hunter (BeastHunt.approach). Each has the fault that must make it fail.
##   1 who comes near is warned first, never struck without; 2 who backs off is let go; 3 who comes on is charged once, and the
##   charge stops short of him; 4 who still stays is fought; 5 a blow ends the warnings; 6 a sneaking man is seen later;
##   7 running close by brings the false charge; 8 a kind without `warns` comes as it always did.
## godot --headless --path game --script res://ai/tests/test_beast_warns.gd

var fails := 0
var passed := 0


class FakeWorld extends Node3D:
	var region: Variant = null
	var world_bounds := Rect2(-3000, -3000, 6000, 6000)
	func ground_y_at(_x: float, _z: float) -> float:
		return 2.0
	func is_walkable(_p: Vector3) -> bool:
		return true


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if c:
		passed += 1
	else:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


var _hero: RigActor = null
var _w: FakeWorld = null
var _wild: WildMonsters = null
var _seen: Array = []             # the moods it went through
var _hits := 0                    # blows it began


func _beast(species: String, key: int) -> WildBestiary:
	var b := _wild.raise_at(species, 1, Vector3(500, 2, 500), key)
	b.stand_as(Vector3(500, 2, 500), 0.0, 1.0)
	_seen = []
	_hits = 0
	return b


## Lets `secs` pass with the hero `at` metres off, going away (+) or nearer (-) at `mps`.
func _go(b: WildBestiary, secs: float, at: float, mps := 0.0, gait := "walk") -> float:
	var d := at
	var least := INF
	for i in int(secs * 30.0):
		d += mps / 30.0
		_hero.global_position = Vector3(500, 2, 500 + maxf(d, 0.5))
		b.tick_combat(1.0 / 30.0, [{"slot": 0, "actor": _hero, "untouchable": false, "gait": gait}], false)
		least = minf(least, b.nearest_m(_hero.global_position))
		if _seen.is_empty() or _seen[-1] != b.mood:
			_seen.append(b.mood)
		if float(b.occupants[0].hold_t) > 0.0 and b.mood != "angry":
			_hits += 1
	return least


func _run() -> void:
	_w = FakeWorld.new()
	root.add_child(_w)
	_hero = RigActor.new()
	root.add_child(_hero)
	_wild = WildMonsters.new()
	root.add_child(_wild)
	_wild.setup(_w, {"visuals": false, "seed": 5})
	var warns: Dictionary = (DataRoot.load_json("monsters/wilds.json") as Dictionary).warns
	var k := 100
	for sp: String in warns:
		if not CreatureLibrary.has(DungeonBestiary.creature_of(sp)):
			print("no body yet: ", sp)
			continue
		var r: Dictionary = warns[sp]
		var clips := MonsterLook.clips(sp)
		var lacks := (r.shows as Dictionary).values().filter(func(c: String) -> bool: return not clips.has(c))
		_ok(lacks.is_empty(), "%s has the clips it warns with (lacks %s)" % [sp, lacks])
		k += 10
		var far := float(r.warn_m)
		var b := _beast(sp, k)
		_go(b, 3.0, far * 1.5)
		_ok(b.mood == "" and not bool(b.occupants[0].awake), "%s: at %.0f m it goes about its day" % [sp, far * 1.5])
		_go(b, 2.0, far * 0.8)
		_ok(b.mood == "warn" and not bool(b.occupants[0].awake) and String(b.occupants[0].shows) == String(r.shows.warn), "%s: at %.0f m it warns" % [sp, far * 0.8])
		_go(b, 9.0, far * 0.8, 1.3)
		_ok(b.mood == "" and _hits == 0 and not _seen.has("charge"), "%s: who backs off slowly is let go (%s)" % [sp, _seen])
		_wild.send_away(b)
		b = _beast(sp, k + 1)
		var least := _go(b, 8.0, float(r.near_m) * 0.9)
		_ok(_seen.count("charge") == 1 and _hits == 0 or _seen.has("angry"), "%s: who comes too near is charged (%s)" % [sp, _seen])
		_ok(_seen.find("charge") >= 0 and least > float(r.stops_m) * 0.8, "%s: and it stops short of him, %.1f m" % [sp, least])
		_go(b, 14.0, float(r.near_m) * 0.7)
		_ok(b.mood == "angry" and bool(b.occupants[0].awake), "%s: who still stays is fought (%s)" % [sp, _seen])
		_ok(_seen.count("charge") == 1, "%s: one false charge, no more" % sp)
		_wild.send_away(b)
		b = _beast(sp, k + 2)
		_go(b, 1.6, float(r.near_m) * 1.6)
		_go(b, 2.0, float(r.near_m) * 1.6, 3.0, "run")
		_ok(_seen.has("charge") and not _seen.has("angry"), "%s: who runs is charged, not fought (%s)" % [sp, _seen])
		_wild.send_away(b)
		b = _beast(sp, k + 3)
		_go(b, 1.0, far * 0.8, 0.0, "sneak")
		_ok(b.mood == "", "%s: a sneaking man is not seen from there" % sp)
		_go(b, 1.0, far * 0.8)
		b.hurt_before(5.0, 0)
		_go(b, 0.5, far * 0.8)
		_ok(b.mood == "angry", "%s: struck, it warns no more" % sp)
		_wild.send_away(b)
	# planted: without the rule it is on him at once
	var p := _beast("dire_boar", 900)
	p.warn = {}
	_go(p, 3.0, 6.0)
	_ok(bool(p.occupants[0].awake) and p.mood == "", "planted: without its rule it does not warn, and the gate above would say so")
	_wild.send_away(p)
	# 9 who burrows lies in the ground by day and feels a tread: he may walk by, creep close, or run past and have it up; at night it is about
	for at: Array in [[true, 7.0, "walk", false], [true, 3.5, "sneak", false], [true, 4.0, "walk", true], [true, 8.0, "run", true], [false, 9.0, "walk", true]]:
		var g := _beast("giant_scorpion", 950 + int(at[1] * 2.0))
		g.by_day = bool(at[0])
		_go(g, 1.5, 40.0)
		var lay := String(g.occupants[0].get("doing", "")) == "rest"
		_go(g, 1.5, float(at[1]), 0.0, String(at[2]))
		_ok(lay == bool(at[0]) and bool(g.occupants[0].awake) == bool(at[3]), "the garden: %s, %s at %.1f m, %s" % ["by day" if at[0] else "at night", at[2], at[1], "it gets up" if at[3] else "it lies still"])
		_wild.send_away(g)
	_hero.queue_free()
	_wild.teardown()
	print("BEAST WARNS: %s (%d passed, %d failed)" % ["PASS" if fails == 0 else "FAILED", passed, fails])
	quit(0 if fails == 0 else 1)
