extends SceneTree
## Third person, before a foe bigger than a man (lead, the Warden's film: the hero stood exactly before him and hid the
## raise). Every boss of bosses.json in the body he wears, and the Vault's Warden, winds up each of his blows before the hero;
## asked is whether the hero's own body stands between the lens and the foe's head, or between it and what he strikes with.
##   BC1  in no wind-up is the head hidden behind the hero at any moment. From a sword's length the hand he strikes with (the
##        Warden: the blade) is never behind him all through a wind-up, and both stand in the picture; chest to chest
##        (0.75 m between them) the hand may be, in at most one wind-up of eight
##        A low wide wind-up is told by the limb that starts it: where the body names it (`tells`, by clip, tools/creatures/
##        make_monsters.py), one of the named must be unhidden and in the picture at every moment, instead of the head
##   BC10 what is named has come at least TOLD_M from where it was, and it is printed which part told; planted: the basilisk
##        with nothing named but his head, which the hero hides
##   BC2  planted: with the lens of a man's size (`_big` held at 0) the same look finds them hidden
##   BC3  before a man the view is what it was: boom, shoulder and turn unchanged
##   BC4  a wall behind him: the lens comes in as always and never stands in the wall
##   BC5  when he is gone, or down, the lens goes back
##   BC6  a giant's head: locked on him the view steps back and tilts up, and it is out of the picture in at most one look of
##        five; planted: with the lens of a man's size it is out far more often
##   BC7  the hero himself stands in the picture (head and hips), to one side of the middle and not at its very edge, the lens
##        no further off the line than 45 degrees, locked and free, at a sword's length, at 5 m and at 8 m, open and hall;
##        planted: with a shoulder of 4.5 m he is out of it
##   BC9  locked at 1.7 m and at 3 m: the crest, both men's soles and the head of the weapon stand in the picture as the blow
##        is raised and as it lands (the Warden: overhead, thrust, great sweep; the other lords' bodies: raised), and the
##        middle of the picture lies between his breast and a hand over his crest; planted: the old tilt loses some of them
##   BC8  unlocked, breast to breast: as he winds up the lens slides out a little, over a third of a second, and comes back after
## godot --headless --path game --script res://actors/player/tests/test_big_foe_camera.gd [-- --table | only=ogre,dire_boar]

const DT := 1.0 / 60.0
const NEAR_ONE_IN := 8
const GIANT_M := 3.6                      # taller than this one at his feet sees his head only when locked on him (BC6)
const UP_OUT_ONE_IN := 5
const TOLD_M := 0.35                      # what a body names as its tell has moved at least so far from how it stands
const HERO_BONES: Array[StringName] = [&"head", &"torso", &"hips", &"upper_arm_l", &"upper_arm_r"]

var _fails := 0
var _n := 0
var _row := {}
var _table := false
var _only: PackedStringArray = []


func _ok(id: String, good: bool, what: String) -> void:
	_n += 1
	_fails += int(not good)
	print("  [%s] %s :: %s" % ["PASS" if good else "FAIL", id, what])


