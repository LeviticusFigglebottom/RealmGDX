class_name VaultWardenFight
extends DbBossLive
## The Vault Warden fought with the sword (docs/prod/dungeons/README.md). He is one more boss of cloud DB's layer:
## `vault_warden` in data/dungeons/db/bosses.json gives his five named strokes, their tells and answers, his two phases
## and his weakness; DbBossFight and DbBossLive run them on the vault's own bestiary (VaultFight). What is here is only
## the vault: the statue steps off its plinth and is drawn from the fight's record, its parts posed by the stroke; lit
## braziers lengthen every tell; at half health the shield falls; and he goes back to his plinth when the hero yields
## (walks YIELD_M off), falls, or wins. The seal is given by the way the hazards' save already knows.

const PACK := "vault_warden"
const BODY_ID := "site_vault_warden#0"
const YIELD_M := 11.0                 # from his plinth: past this the hero has yielded
const LIT_TELL_S := 0.09              # each lit brazier, on every tell
const RAISE_S := 0.45                 # the weapon goes up in at most this, then the stretch of the tell is held still
const SWING_S := 0.24                 # ... and comes down in this, landing as the wind-up ends
const FOLLOW_S := 0.45
const PLINTH_Y := 0.26
const KNEEL_S := 1.2
const VISOR_ENERGY := 1.1
const SURETY_SHARE := 0.33             # of the purse, laid on his plinth when he strikes a traveller down
const SURETY_MOST_CP := 600
const LEFT_BEHIND_CP := 450           # what others left with him and never came for: his who makes him kneel
const WAKE_VOX := Vector3(88, 48, 264) # the middle of the way in (dungeons lane measured it)
const STEP_OFF_M := 1.25              # where he stands when he has stepped down

## His parts by stroke, in degrees and metres: [weapon arm raised, weapon arm struck through, body turn raised, body turn
## struck through, lean raised, lean struck through, thrust back, thrust out]. The haft stands up in his hand at rest; an
## arm turned 85 about x lays it level before him, and y carries it round. +y is his left.
const POSES := {
	"overhead": [Vector3(-58, 0, 0), Vector3(102, 0, 0), 0.0, 0.0, -9.0, 16.0, 0.0, 0.12],
	"left_cut": [Vector3(78, 96, 0), Vector3(84, -74, 0), 24.0, -26.0, 0.0, 6.0, 0.0, 0.05],
	"right_cut": [Vector3(78, -104, 0), Vector3(84, 66, 0), -30.0, 26.0, 0.0, 6.0, 0.0, 0.05],
	"thrust": [Vector3(70, 6, 0), Vector3(66, 0, 0), -22.0, 10.0, 8.0, 12.0, -0.42, 0.62],
	"great_sweep": [Vector3(104, -150, 0), Vector3(100, 120, 0), -58.0, 50.0, 12.0, 8.0, 0.0, 0.1],
}

var vault: VaultFight = null
var hz: DungeonHazardsWarden = null
var active := false
var strokes_shown := 0
var _pose := {"arm": Vector3.ZERO, "turn": 0.0, "lean": 0.0, "out": 0.0}
var _since := 9.0                      # seconds since the last blow fell
var _last := ""
var _false_s := 0.0                   # the stroke he is in is a false one, and turns this long before it lands (0: it is what it seems)
var _spoke := false                    # something was said in this step
var _warned := false                   # what stands on the strip is the warning of a blow
var _walked := 0.0
var _was := Vector3.ZERO
var _shield_home := Transform3D.IDENTITY
var _shield_parent: Node = null
var _kneel := -1.0
var _striker := 0
var done := ""                         # his watch is over: "beaten" or "relieved" (the journey keeps it)
var asked: Dictionary = {}             # slot -> fires lit when he was asked; from then on he tells the answer to what he raises
var _fell_to_him: Dictionary = {}      # slot -> what he took as surety, until that one wakes
var _posed := false
var _body: VaultWardenBody = null      # how he is seen (monsters lane): the plates below are posed as before, and hidden
var _body_yaw := 0.0
var _falling := -1.0                   # seconds since he let the shield go
var _glow := 1.0
var show_headless := false             # tests look at him where nothing is drawn


static func attach(p_vault: VaultFight, p_hz: DungeonHazardsWarden) -> VaultWardenFight:
	var n := VaultWardenFight.new()
	n.name = "VaultWardenFight"
	n.vault = p_vault
	n.hz = p_hz
	p_vault.add_child(n)
	p_hz.live_duel = n.begin
	p_hz.live_words = n.words
	p_hz.live_choice = n.answer
	n._remember()
	return n


func _exit_tree() -> void:
	if is_instance_valid(hz) and hz.live_duel == Callable(self, &"begin"):
		hz.live_duel = Callable()
		hz.live_words = Callable()
		hz.live_choice = Callable()


