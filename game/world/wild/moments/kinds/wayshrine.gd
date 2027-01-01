extends PlaceMoment
## The wayshrine: carry the light (MOMENTS.md 19). A flame goes in his hands from this lamp to the nearest shrine that is dark, or to a
## lamp on a post by the way where there is none near enough. Running, rain and water put it out. Each that he lights stays lit and is seen from afar
## (`beacon`); with the third there is a chain. What he carries is PlaceMoments.carried: it outlives this moment on the road between two.
## A people's own tale (`peoples`) has its own thing to carry it in, and that has its own way (`way`) of being lost on the road, whatever land the
## road goes into: "walk" the flame in his hands, as above; "keep" dies when he stands; "run" dies when he walks; "pace" bears neither; "brim"
## spills at a sharp corner; "hot" has to cool while he stands; "wind" must not be walked into the wind; "back" comes behind him and must not be
## looked at; "swing" sleeps when he goes straight; "wisp" is lost to a second light that leads him aside. The numbers are the tale's.
## The end is told by the shrine that takes the light: by its own people's tale, with a line of the one it came in (`brought`). A shrine of the same
## people that would tell one of the three takes over the tale that was carried to it, so that it ends where the light goes.

const LIGHT := "light"
const Lies := preload("res://world/wild/moments/kinds/wayshrine_lies.gd")


func ready() -> void:
	var a := lamp_at()
	_beside()
	if ended() != 0:
		var flame := hook("flame")
		lamp("lit", flame["pos"] if not flame.is_empty() else a + Vector3(0.0, 1.7, 0.0), "lamp", 1.6, 8.0)
	if alone() or num("post") == 1:        # the wayside lamp stands when this land has no other shrine near
		var p := post_at()
		if own() != "":
			_own_post(p)
			return
		thing("post", p, yaw, Vector2(0.4, 0.4), 2.6, func(c: PoiCanvas) -> void:
			c.post("timber", c.cx, c.cz, c.gy + 15, 2)
			bar(c, "timber", Vector3(0.0, 1.85, 0.0), Vector3(0.0, 1.85, 0.32))
			lump(c, "iron", Vector3(0.0, 1.6, 0.3), Vector3(0.12, 0.14, 0.12), 0.0)      # theme-lint: ok (a palette role)
			if num("post") == 1:
				c.fill("lamp", c.vi(-0.06), c.vy(1.52), c.vk(0.25), c.vi(0.06), c.vy(1.62), c.vk(0.35)), true, num("post"))
		if num("post") == 1:
			lamp("post_light", p + Vector3(0.0, 1.6, 0.4), "lamp", 1.4, 7.0)


## Whose own tale it tells, "" when it is one of the three.
func own() -> String:
	return PlaceMoments.people_of(told)


## What stands beside the shrine in a people's own tale, and what has become of it.
func stand_at() -> Vector3:
	return at(-half.x - 1.5, half.y - 2.6)


func _beside() -> void:
	var who := own()
	if who == "":
		return
	var done := ended()
	_fine("stand", stand_at(), Vector2(1.6, 1.6), 2.9, func(f: PoiFine) -> void: Lies.beside(f, who, done), hash([who, done]))
	if who == "forgefolk" and done in [1, 3]:
		lamp("stand_light", stand_at() + Vector3(0.0, 0.7, 0.5), "ember", 0.9, 4.0)
	elif who == "fenfolk" and done == 3:
		lamp("stand_light", stand_at() + Vector3(0.0, 1.7, 0.6), "lamp", 0.9, 5.0)


func _own_post(p: Vector3) -> void:
	var who := own()
	var burns := num("post") == 1
	_fine("post", p, Vector2(0.9, 0.9), 3.0, func(f: PoiFine) -> void: Lies.post(f, who, burns), hash([who, burns]))
	if burns:
		lamp("post_light", p + Vector3(0.0, float(Lies.POST_Y[who]), 0.35), "ember" if who == "forgefolk" else "lamp", 1.4, 7.0)


func _fine(name: String, p: Vector3, half_m: Vector2, high: float, draw: Callable, sig: int) -> void:
	carved(name, p, yaw, half_m, high, func(c: PoiCanvas) -> void: _put(c, name, draw), false, sig)


static func _put(c: PoiCanvas, name: String, draw: Callable) -> void:
	PoiFine.put(c, name, Vector3.ZERO, Basis.IDENTITY, {"solid": false, "draw": func(f: PoiFine, _more: Dictionary) -> void: draw.call(f)})      # theme-lint: ok (a form of PoiFine)


