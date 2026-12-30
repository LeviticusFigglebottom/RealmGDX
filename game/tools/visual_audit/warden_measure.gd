extends "res://tools/visual_audit/warden_film.gd"
## The Warden's duel as numbers: he is fought `tries` times with what is in the hero's hands, by one who answers what he sees
## `react` seconds after it is shown and strikes in between. For each fight: how long, how often each blow came in either
## half, how many were seen in time, how many hurt although seen, how much health it cost.
## godot --headless --path game --script res://tools/visual_audit/warden_measure.gd -- arm=blade.arming|knife tries=3 react=0.35 --player-session

var _react := 0.35
var _shown := -1
var _shown_t := 0.0


func _save() -> void:
	pass


func _arm(dung: Node3D, vf: VaultFight) -> void:
	if String(_args.get("arm", "knife")) == "knife":
		return
	var g := dung.get("vault_gear") as PlayerGear
	for id: String in ["wpn." + String(_args.arm), "shd.buckler"]:
		var it: ItemModel = GearMaker.make(g.ledger.data, id, GearMaker.context(null, 0, "middling", 3))
		if it == null:
			print("no such thing: ", id)
			continue
		g.take_new(it, true)
		for have: ItemModel in g.ledger.list_items(g.slot):
			if have.base_id.trim_prefix("kit.") == id:
				g.equip(have.item_id)
	g.sync_loadout(vf.fight_loadout(0))
	dung.call(&"_vault_equip_active")


func _film(dung: Node3D, vf: VaultFight, wf: VaultWardenFight, hz: DungeonHazardsWarden, a: RigActor, pc: PlayerController) -> void:
	_react = float(_args.get("react", "0.35"))
	_arm(dung, vf)
	for i in 60:
		await physics_frame
	print("MEASURE in hand: %s, his health %.0f" % [str(vf.fight_loadout(0).get_active_loadout().get("archetype", "?")), 0.0])
	var before := hz.export_state_dict()
	for n in int(_args.get("tries", "3")):
		hz.import_state_dict_checked(before)
		wf._remember()
		a.vitals.reset()
		a.global_position = hz.get_warden_position() + Vector3(1.6, 0.05, 1.6)
		for i in 30:
			await physics_frame
		wf.begin(0)
		await _duel(n, vf, wf, a, pc)
		for i in 60 * 12:
			await physics_frame


func _duel(n: int, vf: VaultFight, wf: VaultWardenFight, a: RigActor, pc: PlayerController) -> void:
	var secs := 0.0
	var half := [0.0, 0.0]
	var came := [{}, {}]
	var hurt_seen := {}
	var seen := 0
	var blows := 0
	var lost := 0.0
	var hp := a.vitals.hp
	var full := (wf.boss_rec().ai as MonsterAI).hp
	var now := ""
	_shown = wf.swing_n
	while wf.active and secs < 240.0:
		var rec := wf.boss_rec()
		if rec.is_empty():
			break
		var ph := mini(wf.fight.phase, 1)
		if wf.swing_n != _shown and wf._last != "" and float(rec.hold_t) > 0.0:
			_shown = wf.swing_n
			_shown_t = secs
			now = wf._last
			blows += 1
			seen += int(float(rec.hold_t) > _react + 0.15)
			came[ph][now] = int(came[ph].get(now, 0)) + 1
		if float(rec.hold_t) > 0.0 and secs - _shown_t < _react:
			_look(a, pc, vf.bestiary.cell_to_world(rec.cell))      # he has not taken it in yet
		else:
			_fight(a, pc, vf, wf, rec)
		await physics_frame
		secs += 1.0 / Engine.physics_ticks_per_second
		half[ph] += 1.0 / Engine.physics_ticks_per_second
		if a.vitals.hp < hp - 0.5:
			lost += hp - a.vitals.hp
			hurt_seen[now] = int(hurt_seen.get(now, 0)) + 1
		a.vitals.hp = maxf(a.vitals.hp, 60.0)
		a.hp = maxf(a.hp, 60.0)
		hp = a.vitals.hp
	print("MEASURE fight %d: %s, %.0f s (halves %.0f + %.0f), his health %.0f | blows %d, seen in time %d, hurt by %s, health lost %.0f | first half %s | second half %s" % [
		n, "beaten" if wf.done == "beaten" else "not over", secs, half[0], half[1], full, blows, seen, hurt_seen, lost, came[0], came[1]])