const STEP_CLEAR_M := 1.9
## Where he comes down off the plinth: before the hero, but beside the line to him when the hero stands close under it.
func _step_off(home: Vector3, hero: Vector3) -> Vector3i:
	var to := (hero - home) * Vector3(1.0, 0.0, 1.0)
	var way := to.normalized() if to.length() > 0.1 else Vector3.BACK
	var best_at := Vector3i(-1, -1, -1)
	var most := 0.0
	for turn: float in [0.0, 0.9, -0.9, 1.4, -1.4, 2.0, -2.0]:
		var at := vault.stand_near(home + way.rotated(Vector3.UP, turn) * STEP_OFF_M, home, STEP_OFF_M * 0.8)
		if at.x < 0:
			continue
		var off := ((vault.bestiary.cell_to_world(at) - hero) * Vector3(1.0, 0.0, 1.0)).length()
		if off > most + 0.05:
			most = off
			best_at = at
		if off >= STEP_CLEAR_M:
			break
	return best_at


## His watch-fires: as he wakes a pale fire catches in every brazier nobody has lit, one after another from him outward, and
## sinks when the fight is over. They are light to see him by and no more: only a fire the hero lit himself counts against him.
const FIRES_FROM_S := 0.5
const FIRES_EACH_S := 0.45
const FIRE_ENERGY := 1.9
var _fires: Array[Dictionary] = []       # {id, node, light, at, u}
var _fires_s := -1.0

func _light_fires() -> void:
	_put_out()
	var ids: Array = DungeonHazardsWarden.BRAZIER_ORDER.filter(func(id: String) -> bool: return not hz.is_brazier_lit(id))
	var from := hz.get_warden_position()
	ids.sort_custom(func(a: String, b: String) -> bool:
		return hz.get_brazier_position(a).distance_squared_to(from) < hz.get_brazier_position(b).distance_squared_to(from))
	for i in ids.size():
		var root := Node3D.new()
		root.name = "WatchFire_%s" % ids[i]
		root.position = hz.get_brazier_position(ids[i]) + Vector3(0.0, 1.05, 0.0)
		var fl := VoxelFlame.new()
		fl.cold = true
		fl.size = 1.4
		root.add_child(fl)
		var l := OmniLight3D.new()
		l.light_color = VISOR_COLOR.cold
		l.omni_range = 9.0
		l.light_energy = 0.0
		l.shadow_enabled = false
		l.position = Vector3(0.0, 0.45, 0.0)
		root.add_child(l)
		root.visible = false
		hz._world_root.add_child(root)
		_fires.append({"id": ids[i], "node": root, "light": l, "at": FIRES_FROM_S + FIRES_EACH_S * i, "u": 0.0})
	_fires_s = 0.0


func _tend_fires(dt: float) -> void:
	if _fires.is_empty():
		return
	_fires_s += dt
	var burn := active or _kneel >= 0.0
	var left := 0.0
	for f: Dictionary in _fires:
		var on := burn and _fires_s >= float(f.at) and not hz.is_brazier_lit(f.id)
		if on and not (f.node as Node3D).visible:
			hz._play_3d_cue(&"matter_ignite", (f.node as Node3D).global_position, _striker, "", "")
		f.u = move_toward(float(f.u), 1.0 if on else 0.0, dt / (0.35 if on else 1.5))
		(f.node as Node3D).visible = float(f.u) > 0.0
		(f.node as Node3D).scale = Vector3.ONE * maxf(float(f.u), 0.05)
		(f.light as OmniLight3D).light_energy = FIRE_ENERGY * float(f.u) * (0.94 + 0.06 * sin(_fires_s * 9.0 + float(f.at) * 7.0))
		left += float(f.u)
	if not burn and left <= 0.0:
		_put_out()


func _put_out() -> void:
	for f: Dictionary in _fires:
		if is_instance_valid(f.node):
			(f.node as Node3D).queue_free()
	_fires.clear()


