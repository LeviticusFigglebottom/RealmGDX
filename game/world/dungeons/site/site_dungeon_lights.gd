class_name SiteDungeonLights
extends RefCounted
## Which light anchors of a built site dungeon level get a real light (pure data; the scene that shows the level makes
## one OmniLight3D per entry). Kept inside the Hollowbone Barrow's own envelope, which the PC lane tuned on the GPU
## (27 torches in the level, at most 11 within 8 m of any room centre): at most MAX_NEAR lights within NEAR_M of any
## room centre and MAX_LEVEL in the level. Kinds are taken by priority (fire that lights a room first, then shafts of
## daylight, lava, candles and glowing fungus), every anchor of a kind in order, a light skipped where its room is full;
## candles and fungus thinned first, since a cluster of them reads as one light.

const NEAR_M := 8.0
const MAX_NEAR := 12
const MAX_LEVEL := 96
## The rooms are twice as wide as when the lamps were first tuned: a flame reaches further (range) and is stronger.
const REACH := 1.45
const POWER := 1.35
const FILL_HALF := 34.0              # the half-size of room a mood's fill was tuned in; a larger one gets more
const S := 1.0 / 16.0
## kind: [colour, energy, range m, take every nth anchor]
const SPEC := {
	"braziers": [Color(1.0, 0.52, 0.22), 3.2, 8.0, 1],
	"torches": [Color(1.0, 0.60, 0.28), 2.4, 6.0, 1],
	"lamps": [Color(1.0, 0.78, 0.48), 1.8, 6.0, 1],
	"sky": [Color(0.62, 0.72, 0.9), 1.6, 9.0, 1],
	"lava": [Color(1.0, 0.32, 0.08), 2.0, 7.0, 6],
	"candles": [Color(1.0, 0.72, 0.42), 0.8, 3.0, 3],
	"fungus": [Color(0.35, 0.85, 0.75), 0.7, 3.5, 2],
	"fill": [Color.WHITE, 0.45, 8.0, 1],      # the room's own soft light, so no room is black
	"way": [Color.WHITE, 0.35, 6.0, 1],       # the same in a passage
	"bowls": [Color.WHITE, 3.4, 9.0, 1],
	"hearth": [Color.WHITE, 2.6, 7.0, 1],
	"wisps": [Color.WHITE, 2.0, 8.0, 1],
	"wglow": [Color.WHITE, 1.8, 8.0, 1],
	"crystal": [Color.WHITE, 1.6, 6.0, 1],
	"moon": [Color.WHITE, 2.4, 8.0, 1],
	"vents": [Color.WHITE, 1.8, 5.0, 1],
	"crater": [Color.LIGHT_STEEL_BLUE, 11.0, 30.0, 1],      # the open roof of a roost: daylight over the whole floor
}
const ORDER := ["fill", "way", "bowls", "crater", "braziers", "hearth", "wisps", "sky", "moon", "torches", "lamps", "lava", "wglow", "crystal", "vents", "candles", "fungus"]


