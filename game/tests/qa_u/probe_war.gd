extends SceneTree
## U probe (not a test): where a declared war stops. Boot "ruler" by buttons, declare war, then watch the hosts.
const QP := preload("res://tests/qa/qa_play_common.gd")
var p: QP

func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()

func _dump(label: String) -> void:
	var ch: Object = p.v.session.chronicle
	var setl := {}
	for s in ch.call(&"get_settlements"):
		setl[int(s.id)] = s
	var realms := {}
	for r in ch.call(&"get_realms"):
		realms[int(r.id)] = r
	var here: Dictionary = setl.get(int(p.v.session.active_settlement_id), {})
	var vr := int(here.get("owner", 0))
	var line := "[probe] %s t=%s here=%s(%d,%d) realm=%s wars=%s" % [label, p.clock(), String(here.get("name","")), int(here.get("x",0)), int(here.get("z",0)), String((realms.get(vr,{}) as Dictionary).get("name","")), str((realms.get(vr,{}) as Dictionary).get("enemies",[]))]
	print(line)
	for a in ch.call(&"get_parties"):
		if String(a.get("kind","")) != "army":
			continue
		var g: Dictionary = setl.get(int(a.get("goal",0)), {})
		var d := Vector2(float(int(a.x) - int(here.get("x",0))), float(int(a.z) - int(here.get("z",0)))).length() / 16.0
		print("   army %d owner=%s troops=%d at(%d,%d) dist_here_m=%d goal=%s bubble=%s" % [int(a.id), String((realms.get(int(a.owner),{}) as Dictionary).get("name","")), int(a.troops), int(a.x), int(a.z), int(d), String(g.get("name","-")), str(a.get("in_bubble",false))])
	for s in setl.values():
		if bool(s.get("besieged", false)):
			print("   besieged: %s owner=%s" % [String(s.name), String((realms.get(int(s.owner),{}) as Dictionary).get("name",""))])

func _run() -> void:
	p = QP.new(self, "u_probe_war")
	var b: Dictionary = await p.boot("ruler", int(OS.get_environment("SEED")) if OS.get_environment("SEED") != "" else 11)
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b)); quit(1); return
	await p.frames(10)
	var ch: Object = p.v.session.chronicle
	var desk: DirectiveDesk = p.v.session.directive_desk()
	var setl := {}
	for s in ch.call(&"get_settlements"):
		setl[int(s.id)] = s
	var here: Dictionary = setl.get(int(p.v.session.active_settlement_id), {})
	print("[probe] realm_state ", JSON.stringify(desk.realm_state(0)))
	var opts := desk.options(0)
	var war_id := ""
	for o in opts:
		if String(o.id).begins_with("declare_war:"):
			var t: Dictionary = setl.get(int(o.target), {})
			var d := Vector2(float(int(t.x) - int(here.x)), float(int(t.z) - int(here.z))).length() / 16000.0
			print("[probe] option %s %s on=%s km_from_here=%.1f" % [o.id, o.label, str(o.enabled), d])
			if war_id == "" and bool(o.enabled):
				war_id = String(o.id)
	_dump("before")
	print("[probe] issue ", JSON.stringify(desk.issue(0, war_id)))
	_dump("declared")
	var clock := p.v.living_clock as LivingClock
	for h in 120:
		clock.advance_minutes(60)
		clock.flush_jobs()
		await p.frames(1)
		if h % 6 == 5:
			_dump("h+%d" % (h + 1))
	quit(0)