## `slot` takes him on: he steps down and the fight is on. {ok, error}.
func begin(p_slot: int) -> Dictionary:
	if active:
		return {"ok": false, "error": "already_fighting"}
	if done != "":
		return {"ok": false, "error": "his_watch_is_over"}
	if vault == null or vault.bestiary == null or not is_instance_valid(hz._warden_body_pivot):
		return {"ok": false, "error": "no_vault"}
	best = vault.bestiary
	var hero := vault.fight_actor(p_slot)
	if hero == null:
		return {"ok": false, "error": "no_hero"}
	var home := hz.get_warden_position()
	var to := hero.global_position - home
	to.y = 0.0
	var at := _step_off(home, hero.global_position)
	if at.x < 0:
		return {"ok": false, "error": "no_ground"}
	_make_card()
	var def: Dictionary = card.def
	var nm := String(card.name)
	_clear_body()
	best._spawn_one({id = BODY_ID, uid = 9001, species = card.species, display_name = nm, room_id = "hall", hoard = "", cell = at,
		yaw = atan2(to.x, to.z)}, {})
	fight = DbBossFight.new(def)
	_take_body()
	var rec := boss_rec()
	var ai: MonsterAI = rec.ai
	var sd2: Dictionary = ai.species_data.duplicate()        # he is stone and iron, not a grave's dead: no chill, nothing to loot
	sd2["hooks"] = []
	sd2["loot"] = []
	ai.species_data = sd2
	var st := MonsterLook.stature("vault_warden")      # his own size, not a draugr's: the lock, the lens and the bar over him go by it
	rec.height_m = float(st.get("height", 2.44))
	rec.radius = maxf(float(rec.radius), float(st.get("radius", 0.5)))
	rec.lurk = false
	rec.awake = true
	rec.hurt_by_slot = p_slot
	rec.hold_t = 0.0
	rec.reel_t = 1.1                       # the moment it takes him to step down
	rec.reel_kind = "recover"
	_listen()
	engaged = true
	finished = false
	active = true
	hz.set_plates_asleep(true)
	swing_n = 0
	strokes_shown = 0
	_hurt_run.clear()                      # (what he has been told of each blow he knows still, on a second try)
	_cur = {}
	_last_windup_at = -1.0
	_striker = p_slot
	_kneel = -1.0
	_since = 9.0
	_was = best.cell_to_world(rec.cell)
	_say(DbBossBook.line(card, "intro"))
	_cue(0)
	_struck_n = -1
	_light_fires()
	return {"ok": true}


func _make_card() -> void:
	var def := DbBossBook.def_of(PACK)
	var tx: Dictionary = (DbBossBook.text().get("bosses", {}) as Dictionary).get(PACK, {})
	var nm := String(tx.get("title", ""))
	card = {id = PACK, def = def, tx = tx, pack_key = PACK, species = String((def.get("bodies", []) as Array)[0]), level = 0,
		room = "hall", named = false, region = false, name = nm, given = nm, title = nm, body = nm, place = "", near = "", site_id = ""}


# ------------------------------------------------------------------ what is said, and what it changes

func _journey() -> VaultJourney:
	var j: Variant = vault.dungeon.get(&"vault_journey") if vault != null and is_instance_valid(vault.dungeon) else null
	return j as VaultJourney if j != null and is_instance_valid(j) else null


## What an earlier visit left him as (and the hazards' own save, which knows only that the seal was given).
func _remember() -> void:
	if card.is_empty():
		_make_card()
	var j := _journey()
	done = j.warden if j != null else ""
	if done == "" and bool(hz.get_slot_profile(int(vault.dungeon.get(&"local_slot"))).get("iron_seal_awarded", false)):
		done = "beaten"
	hz.set_plates_asleep(done != "")


func _line(key: String, extra: Dictionary = {}) -> String:
	return DbBossBook.line(card, "talk/" + key, extra)


## All his four fires burn.
func all_lit() -> bool:
	return is_instance_valid(hz) and hz.get_lit_brazier_count() >= DungeonHazardsWarden.BRAZIER_ORDER.size()


## The card before the fight: {title, body, choices, prompt}. The last thing he said stands in place of his greeting.
func words(p_slot: int) -> Dictionary:
	var j := _journey()
	var held := j.surety_cp if j != null else 0
	var out := {"title": _capital(String(card.name)), "prompt": _line("prompt"), "body": "", "choices": []}
	if done != "":
		out.body = _line("done_" + done)
		out.choices = [{"id": "leave", "text": _line("part"), "hint": ""}]
		return out
	if int(asked.get(p_slot, -1)) == hz.get_lit_brazier_count():
		out.body = _line("asked")
	elif all_lit():
		out.body = _line("greet_lit")
	else:
		out.body = _line("greet_surety", {"cost": str(held)}) if held > 0 else _line("greet")
	var c: Array = []
	if all_lit():
		c.append({"id": "relieve", "text": _line("relieve"), "hint": _line("relieve_hint")})
	c.append({"id": "live", "text": _line("draw"), "hint": _line("draw_hint")})
	if not asked.has(p_slot):
		c.append({"id": "ask", "text": _line("ask"), "hint": _line("ask_hint")})
	c.append({"id": "leave", "text": _line("leave"), "hint": _line("leave_hint")})
	out.choices = c
	return out


## An answer on the card other than drawing and leaving.
func answer(id: String, p_slot: int) -> void:
	if done != "" or active:
		return
	if id == "ask":
		asked[p_slot] = hz.get_lit_brazier_count()
	elif id == "relieve" and all_lit():
		_striker = p_slot
		hz.close_panel()
		_say(_line("relieved"))
		_kneel = 0.0
		_over("relieved", 0)


## His watch is over: the seal, what he held, and the plates in the floor lie still for good.
func _over(how: String, more: int) -> void:
	done = how
	_offers = true
	_offered_s = 0.0
	hz.record_live_duel(_striker, "victory", strokes_shown)
	hz.set_plates_asleep(true)
	var j := _journey()
	if j == null:
		return
	var back := j.warden_done(how, more)
	if more > 0:
		_say_after(_line("paid" if back > 0 else "paid_none", {"cost": str(back), "more": str(more)}))
	elif back > 0:
		_say_after(_line("back", {"cost": str(back)}))