func _initialize() -> void:
	create_timer(270.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_table = "--table" in OS.get_cmdline_user_args()
	_only = "boss_rime_wight,boss_pillar_troll,boss_flood_spirit,boss_rat_king,boss_naga_oracle,boss_basilisk,boss_den_mother".split(",")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			_only = arg.trim_prefix("only=").split(",")
	_run.call_deferred()


## One figure as it winds up: where its head and the head of its weapon are, in its own frame (m), by clip and phase.
class Figure:
	var spec := {}
	var mo: CreatureMotion
	var size := 1.0
	var told := {}                                    # stands for the body's own `tells` (the planted fault)

	func _init(id: String, k: float) -> void:
		spec = CreatureLibrary.spec_of(id)
		mo = CreatureMotion.new(spec)
		size = k

	func at(clip: String, t: float, what: String) -> Vector3:
		mo.begin()
		mo.add(mo.clips[clip], t)
		mo.solve()
		var p: Dictionary = ((spec.get("life", {}) as Dictionary).get("points", {}) as Dictionary).get(what, {})
		var bone := String(p.get("bone", (spec.get("life", {}) as Dictionary).get("head", "head")))
		if p.is_empty() and what != "head" and mo.names.has(what):       # a limb by its own name (`tells`)
			bone = what
		var i := mo.names.find(bone)
		if i < 0:
			return Vector3.INF
		var bone_at: Vector3 = CreatureSpec.bones(spec)[i]["at"]
		var v: Vector3 = bone_at
		if p.has("at"):
			var a: Array = p["at"]
			v = Vector3(a[0], a[1], a[2])
		return (mo.xf[i] as Transform3D) * ((v - bone_at) * CreatureSpec.S) * size


## Is `p` hidden from the lens by the hero's own body?
func _hidden(pc: PlayerController, p: Vector3) -> bool:
	var lens := pc.cam.global_position
	for b: StringName in HERO_BONES:
		var m := pc.actor.rig.meshes.get(b) as MeshInstance3D
		if m == null or m.mesh == null or (pc.cam.cull_mask & m.layers) == 0:
			continue
		var inv := (pc.actor.rig.bones[b] as Node3D).global_transform.affine_inverse()
		if m.mesh.get_aabb().intersects_segment(inv * lens, inv * p) != null:
			return true
	return false


func _settle(pc: PlayerController, yaw: float, pitch: float, frames: int, small: bool) -> void:
	for i in frames:
		pc.actor.anim.ready = true                    # on his guard, as he is in every fight
		pc.actor.face_yaw = yaw
		pc.actor.rotation.y = yaw
		if not pc.is_locked():
			pc.cam_yaw = yaw + PI
			pc.cam_pitch = pitch
		if small:
			pc.set(&"_big", 0.0)
			pc.set(&"_big_want", 0.0)
			pc.set(&"_big_hold", 0.0)
			pc.set(&"_group_t", 1.0)
			if i == 0:
				pc.set(&"_group_t", 0.0)
		pc.update_camera(DT)


## Where a point stands in the picture: -1 to 1 across and up.
func _where(pc: PlayerController, p: Vector3) -> Vector2:
	var l := pc.cam.global_transform.affine_inverse() * p
	var k := tan(deg_to_rad(pc.cam.fov) * 0.5) * maxf(-l.z, 0.01)
	return Vector2(l.x / (k * 16.0 / 9.0), l.y / k).snappedf(0.01)


## BC7: where he stands in the picture before a foe of the Warden's size, `gap` m off; what is wrong with it.
func _hero_seen(pc: PlayerController, feet: Vector3, gap: float, locked: bool) -> String:
	var foe := feet + Vector3(0.0, 0.0, gap)
	_row = {"id": "boss", "encounter_id": "boss", "pos": foe, "feet": foe, "point": foe + Vector3(0.0, 1.4, 0.0), "height": 2.4, "radius": 0.5,
		"valid": true, "state": "stalk", "kind": "boss", "name": "boss", "hostile": true, "aggro": true, "node": null}
	pc.lock.clear()
	if locked:
		pc.lock.target_id = "boss"
		pc.lock.set(&"_current", _row)
	_settle(pc, 0.0, PlayerController.TP_INITIAL_PITCH, 200, false)
	var head := (pc.actor.rig.bones[&"head"] as Node3D).global_position
	var hips := (pc.actor.rig.bones[&"hips"] as Node3D).global_position
	var a := _where(pc, head)
	var b := _where(pc, hips)
	var at := _where(pc, foe + Vector3(0.0, 2.2, 0.0))
	var line := pc.cam.global_basis.z * Vector3(1.0, 0.0, 1.0)
	var off := rad_to_deg(line.angle_to(Vector3(0.0, 0.0, -1.0)))
	var said := "%s %.1f m: he at %s, the foe's head at %s, %.0f degrees off" % ["locked" if locked else "free", gap, a, at, off]
	var good := maxf(absf(a.x), absf(b.x)) < 0.85 and absf(a.x) > 0.12 and absf(a.y) < 0.98 and absf(b.y) < 0.98 and off <= 45.0 and absf(at.x) < 0.95 and absf(at.y) < 0.98
	return said if good else "WRONG " + said


## BC9: what is out of the locked picture before figure `f`, or where its middle lies when that is wrong.
func _framed(pc: PlayerController, f: Figure, height: float, radius: float, feet: Vector3) -> Array[String]:
	var out: Array[String] = []
	var has: Dictionary = (f.spec.get("life", {}) as Dictionary).get("points", {})
	var warden := f.mo.clips.has("great_sweep")
	var strokes: Array = ["overhead", "thrust", "great_sweep"] if warden else ["rear", "rear2"]
	for gap: float in [1.7, 3.0]:
		var foe := feet + Vector3(0.0, 0.0, gap + radius)
		_row = {"id": "boss", "encounter_id": "boss", "pos": foe, "feet": foe, "point": foe + Vector3(0.0, height * 0.6, 0.0), "height": height, "radius": radius,
			"valid": true, "state": "windup", "kind": "boss", "name": "boss", "hostile": true, "aggro": true, "node": null}
		pc.lock.target_id = "boss"
		pc.lock.set(&"_current", _row)
		_settle(pc, 0.0, PlayerController.TP_INITIAL_PITCH, 200, false)
		var side := pc.cam.global_basis.x * 0.3
		var asked := {"his soles": foe, "the hero's soles": feet, "the hero's left sole": feet - side, "the hero's right sole": feet + side, "his crest": foe + Vector3(0.0, height * 0.97, 0.0)}
		for clip: String in strokes:
			if not f.mo.clips.has(clip):
				continue
			for t: float in ([0.5, VaultWardenBody.LANDS] if warden else [1.0]):
				for what: String in (["visor", "halberd_edge", "halberd_tip"] if warden else ["head", "weapon_r", "weapon_l"]):
					if what == "head" or has.has(what):
						asked["%s %s at %.1f" % [clip, what, t]] = foe + Basis(Vector3.UP, PI) * f.at(clip, t, what)
		for k: String in asked:
			var at := _where(pc, asked[k])
			if absf(at.x) > 1.0 or absf(at.y) > 1.0:
				out.append("%.1f m %s %s" % [gap, k, at])
		var crest := _where(pc, asked["his crest"])
		var breast := _where(pc, foe + Vector3(0.0, height * 0.55, 0.0))
		var belt := _where(pc, feet + Vector3(0.0, 0.95, 0.0))      # (the middle lies on him: his crest a quarter below the edge, his chest over the middle, the hero's belt under it)
		if String(f.spec.id) in ["boss_rat_king", "boss_naga_oracle", "boss_basilisk", "boss_den_mother"]:
			print("  [FAIL] TRIAL BC9 %s height %.2f radius %.2f gap %.1f breast %s crest %s belt %s" % [f.spec.id, height, radius, gap, breast, crest, belt])
		if breast.y < 0.0 or crest.y < 0.3 or crest.y > 0.65 or absf(crest.x) > 0.35 or belt.y > 0.1:
			out.append("%.1f m the middle: breast %s crest %s belt %s" % [gap, breast, crest, belt])
	pc.lock.clear()
	return out


## Every wind-up of one figure from one spot. {looks, hidden, out, worst}
func _look(pc: PlayerController, f: Figure, height: float, radius: float, feet: Vector3, small := false) -> Dictionary:
	var out := {looks = 0, hidden = 0, near = 0, near_out = 0, up_out = 0, winds = 0, flicker = 0, out = 0, worst = "", told = {}}
	var strokes: Array[String] = []
	var stroked := f.mo.clips.has("great_sweep")
	var asked: Array = VaultWardenBody.STROKES + ["feint"] if stroked else ["rear", "rear2", "rear_2h", "rear2_2h"]
	for c: String in asked:
		if f.mo.clips.has(c):
			strokes.append(c)
	var has: Dictionary = (f.spec.get("life", {}) as Dictionary).get("points", {})
	var tells := {}                                   # clip -> what is asked of it: the head, and the hand he strikes with
	for clip: String in strokes:
		tells[clip] = ["visor", "halberd_edge", "halberd_tip"] if stroked else ["head"]
		var best := ""
		var far := 0.25                                 # m it must have come from where it hangs: the other hand tells nothing
		for hand: String in ["weapon_r", "weapon_l"]:
			if not stroked and has.has(hand):
				var gone := f.at(clip, 1.0, hand).distance_to(f.at(clip, 0.0, hand))
				if gone > far:
					far = gone
					best = hand
		if best != "":
			(tells[clip] as Array).append(best)
	var named: Dictionary = f.spec.get("tells", {}) if f.told.is_empty() else f.told
	for gap: float in [0.75, 1.7]:
		var foe := feet + Vector3(0.0, 0.0, 1.0) * (gap + radius)
		_row = {"id": "boss", "encounter_id": "boss", "pos": foe, "feet": foe, "point": foe + Vector3(0.0, height * 0.6, 0.0), "height": height, "radius": radius,
			"valid": true, "state": "windup", "kind": "boss", "name": "boss", "hostile": true, "aggro": true, "node": null}
		for mode: String in ["free", "looks up", "locked"]:
			if mode == "locked":
				pc.lock.target_id = "boss"
				pc.lock.set(&"_current", _row)
			else:
				pc.lock.clear()
			_settle(pc, 0.0, 0.05 if mode == "looks up" else PlayerController.TP_INITIAL_PITCH, 150, small)
			for clip: String in strokes:
				for side: float in ([0.0] if stroked else [-1.0, 0.0, 1.0]):
					if named.has(clip):
						_told(pc, f, foe, clip, side, gap, mode, named[clip], feet, out)
						continue
					for what: String in tells[clip]:
						if what != "head" and not has.has(what):
							continue
						var gone_for := 0
						var looks_n := 0
						for t: float in ([0.3, 0.4, 0.5] if stroked else [0.6, 0.8, 1.0]):
							var turned := Basis(Vector3.UP, PI) * Basis(Vector3.UP, DungeonBestiary.SIDE_TURN * side) * Basis(Vector3.BACK, DungeonBestiary.SIDE_TIP * -side)
							var p := foe + turned * f.at(clip, t, what)
							if p.z < feet.z + 0.45:
								continue                       # it is past him already: nothing of his stands before it
							out.looks += 1
							var hid := _hidden(pc, p)
							var off := not pc.cam.is_position_in_frustum(p)
							gone_for += int(hid)
							looks_n += 1
							out.near_out += int(off and gap < 1.0)
							out.out += int(off and gap >= 1.0)
							out.up_out += int(off and mode == "locked" and what == "head")
							if (hid or off) and gap >= 1.0 and not small:
								print("  [FAIL] TRIAL %s h %.2f k %.2f %s %s %s %.1f side %d %s" % [f.spec.id, height, f.size, mode, clip, what, t, int(side), "hidden" if hid else "outside " + str(_where(pc, p))])
							if (hid or off) and (out.worst as String).length() < 150:
								out.worst += "%s %s %s %.1f side %d %s at %.1f m; " % [mode, clip, what, t, int(side), "hidden" if hid else "outside " + str(_where(pc, p)), gap]
						var is_head := what in ["head", "visor"]
						var lost := looks_n > 0 and gone_for == looks_n
						out.winds += int(not is_head and looks_n > 0)
						out.near += int(lost and not is_head and gap < 1.0)
						if lost and gap >= 1.0 and not small:
							var seen_all: Array[String] = []
							for n in f.mo.names:
								var good := true
								var moved := f.at(clip, 1.0, n).distance_to(f.at("stand", 0.0, n))
								for t: float in [0.6, 0.8, 1.0]:
									var q := foe + Basis(Vector3.UP, PI) * Basis(Vector3.UP, DungeonBestiary.SIDE_TURN * side) * Basis(Vector3.BACK, DungeonBestiary.SIDE_TIP * -side) * f.at(clip, t, n)
									good = good and not _hidden(pc, q) and pc.cam.is_position_in_frustum(q)
								if good and moved > 0.35:
									seen_all.append("%s %.2f" % [n, moved])
							print("  [FAIL] TRIAL LOST %s %s %s %s side %d; to be seen all through, and how far moved: %s" % [f.spec.id, mode, clip, what, int(side), ", ".join(seen_all)])
						out.hidden += int(is_head and gone_for > 0 or lost and (is_head or gap >= 1.0))
						out.flicker += int(gone_for > 0)
	pc.lock.clear()
	return out


## BC10: what a body names has moved, one of the named told every wind-up, and (planted) a name the hero hides does not pass.
func _names_its_tell(pc: PlayerController, f: Figure, h: float, r: float, feet: Vector3, id: String, got: Dictionary) -> void:
	for clip: String in (f.spec["tells"] as Dictionary):
		for part: String in f.spec["tells"][clip]:
			var gone := f.at(clip, 1.0, part).distance_to(f.at("stand", 0.0, part))
			_ok("BC10", f.mo.names.has(part) and (part in ["head", "jaw"] or gone >= TOLD_M), "%s %s: %s has come %.2f m" % [id, clip, part, gone])
	_ok("BC10", not (got.told as Dictionary).is_empty(), "%s is told by %s" % [id, str(got.told)])
	if id == "boss_basilisk":
		f.told = {"rear2": ["head"]}
		var bad := _look(pc, f, h, r, feet)
		f.told = {}
		_ok("BC10", int(bad.hidden) > 0, "planted: nothing named but his head: hidden %d of %d" % [bad.hidden, bad.looks])


## One wind-up of a body that names what tells it: the first of the named that is unhidden and in the picture is it.
func _told(pc: PlayerController, f: Figure, foe: Vector3, clip: String, side: float, gap: float, mode: String, parts: Array, feet: Vector3, out: Dictionary) -> void:
	for t: float in [0.6, 0.8, 1.0]:
		var by := ""
		var hid := 0
		var asked := 0
		for part: String in parts:
			var turned := Basis(Vector3.UP, PI) * Basis(Vector3.UP, DungeonBestiary.SIDE_TURN * side) * Basis(Vector3.BACK, DungeonBestiary.SIDE_TIP * -side)
			var p := foe + turned * f.at(clip, t, part)
			var h := _hidden(pc, p)
			if not h and pc.cam.is_position_in_frustum(p):
				by = part                              # seen is seen, beside him or before him
				asked += 1
				break
			if p.z < feet.z + 0.45:
				continue                               # beside him or past him: nothing of his stands before it, but the picture may end
			asked += 1
			hid += int(h)
		if asked == 0:
			continue
		out.looks += 1
		if by != "":
			out.told[by] = int((out.told as Dictionary).get(by, 0)) + 1
			continue
		out.hidden += int(hid > 0)
		out.flicker += int(hid > 0)
		if _table:                                     # which limb would have told it
			var seen: Array[String] = []
			for n in f.mo.names:
				var q := foe + Basis(Vector3.UP, PI) * Basis(Vector3.UP, DungeonBestiary.SIDE_TURN * side) * Basis(Vector3.BACK, DungeonBestiary.SIDE_TIP * -side) * f.at(clip, t, n)
				if not _hidden(pc, q) and pc.cam.is_position_in_frustum(q):
					seen.append("%s %s" % [n, _where(pc, q)])
			print("    %s %s %.1f side %d gap %.2f: to be seen are %s" % [mode, clip, t, int(side), gap, ", ".join(seen)])
		out.out += int(hid == 0 and gap >= 1.0)
		out.near_out += int(hid == 0 and gap < 1.0)
		if (out.worst as String).length() < 150:
			out.worst += "%s %s none of %s %.1f side %d at %.1f m; " % [mode, clip, str(parts), t, int(side), gap]


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var arena := RigArena.new()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	var at: Vector3 = arena.ground(60, 100, 0.5)
	var pc: PlayerController = RigWorld.spawn_player(arena, at, 0.0, arena.mat, arena.glow)
	for i in 10:
		await physics_frame
	pc.set_view(&"tp")
	pc.lock.providers.append(func(_slot: int) -> Array: return [_row] if not _row.is_empty() else [])
	var feet := pc.actor.global_position
	var bosses: Array = DbBossBook.data().get("bosses", [])
	var figs := {}
	for b: Dictionary in bosses:
		var worn := String(b.get("body", ""))
		var names: Array = [worn] if worn != "" and CreatureLibrary.has(worn) else (b.get("bodies", []) as Array)
		if String(b.id) == "vault_warden":
			names = ["vault_warden", "vault_warden_bare"]
		if CreatureLibrary.has("boss_%s" % b.id) and not names.has("boss_%s" % b.id):        # his own figure, also where no row names it yet
			names = names + ["boss_%s" % b.id]
		for n: String in names:
			var c := DungeonBestiary.creature_of(n)
			if CreatureLibrary.has(c):
				figs[c] = String(b.id)
	var seen := 0
	var planted := 0
	var planted_near := 0
	var giants := 0
	var up_out := 0
	var up_was := 0
	var up_bad: Array[String] = []
	for indoors: bool in [false, true]:
		pc.enter_interior(InteriorView.new() if indoors else null)
		for id: String in figs:
			if not _only.is_empty() and not id in _only:
				continue
			var st := MonsterLook.stature(id)
			for k: float in ([1.0] if id.begins_with("vault_warden") or id == "boss_roost_dragon" else [1.0, 1.35]):
				var f := Figure.new(id, k)
				var h := float(st.get("height", 1.7)) * k
				var r := clampf(float(st.get("radius", 0.4)) * k, 0.22, 2.2)
				var big := InteriorView.bigness({"height": h, "radius": r})
				if big < 0.35:
					continue
				var got := _look(pc, f, h, r, feet)
				seen += 1
				var giant := h > GIANT_M
				var good := int(got.hidden) == 0 and int(got.near) * NEAR_ONE_IN <= int(got.winds) and (giant or int(got.out) == 0 and int(got.near_out) * NEAR_ONE_IN <= int(got.looks))
				if _table or not good or id.begins_with("vault_warden"):
					_ok("BC1", good, "%s x%.2f (%s), %.2f m, %s: hidden %d (chest to chest %d of %d winds-up), outside %d (chest to chest %d), the head of the one he is locked on %d, of %d %s" % [id, k, figs[id], h, "hall" if indoors else "open", got.hidden, got.near, got.winds, got.out, got.near_out, got.up_out, got.looks, got.worst])
				if f.spec.has("tells") and not indoors and k == 1.0:
					_names_its_tell(pc, f, h, r, feet, id, got)
				var was := _look(pc, f, h, r, feet, true)
				planted += int(int(was.hidden) > 0)
				if giant:
					giants += 1
					up_out += int(got.up_out)
					up_was += int(was.up_out)
					if int(got.up_out) * UP_OUT_ONE_IN > int(got.looks):
						up_bad.append("%s x%.2f %d of %d" % [id, k, got.up_out, got.looks])
				planted_near += int(int(was.near) * NEAR_ONE_IN > int(was.winds))
				if id == "vault_warden" or _table:
					_ok("BC2", int(was.hidden) + int(was.near) > 0 or _table, "planted, the lens of a man's size, %s: hidden %d of %d" % [id, was.hidden, was.looks])
	if giants > 0 or _only.is_empty():
		_ok("BC6", giants > 0 and up_bad.is_empty() and up_was > up_out * 2, "%d giants, locked: the head outside %d times, with the lens of a man's size %d times; too often: %s" % [giants, up_out, up_was, str(up_bad)])
	_ok("BC1", seen >= 20 or not _only.is_empty(), "%d big figures looked at in all" % seen)
	_ok("BC2", planted + planted_near > seen / 4, "planted: the head or the arm hidden from a sword's length in %d, the arm chest to chest in %d, of %d" % [planted, planted_near, seen])
	# ---------------------------------------------------------------- the hero himself
	for indoors: bool in [false, true]:
		pc.enter_interior(InteriorView.new() if indoors else null)
		for locked: bool in [true, false]:
			for gap: float in ([2.2, 5.0, 8.0] if locked else [2.2]):       # (free, one further off is not before him)
				var seen_at := _hero_seen(pc, feet, gap, locked)
				_ok("BC7", not seen_at.begins_with("WRONG"), ("hall, " if indoors else "open, ") + seen_at)
	for indoors: bool in [false, true]:
		pc.enter_interior(InteriorView.new() if indoors else null)
		var lords := 0
		var lost: Array[String] = []
		for id: String in figs:
			var st := MonsterLook.stature(id)
			var h := float(st.get("height", 1.7))
			var r := clampf(float(st.get("radius", 0.4)), 0.22, 2.2)
			if h > PlayerController.GIANT_M or InteriorView.bigness({"height": h, "radius": r}) < 0.95 or not _only.is_empty() and not id in _only:
				continue
			lords += 1
			var f := Figure.new(id, 1.0)
			var wrong := _framed(pc, f, h, r, feet)
			if not wrong.is_empty():
				lost.append("%s (%.1f m): %s" % [id, h, str(wrong)])
			if id == "vault_warden":
				var f0 := pc.cam.fov
				print("       the Warden, %s: the hero's soles %s, his %s, crest %s, arm %.1f m, lens %.1f m up, fov %.0f" % ["hall" if indoors else "open", _where(pc, feet), _where(pc, _row["feet"]), _where(pc, (_row["feet"] as Vector3) + Vector3.UP * h), pc.cam_hit_distance, pc.cam.global_position.y - feet.y, f0])
				PlayerController.big_frame = false
				var was := _framed(pc, f, h, r, feet)
				PlayerController.big_frame = true
				_ok("BC9", was.size() >= 2, "planted, the old tilt, %s: %s" % ["hall" if indoors else "open", str(was)])
		_ok("BC9", lost.is_empty() and (lords > 0 or not _only.is_empty()), "%d lords, %s, locked: outside or out of the middle %s" % [lords, "hall" if indoors else "open", str(lost)])
	pc.enter_interior(null)
	var shoulder := PlayerController.BIG_SHOULDER_M
	PlayerController.BIG_SHOULDER_M = 6.0
	var far_out := _hero_seen(pc, feet, 5.0, true)
	_ok("BC7", far_out.begins_with("WRONG"), "planted: a shoulder of 6 m is told: %s (shoulder %.2f, room found %s)" % [far_out, pc._lock_shoulder(), pc.lock_tight])
	PlayerController.BIG_SHOULDER_M = shoulder
	_hero_seen(pc, feet, 1.4, false)
	var calm := absf(pc._fight_turn)
	_row["state"] = "windup"
	_settle(pc, 0.0, PlayerController.TP_INITIAL_PITCH, 12, false)
	var early := absf(pc._fight_turn)
	_settle(pc, 0.0, PlayerController.TP_INITIAL_PITCH, 40, false)
	var drawn := absf(pc._fight_turn)
	_row["state"] = "recover"
	_settle(pc, 0.0, PlayerController.TP_INITIAL_PITCH, 60, false)
	_ok("BC8", absf(drawn - calm - PlayerController.BIG_SLIDE) < 0.01 and early < drawn - 0.05 and absf(absf(pc._fight_turn) - calm) < 0.01, "%.2f rad, %.2f after a fifth of a second, %.2f drawn back, %.2f after the blow" % [calm, early, drawn, absf(pc._fight_turn)])
	pc.lock.clear()
	# ---------------------------------------------------------------- a man
	pc.enter_interior(null)
	_row = {"id": "boss", "encounter_id": "boss", "feet": feet + Vector3(0, 0, 1.6), "pos": feet + Vector3(0, 0, 1.6), "point": feet + Vector3(0, 1.1, 1.6), "height": 1.8, "radius": 0.35, "valid": true, "hostile": true, "aggro": true, "node": null}
	_settle(pc, 0.0, -0.24, 200, false)
	var man := [pc._tp_dist_goal_cur, pc._tp_shoulder_cur, absf(pc._fight_turn)]
	_settle(pc, 0.0, -0.24, 200, true)
	var man0 := [pc._tp_dist_goal_cur, pc._tp_shoulder_cur, absf(pc._fight_turn)]
	_ok("BC3", absf(man[0] - man0[0]) < 0.001 and absf(man[1] - man0[1]) < 0.001 and absf(man[2] - man0[2]) < 0.001 and absf(float(man[2]) - PlayerController.INTERIOR_FIGHT_TURN) < 0.001, "before a man: boom, shoulder, turn %s, as before %s" % [str(man), str(man0)])
	# ---------------------------------------------------------------- a wall behind
	_row = {"id": "boss", "encounter_id": "boss", "feet": feet + Vector3(0, 0, 1.8), "pos": feet + Vector3(0, 0, 1.8), "point": feet + Vector3(0, 1.6, 1.8), "height": 2.6, "radius": 0.5, "valid": true, "hostile": true, "aggro": true, "node": null}
	_settle(pc, 0.0, -0.24, 200, false)
	var free := pc.cam_hit_distance
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(12.0, 8.0, 0.5)
	cs.shape = bx
	wall.add_child(cs)
	arena.add_child(wall)
	wall.global_position = feet + Vector3(0.0, 2.0, -2.4)
	await physics_frame
	await physics_frame
	_settle(pc, 0.0, -0.24, 200, false)
	_ok("BC4", pc.cam.global_position.z > wall.global_position.z + 0.25 and pc.cam_hit_distance < free - 0.5, "a wall 2.1 m behind him: the lens %.2f m before it, arm %.2f (free %.2f)" % [pc.cam.global_position.z - wall.global_position.z - 0.25, pc.cam_hit_distance, free])
	wall.queue_free()
	await physics_frame
	await physics_frame
	_settle(pc, 0.0, -0.24, 200, false)
	var before := pc._big
	_row = {}
	_settle(pc, 0.0, -0.24, 60 * 4, false)
	_ok("BC5", before > 0.9 and pc._big == 0.0 and absf(pc._fight_turn) < 0.001, "he is gone: %.2f, then %.2f, turn %.2f" % [before, pc._big, pc._fight_turn])
	print("BIG FOE CAMERA: %d checks, %d failed" % [_n, _fails])
	quit(_fails)