## `b`: SiteDungeonBuilder.build_level(...). Returns [{pos (voxels, like the anchors), color, energy, range, kind}].
static func plan(b: Dictionary) -> Array:
	var an: Dictionary = (b.get("anchors", {}) as Dictionary).duplicate()
	var mood: Dictionary = SiteDungeonPlanner.mood(String(b.get("kind", "")))
	var common := SiteDungeonPlanner.mood_lights()      # the colours of the kinds of light a mood does not name itself
	var fills: Array = []
	var own_fill: Array = []                 # {} or {fill = [colour, energy]}: a room laid out by hand may have a soft light of its own
	var wide: Array = []
	for rm: Dictionary in (b.get("rooms", {}) as Dictionary).values():
		var hi_y := float((rm.hi as Vector3i).y)
		var fl_y := float((rm.centre as Vector3i).y)
		own_fill.append(rm.get("light", {}))
		wide.append(clampf(0.5 * minf(float((rm.hi as Vector3i).x - (rm.lo as Vector3i).x), float((rm.hi as Vector3i).z - (rm.lo as Vector3i).z)) / FILL_HALF, 1.0, 3.2))
		fills.append(Vector3((rm.centre as Vector3i).x, minf(fl_y + 34.0, hi_y - 4.0), (rm.centre as Vector3i).z))
	an["fill"] = fills
	var glows: Array = []                    # light.glow [[x, y over the floor, z, colour, energy, range m], ...] of a room laid out by hand: the goal is lit, not the room
	var o0: Vector3i = b.get("origin", Vector3i.ZERO)
	for rm0: Dictionary in (b.get("rooms", {}) as Dictionary).values():
		var L0: Dictionary = rm0.get("light", {})
		for g0: Array in L0.get("glow", []):
			glows.append({pos = Vector3(float(g0[0]) + o0.x, float((rm0.centre as Vector3i).y) + float(g0[1]), float(g0[2]) + o0.z), color = Color.html(String(g0[3])),
				energy = float(g0[4]), range = float(g0[5]), kind = "glow"})
		if L0.has("link"):                   # over the stair that leaves this room
			for lp: Vector3i in (b.get("link_points", {}) as Dictionary).values():
				if lp.x >= (rm0.lo as Vector3i).x and lp.x <= (rm0.hi as Vector3i).x and lp.z >= (rm0.lo as Vector3i).z and lp.z <= (rm0.hi as Vector3i).z \
						and absi(lp.y - (rm0.centre as Vector3i).y) < 12:
					glows.append({pos = Vector3(lp) + Vector3(0.5, 22.0, 0.5), color = Color.html(String(L0.link[0])), energy = float(L0.link[1]), range = float(L0.link[2]), kind = "glow"})
	var centres: Array[Vector3] = []
	var rids: Array = (b.get("rooms", {}) as Dictionary).keys()
	rids.sort()
	for rid: Variant in rids:
		centres.append(Vector3((b.rooms[rid] as Dictionary).centre as Vector3i))
	var load := PackedInt32Array()
	load.resize(centres.size())
	var out: Array = glows
	for k: String in ORDER:
		var arr: Array = an.get(k, [])
		var sp: Array = (SPEC[k] as Array).duplicate()
		var own: Array = (mood.get("fill", []) if k in ["fill", "way"] else (mood.get("lights", {}) as Dictionary).get(k, common.get(k, []))) as Array
		if own.size() == 3:
			sp[0] = Color.html(String(own[0]))
			sp[1] = float(own[1])
			sp[2] = float(own[2])
		if k == "way":
			sp[1] = float(sp[1]) * 1.1
		elif k != "fill":
			sp[1] = float(sp[1]) * POWER
			sp[2] = float(sp[2]) * REACH
		for i in range(0, arr.size(), int(sp[3])):
			if out.size() >= MAX_LEVEL:
				return out
			var v: Variant = arr[i]
			if not (v is Vector3 or v is Vector3i):
				continue
			var pos := Vector3(v)
			var hits: Array[int] = []
			var full := false
			for ci in centres.size():
				if (pos - centres[ci]).length() * S <= NEAR_M:
					if load[ci] >= MAX_NEAR:
						full = true
						break
					hits.append(ci)
			if full:
				continue
			for ci in hits:
				load[ci] += 1
			var g := float(wide[i]) if k == "fill" else 1.0
			var col: Color = sp[0]
			if k == "fill" and (own_fill[i] as Dictionary).has("fill"):
				col = Color.html(String(own_fill[i].fill[0]))
			var own_k := float(own_fill[i].fill[1]) if k == "fill" and (own_fill[i] as Dictionary).has("fill") else 1.0
			out.append({pos = pos, color = col, energy = own_k * float(sp[1]) * sqrt(g) * (1.35 if g > 1.0 else 1.0) * (1.3 if g > 2.6 else 1.0), range = float(sp[2]) * g, kind = k})
	return out


## The most lights within NEAR_M of one room centre, and that room: {most, room}.
static func densest(b: Dictionary, lights: Array) -> Dictionary:
	var best := 0
	var at := ""
	var rids: Array = (b.get("rooms", {}) as Dictionary).keys()
	rids.sort()
	for rid: String in rids:
		var c := Vector3((b.rooms[rid] as Dictionary).centre as Vector3i)
		var n := 0
		for l: Dictionary in lights:
			if ((l.pos as Vector3) - c).length() * S <= NEAR_M:
				n += 1
		if n > best:
			best = n
			at = rid
	return {most = best, room = at}