## The fight is on, or he kneels: the hall is his (Dungeon.foe_on_him: no other prompt).
func holds_the_hall() -> bool:
	return active or _kneel >= 0.0


## He kneels and holds the seal out until it is taken from his hand, OFFER_S at the longest (it is the player's from the
## moment he yields: nothing is lost by walking away).
const OFFER_S := 25.0
const TAKE_M := 2.6
var _offers := false
var _offered_s := 0.0
var _seal_light: OmniLight3D = null


## He does not go down on top of the one who beat him: a step back first, so that the seal in his hand lies between them.
const KNEEL_GAP_M := 1.7
var _kneel_at := Vector3.INF           # in his plinth's space, INF: where he stands


func _room_to_kneel(piv: Node3D, root3: Node3D) -> Vector3:
	var a := vault.fight_actor(_striker)
	if a == null or best == null or Vector2(piv.position.x, piv.position.z).length() < 0.4:          # (on his plinth he kneels where he is)
		return Vector3.INF
	var off := (piv.global_position - a.global_position) * Vector3(1.0, 0.0, 1.0)
	if off.length() >= KNEEL_GAP_M:
		return Vector3.INF
	var away := off.normalized() if off.length() > 0.05 else -Vector3(sin(piv.global_rotation.y), 0.0, cos(piv.global_rotation.y))
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6]:
		var to := a.global_position + away.rotated(Vector3.UP, turn) * KNEEL_GAP_M
		var c := best._stand_at(best.world_to_cell(to))
		if c.x >= 0 and not best.wall_between(best.world_to_cell(piv.global_position), Vector3(c)):
			return root3.to_local(best.cell_to_world(Vector3(c)))
	return Vector3.INF


## Whoever beat him puts his weapon up while the seal is held out to him, and has it in hand again when it is over.
var _hands_free := false


func _hero_by_him() -> bool:
	var a := vault.fight_actor(_striker) if vault != null else null
	return a != null and not a.is_down() and a.global_position.distance_to(hz._warden_body_pivot.global_position) < TAKE_M + 1.5


func _free_hands(on: bool) -> void:
	if on == _hands_free or vault == null:
		return
	_hands_free = on
	var a := vault.fight_actor(_striker)
	var lo := vault.fight_loadout(_striker)
	if a != null and lo != null and not (on and a.is_down()):
		SceneGear.arm(a, vault.fight_ctrl(_striker), lo, on)


func offer_words(p_slot: int) -> String:
	if not _offers or _kneel < KNEEL_S * 0.8:
		return ""
	var a := vault.fight_actor(p_slot)
	if a == null or a.is_down() or a.global_position.distance_to(hz._warden_body_pivot.global_position) > TAKE_M:
		return ""
	return _line("take")


func take_seal(p_slot: int) -> bool:
	if offer_words(p_slot) == "":
		return false
	_offers = false
	hz._play_3d_cue(&"coin_purse", _body.point("seal") if _body != null else hz._warden_body_pivot.global_position, p_slot, "", "")
	return true


## A second line, once the first has been read.
func _say_after(t: String) -> void:
	if is_inside_tree():
		get_tree().create_timer(4.5).timeout.connect(_say.bind(t))
	else:
		_say(t)


