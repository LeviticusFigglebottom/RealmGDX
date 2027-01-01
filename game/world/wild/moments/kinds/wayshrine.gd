extends PlaceMoment
## The wayshrine: carry the light (MOMENTS.md 19). A flame goes in his hands from this lamp to the nearest shrine that is dark, or to a
## lamp on a post by the way where there is none near enough. Running, rain and water put it out. Each that he lights stays lit and is seen from afar
## (`beacon`); with the third there is a chain. What he carries is PlaceMoments.carried: it outlives this moment on the road between two.

const LIGHT := "light"


func ready() -> void:
	var a := lamp_at()
	if ended() != 0:
		var flame := hook("flame")
		lamp("lit", flame["pos"] if not flame.is_empty() else a + Vector3(0.0, 1.7, 0.0), "lamp", 1.6, 8.0)
	if alone() or num("post") == 1:        # the wayside lamp stands when this land has no other shrine near
		var p := post_at()
		thing("post", p, yaw, Vector2(0.4, 0.4), 2.6, func(c: PoiCanvas) -> void:
			c.post("timber", c.cx, c.cz, c.gy + 15, 2)
			bar(c, "timber", Vector3(0.0, 1.85, 0.0), Vector3(0.0, 1.85, 0.32))
			lump(c, "iron", Vector3(0.0, 1.6, 0.3), Vector3(0.12, 0.14, 0.12), 0.0)      # theme-lint: ok (a palette role)
			if num("post") == 1:
				c.fill("lamp", c.vi(-0.06), c.vy(1.52), c.vk(0.25), c.vi(0.06), c.vy(1.62), c.vk(0.35)), true, num("post"))
		if num("post") == 1:
			lamp("post_light", p + Vector3(0.0, 1.6, 0.4), "lamp", 1.4, 7.0)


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
			pm.carried = {"what": LIGHT, "from": id, "to": String(to.get("id", "")), "tale": tale}
			sound("wick_takes", lamp_at())
			say("taken", {"where": word("to_shrine" if not to.is_empty() else "to_lamp", {"dir": pm.pl._dir_word(me(), goal), "dist": str(roundi(flat(me(), goal) / 10.0) * 10)})})
		"set":
			_light(String(_bring()["from"]))
		"lamp":
			put("post", 1)
			pm.carried = {}
			sound("wick_takes", post_at())
			_burns()


## This one takes the light; the one it came from has given it, and both are seen from now on.
func _light(from: String) -> void:
	pm.carried = {}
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


## The flame on the road, wherever he is (PlaceMoments.tick calls it for what is carried).
static func carry(p_pm: PlaceMoments, p_lv: Node, dt: float) -> void:
	var b := p_pm.carried
	var d := PlaceMoments.doc_of("wayshrine")
	var pl := p_pm.pl
	var a := p_lv.get(&"player_actor") as Node3D
	var out := ""
	var legs_mps := maxf(pl._speed, Vector2((a as CharacterBody3D).velocity.x, (a as CharacterBody3D).velocity.z).length()) if a is CharacterBody3D else pl._speed      # (PlaceMoment.legs)
	b["fast"] = float(b.get("fast", 0.0)) + dt if legs_mps > float(d["fast_mps"]) else maxf(float(b.get("fast", 0.0)) - dt, 0.0)
	b["time"] = float(b.get("time", 0.0)) + dt
	if pl._speed > 0.5:
		b["way"] = float(b.get("way", 0.0)) + pl._speed * dt
	if bool(a.get(&"is_swimming")):
		out = "water"
	elif float(b["fast"]) > float(d["fast_s"]):
		out = "ran"
	elif float(b["time"]) > 2.0 and bool(WildScent.wind_of((ValleyPlaces._session(p_lv).get(&"weather_sim") as Object)).get("wet", false)):
		out = "wet"
	var ts: Array = d["tales"]
	var words: Dictionary = (d["words"] as Dictionary).merged((ts[posmod(int(b["tale"]), ts.size())] as Dictionary).get("words", {}), true)
	if out != "":
		p_pm.carried = {}
		p_pm.sound("wick_out_1", a.global_position, 0.0, 1.0, 20.0)
		p_pm.tell(p_lv, String(words[out]))
		return
	if float(b["fast"]) > float(d["fast_s"]) * 0.4 and not b.has("warned"):
		b["warned"] = 1
		p_pm.tell(p_lv, String(words["gutter"]))
	elif float(b["fast"]) <= 0.0:
		b.erase("warned")
	if float(b.get("way", 0.0)) > 22.0 and not b.has("told"):
		b["told"] = 1
		p_pm.tell(p_lv, String(words["follow"]))
	p_pm.hand_light(p_lv, 0.35 if b.has("warned") else 1.0)
