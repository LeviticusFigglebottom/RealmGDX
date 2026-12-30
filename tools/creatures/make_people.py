"""Writes data/monsters/people.json: who the human foes are, what they wear and hold (game/world/dungeons/person_foe.gd).
Run from the root of the repository: python tools/creatures/make_people.py. It fails if a look has no coat in data/creatures."""
import json
# materials: hexes lit -> dark
M=dict(
 black_steel=["#5a5c62","#3e4046","#2a2b30","#1a1a1e"], grey_steel=["#9a9ca0","#707276","#505256","#36373a"], gold=["#c79a3e","#94702a","#634a1c"], bronze=["#a8793f","#7d572b","#53391c"],
 blood=["#7e2222","#621a1b","#481414","#320e0f"], wine=["#5a2030","#451824","#33121b","#240d13"], sea=["#2f5668","#25434f","#1b323c","#13232a"], navy=["#2f3d5a","#253047","#1b2335","#131826"], moss=["#56603a","#444c2e","#333a23","#242918"],
 rust=["#7a4a2a","#5f3920","#452918","#301c11"], sand=["#c0a064","#9a7f4e","#745f3a","#524328"], indigo=["#33427a","#28345f","#1d2646","#141a31"], soot=["#3a3633","#2b2826","#1e1c1b","#141312"], bone=["#d6c9a8","#b3a686","#8b8066","#665d4a"],
 sail=["#b9b09a","#958d79","#706a5a","#4e4a3f"], oil=["#5d5a36","#49472b","#363420","#252416"], grey=["#6e6a64","#565350","#403e3b","#2d2b29"], brown=["#6b4c34","#543b28","#3e2b1e","#2b1e15"], green=["#2f5a3c","#25472f","#1b3423","#132519"], purple=["#45305e","#35254a","#271b37","#1a1226"], white=["#cfc8b8","#a8a294","#7f7a70","#5a564f"], fur=["#6a5a48","#524537","#3c3228","#29221b"], blackfur=["#3c3836","#2b2826","#1e1c1b","#131211"])
CLOTH,WOOD,METAL=7,3,4
BY_NAME={"queen"}      # no coat of a band: only a record that asks for it by name wears it (rec.look_as)
def kit(pieces, over=None, wide=False, surf=None, **ramps):
    assert not set(ramps)-{"tunic","trous","boot","glove","belt","hat","rag","trim","over_","iron","mail","latten","metal","sash_cloth","padding","fur"}, ramps
    k=dict(pieces=pieces, ramps={r:[M[c], (surf or {}).get(r, METAL if r in("iron","latten","metal","mail") else WOOD if r in("boot","belt","glove","leather") else CLOTH)] for r,c in ramps.items()})
    if over: k["over"]=over
    if wide: k["wide_sleeve"]=True
    return k
def P(kit, weapon, hat="", shield="", tier="steel", person=None, acc=None, sculpt=None, scale=1.0, shield_tier=None, **kw):
    a=dict(acc or {}); a["hat"]=hat
    d=dict(kit=kit, weapon=weapon, tier=tier, acc=a, person=person or {}, sculpt=sculpt or {})
    assert not set(kw)-{"off"}, kw
    if shield: d["shield"]=shield
    if scale!=1.0: d["scale"]=scale
    d.update(kw); return d
L="leather"; B=dict(boots=2)
def j(**k): return dict(k)
sealed=dict(sealed=True, masked=True)
S={}
S["bandit"]=dict(
 footpad=P(kit(j(boots=2,cord=True,half_mask=True),tunic="brown",trous="grey",hat="moss",rag="rust"),"flanged_mace","hood",tier="iron",person=dict(culture="hearthfolk",wealth="poor")),
 cutter=P(kit(j(boots=2,jerkin="gear_hide",bracers="gear_hide",cord=True),tunic="rust",trous="brown"),"battle_axe","",tier="iron",sculpt=dict(hair_style="bald",beard="full"),person=dict(culture="fjordfolk")),
 poacher=P(kit(j(boots=2,jerkin="gear_leather",mantle="gear_moss",hood_roll=True),tunic="moss",trous="brown",hat="moss"),"ash_spear","cap",tier="iron",person=dict(culture="hedgefolk"),acc=dict(feather=True)),
 highwayman=P(kit(j(boots=3,half_mask=True,sash=True),over="coat",tunic="white",trous="soot",over_="navy",hat="soot",rag="soot",sash_cloth="blood"),"arming_sword","tricorne",person=dict(wealth="wealthy"),acc=dict(feather=True)),
 baron=P(kit(j(boots=3,arms="mail",mail_collar=True,mail_shirt=True,spaulder_r=2,spaulder_l=2),over="fur_cloak",tunic="wine",trous="soot",over_="wine",fur="fur",hat="gold",metal="gold"),"bastard_longsword","circlet",person=dict(wealth="noble",age_band="elder",culture="imperial"),acc=dict(crown=True),sculpt=dict(scar=True,beard="full",hair_style="long"),scale=1.05))