static func _capital(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## One he struck down wakes where he came in, lighter by what lies on the plinth. False when it was not he who did it.
func wake(p_slot: int) -> bool:
	if not _fell_to_him.has(p_slot):
		return false
	var a := vault.fight_actor(p_slot)
	var c := int(_fell_to_him[p_slot])
	_fell_to_him.erase(p_slot)
	if a == null:
		return false
	a.revive(wake_place(), 0.0)
	_say(_line("woke_surety", {"cost": str(c)}) if c > 0 else _line("woke"))
	return true


func wake_place() -> Vector3:
	var home := hz.get_warden_position()
	var want: Vector3 = vault.dungeon.call(&"vpos", WAKE_VOX)
	var at := vault.stand_near(want, home, YIELD_M)
	return (vault.bestiary.cell_to_world(Vector3(at)) if at.x >= 0 else want) + Vector3(0.0, 0.05, 0.0)


func _names_answers(p_slot: int) -> bool:
	return asked.has(p_slot) or known(p_slot)


func _clear_body() -> void:
	for i in range(best.occupants.size() - 1, -1, -1):
		if String(best.occupants[i].id) == BODY_ID:
			best.occupants.remove_at(i)


## He is known when all the light there is to see him by is lit: then his raised arm is seen for the opening it is.
func known(_player_slot: int) -> bool:
	return all_lit()


func _process(dt: float) -> void:
	if active:
		if vault.frozen_now():
			return
		_run(dt)
	if is_instance_valid(hz) and is_instance_valid(hz._warden_body_pivot):
		_draw(dt)
		_show(dt)
		_tend_fires(dt)


func _run(dt: float) -> void:
	fight.tell_add_s = LIT_TELL_S * float(hz.get_lit_brazier_count())
	var hero := vault.fight_actor(_striker)
	if hero == null:
		_home("")
		return
	if hero.is_down():
		var j := _journey()
		_fell_to_him[_striker] = j.lay_surety(SURETY_SHARE, SURETY_MOST_CP) if j != null else 0
		_home(_line("downed"), "defeat")
		return
	var home := hz.get_warden_position()
	if Vector2(hero.global_position.x - home.x, hero.global_position.z - home.z).length() > YIELD_M:
		_home(_line("yielded"), "retreated")
		return
	var n0 := swing_n
	var t0 := turned_n
	_spoke = false
	var warned := _warned
	step()
	if swing_n != n0 or turned_n != t0:
		if _spoke:
			_warned = true
		elif warned:
			_hush()                        # the warning of the blow before must not stand under this one
	if swing_n != n0:
		strokes_shown += 1
		_false_s = float(_cur.get("turns_s", 0.0)) if not (_cur.get("into", {}) as Dictionary).is_empty() else 0.0
	if String(_cur.get("stroke", "")) != "" and active:      # (a false stroke turns into the other while it is up)
		_last = String(_cur.stroke)
	if fight.phase > 0:                    # (a blow moves the phase, between two frames)
		_drop_shield()
	var rec := boss_rec()
	if active and not rec.is_empty():
		_not_in_him(hero, dt)
		_since = 0.0 if float(rec.hold_t) > 0.0 else _since + dt


## Between his blows he stands behind his shield (later behind the haft held across): a blow from before him rings on it and
## does little (bosses.json phases `guard_k`). He is open while his arm goes up and till he has it back, for one blow: struck,
## he closes again until his next. Reeling from a parry he is open to all, and from behind always.
func covers(rec: Dictionary, striker_at: Vector3) -> bool:
	if not active or fight == null or String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0:
		return false
	if _struck_n != strokes_shown and (float(rec.hold_t) > 0.0 or float(rec.reel_t) > 0.0 or strokes_shown > 0 and _since < FOLLOW_S):
		return false
	var to := (striker_at - best.cell_to_world(rec.cell)) * Vector3(1.0, 0.0, 1.0)
	var way := Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw)))
	return to.length() < 0.05 or way.dot(to.normalized()) > 0.0


var _told_shield := false
var _struck_n := -1                    # the stroke in whose opening he has been struck

func _taken_k(rec: Dictionary, dtype: String, striker: int) -> float:
	var k := super._taken_k(rec, dtype, striker)
	var hero := vault.fight_actor(striker)
	var guard := float(fight.phase_row().get("guard_k", 1.0)) if fight != null else 1.0
	if guard < 1.0 and hero != null and covers(rec, hero.global_position):
		rec["caught"] = true
		k *= guard
		if not _told_shield and fight.phase == 0:
			_told_shield = true
			_say(_line("shield_takes"))
	elif guard < 1.0:
		_struck_n = strokes_shown
	return k


const BODY_R := 0.5                    # (the shoulders are wider, and higher than he is)
const HERO_R := 0.3
const PUSH_MPS := 3.0
## He is stone: who runs into him, or stands where he steps down, is set back to the outside of his armour.
func _not_in_him(hero: RigActor, dt: float) -> void:
	var out := (hero.global_position - hz._warden_body_pivot.global_position) * Vector3(1.0, 0.0, 1.0)
	var in_m := BODY_R + HERO_R - out.length()
	if in_m > 0.0:
		hero.move_and_collide((out.normalized() if out.length() > 0.01 else Vector3.RIGHT) * minf(in_m, PUSH_MPS * dt))


## (DbBossLive: the boss is down.)
func _finish(rec: Dictionary) -> void:
	if finished:
		return
	super._finish(rec)
	_kneel = 0.0
	_kneel_at = _room_to_kneel(hz._warden_body_pivot, hz._warden_root)
	active = false
	_over("beaten", LEFT_BEHIND_CP)
	rec.corpse_t = 1.0e6                    # the statue is his body: no fallen draugr
	if vault.fight_ctrl(_striker) != null and vault.fight_ctrl(_striker).lock != null and vault.fight_ctrl(_striker).lock.target_id == BODY_ID:
		vault.fight_ctrl(_striker).lock.clear()


func _home(line: String, status := "retreated") -> void:
	active = false
	finished = true
	hz.set_plates_asleep(false)
	_say(line)
	_clear_body()
	_kneel = -1.0
	hz.record_live_duel(_striker, status, strokes_shown)


func _hush() -> void:
	_warned = false
	var strip := hz.get_slot_caption_strip(_striker) if is_instance_valid(hz) else null
	if strip != null:
		strip.clear_captions()