func lamp_at() -> Vector3:
	return hook_at("act:offer", 0.0, 1.5)


func _bring() -> Dictionary:
	return pm.carried if String(pm.carried.get("what", "")) == LIGHT else {}


## The nearest other shrine that is still dark: its row, {} when there is none within reach.
func dark_one() -> Dictionary:
	var best := {}
	var least := rule("far_m")
	for r: Dictionary in pm.pl.plan_list:
		if String(r["poi"]) != kind or String(r["id"]) == id or not pm.may_live(r) or int((pm.pl.store(lv).places.get(String(r["id"]), {}) as Dictionary).get(PRE + END, 0)) != 0:
			continue
		var d := flat(r["pos"], spot())
		if d < least:
			least = d
			best = r
	return best


func alone() -> bool:
	return ended() == 0 and dark_one().is_empty()


func post_at() -> Vector3:
	return at(-half.x - 3.0, half.y + rule("lamp_m"))


func spots() -> Array:
	var b := _bring()
	if b.is_empty():
		return [{"key": "take", "at": lamp_at(), "text": word("take")}] if num("post") == 0 and (not dark_one().is_empty() or ended() == 0) else []
	if String(b["to"]) == id and String(b["from"]) != id:
		return [{"key": "set", "at": lamp_at(), "text": word("set")}]
	if String(b["to"]) == "" and String(b["from"]) == id:
		return [{"key": "lamp", "at": post_at(), "text": word("lamp")}]
	return []


func use(key: String) -> void:
	match key:
		"take":
			var to := dark_one()
			var goal: Vector3 = to["pos"] if not to.is_empty() else post_at()
			pm.carried = {"what": LIGHT, "from": id, "to": String(to.get("id", "")), "tale": told, "goal": goal}
			sound("wick_takes", lamp_at())
			var wind_to: Vector2 = wind()["to"]
			say("taken", {"where": word("to_shrine" if not to.is_empty() else "to_lamp", {"dir": pm.pl._dir_word(me(), goal), "dist": str(roundi(flat(me(), goal) / 10.0) * 10)}),
				"wind": pm.pl._dir_word(Vector3(wind_to.x, 0.0, wind_to.y), Vector3.ZERO)})
			var who := own()
			if who != "":
				pm.hold(lv, pm.shape(self, "in_hand", Vector2(0.45, 0.45), 1.0, func(c: PoiCanvas) -> void: _put(c, "in_hand", func(f: PoiFine) -> void: Lies.in_hand(f, who)), false, true))
		"set":
			_light(String(_bring()["from"]))
		"lamp":
			_came = int(_bring()["tale"])
			put("post", 1)
			pm.carried = {}
			sound("wick_takes", post_at())
			_burns()


## This one takes the light; the one it came from has given it, and both are seen from now on.
func _light(from: String) -> void:
	_came = int(_bring()["tale"])
	pm.carried = {}
	if _came >= PlaceMoments.OWN and told < PlaceMoments.OWN and PlaceMoments.people_of(_came) == people():      # its people's tale comes with the light
		state()[PlaceMoments.TALE] = _came
		told = _came
		tale = PlaceMoments.played_as(doc, told)
	sound("wick_takes", lamp_at())
	var pst: Dictionary = pm.pl.store(lv).place(from)
	if int(pst.get(PRE + END, 0)) == 0:
		pst[PRE + END] = PlaceMoments.end_no(doc, "gave")
	_burns()


## It burns: the third of them all (or the last there is) makes the chain.
func _burns() -> void:
	var lit := 1
	var all := 0
	for r: Dictionary in pm.pl.plan_list:
		if String(r["poi"]) == kind and pm.may_live(r):
			all += 1
			if String(r["id"]) != id and int((pm.pl.store(lv).places.get(String(r["id"]), {}) as Dictionary).get(PRE + END, 0)) != 0:
				lit += 1
	end("chain" if lit >= mini(int(rule("chain")), maxi(all, 2)) else "lit")


var _came := -1                           # the tale of the light that has just been set here


## The card of its end begins with how the light was brought, in the words of the tale it came in.
func end(how: String, with := {}) -> void:
	super.end(how, {"brought": brought(_came if _came >= 0 else told)}.merged(with, true))


func brought(by: int) -> String:
	return String((PlaceMoments.tale_of(doc, by).get("words", {}) as Dictionary).get("brought", ""))


# ------------------------------------------------------------------ on the road

