class_name CoastalVoyage
extends RefCounted
## Lane N water: coastal passages as a travel choice offered at a harbour (data/ai/water_craft.json `coast`), sailed
## headless on SailingNavalSim's wind physics. The walked valley has no coast or harbour (docs/cloud/n/reach/water.md),
## so nothing in the world offers these yet; the rules, the data and the tests stand ready for a harbour scene.
##   - The day's wind: from a compass point drawn by weight and a strength in the data's band (RealmRng, TRV_Weather
##     stream, keyed by world seed and day): the same day gives the same wind.
##   - A route is legs (bearing in degrees, 0 north and 90 east; distance in nautical miles), sailed either way.
##   - Each leg is sailed by SailingNavalSim (a ship of the data's class, the helm's sail trim): a leg the wind allows
##     is held on its bearing; a leg into the wind (in irons) is beaten up in tacks 48 degrees off the wind, so it
##     takes longer. Progress is the ship's way along the leg's bearing.
##   - The helm: steady, brisk or press (data). Pressing on is faster, but in a gale (wind at or past gale_kts) the
##     hull takes strain (strain_per_gale_h per hour); strain is paid off at the next port as a repair (copper), never
##     a sinking. Bounded: a leg gives up at MAX_LEG_H hours (becalmed) and the voyage reports it.

const KTS_TO_MPS := 0.514444
const NM_TO_M := 1852.0
const STEP_S := 20.0
const MAX_LEG_H := 48.0
const TACK_OFF_DEG := 48.0
const TACK_EVERY_S := 1800.0
const COMPASS := [0.0, 45.0, 90.0, 135.0, 180.0, 225.0, 270.0, 315.0]


static func coast() -> Dictionary:
	return (AiData.load_doc("water_craft").get("coast", {}) as Dictionary)


static func ports() -> Dictionary:
	return coast().get("ports", {}) as Dictionary


static func helms() -> Dictionary:
	return coast().get("helm", {}) as Dictionary


static func route(route_id: String) -> Dictionary:
	for r_v: Variant in (coast().get("routes", []) as Array):
		if String((r_v as Dictionary).get("id", "")) == route_id:
			return r_v as Dictionary
	return {}


## The day's wind {from_deg, kts}: the same seed and day always give the same wind.
static func wind_of_day(world_seed: int, day: int) -> Dictionary:
	var w: Array = coast().get("wind_from_weights", [1, 1, 1, 1, 1, 1, 1, 1])
	var i := RealmRng.pick_weighted_index(w, world_seed, 0x5EA, RealmRng.STREAM_TRV_WEATHER, day, 0)
	var band: Array = coast().get("wind_kts", [6.0, 26.0])
	var kts := RealmRng.draw_float_range(world_seed, 0x5EA, RealmRng.STREAM_TRV_WEATHER, day, 1, float(band[0]), float(band[1]))
	return {"from_deg": float(COMPASS[clampi(i, 0, 7)]), "kts": snappedf(kts, 0.1)}


## The legs of `rid` sailed from `from_port`: the route's own, or reversed (each bearing turned about) the other way.
static func legs_for(rid: String, from_port: String) -> Array:
	var r := route(rid)
	var legs: Array = (r.get("legs", []) as Array).duplicate(true)
	if String(r.get("to", "")) == from_port:
		legs.reverse()
		for i in legs.size():
			var lg: Array = legs[i]
			legs[i] = [fposmod(float(lg[0]) + 180.0, 360.0), float(lg[1])]
	return legs


## What the harbour at `port_id` offers on `day`: one row per route touching it, with the fare, the wind and each
## helm's sailing time (hours) and strain; the rows a harbour card would show.
static func offers(port_id: String, world_seed: int, day: int) -> Array:
	var out: Array = []
	var wind := wind_of_day(world_seed, day)
	for r_v: Variant in (coast().get("routes", []) as Array):
		var r: Dictionary = r_v
		if String(r.get("from", "")) != port_id and String(r.get("to", "")) != port_id:
			continue
		var dest := String(r["to"]) if String(r["from"]) == port_id else String(r["from"])
		var by_helm := {}
		for h: Variant in helms().keys():
			var v := sail(String(r["id"]), port_id, String(h), world_seed, day)
			by_helm[String(h)] = {"hours": float(v.get("hours", 0.0)), "strain": float(v.get("strain", 0.0)), "arrived": bool(v.get("arrived", false))}
		out.append({"route_id": String(r["id"]), "to": dest, "to_name": String((ports().get(dest, {}) as Dictionary).get("name", dest)),
			"fare_cp": int(r.get("fare_cp", 0)), "wind_from_deg": float(wind["from_deg"]), "wind_kts": float(wind["kts"]), "helm": by_helm})
	return out