func _say(t: String) -> void:
	if t.strip_edges() == "":
		return                             # (a blow he knows by now: nothing is said, and what stood there goes)
	super._say(t)
	_spoke = true
	_warned = false
	if t.strip_edges() != "" and is_instance_valid(hz):
		var strip := hz.get_slot_caption_strip(_striker)
		if strip == null:
			strip = hz.ensure_slot_caption_strip(_striker)
		if strip != null:
			var line := t.strip_edges()
			strip.clear_captions()          # a warning is of now: the one before it must not still stand there
			strip.push_caption(&"warden_line", line.left(1).to_upper() + line.substr(1), SoundBank.BUS_SFX)


# ------------------------------------------------------------------ what the hall feels of him

func _on_step(_foot: int, at: Vector3) -> void:
	hz._play_3d_cue(&"step_stone_2", at, _striker, "", "")


## His feet and his blows are felt by whoever stands near, by their own shake (motion reduction holds).
func _on_dust(at: Vector3, much: float) -> void:
	var a := vault.fight_actor(_striker)
	if a == null or not a.has_meta(&"controller"):
		return
	var pc: Variant = a.get_meta(&"controller")
	var near := 1.0 - a.global_position.distance_to(at) / 9.0
	if near > 0.0 and is_instance_valid(pc) and pc is PlayerController:
		(pc as PlayerController).add_shake(much * near * 0.35)


# ------------------------------------------------------------------ his body

## The moment he is in, as VaultWardenBody knows it: [state, t]. Pure, from the record and the clocks (tests read it).
func moment(rec: Dictionary, walking: bool) -> Array:
	if active and not rec.is_empty():
		if float(rec.hold_t) > VaultWardenBody.SWING_S and _false_s > 0.0:
			return ["feint", VaultWardenBody.false_t(float(rec.windup_s) - float(rec.hold_t), float(rec.windup_s), _false_s)]
		if float(rec.hold_t) > 0.0 and VaultWardenBody.STROKES.has(_last):
			return [_last, VaultWardenBody.stroke_t(float(rec.windup_s) - float(rec.hold_t), float(rec.windup_s))]
		if _falling >= 0.0 and _falling < 1.2:
			return ["shield_falls", _falling / 1.2]
		if String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0:
			return ["reel", clampf(1.0 - float(rec.reel_t) / maxf(float(rec.reel_s), 0.1), 0.0, 1.0)]
		if strokes_shown == 0 and float(rec.reel_t) > 0.0:
			return ["step_down", clampf(1.0 - float(rec.reel_t) / 1.1, 0.0, 1.0)]
		if strokes_shown > 0 and _since < FOLLOW_S + 0.5 and VaultWardenBody.STROKES.has(_last):
			return [_last, lerpf(VaultWardenBody.LANDS, 1.0, _since / (FOLLOW_S + 0.5))]
		return ["walk" if walking else "stand", 0.0]
	if _kneel >= 0.0:
		return ["kneel", clampf(minf(_kneel, KNEEL_S + 3.0 - _kneel) / KNEEL_S, 0.0, 1.0)]
	return ["walk" if walking else "plinth", 0.0]


func _show(dt: float) -> void:
	if _body == null:
		if not VaultWardenBody.usable() or DisplayServer.get_name() == "headless" and not show_headless:
			return
		_body = VaultWardenBody.new()
		hz._warden_root.add_child(_body)
		_body.step.connect(_on_step)
		_body.dust.connect(_on_dust)
		for g: Node in _body.get_children():
			if g is GeometryInstance3D:
				(g as GeometryInstance3D).layers = STONE_LAYER
	var piv: Node3D = hz._warden_body_pivot
	piv.visible = false
	var sh := _shield()
	if sh != null:
		sh.visible = false
	var rec := boss_rec() if active else {}
	if _falling >= 0.0:
		_falling += dt
	if active and fight != null and fight.phase > 0 and not _body.two_handed:
		_body.let_shield_fall()
		_falling = 0.0
	elif not hz.live_posed and _body.two_handed:
		_body.take_shield_up()
		_falling = -1.0
	var to := piv.position - _body.position
	var walking := Vector2(to.x, to.z).length() > 0.25 * dt
	if active and not rec.is_empty():
		_body_yaw = lerp_angle(_body_yaw, angle_difference(hz._warden_root.global_rotation.y, float(rec.yaw)), 1.0 - exp(-10.0 * dt))
	elif walking and _kneel < 0.0:
		_body_yaw = lerp_angle(_body_yaw, atan2(to.x, to.z), 1.0 - exp(-5.0 * dt))
	elif not hz.live_posed:
		_body_yaw = lerp_angle(_body_yaw, 0.0, 1.0 - exp(-3.0 * dt))
	_body.position = piv.position
	_body.rotation.y = _body_yaw
	var m := moment(rec, walking)
	_watched()
	_body.visor("out" if done != "" and not _offers and (_kneel < 0.0 or _kneel >= KNEEL_S) else "")     # he has given the seal and his watch is over
	_body.show_moment(String(m[0]), float(m[1]), dt)
	_light(m, dt)


