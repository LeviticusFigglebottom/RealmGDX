extends SceneTree
## The named houses of the walked town (homes and trades), towns/homes.json, are walked into: the player's own body is pushed from
## 1.5 m outside `ValleyWorld.home_inside(site).door` to 1.5 m inside it, in a default journey. A push at the wall
## beside the door must stop (the planted fault), and a site without dwellers answers {}.
## godot --headless --path game --script res://tests/townlife/test_homes_enter.gd

const TD := preload("res://tests/townlife/town_drive.gd")
const HomeDwellers := preload("res://world/grammar/home_dwellers.gd")

var fails := 0
var v: LivingValley


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	print(("ok   " if good else "FAIL ") + what)
	fails += 0 if good else 1


## Pushes the body from `a` toward `b` with its own collision, up a sill of at most 0.3 m; how far it got (m).
func _push(a: Vector3, b: Vector3) -> float:
	var p := v.player_actor
	p.global_position = a + Vector3(0, 0.12, 0)
	p.velocity = Vector3.ZERO
	await physics_frame
	var way := Vector3(b.x - a.x, 0, b.z - a.z)
	var want := way.length()
	var dir := way.normalized()
	for i in int(want / 0.05) + 10:
		if Vector3(p.global_position.x - a.x, 0, p.global_position.z - a.z).dot(dir) >= want:
			break
		var c := p.move_and_collide(dir * 0.05)
		if c != null:
			p.move_and_collide(Vector3(0, 0.3, 0))
			p.move_and_collide(c.get_remainder() + dir * 0.05)
		p.move_and_collide(Vector3(0, -0.35, 0))
	return Vector3(p.global_position.x - a.x, 0, p.global_position.z - a.z).dot(dir)


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var drive: RefCounted = TD.new(self, "homes_enter")
	await drive.boot("", 3, {})
	v = drive.v
	var homes: Dictionary = HomeDwellers.all()
	_ok(homes.size() >= 10, "%d named homes" % homes.size())
	for id: String in homes:
		var hi: Dictionary = v.world.home_inside(id)
		if hi.is_empty():
			_ok(false, "%s has an inside" % id)
			continue
		var door: Vector3 = hi["door"]
		var out: Vector3 = hi["out"]
		var from := door + out * 1.5
		from.y = v.world.ground_y_at(from.x, from.z)
		if bool((homes[id] as Dictionary).get("own", false)):
			var kept_out: float = await _push(from, door - out * 1.5)
			var vh := ValleyHomes.of(v.session)
			var held := vh.standing_at_door(v.local_slot, int(vh.house(id)["bid"])) == "held"      # Alden lives there: on the latch, like any home
			_ok((kept_out >= 2.95) if held else (kept_out < 1.5), "%s: %s (%.2f m)" % [id, "its holder lives, the door is on the latch" if held else "for sale, the door is shut", kept_out])
			v.world.teleport_player(v.player_actor, from)
			# His by code: buying it is test_life_house_inside's.
			(vh.deeds_book().properties[int(vh.house(id)["bid"])] as Dictionary)["owner_slot"] = v.local_slot
			for _i in 90:
				await physics_frame
		var got: float = await _push(from, door - out * 1.5)
		_ok(got >= 2.95, "%s: from 1.5 m outside to 1.5 m inside (%.2f m of 3)" % [id, got])
		var on_floor := absf(v.player_actor.global_position.y - door.y) < 0.35
		_ok(on_floor, "%s: stands on the house's floor (%.2f m off the sill)" % [id, v.player_actor.global_position.y - door.y])
		var side := out.cross(Vector3.UP) * (float(hi["w"]) * 0.5 + 0.7)
		var walled: float = minf(await _push(from + side, door + side - out * 1.5), await _push(from - side, door - side - out * 1.5))
		_ok(walled < 2.5, "%s: the wall beside the door stops the same push (%.2f m)" % [id, walled])
		var ground := 0
		for l: Dictionary in hi["looks"]:
			ground += 1 if String(l["floor"]) == "g" else 0
		if (homes[id] as Dictionary).has("trade"):
			var ks: Array = (hi["looks"] as Array).filter(func(l: Dictionary) -> bool: return String(l["kind"]) == "keeper" and l.has("yaw"))
			_ok(ks.size() == 1, "%s: its keeper has a place and a way to face" % id)
			if ks.size() == 1:
				var kp: Vector3 = ks[0]["pos"]
				var p := v.player_actor
				p.global_position = kp + Vector3(0, 0.12, 0)
				await physics_frame
				var held := p.test_move(p.global_transform, Vector3.ZERO)
				_ok(not held and p.test_move(p.global_transform, Vector3(0, -0.3, 0)), "%s: a body stands at the keeper's place, clear and on the floor" % id)
		# A house for the player to own is bare by intent: its bed and chest may be up the stair, he furnishes the floor himself.
		_ok(ground >= (2 if bool((homes[id] as Dictionary).get("own", false)) else 4), "%s: %d things to look at, %d on the ground floor" % [id, (hi["looks"] as Array).size(), ground])
	_ok(v.world.home_inside("market_cross").is_empty() and v.world.home_inside("granary").is_empty(), "a site without dwellers answers {}")
	await drive.finish()
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
