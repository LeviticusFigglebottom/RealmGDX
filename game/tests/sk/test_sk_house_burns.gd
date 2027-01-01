extends SceneTree
## Cloud SK, 30 December (ledger A121, V111: "A house cannot be lit: Flame at three, near and far, 12 casts"): a cottage of Belorgard lit
## by the player's Flame, by the cast key, from New Journey with a sword and a staff. Will is filled before each cast.
##   HB0  New Journey; a cottage stands near enough to be awake for fire
##   HB1  Flame at its thatch: it catches within MOST casts (a wall of daub does not: QA aimed at the wall)
##   HB3  somebody of the town sees it and comes with a bucket (whoever is about is brought to within 15 m, after the house was awake: in
##        play they pass by). SK_ALL_BUSY=1: HB4 takes one from his work. SK_ONCE=1 plants the old crew (ValleyFireCrew.planted_once): nobody comes, HB3 is red
##   HB4  who stands in the fire is burnt: a body that is hurt, alight and running, no Assault beside the Arson, nobody dead of it.
##        SK_AFAR=1 plants it off (TownFighters.planted_afar): HB4 is red
##   HB2  it is Arson in the book, and the town comes with water
## Run: godot --headless --path game --script res://tests/sk/test_sk_house_burns.gd

const J := preload("res://tests/sk/sk_magic_journey.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const MOST := 6

var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(600.0).timeout.connect(func() -> void:
		print("FAIL watchdog: past 600 s")
		quit(2))
	_run.call_deferred()


func ok(id: String, good: bool, what: String, detail: Variant = "") -> void:
	fails += int(not good)
	print("%s %s %s  [%s]" % ["PASS" if good else "FAIL", id, what, str(detail).left(700)])


func _physics(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _arson() -> int:
	return (v.session.deeds.get(&"log") as Array).filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) == "Arson").size()