S["deserters"]=dict(
 pikeman=P(kit(j(boots=2,arms="quilt",cord=True),tunic="sail",trous="brown",padding="sail"),"halberd","helmet",tier="iron",person=dict(culture="imperial",role="guard")),
 swordsman=P(kit(j(boots=2,arms="quilt",mail_sleeve=True,mail_collar=True,badge=True),tunic="navy",trous="grey"),"arming_sword","mail_coif",shield="heater_shield",tier="iron",person=dict(culture="imperial",role="guard")),
 axeman=P(kit(j(boots=2,arms="quilt",bracers="gear_leather"),tunic="brown",trous="grey",hat="grey"),"battle_axe","",tier="iron",person=dict(culture="fjordfolk"),sculpt=dict(beard="full",scar=True)),
 captain=P(kit(j(boots=3,arms="mail",mail_collar=True,mail_shirt=True,sash=True,spaulder_r=2,spaulder_l=2,greaves=True),over="cloak",tunic="blood",trous="soot",over_="blood",hat="blood",metal="gold"),"bastard_longsword","nasal_helm",person=dict(wealth="wealthy",culture="imperial"),sculpt=dict(eyepatch=True)))
S["raiders"]=dict(
 veiled=P(kit(j(boots=2,sash=True,half_mask=True),over="wrap_coat",tunic="sand",trous="brown",over_="sand",hat="indigo",rag="indigo",sash_cloth="blood"),"falchion","wrap",person=dict(culture="wellfolk"),sculpt=dict(always_mask=True)),
 lancer=P(kit(j(boots=2,sash=True,half_mask=True),over="wrap_coat",tunic="white",trous="sand",over_="white",hat="blood",rag="blood",sash_cloth="sand"),"ash_spear","wrap",person=dict(culture="steppe_riders"),sculpt=dict(always_mask=True)),
 bareheaded=P(kit(j(boots=2,sash=True,bracers="gear_leather"),tunic="rust",trous="sand",sash_cloth="indigo",hat="indigo"),"battle_axe","kerchief",person=dict(culture="wellfolk"),sculpt=dict(beard="full")),
 chief=P(kit(j(boots=3,sash=True,mail_collar=True,arms="mail"),over="cloak",tunic="white",trous="sand",over_="sea",hat="white",metal="gold",sash_cloth="gold"),"falchion","plumed_wrap",shield="buckler",person=dict(culture="wellfolk",wealth="noble"),sculpt=dict(beard="goatee"),scale=1.03))
S["pirates"]=dict(
 rigger=P(kit(j(boots=1,sash=True),tunic="white",trous="sea",hat="blood",sash_cloth="blood",trim="blood"),"falchion","kerchief",person=dict(culture="fenfolk")),
 mate=P(kit(j(boots=2,jerkin="gear_leather",sash=True),tunic="sail",trous="navy",hat="soot",sash_cloth="gold"),"battle_axe","kerchief",person=dict(culture="canopy_kin"),sculpt=dict(beard="full",eyepatch=True)),
 harpooner=P(kit(j(boots=2,bracers="gear_hide",cord=True),tunic="sea",trous="sail",hat="grey"),"ash_spear","",person=dict(culture="canopy_kin"),acc=dict(tattoo=2),sculpt=dict(hair_style="bald")),
 captain=P(kit(j(boots=3,sash=True),over="coat",tunic="white",trous="soot",over_="blood",hat="soot",trim="gold",metal="gold",sash_cloth="gold"),"falchion","tricorne",person=dict(wealth="wealthy"),acc=dict(feather=True),sculpt=dict(beard="forked",hair_style="long"),scale=1.03))