## Sails route `rid` from `from_port` with helm `helm` on `day`'s wind: {ok, arrived, hours, legs: [{bearing, nm,
## point_of_sail, tacks, hours, becalmed}], wind, gale, strain, repair_cp, to}. Deterministic.
static func sail(rid: String, from_port: String, helm: String, world_seed: int, day: int, wind_override: Dictionary = {}) -> Dictionary:
	var r := route(rid)
	if r.is_empty():
		return {"ok": false, "error": "unknown_route"}
	if String(r.get("from", "")) != from_port and String(r.get("to", "")) != from_port:
		return {"ok": false, "error": "route_not_from_port"}
	if not helms().has(helm):
		return {"ok": false, "error": "unknown_helm"}
	var hs: Dictionary = helms()[helm]
	var wind := wind_override if not wind_override.is_empty() else wind_of_day(world_seed, day)
	var gale := float(wind["kts"]) >= float(coast().get("gale_kts", 22.0))
	var sim := SailingNavalSim.new(world_seed, float(wind["from_deg"]), float(wind["kts"]))
	sim.register_slot(0)
	var legs_out: Array = []
	var total_s := 0.0
	var arrived := true
	for lg_v: Variant in legs_for(rid, from_port):
		var lg: Array = lg_v
		var leg := _sail_leg(sim, float(lg[0]), float(lg[1]), float(hs.get("trim", 0.85)))
		legs_out.append(leg)
		total_s += float(leg["hours"]) * 3600.0
		if bool(leg["becalmed"]):
			arrived = false
			break
	var hours := snappedf(total_s / 3600.0, 0.01)
	var strain := snappedf(float(hs.get("strain_per_gale_h", 0.0)) * hours, 0.1) if gale else 0.0
	var dest := String(r["to"]) if String(r["from"]) == from_port else String(r["from"])
	return {"ok": true, "arrived": arrived, "hours": hours, "legs": legs_out, "wind": wind.duplicate(), "gale": gale,
		"strain": strain, "repair_cp": roundi(strain), "to": dest if arrived else from_port, "helm": helm}


static func _sail_leg(sim: SailingNavalSim, bearing: float, nm: float, trim: float) -> Dictionary:
	var rel := SailingNavalSim.relative_wind_angle_deg(bearing, sim.wind_from_deg)
	var beat := SailingNavalSim.point_of_sail(rel) == "in_irons"
	var side := 1.0
	var heading := bearing
	if beat:
		# Beat up: the tack nearer the leg's bearing first.
		var a := fposmod(sim.wind_from_deg + TACK_OFF_DEG, 360.0)
		var b := fposmod(sim.wind_from_deg - TACK_OFF_DEG, 360.0)
		side = 1.0 if SailingNavalSim.relative_wind_angle_deg(a, bearing) <= SailingNavalSim.relative_wind_angle_deg(b, bearing) else -1.0
		heading = fposmod(sim.wind_from_deg + side * TACK_OFF_DEG, 360.0)
	var r := sim.launch_ship(0, String(coast().get("ship_class", "cog")), "", Vector2.ZERO, heading)
	if not bool(r.get("ok", false)):
		return {"bearing": bearing, "nm": nm, "point_of_sail": "", "tacks": 0, "hours": 0.0, "becalmed": true}
	var sid := int(r["ship_id"])
	sim.set_helm_controls(sid, 0.0, trim, false)
	var brad := deg_to_rad(bearing)
	var along := Vector2(sin(brad), -cos(brad))
	var want := nm * NM_TO_M
	var t := 0.0
	var since_tack := 0.0
	var tacks := 0
	var pos_name := ""
	var made := 0.0
	while made < want and t < MAX_LEG_H * 3600.0:
		var st := sim.step_ship(sid, STEP_S)
		t += STEP_S
		since_tack += STEP_S
		pos_name = String(st.get("point_of_sail", pos_name))
		made = (st["pos"] as Vector2).dot(along)
		if beat and since_tack >= TACK_EVERY_S:
			side = -side
			var tr := sim.attempt_tack(sid, "starboard" if side > 0.0 else "port")
			if bool(tr.get("ok", false)):
				tacks += 1
			since_tack = 0.0
	return {"bearing": bearing, "nm": nm, "point_of_sail": "beating" if beat else pos_name, "tacks": tacks,
		"hours": snappedf(t / 3600.0, 0.01), "becalmed": made < want}
