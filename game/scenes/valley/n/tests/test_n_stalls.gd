extends SceneTree
## Lane N: no stall stands laid out and lit without its keeper (the lead's ride on 0e1889845: at nightfall hamlet_2 had lit stalls, open
## goods and nobody on the square). The near country of five seeds and the wide one of the first (its towns have thirty stalls), all their places,
## every hour of a day, a viewer on the square.
##   ST1 KEPT     at every hour, in every place, whoever's stall is laid out stands drawn behind its counter
##   ST2 OPEN     and by day they are: at eleven at least two thirds of the stalls that have a keeper; from nine at night to six none
##   ST3 SAID     a shut stall says who keeps it and when, and opens no card; a kept one has nothing to say but its card
##   ST4 BUILT    a site as the pager builds it has its stalls as nodes of their own, covered until told, no lamp of theirs in its mesh
##   ST5 NIGHTFALL  walked, not set: from four in the afternoon to eight in the evening minute by minute, the same rule
## Planted: "lit" (every stall laid out at every hour, as it was before): ST1 red.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_stalls.gd [-- seeds=1,2,3,4,5 wide=1 preset=old_empire]

const Cost := preload("res://world/region/tools/wide_cost.gd")
const REACH_M := 1.6

var passed := 0
var failed := 0
var sc: SettlementCrowd = null
var clock: ValleyClock = null


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null

	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0


class Director extends RefCounted:
	var settlements: SettlementCrowd = null


class Host extends Node:
	var ai_director: Object = null


func _ok(c: bool, what: String, detail := "") -> void:
	passed += int(c)
	failed += int(not c)
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	_run.call_deferred()


func _boards(rec: Dictionary, under: Node3D) -> Array:
	var out: Array = []
	for i in (rec["centre_pieces"] as Array).size():
		var p: Dictionary = rec["centre_pieces"][i]
		if String(p["type"]) == SettlementStall.TYPE:
			var xf := RegionSites.part_xf({"pos": p["pos"], "rot": p["rot"], "y": rec["ground_y"]})
			out.append([i, SettlementStall.stand(under, xf, i, Callable(), false, null, null, null, null)])
	return out


func _sweep(at: Vector3, dt := 0.0) -> void:
	for _k in ceili(float(sc._all.size() + 1) / SettlementCrowd.SCAN_PER_FRAME) + 1:
		sc.tick(dt, [at])