S["smugglers"]=dict(
 boatman=P(kit(j(boots=3,cord=True),tunic="oil",trous="brown",hat="oil"),"ash_spear","hood",person=dict(culture="fenfolk")),
 carrier=P(kit(j(boots=2,jerkin="gear_hide"),tunic="brown",trous="grey",hat="brown"),"flanged_mace","cap",person=dict(culture="fenfolk"),acc=dict(back="sack"),sculpt=dict(stout=0.8,beard="short")),
 lookout=P(kit(j(boots=2,half_mask=True),over="cloak",tunic="grey",trous="soot",over_="soot",hat="soot",rag="soot"),"rondel_dagger","hood",person=dict(sex="f"),sculpt=dict(always_mask=True)),
 leader=P(kit(j(boots=3,sash=True,bracers="gear_leather"),over="cloak",tunic="white",trous="brown",over_="green",sash_cloth="rust",metal="gold"),"arming_sword","",person=dict(sex="f",wealth="wealthy"),sculpt=dict(hair=["#9a4426","#73301a","#4d1f11","#331509"],hair_style="long")),
 # no coat of the band: the queen of the smugglers herself, whom a record asks for by name (rec.look_as)
 queen=P(kit(j(boots=3,sash=True,bracers="gear_leather",jerkin="gear_leather"),over="coat",tunic="white",trous="soot",over_="oil",trim="gold",sash_cloth="blood",metal="gold"),"falchion","",person=dict(sex="f",wealth="wealthy",culture="fenfolk"),sculpt=dict(eyepatch=True,scar=True,hair=["#8d8a83","#6b6862","#4b4945","#33312e"],hair_style="long")))
S["grave_robbers"]=dict(
 digger=P(kit(j(boots=3,cord=True),over="leather_apron",tunic="grey",trous="brown",over_="brown",hat="soot"),"flanged_mace","cap",tier="iron",person=dict(wealth="poor"),acc=dict(back="spade"),sculpt=dict(beard="short")),
 boy=P(kit(j(boots=2),tunic="brown",trous="grey",hat="grey"),"rondel_dagger","hood",person=dict(age_band="youth",wealth="poor"),off="lantern"),
 prybar=P(kit(j(boots=2,jerkin="gear_hide"),tunic="purple",trous="soot"),"flanged_mace","",tier="iron",person=dict(wealth="poor"),sculpt=dict(hair_style="long",scar=True)),
 leader=P(kit(j(boots=3),over="coat",tunic="soot",trous="soot",over_="soot",hat="soot",trim="blood"),"rondel_dagger","beak_mask",person=dict(wealth="wealthy"),sculpt=dict(masked=True),off="lantern",scale=1.03))
S["wreckers"]=dict(
 gaffer=P(kit(j(boots=3,cord=True),over="cloak",tunic="grey",trous="soot",over_="sea",hat="sea"),"ash_spear","hood",person=dict(culture="fjordfolk",wealth="poor")),
 coatman=P(kit(j(boots=3),over="coat",tunic="sail",trous="sea",over_="oil",hat="sea"),"battle_axe","cap",tier="iron",person=dict(culture="fjordfolk"),sculpt=dict(beard="full")),
 billwoman=P(kit(j(boots=2,cord=True,bracers="gear_hide"),tunic="sea",trous="grey",hat="rust"),"falchion","kerchief",tier="iron",person=dict(sex="f",culture="fenfolk")),
 keeper=P(kit(j(boots=3,mantle="gear_undyed"),over="cloak",tunic="grey",trous="soot",over_="grey"),"spell_staff","",person=dict(age_band="elder",culture="fjordfolk"),off="lantern",sculpt=dict(hair=["#dcd8cc","#b8b4a8","#8c887e","#66635b"],beard="long",hair_style="long"),scale=1.03))
S["serpent_cult"]=dict(
 knife=P(kit(j(boots=1,cord=True),wide=True,tunic="green",trous="green",hat="green",trim="gold",iron="bronze"),"rondel_dagger","serpent_mask",person=dict(role="priest"),acc=dict(garb="robe"),sculpt=dict(masked=True)),
 guard=P(kit(j(boots=1,cord=True,spaulder_r=1,spaulder_l=1),tunic="sand",trous="sand",hat="sand",trim="gold",iron="bronze"),"ash_spear","serpent_mask",person=dict(role="priest"),acc=dict(garb="robe"),sculpt=dict(masked=True)),
 asp=P(kit(j(boots=1,cord=True),wide=True,tunic="moss",trous="green",hat="moss",trim="gold"),"rondel_dagger","hood",person=dict(role="priest",sex="f"),acc=dict(garb="robe",tattoo=2)),
 leader=P(kit(j(boots=1,cord=True,mantle="gear_latten"),wide=True,tunic="wine",trous="wine",hat="wine",trim="gold",iron="gold"),"spell_staff","serpent_crown",person=dict(role="priest",wealth="noble"),acc=dict(garb="robe"),sculpt=dict(masked=True),scale=1.05))