func _run() -> void:
	var j: Dictionary = await J.begin(self, "sk_house_burns")
	v = j.get("v")
	if not bool(j.get("ok", false)):
		ok("HB0", false, "the journey opens", j.get("error"))
		quit(1)
		return
	await _physics(20)
	v.ai_director.set_hour(10.0)
	LJ.dry_sky(v)
	await J.staff(self, v)
	await J.ready(self, v, "Flame")
	var sp := v._valley_spells()
	var houses: Array = sp.plan_sites.filter(func(s: Dictionary) -> bool: return String(s.get("kind", "")) == "structure" and String(s.get("type", "")) == "cottage")
	print("INFO kinds: ", sp.plan_sites.map(func(s: Dictionary) -> String: return String(s.get("type", "?"))))
	var lit := 0
	for h: Dictionary in houses.slice(0, 3):
		var p2: Vector2 = h["pos"]
		var xf := sp.site_xf(h)
		var front := xf * Vector3(0.0, 0.0, 9.0)
		LJ.stand(v, front, xf.origin)
		var site: ValleyMatterSite = null
		for _i in 40:
			await _physics(30)
			for s in sp.sites:
				if s.site_id == String(h["id"]):
					site = s
			if site != null:
				break
		if site == null:
			ok("HB0", false, "the cottage %s wakes" % h["id"], sp.sites.map(func(s: ValleyMatterSite) -> String: return s.site_id))
			continue
		ok("HB0", true, "a cottage is awake", [h["id"], p2, xf.origin])
		var n := _arson()
		var casts := 0
		var burns := 0.0
		for up: float in [4.8, 5.2, 4.4, 5.6, 4.2, 3.6]:
			J.fill(v)
			ValleyLaw.of(v.session).answer_all(0)
			if v._deeds_presenter().is_card_open():
				v._deeds_presenter().close_card()
			LJ.stand(v, front, xf.origin)
			await _physics(4)
			await J.look(self, v, xf * Vector3(0.6, up, 1.2))
			var r := await J.cast(self, v, 5000)
			casts += 1
			await _physics(150)
			burns = site.burning_estimate()
			print("INFO %s up %.1f: %s matter %s why '%s'; the shot ended %s; burning %.0f, fires %s" % [h["id"], up, r.get("ok"), r.get("matter"), r.get("why"),
				xf.affine_inverse() * (v.last_projectile_fired.get("aim_point", Vector3.ZERO) as Vector3), burns, site.watch.fires.size()])
			if burns > 0.0:
				break
		ok("HB1", burns > 0.0 and casts <= MOST, "%s catches" % h["id"], [casts, burns])
		if burns > 0.0:
			lit += 1
			ValleyFireCrew.planted_once = OS.get_environment("SK_ONCE") == "1"
			ValleyFireCrew.planted_walks_on = OS.get_environment("SK_WALKS_ON") == "1"
			var near := 0
			var res := v.ai_director.residents
			for a: ValleyResidents.Agent in res.agents:
				if a.age != "child" and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and not a.hidden_as_duelist and not res.external_hold.has(a.eid):
					a.pos = LJ.ground(v, xf * Vector3(cos(near * 1.3) * 4.0, 0.0, 14.0 + sin(near * 1.3) * 4.0))
					res.back_to_day(a)
					near += 1
			var talk := ValleyTalk.of(v)                  # whom he talks with while it burns is wanted there, and says so
			var asked: ValleyResidents.Agent = null
			for a: ValleyResidents.Agent in res.agents:
				if asked == null and a.age != "child" and not a.hidden_as_duelist and not res.external_hold.has(a.eid) and a.pos.distance_to(xf.origin) < 25.0:
					v.world.teleport_player(v.player_actor, a.pos + Vector3(1.2, 0.1, 0.0))
					await _physics(6)
					talk.talking_key = ""
					talk.parted = ""
					if talk.use_key(a.key):
						asked = a
			var was_open := talk.is_open()
			for _i in 20:
				await _physics(30)
				if not talk.is_open():
					break
			ok("HB3", asked != null and was_open and not talk.is_open() and talk.parted in TalkMenu.doc()["called_away"]["fire"], "whom he talks with says there is a fire, and goes", [asked.key if asked != null else "", was_open, talk.parted])
			talk.close()
			LJ.stand(v, front, xf.origin)
			var came := {}
			for _i in 150:
				await _physics(30)
				for rid: int in site.fire.responders:
					if StringName(str(site.fire.responders[rid].state)) in [&"fetch", &"throw"]:
						came[rid] = true
				if site.fire.throws > 0:
					break
				if _i % 15 == 14:
					var doing := {}
					for rid: int in site.fire.responders:
						var what := "%s, bold %s" % [site.fire.responders[rid].state, site.fire.responders[rid].bold]
						doing[what] = int(doing.get(what, 0)) + 1
					print("INFO no bucket after %.0f s: %d fires %s, burning %.0f, they %s; the house's own clock %.1f s, its fires from each of them: %s m" % [float(_i + 1) * 0.5, site.watch.fires.size(),
						site.watch.fires.values().map(func(f: Dictionary) -> Vector3: return (f.pos as Vector3).snappedf(0.1)), site.burning_estimate(), doing, site.fire._t,
						site.fire.responders.keys().map(func(rid: int) -> float:
							var q := site.actors.position_of(rid)
							return snappedf(site.watch.fires.values().map(func(f: Dictionary) -> float: return q.distance_to(f.pos)).reduce(func(a: float, b: float) -> float: return minf(a, b), 999.0), 0.1))])
			ok("HB3", near > 0 and not came.is_empty() and site.fire.throws > 0, "the town comes with water", ["about", near, "came", came.size(), "buckets", site.fire.throws, "called", site.fire.responders.size()])
			TownFighters.planted_afar = OS.get_environment("SK_AFAR") == "1"
			var tf := v.town_fighters()
			print("INFO of those called, burnt so far: %s; the fires stand at %s" % [site.fire.responders.keys().map(func(rid: int) -> String:
				var x := tf.by_eid(rid)
				return "%s %s bold %s %s%s" % [x.key if x != null else "?", x.age if x != null else "?", site.fire.responders[rid].bold, site.fire.responders[rid].state, " BURNT" if tf.rows.has(rid) else ""]), site.watch.fires.values().map(func(f: Dictionary) -> Vector3: return (f.pos as Vector3).snappedf(0.1))])
			print("INFO in bodies that can be hurt: %s" % [tf.rows.values().map(func(r: Dictionary) -> String: return "%s %s" % [(r["a"] as ValleyResidents.Agent).key, (r["f"] as Dictionary).get("hp")])])
			var victim: ValleyResidents.Agent = null
			for rid: int in site.fire.responders:
				var x := tf.by_eid(rid)
				if OS.get_environment("SK_ALL_BUSY") != "1" and x != null and x.age != "child" and not tf.rows.has(rid) and StringName(str(site.fire.responders[rid].state)) == &"idle":
					victim = x
			for burnt: bool in [false, true]:         # nobody idle: one of those at work is taken from it; all burnt already: one of them, and the row asks the same of him
				for rid: int in (site.fire.responders.keys() if not burnt else tf.rows.keys()) if victim == null else []:
					var x := tf.by_eid(rid)
					if x != null and x.age != "child" and tf.rows.has(rid) == burnt:
						victim = x
			if victim == null:
				ok("HB4", false, "somebody idle is near", site.fire.responders)
			else:
				var hot: Vector3 = (site.watch.fires.values()[0] as Dictionary).pos
				var hurt := false
				var kills := (v.session.deeds.get(&"log") as Array).filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) in ["Kill", "Assault"]).size()
				for _i in 200:
					if tf.rows.has(victim.eid):
						hurt = true
						break
					if site.fire.responders.has(victim.eid):
						site.fire.responders[victim.eid]["state"] = &"idle"
					victim.pos = site.to_world(hot)           # he stands in it
					sp.set_resident_position(victim.eid, victim.pos)
					await _physics(3)
				var f: Dictionary = tf.row_of(victim.key).get("f", {})
				var after := (v.session.deeds.get(&"log") as Array).filter(func(r: Dictionary) -> bool: return String(r.get("kind", "")) in ["Kill", "Assault"]).size()
				ok("HB4", hurt and float(f.get("hp", 99.0)) < float(f.get("max_hp", 0.0)) and after == kills, "who stands in the fire is burnt, and runs or lies there",
					[victim.key, f.get("hp"), f.get("max_hp"), f.get("state"), SpellField.of(v).has_status(TownFighters._id(victim.eid), "burning"), tf.said, after - kills])
			TownFighters.planted_afar = false
			var waited := 0
			while waited < 60 and _arson() == n:
				await _physics(60)
				waited += 1
			await _physics(600)
			print("INFO by the end, in bodies that can be hurt: %s; buckets %d" % [tf.rows.values().map(func(r: Dictionary) -> String: return "%s %s %s" % [(r["a"] as ValleyResidents.Agent).key, (r["f"] as Dictionary).get("hp"), (r["f"] as Dictionary).get("state")]), site.fire.throws])
			var seen_by: Array = site.watch.fires.values().map(func(f: Dictionary) -> Variant: return f.get("seen_by"))
			ok("HB2", _arson() > n, "it is Arson in the book, after %d s" % waited, [_arson() - n, "burning", site.burning_estimate(), "seen by", seen_by, "crew", site.fire.mode, "deeds", sp.deed_log.map(func(d: Dictionary) -> String: return "%s by %s" % [d.get("kind_name"), d.get("agent")])])
			break
	await LJ.finish(self, j)
	print("sk_house_burns: %d failed" % fails)
	quit(1 if fails > 0 else 0)