## The flame on the road, wherever he is (PlaceMoments.tick calls it for what is carried). `bad`: how near it is to going out, `bad_s` is out.
static func carry(p_pm: PlaceMoments, p_lv: Node, dt: float) -> void:
	var b := p_pm.carried
	var d := PlaceMoments.doc_of("wayshrine")
	var row := PlaceMoments.tale_of(d, int(b["tale"]))
	var words: Dictionary = (d["words"] as Dictionary).merged(row.get("words", {}), true)
	var pl := p_pm.pl
	var a := p_lv.get(&"player_actor") as Node3D
	var out := ""
	_steps(b, a, pl, dt)
	var sky_: Dictionary = p_pm.wind_said if not p_pm.wind_said.is_empty() else WildScent.wind_of(ValleyPlaces._session(p_lv).get(&"weather_sim") as Object)
	var way := String(row.get("way", "walk"))
	if bool(a.get(&"is_swimming")):
		out = "water"
	elif float(b["time"]) > 2.0 and bool(sky_.get("wet", false)) and int(row.get("dry", 0)) == 0:
		out = "wet"
	elif way == "brim":
		var spilt := _brim(b, row, dt)
		if int(b.get("bad", 0.0)) >= int(row["spills"]):
			out = "ran"
		elif spilt:
			p_pm.tell(p_lv, String(words["gutter" if int(b["bad"]) == int(row["spills"]) - 1 else "spill"]))
	elif _worse(way, b, row, d, p_pm, p_lv, sky_, dt) > float(row.get("bad_s", d["fast_s"])):
		out = String(b.get("by", "ran"))
	if out != "":
		p_pm.carried = {}
		p_pm.sound("wick_out_1", a.global_position, 0.0, 1.0, 20.0)
		p_pm.tell(p_lv, String(words[out]))
		return
	var bad := float(b.get("bad", 0.0)) / (float(row["spills"]) if way == "brim" else float(row.get("bad_s", d["fast_s"])))
	if way != "brim":
		if (bad > float(row.get("warn", 0.4)) or way == "back" and bool(b.get("turns", false))) and not b.has("warned"):
			b["warned"] = 1
			p_pm.tell(p_lv, WildPlaces.fill(String(words["gutter"]), {"dir": pl._dir_word(a.global_position, _goal(b, a))}))
		elif bad <= 0.0 and b.has("warned") and not bool(b.get("turns", false)):
			b.erase("warned")
			p_pm.tell(p_lv, String(words.get("eased", "")))
	if float(b.get("way", 0.0)) > float(row.get("follow_m", 22.0)) and not b.has("told"):
		b["told"] = 1
		p_pm.tell(p_lv, String(words["follow"]))
	var calls: Array = row.get("calls_m", [])                # what is said behind his back, to make him turn
	var n := int(b.get("calls", 0))
	if n < calls.size() and float(b.get("way", 0.0)) > float(calls[n]):
		b["calls"] = n + 1
		p_pm.tell(p_lv, String(words["call%d" % (n + 1)]))
	p_pm.hand_light(p_lv, (0.35 if b.has("warned") else 1.0) if row.get("way", "") == "" else (1.0 + 0.5 * bad if way == "hot" else 1.0 - 0.7 * bad))
	if row.has("way"):
		p_pm.held_at(p_lv, way == "back", float(row.get("flame_y", 0.2)))
	if b.has("wisp"):
		p_pm.other_light(p_lv, b["wisp"])


static func _goal(b: Dictionary, a: Node3D) -> Vector3:
	return b.get("goal", a.global_position)


## How he goes: how long and how far with it, how fast his legs are (`mps`), and the way he goes, eased over a sixth of a second (`go`, x and z).
static func _steps(b: Dictionary, a: Node3D, pl: ValleyPlaces, dt: float) -> void:
	b["mps"] = maxf(pl._speed, Vector2((a as CharacterBody3D).velocity.x, (a as CharacterBody3D).velocity.z).length()) if a is CharacterBody3D else pl._speed      # (PlaceMoment.legs)
	b["time"] = float(b.get("time", 0.0)) + dt
	if pl._speed > 0.5:
		b["way"] = float(b.get("way", 0.0)) + pl._speed * dt
	var p := a.global_position
	var was: Vector3 = b.get("at", p)
	b["at"] = p
	var step := Vector2(p.x - was.x, p.z - was.z)
	if step.length() < 3.0:
		b["go"] = (b.get("go", Vector2.ZERO) as Vector2).lerp(step / maxf(dt, 0.0001), minf(dt * 6.0, 1.0))