## The stalls laid out with nobody drawn behind them.
func _alone(boards: Array) -> int:
	var n := 0
	for b: Array in boards:
		var s: SettlementStall = b[1]
		if s.laid:
			var here := Vector2(s.global_position.x, s.global_position.z)
			n += int(not sc.drawn_agents().any(func(a: SettlementCrowd.Agent) -> bool: return a.stall == int(b[0]) and a.pos2.distance_to(here) < REACH_M))
	return n


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var seeds := Array(String(args.get("seeds", "1,2,3,4,5")).split(",", false)).map(func(x: String) -> int: return int(x))
	var wrong := PackedStringArray()
	var dull := PackedStringArray()
	var late := PackedStringArray()
	var fall := PackedStringArray()
	var lit := 0
	var places := 0
	var built := false
	var said := true
	var said_rows := 0
	var wide := Array(String(args.get("wide", "1")).split(",", false)).map(func(x: String) -> int: return int(x))
	for lay: Array in seeds.map(func(x: int) -> Array: return [x, 0]) + wide.map(func(x: int) -> Array: return [x, 1]):
		var sv: int = lay[0]
		var got: Dictionary = Cost.lay(String(args.get("preset", "old_empire")), sv, lay[1])
		var dz: RegionDesign = got["design"]
		var w := FakeWorld.new()
		var rg := FakeRegion.new()
		rg.design = dz
		w.region = rg
		root.add_child(w)
		clock = ValleyClock.new()
		sc = SettlementCrowd.new()
		root.add_child(sc)
		sc.setup(w, clock, dz, {"visuals": false, "world_seed": sv})
		var host := Host.new()
		root.add_child(host)
		var dir := Director.new()
		dir.settlements = sc
		host.ai_director = dir
		var svc := SettlementServices.new()
		svc.host = host
		host.add_child(svc)
		for tw: SettlementCrowd.Town in sc.towns:
			var boards := _boards(tw.rec, w)
			var at := Vector3((tw.rec["pos"] as Vector2).x, 0.0, (tw.rec["pos"] as Vector2).y)
			places += 1
			var by_h := PackedStringArray()
			for h in 24:
				clock.set_minute(h * 60.0 + 40.0)
				_sweep(at)
				_sweep(at)
				var open := boards.filter(func(b: Array) -> bool: return (b[1] as SettlementStall).laid).size()
				by_h.append(str(open))
				var who := "%s seed %d %s at %d" % ["wide" if lay[1] == 1 else "near", sv, tw.rec["hamlet_id"], h]
				if _alone(boards) > 0:
					wrong.append("%s: %d" % [who, _alone(boards)])
				if h == 11 and open * 3 < mini(tw.keeps.size(), SettlementCrowd.KEEPERS_CAP) * 2:
					dull.append("%s: %d of %d" % [who, open, tw.keeps.size()])
				if (h >= 21 or h < 6) and open > 0:
					late.append("%s: %d" % [who, open])
				if h in [11, 23]:
					for b: Array in boards:
						var line := svc.shut_line({"kind": "stall", "settlement": String(tw.rec["id"]), "stall": {"piece_index": b[0]}})
						var a: Variant = null
						for ri: int in tw.keeps:
							if int(tw.keeps[ri]) == int(b[0]):
								a = tw.agents[ri]
						said_rows += 1
						said = said and (line == "") == (a != null and SettlementCrowd.at_stall(a)) and (a == null or line == "" or line.contains((a as SettlementCrowd.Agent).name))
				# planted: every stall laid out, as they stood before
				for b2: Array in boards:
					(b2[1] as SettlementStall).lay(true)
				lit += int(_alone(boards) > 0)
			print("NOTE seed %d %s %s, a %s of %d houses: %d stalls, %d keepers, open by the hour %s" % [sv, tw.rec["hamlet_id"], tw.rec["name"], tw.rec.get("tier", "?"),
				(tw.rec["buildings"] as Array).size(), boards.size(), tw.keeps.size(), " ".join(by_h)])
			clock.set_minute(16.0 * 60.0)
			_sweep(at)
			for m in range(16 * 60, 20 * 60):
				clock.set_minute(float(m))
				_sweep(at, 0.5)
				if _alone(boards) > 0:
					fall.append("seed %d %s at %d:%02d" % [sv, tw.rec["hamlet_id"], m / 60, m % 60])
		if not built:
			built = true
			_built(dz)
		sc.free()
		host.free()
		w.free()
	_ok(places >= (seeds.size() + wide.size()) * 3 and wrong.is_empty(), "ST1 in %d places at every hour each stall laid out has its keeper drawn behind it" % places, ", ".join(wrong.slice(0, 8)))
	_ok(lit > places * 7, "ST1 planted: with every stall laid out always, it is found", "%d hours of %d" % [lit, places * 24])
	_ok(dull.is_empty() and late.is_empty(), "ST2 at eleven most are open, by night none", "too few: %s; by night: %s" % [", ".join(dull), ", ".join(late.slice(0, 6))])
	_ok(said and said_rows > 0, "ST3 a shut stall says whose it is, a kept one lets him buy (%d asked)" % said_rows)
	_ok(fall.is_empty(), "ST5 and from four to eight, minute by minute", "%d: %s" % [fall.size(), ", ".join(fall.slice(0, 6))])
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _built(dz: RegionDesign) -> void:
	var kit := RegionSites.new()
	kit.drop_meshes = true
	for st: Dictionary in dz.sites:
		var want := (st["parts"] as Array).filter(SettlementStall.is_stall)
		if want.is_empty() or not st.has("dress"):
			continue
		var lean := st.duplicate()
		lean["parts"] = want                                   # its houses are other tests'
		var mat := StandardMaterial3D.new()
		var glow := StandardMaterial3D.new()
		var made := kit.build(lean, true, mat, glow)
		var n: Node3D = made["node"]
		var got := n.get_children().filter(func(c: Node) -> bool: return c is SettlementStall)
		var good := got.size() == want.size()
		var lamps := n.get_children().filter(func(c: Node) -> bool: return c is OmniLight3D).size()
		for s: SettlementStall in got:
			var wares: MeshInstance3D = s.get_node("Wares")
			var cover: MeshInstance3D = s.get_node("Cover")
			good = good and not wares.visible and cover.visible and wares.mesh.get_surface_count() > 0 and cover.mesh.get_surface_count() > 0 and wares.get_child_count() == 1
			s.lay(true)
			good = good and wares.visible and not cover.visible
		_ok(good, "ST4 %s: %d stalls, each covered until its keeper lays it out" % [st["id"], got.size()], "lights the site keeps for itself: %d" % lamps)
		n.free()
		(made["body"] as Node).free()
		return
	_ok(false, "ST4 a site with stalls is in the country")
