extends SceneTree
## Lane prod-motion: how people stand with their gear, to judge it by eye.
##   godot --path game --fixed-fps 60 --script res://tools/motion/stand_sheet.gd -- out=<dir> [only=owner,woman] [state=away,side,guard,walk,run,crouch,sit]
## A person a row, from the front, both sides, the back and three quarters, in daylight. `state`: what he is doing: his gear
## put away, in his hands with no foe near, or his guard up.

const PEOPLE := {
	"owner": {body = "masc", build = "average", height = "average", skin = "umber", hair = "short", beard = "full", dress = "man_at_arms", arch = "arming_sword", shield = "heater_shield"},
	"woman": {body = "fem", build = "lean", height = "short", skin = "fair", hair = "braid", dress = "ranger", arch = "recurve_bow", shield = ""},
	"heavy": {body = "masc", build = "heavy", height = "tall", skin = "rose", hair = "bald", beard = "long", dress = "man_at_arms", arch = "battle_axe", shield = "kite_shield", worn = ["mail", "cloak"]},
	"small": {body = "fem", build = "average", height = "short", skin = "tan", hair = "tied", dress = "plain", arch = "falchion", shield = "buckler"},
	"plate": {body = "masc", build = "broad", height = "tall", skin = "olive", hair = "cropped", beard = "stubble", dress = "man_at_arms", arch = "bastard_longsword", shield = "", worn = ["plate", "cloak"]},
	"mage": {body = "fem", build = "average", height = "average", skin = "ebony", hair = "long", dress = "hedge_mage", arch = "spell_staff", shield = ""},
	"round": {body = "masc", build = "lean", height = "tall", skin = "bronze", hair = "topknot", dress = "spellblade", arch = "flanged_mace", shield = "round_shield"},
	"belted": {body = "masc", build = "average", height = "average", skin = "umber", hair = "short", beard = "full", dress = "man_at_arms", arch = "", shield = "heater_shield", hip = "arming_sword"},
	"lent": {body = "masc", build = "average", height = "average", skin = "umber", hair = "long", beard = "full", dress = "man_at_arms", arch = "arming_sword", shield = "kite_shield", back = "recurve_bow"},
	"healer": {role = "healer", body = "fem", build = "average", height = "average", skin = "fair", hair = "tied", dress = "plain", arch = "arming_sword", shield = "round_shield"},
	"unarmed": {role = "healer", body = "fem", build = "average", height = "average", skin = "fair", hair = "tied", dress = "plain", arch = "", shield = ""},
	"gown": {role = "commoner", look = {"gear_kit": "outlaw"}, body = "fem", build = "average", height = "average", skin = "fair", hair = "tied", dress = "plain", arch = "falchion", shield = ""},
	"shirt": {body = "masc", build = "lean", height = "average", skin = "tan", hair = "tied", beard = "none", dress = "plain", arch = "arming_sword", shield = ""},
	"smith": {role = "smith", body = "masc", build = "broad", height = "average", skin = "fair", hair = "short", dress = "plain", arch = "arming_sword", shield = ""},
	"traveller": {body = "masc", build = "average", height = "average", skin = "fair", hair = "short", beard = "none", dress = "plain", arch = "rondel_dagger", shield = "", worn = ["cloak"]},
	"boy": {role = "commoner", body = "masc", build = "average", height = "average", skin = "fair", hair = "short", dress = "plain", arch = "", shield = "", worn = ["cloak"], look = {"person_seed": 41, "lineage_seed": 5, "sex": "m", "age_band": "child"}},
	"girl": {role = "commoner", body = "fem", build = "average", height = "average", skin = "fair", hair = "short", dress = "plain", arch = "", shield = "", worn = ["cloak"], look = {"person_seed": 42, "lineage_seed": 5, "sex": "f", "age_band": "child"}},
	"least_girl": {role = "commoner", body = "fem", build = "average", height = "average", skin = "fair", hair = "short", dress = "plain", arch = "", shield = "", worn = ["cloak"], look = {"person_seed": 7, "lineage_seed": 5, "sex": "f", "age_band": "child"}},
	"elder": {role = "commoner", body = "masc", build = "average", height = "average", skin = "fair", hair = "short", dress = "plain", arch = "", shield = "", worn = ["cloak"], look = {"person_seed": 12, "lineage_seed": 5, "sex": "m", "age_band": "elder"}},
	"townsman": {role = "commoner", body = "masc", build = "average", height = "average", skin = "fair", hair = "short", dress = "plain", arch = "", shield = "", worn = ["cloak"], look = {"person_seed": 77, "lineage_seed": 5, "sex": "m", "age_band": "adult"}},
}
const WORN := {"mail": ["arm.hauberk", "arm.coif", "arm.boots"], "plate": ["arm.hauberk", "arm.cuirass", "arm.spaulders", "arm.vambraces", "arm.gauntlets", "arm.cuisses", "arm.greaves", "arm.sabatons"], "cloak": ["arm.cloak"]}
const VIEWS := [0.0, 90.0, 180.0, -90.0, 35.0]
var _out := "user://stand"
var _only := PackedStringArray()
var _states := PackedStringArray(["side"])


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a == "one_size":
			VoxelRig.cloak_one_size = true            # (a grown man's cloak measures for all: the fault, to compare)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",", false)
		elif a.begins_with("state="):
			_states = a.substr(6).split(",")
	_run.call_deferred()


