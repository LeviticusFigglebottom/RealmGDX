class_name HarbourShips
extends Node3D
## The ship of each harbour town (SettlementHarbour): she lies at the jetty, is warped off astern, swings, sets her sail and goes
## down the great water and the river out of the country; hours later she comes home. Where she is is a pure function of the
## valley's clock (`state`), so a save, another machine or a night slept through find her where she ought to be.

const VOYAGES := [[405, 690], [825, 1110]]        # minutes of the day: off, and the first of her seen again
const WARP_MS := 0.7
const SAIL_MS := 3.1
const SWING_S := 26.0
const STEP_M := 6.0
const DRAWN_M := 900.0

var clock: ValleyClock = null
var region: Node = null
var tracks: Array = []
var _ships: Array = []                 # per track {node, furled, set, body, on}


# ------------------------------------------------------------------ where she goes (pure)

## {id, boat, berth, in_dir, warp, pts, cum, ys, length, leaves}: {} when the harbour has no ship.
static func track_of(design: RegionDesign, rec: Dictionary) -> Dictionary:
	var h: Dictionary = rec.get("harbour", {})
	if (h.get("ship", {}) as Dictionary).is_empty() or not design.plan.has("great_water"):
		return {}
	var s: Dictionary = h["ship"]
	var out: Vector2 = s["out"]
	var berth: Vector2 = s["pos"]
	var gw: Dictionary = design.plan["great_water"]
	var river: PackedVector2Array = design.plan["river"]["points"]
	var warp := berth + out * float(s["warp_m"])
	# Down the middle of the water to its foot, and on by the river when no bridge lies across it; else round the far end and back.
	var leaves := true
	for b: Dictionary in design.plan["bridges"]:
		leaves = leaves and (b["pos"] as Vector2).y < float(gw["z1"])
	var way := PackedVector2Array([warp, warp + out * 14.0])
	for p in river:
		if p.y > warp.y + 40.0 and p.y < float(gw["z1"]) - 60.0 and p.distance_to(way[way.size() - 1]) > 30.0:
			way.append(p)
	if leaves:
		for p2 in river:
			if p2.y >= float(gw["z1"]) - 60.0 and p2.distance_to(way[way.size() - 1]) > 12.0:
				way.append(p2)
	for _k in 3:                                  # corners taken wide
		var sm := PackedVector2Array([way[0]])
		for i in way.size() - 1:
			sm.append(way[i].lerp(way[i + 1], 0.25))
			sm.append(way[i].lerp(way[i + 1], 0.75))
		sm.append(way[way.size() - 1])
		way = sm
	var pts := PackedVector2Array()
	var ys := PackedFloat64Array()
	var L := SettlementPlanner.poly_len(way)
	var n := maxi(int(ceil(L / STEP_M)), 1)
	for i2 in n + 1:
		var q: Vector2 = SettlementPlanner.poly_at(way, L * float(i2) / float(n))[0]
		pts.append(q)
		var y := design.water_at(q.x, q.y)
		ys.append(y if y > RegionDesign.NO_WATER else (ys[ys.size() - 1] if not ys.is_empty() else float(h["water_y"])))
	return {"id": String(rec.get("id", "")), "boat": String(s["boat"]), "berth": berth, "in_dir": -out, "warp": warp, "warp_m": float(s["warp_m"]), "pts": pts, "ys": ys, "length": L,
		"leaves": leaves, "water_y": float(h["water_y"]), "jitter": int(rec.get("settlement_id", 0)) % 23}


## Where she is at `minute` of the day, the clock running `scale` game seconds a second:
## {pos, y, dir, sail (the sail is set), way (she makes way), berth (tied up)}, {} while she is out of the country.
static func state(tr: Dictionary, minute: float, scale: float) -> Dictionary:
	var tied := {"pos": tr["berth"], "y": float(tr["water_y"]), "dir": tr["in_dir"], "sail": false, "way": false, "berth": true}
	var warp_s := float(tr["warp_m"]) / WARP_MS
	var sail_s := float(tr["length"]) / SAIL_MS
	var m := minute - float(tr["jitter"])
	for v: Array in VOYAGES:
		var off := (m - float(v[0])) * 60.0 / scale
		var home := (m - float(v[1])) * 60.0 / scale          # seconds since she turned for home
		var all := warp_s + SWING_S + sail_s
		if off < 0.0 or home >= all:
			continue
		var home_from := (float(v[1]) - float(v[0])) * 60.0 / scale
		if off < all and off < home_from:
			return _out_at(tr, off, warp_s)
		if home >= 0.0:
			# Home again: the way back, bow first, straight in to the berth.
			var s := float(tr["length"]) - home * SAIL_MS
			if s > 0.0:
				var st := _on(tr, s)
				st["dir"] = -(st["dir"] as Vector2)
				st["sail"] = s > 45.0
				return st
			var k := clampf((home - sail_s) * WARP_MS * 1.8 / float(tr["warp_m"]), 0.0, 1.0)
			if k >= 1.0:
				return tied
			return {"pos": (tr["warp"] as Vector2).lerp(tr["berth"], k), "y": float(tr["water_y"]), "dir": tr["in_dir"], "sail": false, "way": true, "berth": false}
		if bool(tr["leaves"]):
			return {}
		var far := _on(tr, float(tr["length"]))       # a landlocked water: she lies to at its far end, fishing
		far["sail"] = false
		far["way"] = false
		return far
	return tied


