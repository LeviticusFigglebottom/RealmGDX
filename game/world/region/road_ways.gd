class_name RoadWays
extends RefCounted
## Cloud W: how far it is between the open country's towns by its own roads, in metres of the ground a rider crosses. Pure.
##
## The road post and the map took their kilometres from the Chronicle's map of the whole world, twenty times wider than the ground:
## a town 3.8 km off by road was ten hours in the saddle and "1.0 h" by the post (FC, 25 December). What is asked here is the ground, and
## ValleySession.plan_settlement_travel makes the hours of it by the day's own length (data/travel/road_travel_live.json "way").

const RegionPlan := preload("res://world/region/region_plan.gd")

## The planted fault (tests): true knows no road, so that the hours come from the Chronicle's map again.
static var planted_blind := false


## The hours of the day a trip of `metres` takes, to the half hour: at the pace of the road post (data/travel/road_travel_live.json `way`: a
## walk on foot; mounted, a trot with rests), on the clock of a day of `day_min` real minutes, the same that runs under one who goes
## himself. He may canter or run, so he is there sooner. `gait`: 1 = the post's own pace.
static func hours(metres: float, mounted: bool, gait: float, day_min: float) -> float:
	var c := ValleyRoadTravel.cfg("way")
	var mps := float(c.get("ride_mps", 4.2) if mounted else c.get("walk_mps", 2.8)) * maxf(gait, 0.1)
	return maxf(0.5, snappedf(metres / mps / 60.0 * 24.0 / maxf(day_min, 1.0), 0.5))


## {settlement id: {settlement id: metres}} of the plan's hamlets, each by the shortest way along its roads. Two that no road joins
## are as far as the straight line, `off_road` times over (a path across country winds).
static func between(plan: Dictionary, off_road := 1.4) -> Dictionary:
	var at := {}                                    # node -> [[node, metres], ...]
	for r: Dictionary in plan.get("roads", []):
		var a := String(r.get("from", ""))
		var b := String(r.get("to", ""))
		if a == "" or b == "" or a == b:
			continue                                 # a lane that ends in a field joins nothing
		var m := float(r.get("length_m", 0.0))
		for e: Array in [[a, b, m], [b, a, m]]:
			if not at.has(e[0]):
				at[e[0]] = []
			(at[e[0]] as Array).append([e[1], e[2]])
	var towns: Array[Dictionary] = []
	for h: Dictionary in plan.get("hamlets", []):
		if int(h.get("settlement_id", 0)) != 0 and not h.has("of"):
			towns.append(h)
	var out := {}
	for h: Dictionary in towns:
		var far := _from(String(h["id"]), at)
		var row := {}
		for t: Dictionary in towns:
			if t == h:
				continue
			var line := (h["pos"] as Vector2).distance_to(t["pos"])
			row[int(t["settlement_id"])] = maxf(line, float(far.get(String(t["id"]), line * off_road)))
		out[int(h["settlement_id"])] = row
	return out


## Metres from node `from` to every node a road leads to.
static func _from(from: String, at: Dictionary) -> Dictionary:
	var far := {from: 0.0}
	var open := {from: true}
	while not open.is_empty():
		var best := ""
		for n: String in open:                       # a hundred nodes at most: the plain search is enough
			if best == "" or float(far[n]) < float(far[best]) or (far[n] == far[best] and n < best):
				best = n
		open.erase(best)
		for e: Array in at.get(best, []):
			var m := float(far[best]) + float(e[1])
			if m < float(far.get(e[0], INF)):
				far[e[0]] = m
				open[e[0]] = true
	return far