static func person(parent: Node, name: String) -> RigActor:
	return dressed(parent, PEOPLE[name])


static func dressed(parent: Node, w: Dictionary) -> RigActor:
	var look := {"body": w.body, "build": w.build, "height": w.height, "skin": w.skin, "hair": {"style": w.hair, "colour": "black"}, "beard": {"style": w.get("beard", "none")}}
	var desc := HeroLook.rig_desc(look, String(w.dress)) if not w.has("role") else NpcAssembler.build_rig_desc({"role": w.role, "sex": "f", "person_seed": 77, "lineage_seed": 77}.merged(w.get("look", {}), true))
	var kit := {}
	for k: String in w.get("worn", []):
		for base: String in WORN[k]:
			var l: Dictionary = (GearCatalog.doc().get("gear_look", {}) as Dictionary).get(base, {})
			if l.is_empty():
				print("no look for ", base)
			if kit.is_empty():
				kit = {"pieces": {}}
				WornLook._lay(kit, GearCatalog.doc().get("body", {}))
			WornLook._lay(kit, l)
	if not kit.is_empty():
		desc["worn_kit"] = kit
	var a: RigActor = RigWorld.spawn_actor(parent, Vector3.ZERO, 0.0, RigBake.material(), RigBake.material(), desc)
	a.standalone = false
	var arch := String(w.arch)
	if arch != "":
		var item: Node3D = GearHolds.make(arch)
		var fam: StringName = &"heavy" if int(WeaponMeshFactory.ARCHETYPE_HANDS.get(arch, 1)) >= 2 else &"blade"
		a.family = fam
		a.fsm.family = fam
		a.anim.family = fam
		a.set_weapon_stance(StringName(String(WeaponLoadoutController._archetype_spec(arch).get("stance_id", "blade_1h"))) if String(w.shield) == "" else &"shield_guard")
		a.rig.hold(&"weapon_r", item)
		a.weapon = item
		ArmsWorn.hang(a.rig, [GearHolds.make(String(w.back))] if w.has("back") else [], item)
	else:
		a.family = &""
		a.anim.family = &""
		a.rig.hold(&"weapon_r", null)
		a.weapon = null
		a.set_weapon_stance(&"shield_guard" if String(w.shield) != "" else &"fists")
		if w.has("hip"):
			ArmsWorn.hang(a.rig, [GearHolds.make(String(w.hip))])
	a.rig.hold(&"weapon_l", _shield_of(String(w.shield)) if String(w.shield) != "" else null)
	return a


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.68, 0.74)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.environment.ambient_light_energy = 0.7
	root.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 25, 0)
	sun.shadow_enabled = true
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.42, 0.34)
	ground.material_override = gm
	root.add_child(ground)
	var cam := Camera3D.new()
	cam.fov = 24.0
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.15, 5.2), Vector3(0, 0.93, 0))
	cam.make_current()
	for who: String in PEOPLE:
		if not _only.is_empty() and not who in _only:
			continue
		var a := person(root, who)
		for _i in 150:
			await process_frame
		for st: String in _states:
			var an := a.anim
			an.ready = st == "guard"
			an.crouch = st == "crouch"
			an.sit = &"sit_ground" if st == "sit" else &""
			var v: float = {"walk": 1.5, "run": 4.6}.get(st, 0.0)
			an.speed = v
			an.local_vel = Vector3(0, 0, v)
			an.stance = &""
			an.long_skirt = a.rig.long_skirt
			an.hilt_by_hand = a.rig.hilt_at_left()
			if &"stowed" in a.rig:
				a.rig.set(&"stowed", st in ["away", "walk", "run", "crouch", "sit"])
				an.set(&"stowed", a.rig.get(&"stowed"))
			if a.fsm != null:
				a.fsm.state = ActionFSM.State.BLOCK if st == "block" else ActionFSM.State.IDLE
			var strip: Image = null
			for k in VIEWS.size():
				a.rotation.y = deg_to_rad(float(VIEWS[k]))
				for _i in (90 if k == 0 else 24):
					a._pose(an.evaluate(1.0 / 60.0))
					await process_frame
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				var h := img.get_height()
				var wide := int(h * 0.62)
				var cell := img.get_region(Rect2i((img.get_width() - wide) / 2, 0, wide, h))
				if strip == null:
					strip = Image.create(wide * VIEWS.size(), h, false, cell.get_format())
				strip.blit_rect(cell, Rect2i(Vector2i.ZERO, cell.get_size()), Vector2i(wide * k, 0))
			strip.save_jpg("%s/%s_%s.jpg" % [_out, who, st], 0.92)
			print("sheet ", who, " ", st)
		a.queue_free()
		await process_frame
	quit()


## The game's own round shield goes by its id; by its name the factory made a heater of it.
static func _shield_of(kind: String) -> Node3D:
	return WeaponMeshFactory.build_shield_item("shd.round", "buckler") if kind == "round_shield" else WeaponMeshFactory.build_shield(kind, "steel")