## While he kneels the lens treats him as the one before the hero (PlayerController.regard), and the seal in his hand has
## a little light of its own: it is what is to be seen.
func _watched() -> void:
	var a := vault.fight_actor(_striker)
	var pc: Variant = a.get_meta(&"controller") if a != null and a.has_meta(&"controller") else null
	if is_instance_valid(pc) and pc is PlayerController:
		var at: Vector3 = hz._warden_body_pivot.global_position
		(pc as PlayerController).regard = {"id": "warden_kneels", "feet": at, "point": at + Vector3(0.0, 1.2, 0.0), "height": 2.44, "radius": 0.5, "valid": true} if _kneel >= 0.0 else {}
	if _seal_light == null and _offers:
		_seal_light = OmniLight3D.new()
		_seal_light.name = "SealLight"
		_seal_light.light_color = Color("#ffd9a0")
		_seal_light.omni_range = 1.1
		_seal_light.shadow_enabled = false
		hz._warden_root.add_child(_seal_light)
	if _seal_light != null:
		_seal_light.visible = _offers and _kneel >= 0.0
		_seal_light.light_energy = 1.2 * clampf(_kneel / KNEEL_S, 0.0, 1.0)
		if _seal_light.visible:
			_seal_light.global_position = _body.point("seal") + _body.global_basis.z * 0.35 + Vector3.UP * 0.25


## The hall takes the light of his visor; he himself takes ON_HIM of it, from behind and above, so that it runs along his
## edges and stone, moss and cloth keep their own colours. (He stands on a render layer of his own for it.)
const STONE_LAYER := 1 << 14
const ON_HIM := 0.3
var _edge: OmniLight3D = null

const VISOR_COLOR := {"cold": Color("#5ad4ff"), "amber": Color("#ffa52e"), "green": Color("#6fe39a"), "out": Color("#5ad4ff")}


## How strong the light behind the visor is: low while he waits, gathering through a wind-up, out when his watch is over.
## Its colour is the body's (VaultWardenBody.light_in).
func visor_light(m: Array) -> float:
	var t := float(m[1])
	if String(m[0]) == "feint":
		return lerpf(1.0, 2.2, smoothstep(0.0, VaultWardenBody.FALSE_UP, t))
	if VaultWardenBody.STROKES.has(String(m[0])):
		return lerpf(1.0, 2.2, smoothstep(0.0, VaultWardenBody.HELD, t)) if t < VaultWardenBody.LANDS else lerpf(2.2, 1.0, clampf((t - VaultWardenBody.LANDS) * 4.0, 0.0, 1.0))
	if String(m[0]) == "kneel":
		return 1.0
	return 0.0 if done != "" else 1.0


func _light(m: Array, dt: float) -> void:
	var l: OmniLight3D = hz._warden_visor_light if is_instance_valid(hz._warden_visor_light) else null
	if l == null:
		return
	if l.get_parent() != hz._warden_root:             # it hung from the plates, which are hidden
		l.reparent(hz._warden_root)
		_glow = l.light_energy
	l.global_position = _body.point("visor") + _body.global_basis.z * 0.5
	_glow = lerpf(_glow, VISOR_ENERGY * visor_light(m), 1.0 - exp(-14.0 * dt))
	l.light_energy = _glow
	l.light_color = l.light_color.lerp(VISOR_COLOR[_body.light_in(String(m[0]), float(m[1]))], 1.0 - exp(-14.0 * dt))
	l.light_cull_mask = 0xFFFFF & ~STONE_LAYER
	if _edge == null:
		_edge = OmniLight3D.new()
		_edge.name = "WardenEdgeLight"
		_edge.light_cull_mask = STONE_LAYER
		_edge.omni_range = l.omni_range
		_edge.shadow_enabled = false
		hz._warden_root.add_child(_edge)
	_edge.global_position = _body.point("visor") - _body.global_basis.z * 0.9 + Vector3.UP * 0.7
	_edge.light_color = l.light_color
	_edge.light_energy = _glow * ON_HIM


# ------------------------------------------------------------------ the statue

func _drop_shield() -> void:
	var sh := _shield()
	if sh == null or _shield_parent != null:
		return
	_shield_parent = sh.get_parent()
	_shield_home = sh.transform
	var at := sh.global_position
	_shield_parent.remove_child(sh)
	hz._warden_root.add_child(sh)
	sh.global_position = Vector3(at.x, hz.get_warden_position().y + 0.05, at.z)
	sh.rotation = Vector3(-PI / 2.0, 0.4, 0.0)      # flat on the flagstones, face up


func _shield() -> Node3D:
	return hz._warden_shield if is_instance_valid(hz._warden_shield) else null


func _take_shield_up() -> void:
	var sh := _shield()
	if _shield_parent == null or sh == null:
		return
	sh.get_parent().remove_child(sh)
	_shield_parent.add_child(sh)
	sh.transform = _shield_home
	_shield_parent = null