S["bone_cult"]=dict(
 reaper=P(kit(j(boots=1,cord=True),wide=True,tunic="soot",trous="soot",hat="soot",trim="bone"),"battle_axe","skull_mask",person=dict(role="priest"),acc=dict(garb="robe"),sculpt=dict(masked=True)),
 digger=P(kit(j(boots=2,cord=True),tunic="grey",trous="soot",hat="grey",trim="bone"),"flanged_mace","skull_mask",person=dict(role="priest"),acc=dict(garb="robe"),sculpt=dict(masked=True)),
 novice=P(kit(j(boots=1,cord=True),wide=True,tunic="brown",trous="brown",hat="brown",trim="bone"),"rondel_dagger","hood",person=dict(role="priest",age_band="youth"),acc=dict(garb="robe",tattoo=3)),
 leader=P(kit(j(boots=1,cord=True,mantle="gear_bone"),wide=True,tunic="purple",trous="soot",hat="soot",trim="bone"),"spell_staff","antler_skull",person=dict(role="priest",wealth="noble"),acc=dict(garb="robe"),sculpt=dict(sealed=True,masked=True),scale=1.06))
hh=dict(boots=1,plate=True,arms="mail",spaulder_r=2,spaulder_l=2)
S["tyrant_guard"]=dict(
 halberdier=P(kit(dict(hh),tunic="soot",trous="soot",boot="black_steel",glove="black_steel",iron="black_steel",hat="black_steel",mail="soot",latten="gold",metal="gold"),"halberd","great_helm",person=dict(culture="imperial"),sculpt=sealed,scale=1.03),
 shieldman=P(kit(dict(hh),tunic="soot",trous="soot",boot="black_steel",glove="black_steel",iron="black_steel",hat="black_steel",mail="soot",latten="gold",metal="gold"),"arming_sword","great_helm",shield="kite_shield",person=dict(culture="imperial"),sculpt=sealed,scale=1.03),
 serjeant=P(kit(dict(hh),over="tabard",tunic="soot",trous="soot",over_="blood",trim="gold",boot="black_steel",glove="black_steel",iron="black_steel",hat="black_steel",mail="soot",latten="gold",metal="gold"),"lucerne_warhammer","great_helm",person=dict(culture="imperial"),sculpt=sealed,scale=1.05),
 tyrant=P(kit(dict(hh),over="fur_cloak",tunic="blood",trous="soot",over_="blood",fur="blackfur",boot="black_steel",glove="black_steel",iron="black_steel",hat="gold",mail="soot",latten="gold",metal="gold"),"great_dane_axe","tyrant_helm",person=dict(culture="imperial",wealth="noble"),sculpt=sealed,scale=1.16))
S["smugglers"]["queen"].update(by_name=True, line=True, ends=["taken_out","sinks"])      # her chain and her rope (game/creatures/hand_line.gd), and the two ways she goes
for sp in S.values():
    for r in sp.values():
        k=r["kit"]["ramps"]
        if "over_" in k: k["over"]=k.pop("over_")
doc=dict(format="realm-monster-people",schema_version=1,doc="Human foes on the people's own figures (game/world/dungeons/person_foe.gd). species -> look (the coat names of data/creatures/<species>.json, so a leader is a leader in both) -> who he is (person: NpcAssembler.look_for), what he wears (kit: FigureSpec's pieces, with his own colour ramps, lit to dark, and a surface), accessories, face (sculpt), and what he holds (combat archetypes; `prop`/`off` from ai_props). A species or look with no row keeps its creature-kit body.",species=S)
json.dump(doc,open('data/monsters/people.json','w',encoding='utf8',newline='\n'),indent=1,ensure_ascii=False)
s=open('data/packs/registries.json',encoding='utf8').read()
if 'monsters.people' not in s:
    a='''  {
   "id": "monsters.species",
'''; assert s.count(a)==1
    s=s.replace(a,'''  {
   "id": "monsters.people",
   "match": "monsters/people.json",
   "collections": []
  },
'''+a); open('data/packs/registries.json','w',encoding='utf8',newline='\n').write(s)
import os
for sp,l in S.items():
    c=json.load(open('data/creatures/%s.json'%sp,encoding='utf8'))
    assert set(l)-BY_NAME==set(c['coats']),(sp,set(l)^set(c['coats']))
print(sum(len(v) for v in S.values()),'looks')