static func _brim(b: Dictionary, row: Dictionary, dt: float) -> bool:
	var go: Vector2 = b.get("go", Vector2.ZERO)
	b["rest"] = maxf(float(b.get("rest", 0.0)) - dt, 0.0)
	b["fast"] = float(b.get("fast", 0.0)) + dt if float(b["mps"]) > 4.2 else 0.0
	if go.length() < 0.7:
		b.erase("ref")                       # he stands, and may turn
		return false
	var ref: Vector2 = b.get("ref", go.normalized())
	var spilt := float(b["rest"]) <= 0.0 and (absf(ref.angle_to(go)) > deg_to_rad(float(row["corner_deg"])) or float(b["fast"]) > 0.9)
	if spilt:
		b["bad"] = float(b.get("bad", 0.0)) + 1.0
		b["rest"] = 1.3
		b["fast"] = 0.0
		ref = go.normalized()
	b["ref"] = (ref + go.normalized() * dt * 1.8).normalized()
	return spilt


## It gets worse or better by the way this thing is lost, and how bad it is now, in seconds.
static func _worse(way: String, b: Dictionary, row: Dictionary, d: Dictionary, p_pm: PlaceMoments, p_lv: Node, sky_: Dictionary, dt: float) -> float:
	var mps := float(b["mps"])
	var go: Vector2 = b.get("go", Vector2.ZERO)
	var going := go.length() > 0.7
	var fast := float(d["fast_mps"])
	var here: Vector3 = b["at"]
	var g: Vector3 = b.get("goal", here)
	var to := Vector2(g.x - here.x, g.z - here.z)
	var grace := float(b["time"]) < float(row.get("grace_s", 0.0))      # so long he may still read what it wants
	var by := 0.0                            # seconds a second
	match way:
		"walk":
			by = 1.0 if mps > fast else -1.0
		"keep":
			by = 1.0 if mps < 0.6 and not going else -2.0
		"run":
			by = 1.0 if mps < float(row["trot_mps"]) else -2.0
		"pace":
			by = 1.0 if mps < 1.0 or mps > fast else -1.0
			if by > 0.0:
				b["by"] = "stood" if mps < 1.0 else "ran"
		"hot":
			by = (1.7 if mps > fast else 1.0) if going else -3.0
		"wind":
			var w: Vector2 = sky_.get("to", Vector2.ZERO)
			by = 1.0 if going and float(sky_.get("mps", 0.0)) >= 0.3 and absf(go.angle_to(-w)) < deg_to_rad(float(row["wind_deg"])) else -1.5
		"back":
			var f := p_pm.pl.facing(p_lv)
			var off := absf(Vector2(f.x, f.z).angle_to(to)) if to.length() > 6.0 else 0.0
			if off < deg_to_rad(60.0):
				b["armed"] = 1               # (he has found his way first; before that he may look about)
			b["turns"] = b.has("armed") and off > deg_to_rad(75.0)
			by = 1.0 if b.has("armed") and off > deg_to_rad(float(row["back_deg"])) else -3.0
		"swing":
			by = 1.0
			var ref: Vector2 = b.get("ref", go)
			if going and absf(ref.angle_to(go)) > deg_to_rad(float(row["bend_deg"])):
				b["bad"] = maxf(float(b.get("bad", 0.0)) - float(row["bend_s"]), 0.0)
				ref = go
			b["ref"] = ref
		"wisp":
			var side := 1.0 if hash(String(b["from"])) % 2 == 0 else -1.0
			var t := fposmod(float(b["time"]), 26.0)
			var turned := clampf(minf(t, 24.0 - t) * 9.0, 0.0, 80.0)      # it goes before him, drifts aside, and comes back
			var at_ := to.normalized().rotated(deg_to_rad(turned) * side) * 11.0
			b["wisp"] = Vector3(here.x + at_.x, PlaceMoments.ground(p_lv, here + Vector3(at_.x, 0.0, at_.y)) + 1.25 + 0.06 * sin(float(b["time"]) * 2.3), here.z + at_.y)
			by = 1.0 if going and absf(go.angle_to(to)) > deg_to_rad(32.0) and absf(go.angle_to(at_)) < deg_to_rad(32.0) else -1.0
	if grace and by > 0.0:
		by = 0.0
	b["bad"] = maxf(float(b.get("bad", 0.0)) + by * dt, 0.0)
	return float(b["bad"])
