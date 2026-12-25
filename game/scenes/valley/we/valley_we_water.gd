class_name ValleyWeWater
extends Node
## The open country's river as the weather has it (cloud WE; docs/cloud/we/water.md). WeatherActs.river01 is the height, saved with
## the weather; RegionPager.set_river is the one place the drawn water, the depth and the pull are set from it. This node carries
## the one to the other, and says what the river is: one word at its bank for each state it is in, one when it first takes a
## swimmer along, and why the horse balks. Belorgard's river and pond keep their level.
## Nothing here is saved. A load puts the river where its save has it at once; else it rises and falls a little at a time.

const RegionWater := preload("res://world/region/region_water.gd")
const NODE_NAME := "ValleyWeWater"
const TICK_S := 0.1
const EASE_S := 0.02                 # of the whole height in a second
const LEAP := 0.05                   # farther off than this (two hours of rain) the clock has leapt, a night slept: no slow rise
const BANK_M := 4.0
const BALK_S := 25.0

var host: Node = null
var level := -1.0                    # the height the world stands at now, 0..1; -1: not set yet
var last_word := ""
var said: Array[String] = []         # what was said, newest last (tests)
var _accum := TICK_S
var _told := {}                      # word -> the day it was last said
var _state_said := ""
var _balk_in := 0.0


static func of(p_host: Node) -> ValleyWeWater:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME) as ValleyWeWater if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd of:29")
	if n != null:
		return n
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd of:31")
	n = ValleyWeWater.new()
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd of:32")
	n.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd of:33")
	n.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd of:34")
	p_host.add_child(n)
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd of:35")
	n.tick(0.0)
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd of:36")
	return n


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	return host.get(&"session") as ValleySession if host != null and is_instance_valid(host) else null


func _region() -> RegionPager:
	var zzt := Time.get_ticks_usec()
	var w := host.get(&"world") as ValleyWorld if host != null and is_instance_valid(host) else null
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _region:45")
	return w.region if w != null else null


## A journey was opened: its river stands where its save has it, and its words are new.
func on_loaded() -> void:
	var zzt := Time.get_ticks_usec()
	level = -1.0
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd on_loaded:51")
	_told = {}
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd on_loaded:52")
	_state_said = ""
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd on_loaded:53")
	_balk_in = 0.0
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd on_loaded:54")
	tick(0.0)


func _physics_process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _physics_process:59")
	if _accum < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _physics_process:61")
	tick(_accum)
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _physics_process:62")
	_accum = 0.0


func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd tick:67")
	var rg := _region()
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd tick:68")
	if s == null or rg == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd tick:70")
	var want := WeatherActs.river01(s)
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd tick:71")
	if want != level:
		level = want if level < 0.0 or absf(want - level) > LEAP else move_toward(level, want, EASE_S * dt)
		var w := WeatherActs.river_ways(level)
		rg.set_river(float(w["rise"]), float(w["quick"]), float(w["silt"]))
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd tick:75")
	_balk_in = maxf(0.0, _balk_in - dt)
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd tick:76")
	if not bool(host.get(&"_ready_done")) or bool(host.get(&"_in_dungeon")):
		return
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd tick:78")
	var a := host.get(&"player_actor") as RigActor
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd tick:79")
	if a != null and is_instance_valid(a):
		_say_what_it_is(s, rg, a)


func _say_what_it_is(s: ValleySession, rg: RegionPager, a: RigActor) -> void:
	var zzt := Time.get_ticks_usec()
	var hb := a.carrier as HorseBody if a.carrier is HorseBody else null
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _say_what_it_is:85")
	if hb != null and hb.refusal == &"water" and hb.balked in [&"wide", &"flood"] and _balk_in <= 0.0:
		_balk_in = BALK_S
		_say("horse_" + String(hb.balked))
		_state_said = String(WeatherActs.river_state(s))       # that says it all
		return
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _say_what_it_is:90")
	var p := a.global_position
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _say_what_it_is:91")
	if maxf(absf(p.x), absf(p.z)) <= RegionDesign.HALF_B or RegionWater.share(p.x, p.z, rg.design) <= 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _say_what_it_is:93")
	var st := String(WeatherActs.river_state(s))
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _say_what_it_is:94")
	@warning_ignore("integer_division")
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _say_what_it_is:95")
	var day := s.weather_sim.current_tick / 1440
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _say_what_it_is:96")
	if a.is_swimming and st != "low" and int(_told.get("carried", -1)) != day:
		_told["carried"] = day
		_say("carried")
	elif st != _state_said and int(_told.get(st, -1)) != day and rg.design._query_river_info(p.x, p.z).x < BANK_M:
		_state_said = st
		_told[st] = day
		_say(st)


func _say(key: String) -> void:
	var zzt := Time.get_ticks_usec()
	last_word = ValleyRoadTravel.word("river_" + key)
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _say:107")
	said.append(last_word)
	zzt = LoadTrace.zz(zzt, "valley_we_water.gd _say:108")
	ValleyRoadTravel.of(host)._toast(last_word)
