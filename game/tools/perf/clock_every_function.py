# WIP tool: puts a clock (tools/perf/pf.gd) round every function that runs each frame; run from the tree's root, undone with git checkout -- game. Never commit its result.
import re,os,sys,hashlib,shutil
sys.stdout.reconfigure(encoding='utf-8')
G='game'; PF='(preload("res://tools/perf/pf.gd"))'
NAMES=re.compile(r'^(_process|_physics_process|tick\w*|_tick\w*|on_valley_tick|frame|begin_frame|encounter_tick|stand_tick|pump_streamer|apply_live_weather_to_scene|_dungeon_ahead_tick|_refresh_hud_if_dirty|_sync_district_banner|_sync_form_vfx|_build_valley_music_context|_is_any_modal_open|update_music_context|update_calendar_from_chronicle|_target_rows|town_edges_m|place_edges_m|_sync_wildlife_multimeshes|_combat|_move|_animate|_plan_edge|_sweep_targets|_sweep_substeps|_try_hit|_step_up|evaluate|set_pose|is_player_in_combat|get_lock_on_candidates|_resolve_parent_proximity_prompt|_sync_duelist|move_step|walk_step|_step\w*|step)$')
MORE=re.compile(r'^(interact_candidates|candidates|nearest|rehost_points|find|entrances_of|point_near|observers|shut_stall_near|stall_keeper_near|get_nearest_interactable|legacy_use|legacy_key_action|fight_on|pick_words|with_steal|key_use|interact_target|room_of|_figure_step|_nobody_sees|_hands_step|_face_step|sync_skin|_draw_person|pick|interact_prompt)$')
WHOLE=('road_life.gd','road_traffic.gd','road_life_view.gd','interact_pick.gd','valley_key_gate.gd','valley_first_hour.gd','voxel_rig.gd','figure_model.gd','stand_ins.gd','ai_voxel_models.gd','site_mouth_signs.gd','valley_siege_props.gd','valley_places.gd','valley_service.gd','town_prides.gd','valley_residents.gd','valley_economy_binding.gd','caravan_life.gd','horse_body.gd','wild_monsters.gd','region_pager.gd','settlement_entrances.gd','valley_site_dungeons.gd','crowd_rig.gd','encounter_actor.gd','voxel_model_mesher.gd','asset_cache.gd','valley_stories.gd','rig_animator.gd')
n=0;files=0
for d,ds,fs in os.walk(G):
    dn=d.replace('\\','/')
    if any(x in ('tests','tools','.godot','addons') for x in dn.split('/')): continue
    for f in fs:
        if not f.endswith('.gd'): continue
        p=dn+'/'+f; s0=open(p,encoding='utf-8',newline='').read(); nl='\r\n' if '\r\n' in s0 else '\n'; s=s0.replace('\r\n','\n')
        h=hashlib.md5(p.encode()).hexdigest()[:6]; out=[];pos=0;hit=0
        ms=list(re.finditer(r'^(static )?func (\w+)\((.*)\)( -> ([\w\[\], .]+))?:[^\n]*\n',s,re.M))
        for m in ms:
            nm=m.group(2)
            if not (NAMES.match(nm) or MORE.match(nm) or (f in WHOLE and nm not in ('_init',))): continue
            e=re.search(r'^\S',s[m.end():],re.M); body=s[m.end():m.end()+e.start()] if e else s[m.end():]
            if 'await' in body or not body.strip() or re.search(r':\s*\S',m.group(0).split(')')[-1].replace(':','',1) if False else ''): continue
            tail=m.group(0).rstrip('\n'); 
            if not re.search(r':\s*(#.*)?$',tail): continue
            args=m.group(3); ret=(m.group(5) or 'Variant').strip(); depth=0;cur='';parts=[]
            for ch in args:
                if ch in '([{': depth+=1
                if ch in ')]}': depth-=1
                if ch==',' and depth==0: parts.append(cur);cur=''
                else: cur+=ch
            if cur.strip(): parts.append(cur)
            call=', '.join(re.match(r'\s*(\w+)',x).group(1) for x in parts); nn=f'{nm}_z{h}'
            void= ret=='void'
            w=f"{m.group(1) or ''}func {nm}({args}){m.group(4) or ''}:\n\tvar zz: int = {PF}.a()\n\t"+('' if void else f"var rr: {ret} = ")+f"{nn}({call})\n\t{PF}.b(\"{f[:-3]}:{nm}\", zz)\n"+('' if void else '\treturn rr\n')+"\n\n"
            be=m.end()+e.start() if e else len(s)
            out.append(s[pos:m.start()]+w+m.group(0).replace('func '+nm+'(','func '+nn+'(',1)+re.sub(r'\bsuper\(','super.'+nm+'(',s[m.end():be])); pos=be; hit+=1
        if hit:
            s=''.join(out)+s[pos:]; open(p,'w',encoding='utf-8',newline='').write(s.replace('\n',nl)); n+=hit; files+=1
p='game/rig/voxel_rig.gd'; t=open(p,encoding='utf-8',newline='').read()
assert t.count('"voxel_rig:set_pose"')==1
t=t.replace('"voxel_rig:set_pose"','"set_pose<"+zz_who(self)')+'''
static func zz_who(r: Node) -> String:
	var p := r.get_parent()
	while p != null and p.get_script() == null:
		p = p.get_parent()
	return (p.get_script() as Script).resource_path.get_file() if p != null else "-"
'''
open(p,'w',encoding='utf-8',newline='').write(t)
print(n,'functions in',files,'files')