static func _out_at(tr: Dictionary, off: float, warp_s: float) -> Dictionary:
	var in_dir: Vector2 = tr["in_dir"]
	if off < warp_s:
		return {"pos": (tr["berth"] as Vector2).lerp(tr["warp"], smoothstep(0.0, 1.0, off / warp_s)), "y": float(tr["water_y"]), "dir": in_dir, "sail": false, "way": true, "berth": false}
	if off < warp_s + SWING_S:
		var a := smoothstep(0.0, 1.0, (off - warp_s) / SWING_S) * PI
		return {"pos": tr["warp"], "y": float(tr["water_y"]), "dir": in_dir.rotated(a), "sail": false, "way": true, "berth": false}
	var s := (off - warp_s - SWING_S) * SAIL_MS
	var st := _on(tr, minf(s, float(tr["length"])))
	st["sail"] = s > 25.0
	return st


static func _on(tr: Dictionary, s: float) -> Dictionary:
	var pts: PackedVector2Array = tr["pts"]
	var ys: PackedFloat64Array = tr["ys"]
	var f := clampf(s / float(tr["length"]), 0.0, 1.0) * float(pts.size() - 1)
	var i := mini(int(f), pts.size() - 2)
	var t := f - float(i)
	var a := (pts[i + 1] - pts[maxi(i - 1, 0)]).normalized()
	var b := (pts[mini(i + 2, pts.size() - 1)] - pts[i]).normalized()
	return {"pos": pts[i].lerp(pts[i + 1], t), "y": lerpf(ys[i], ys[i + 1], t), "dir": a.lerp(b, t).normalized(), "sail": true, "way": true, "berth": false}


# ------------------------------------------------------------------ the ship one sees

func setup(p_region: Node, p_clock: ValleyClock) -> void:
	name = "HarbourShips"
	region = p_region
	clock = p_clock
	var design: RegionDesign = region.get(&"design")
	for rec: Dictionary in design.settlement_recs:
		var tr := track_of(design, rec)
		if not tr.is_empty():
			tracks.append(tr)
			_ships.append({})


func tick(viewers: Array) -> void:
	for i in tracks.size():
		var tr: Dictionary = tracks[i]
		var st := state(tr, clock.minute_f(), maxf(clock.time_scale, 0.001))
		var near := false
		if not st.is_empty():
			for v: Variant in viewers:
				var p := v as Vector3
				near = near or Vector2(p.x, p.z).distance_to(st["pos"]) < DRAWN_M
		var s: Dictionary = _ships[i]
		if s.is_empty():
			if not near:
				continue
			s = _build(String(tr["boat"]))
			_ships[i] = s
		var node: AnimatableBody3D = s["node"]
		node.visible = near
		node.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
		if not near:
			continue
		var t := float(Time.get_ticks_msec()) * 0.001 + float(i) * 3.7
		var calm := 0.4 if bool(st["berth"]) else 1.0
		var d: Vector2 = st["dir"]
		var pos: Vector2 = st["pos"]
		var b := Basis(Vector3(d.y, 0.0, -d.x), Vector3.UP, Vector3(d.x, 0.0, d.y))
		b = b * Basis(Vector3.BACK, sin(t * 0.83) * 0.022 * calm) * Basis(Vector3.RIGHT, sin(t * 0.61 + 1.0) * 0.012 * calm)
		node.transform = Transform3D(b, Vector3(pos.x, float(st["y"]) + sin(t * 0.7) * 0.035 * calm, pos.y))
		(s["set"] as Node3D).visible = bool(st["sail"])
		(s["furled"] as Node3D).visible = not bool(st["sail"])


func teardown() -> void:
	tracks.clear()
	_ships.clear()


func _build(boat: String) -> Dictionary:
	var node := AnimatableBody3D.new()
	node.name = "Ship_" + boat
	node.sync_to_physics = false
	node.collision_layer = 1
	node.collision_mask = 0
	var over: Object = region.get(&"overworld")
	var mat: Material = over.call(&"material") if over != null else null
	var out := {"node": node}
	for k: String in ["furled", "set"]:
		var pf := HarbourProps.build(null, "boat_" + boat + ("_sail" if k == "set" else ""), 1)
		var mi := MeshInstance3D.new()
		mi.mesh = pf["mesh"]
		mi.material_override = mat
		node.add_child(mi)
		out[k] = mi
		if k == "furled":
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(pf["col"])
			var cs := CollisionShape3D.new()
			cs.shape = shape
			node.add_child(cs)
	add_child(node)
	return out