## Where his parts should be now: {arm, turn, lean, out}. Pure, from the record (tests read it).
func wanted_pose(rec: Dictionary) -> Dictionary:
	var rest := {"arm": Vector3(8, 0, 0), "turn": 0.0, "lean": 0.0, "out": 0.0}
	if rec.is_empty() or not POSES.has(_last):
		return rest
	var p: Array = POSES[_last]
	var up := {"arm": p[0], "turn": p[2], "lean": p[4], "out": p[6]}
	var through := {"arm": p[1], "turn": p[3], "lean": p[5], "out": p[7]}
	if float(rec.hold_t) > 0.0:
		var total := float(rec.windup_s)
		var gone := total - float(rec.hold_t)
		if float(rec.hold_t) <= SWING_S:
			var s := 1.0 - float(rec.hold_t) / SWING_S
			return _mix(up, through, s * s)
		return _mix(rest, up, smoothstep(0.0, 1.0, clampf(gone / minf(RAISE_S, maxf(total - SWING_S, 0.1)), 0.0, 1.0)))
	if String(rec.reel_kind) == "staggered" and float(rec.reel_t) > 0.0:
		return {"arm": Vector3(24, -30, 22), "turn": -14.0, "lean": -14.0, "out": 0.0}
	if _since < FOLLOW_S + 0.5:
		return _mix(through, rest, smoothstep(FOLLOW_S, FOLLOW_S + 0.5, _since))
	return rest


static func _mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	return {"arm": (a.arm as Vector3).lerp(b.arm, t), "turn": lerpf(a.turn, b.turn, t), "lean": lerpf(a.lean, b.lean, t), "out": lerpf(a.out, b.out, t)}


func _draw(dt: float) -> void:
	var piv: Node3D = hz._warden_body_pivot
	var root3: Node3D = hz._warden_root
	_free_hands(_kneel >= KNEEL_S * 0.45 and not active and _hero_by_him())
	hz.live_posed = active or _kneel >= 0.0 or piv.position.length() > PLINTH_Y + 0.05
	if not hz.live_posed:
		if _posed:
			_posed = false
			piv.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, PLINTH_Y, 0.0))
			(hz._warden_weapon_arm as Node3D).position = Vector3(0.46, 1.44, 0.04)
			_take_shield_up()
			hz._sync_warden_visual(_striker)
		return
	if not _posed and is_instance_valid(hz._warden_seal_ring):
		hz._warden_seal_ring.visible = false
	_posed = true
	var rec := boss_rec() if active else {}
	var target := Vector3(0.0, PLINTH_Y, 0.0)
	var yaw := 0.0
	if active and not rec.is_empty():
		target = root3.to_local(best.cell_to_world(rec.cell))
		yaw = angle_difference(root3.global_rotation.y, float(rec.yaw))
	elif _kneel >= 0.0:
		_offered_s += dt
		if _offered_s > OFFER_S:
			_offers = false
		_kneel = minf(_kneel + dt, KNEEL_S) if _offers else maxf(_kneel + dt, KNEEL_S + 2.0)     # (taken: a breath, then he stands)
		target = _kneel_at if _kneel_at.is_finite() else piv.position     # on one knee, a step from him; then he walks home
		yaw = piv.rotation.y - deg_to_rad(float(_pose.turn))
		if _kneel > KNEEL_S + 3.0:
			_kneel = -1.0
			_kneel_at = Vector3.INF
	var flat_was := Vector2(piv.position.x, piv.position.z)
	var k := 1.0 - exp(-12.0 * dt)
	var next := piv.position.lerp(target, k) if active else piv.position.move_toward(target, 1.6 * dt)
	_walked += flat_was.distance_to(Vector2(next.x, next.z))
	piv.position = next
	var want := wanted_pose(rec) if active else {"arm": Vector3(8, 0, 0), "turn": 0.0, "lean": 0.0, "out": 0.0}
	var kneel := clampf(minf(_kneel, KNEEL_S + 3.0 - _kneel) / KNEEL_S, 0.0, 1.0) if _kneel >= 0.0 else 0.0
	_pose = want if active else _mix(_pose, want, k)
	var stride := sin(_walked * 5.2)
	piv.rotation = Vector3(deg_to_rad(float(_pose.lean) + 14.0 * kneel), lerp_angle(piv.rotation.y, yaw + deg_to_rad(float(_pose.turn)), minf(1.0, k * 1.6)), 0.03 * stride)
	var arm: Node3D = hz._warden_weapon_arm
	arm.rotation_degrees = (_pose.arm as Vector3)
	arm.position = Vector3(0.46, 1.44, 0.04 + float(_pose.out))
	piv.scale = Vector3(1.0, 1.0 - 0.28 * kneel, 1.0)
	if is_instance_valid(hz._warden_shield_arm):
		hz._warden_shield_arm.rotation_degrees = Vector3(0, 0, 0) if fight == null or fight.phase == 0 else Vector3(-38, 30, 0)
