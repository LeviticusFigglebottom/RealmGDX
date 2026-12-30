import json
SK={'forecourt':{"wall":["drock","rough"],"floor":"dirt","niches":0},'nave':{"wall":["sbasalt","ashlar"],"niches":2},'chapel':{"wall":["dplaster","plaster"]},'last_stair':{"wall":["dcobble","cobble"],"floor":"flag","niches":0},'rise':{"wall":["sashlar","ashlar"],"floor":"flag","niches":0},'draughts':{"wall":["sashlar","ashlar"],"niches":0},'king':{"wall":["sbasalt","ashlar"],"niches":3},'foot':{"wall":["ddirt","dirt"],"floor":"plank","niches":0},'low':{"wall":["dcobble","cobble"],"floor":"dirt","niches":3},'near':{"wall":["drock","rough"],"floor":"rock","niches":0},'gully':{"wall":["drock","rough"],"floor":"rock","niches":0},'far':{"wall":["drock","rough"],"floor":"rock","niches":0},'robbers':{"wall":["ddirt","dirt"],"floor":"dirt","niches":0},'well':{"wall":["sashlar","ashlar"],"niches":0},'burial':{"wall":["ddirt","dirt"],"floor":"dirt","niches":0},'work':{"wall":["sbrick","brick"],"floor":"plank","niches":0},'groom':{"wall":["ddirt","dirt"],"floor":"dirt","niches":0},'hoard':{"wall":["dplaster","plaster"],"niches":0},'work_stair':{"wall":["sbrick","brick"],"floor":"plank","niches":0}}
def R(at,half,fl,ceil,shape,role,purpose,label,**k):
    return dict(at=at,half=half,floor=fl,ceil=ceil,shape=shape,role=role,purpose=purpose,label=label,bare=True,**k)
def F(col,e,**k): return dict(fill=[col,e],**k)
L0={"name":"the hall of the procession","size":[930,204,680],"entry":"forecourt","exit":"last_stair","rooms":{
 "forecourt":R([120,110],[104,80],104,60,"rect","entrance","forecourt","the forecourt",light=F("b8cae6",2.4,sky=[[120,110,56]])),
 "nave":R([500,110],[240,72],96,84,"hall","hall","processional","the way of the bearers",features=["pillar_rows"],light=F("4a5a78",0.5,fires=[[716,66],[716,154]])),
 "chapel":R([850,110],[64,64],96,92,"round","lever","seal_wheel","the bearers' chapel",light=F("c8b48c",1.5)),
 "last_stair":R([850,270],[52,50],96,52,"rect","stair_down","deeper_passage","the stair under the chapel",light=F("a08058",1.6)),
 "rise":R([130,602],[58,48],56,52,"rect","stair_down","entry_passage","the last rise",light=F("7c98b4",1.6)),
 "draughts":R([130,430],[100,100],56,80,"cross","lever","seal_wheel","the hall of draughts",light=F("8fb4dc",2.0)),
 "king":R([500,430],[212,208],24,112,"octagon","boss","chieftain_tomb","the king's hall",steps={"side":"w","rise":32},features=["throne_tomb"],light=F("b06a3a",0.65,fires=[[474,398],[474,462]])),
 },"edges":[
 {"a":"forecourt","b":"nave","w":52,"h":48},
 {"a":"forecourt","b":"nave","w":36,"h":44,"at_a":54,"at_b":54,"loop":True},
 {"a":"nave","b":"chapel","w":52},
 {"a":"chapel","b":"last_stair","kind":"lever_gate","w":52,"lock":{"id":"lock0","kind":"lever","key":"chapel"}},
 {"a":"rise","b":"draughts","w":52,"at_a":-20,"at_b":-20},
 {"a":"rise","b":"draughts","w":36,"h":44,"at_a":34,"at_b":34,"loop":True},
 {"a":"draughts","b":"king","kind":"door","w":52,"lock":{"id":"lock1","kind":"seal","key":"draughts"}},
 {"a":"draughts","b":"forecourt","kind":"oneway","from":"draughts","w":40,"at_b":10}],
 "views":[{"kind":"window","from":"nave","to":"king","lo":[470,106,178],"hi":[530,142,228]}]}
L1={"name":"the grave deeps","size":[1010,168,640],"entry":"foot","exit":"work_stair","rooms":{
 "foot":R([72,110],[50,50],88,52,"rect","stair_up","entry_passage","the foot of the stair",light=F("806a50",0.7)),
 "low":R([260,110],[112,90],88,48,"rect","room","ancestor_shelf","the low hall",features=["pillars"],light=F("5e7a58",0.9,fires=[[170,30]])),
 "near":R([470,110],[60,100],88,72,"rect","lever","seal_wheel","the near bank",light=F("5f8094",1.9)),
 "gully":R([574,110],[44,98],16,56,"rect","room","collapsed_niche","the bottom of the drop",light=F("4f86a0",2.4)),
 "far":R([690,110],[72,100],88,72,"rect","room","offering_hall","the far bank",light=F("6f8ca0",1.8,fires=[[640,28],[640,192]])),
 "robbers":R([410,340],[44,38],56,48,"rect","reward","collapsed_niche","the robbers' hole",light=F("c08a50",1.4)),
 "well":R([880,150],[64,64],24,136,"round","room","offering_hall","the round well",light=F("b8d0f0",2.4,sky=[[880,150,22]])),
 "burial":R([820,330],[144,84],24,64,"rect","set_piece","horse_burial","the horses' grave",light=F("a8946a",1.7,sky=[[800,330,30]])),
 "work":R([540,500],[96,112],24,56,"rect","room","grave_goods","the gravewright's shop",light=F("b07c50",1.25,fires=[[470,420]])),
 "hoard":R([830,530],[66,60],24,56,"octagon","reward","grave_hoard","the bearers' hoard",light=F("c89a50",1.3)),
 "groom":R([628,330],[26,32],24,46,"rect","secret","horse_burial","the groom's place",light=F("a8845a",1.2)),
 "work_stair":R([300,500],[52,50],24,52,"rect","stair_up","deeper_passage","the bearers' stair",light=F("a05c38",1.8)),
 },"edges":[
 {"a":"foot","b":"low","w":52},
 {"a":"low","b":"near","w":52},
 {"a":"far","b":"near","kind":"bridge","w":48,"drop":72,"lock":{"id":"lock2","kind":"lever","key":"near"}},
 {"a":"gully","b":"robbers","side_a":"s","side_b":"e","w":36},
 {"a":"robbers","b":"low","side_a":"w","side_b":"s","w":36},
 {"a":"far","b":"well","side_a":"e","at_a":-72,"side_b":"e","via":[[980,38],[980,150]],"w":48},
 {"a":"well","b":"burial","side_a":"s","side_b":"n","at_b":60,"w":52},
 {"a":"burial","b":"work","side_a":"s","at_a":-100,"side_b":"e","at_b":-40,"w":52},
 {"a":"burial","b":"hoard","kind":"door","side_a":"s","at_a":10,"side_b":"n","w":40,"h":44},
 {"a":"work","b":"work_stair","w":52},
 {"a":"hoard","b":"work","side_a":"w","side_b":"e","at_b":76,"at_a":40,"w":36},
 {"a":"near","b":"robbers","side_a":"s","at_a":-40,"side_b":"n","at_b":20,"w":36},
 {"a":"burial","b":"groom","side_a":"w","side_b":"e","w":36,"h":40,"secret":{"id":"sec0","room":"groom","tell":"draught"}}],
 "voids":[{"lo":[538,16,14],"hi":[610,156,206]}],
 "views":[{"kind":"window","from":"far","to":"well","lo":[756,96,138],"hi":[826,126,162]}]}
P={"fire.out":"Strike a light to it","fire.torch":"Light it from your torch","sign":"Look at the bearers","lever.down":"Pull the shutter down"}
T={"gust":"The draught takes that flame as soon as it stands."}
def Z(id,room,order,name,intro,solved,at,frieze=None,gusts=(),shut=0,text=""):
    h={"prompts":P,"told":T,"at":at}
    if frieze: h["frieze"]=frieze
    return {"id":id,"hands":h,"room":room,"family":"bearers_fires","params":{"n":len(order),"order":order,"gusts":[list(g) for g in gusts]},"start":[0]*(len(order)+shut),
      "name":name,"intro":intro,"solved":solved,"clues":[{"slot":"order","text":text}]}
KB=[(640,330,662,330,"w",18),(430,290,430,268,"s",36),(430,570,430,592,"n",48),(640,530,662,530,"w",60)]      # the king's bowls: bowl, bearer, side, height
def hand(b):
    _,_,x,z,s,tall=b; w=5+tall//12+5; dx,dz={"w":(-1,0),"s":(0,1),"n":(0,-1),"e":(1,0)}[s]
    return [x+dx*w,tall+2,z+dz*w]
SH={
 "forecourt":[["skull",208,70,"w",42],["skull",208,150,"w",42],["stone",176,46,"w",40],["stone",150,40,"s",30],["stone",186,176,"w",34],["stone",62,40,"s",26],
   ["harness",120,180,"n"],["mound",34,60,16,10,"ddirt"],["mound",46,44,9,6,"drock"],["wax",196,84],["wax",197,138]],
 "nave":[["bearer",x,z,"s" if z<110 else "n",tall,1] for x,tall in ((352,22),(450,46),(600,54),(690,62)) for z in (52,168)]
   +[["runner",266,96,738,124]]+[["cloth",x,z,"s" if z<110 else "n",70,9,44] for x in (400,525,645) for z in (39,180)]+[["wax",x,z] for x in (368,466,616) for z in (62,158)],
 "chapel":[["inlay",x,z,850,110] for x,z in ((878,88),(878,132),(850,170),(790,110))]+[["crown",850,110,62,20],["wax",900,96],["wax",899,126],["wax",812,84]],
 "last_stair":[["stair",850,270,"n"],["bearer",816,304,"n",36,1],["bearer",884,304,"n",36,1],["coil",884,242],["wax",816,284],["wax",884,284]],"rise":[["stair",130,602,"w"],["stone",92,572,"e",38],["wax",92,630],["wax",168,566]],"foot":[["stair",72,110,"e"],["coil",36,76],["wax",38,144],["block",28,0,128,60,6,152,"dplank"],["block",30,6,130,48,12,150,"dplank"]],"groom":[["straw",628,308,"s"],["scratched",628,297,"s",32],["dead",614,342],["harness",628,354,"n"]],"work_stair":[["stair",300,500,"e"],["coffin",266,470,"s",3],["coil",264,536],["wax",336,536]],
 "draughts":[["cloth",226,392,"w",60,9,40],["cloth",226,468,"w",60,9,40],["blown",206,404,"s"],["stone",162,340,"s",36],["coil",176,520],["drift",130,352,"s",54],["drift",196,470,"s",44],["drift",92,520,"s",40],["ragged",168,331,"s",62,34],["ragged",92,331,"s",62,34],["blown",168,516,"s"]],
 "low":[["dead",226,128],["dead",352,70],["wax",160,36],["wax",356,186],["coil",240,142],["stone",160,176,"e",36],["cloth",368,64,"w",40,9,30]],
 "gully":[["wreck",574,60,"s",70],["mound",552,186,10,6,"bone"],["fallen",592,150,"n",40],["dead",560,40]],
 "far":[["wheel",738,170,"w",26],["coil",740,130],["stone",748,34,"w",40],["stone",748,58,"w",32],["wax",736,82],["cloth",690,14,"s",60,9,40],["cloth",650,14,"s",60,9,40],["block",694,0,188,718,18,204,"cstone"],["block",696,18,190,716,20,202,"dcobble"],["block",664,0,146,690,14,158,"cstone"],["block",704,0,146,716,26,158,"sashlar"],["block",722,2,150,726,4,190,"iron"],["harness",640,202,"n"]],
 "robbers":[["block",372,0,312,386,10,324,"dplank"],["coil",404,368],["wax",376,340],["block",424,0,346,452,2,364,"straw"],["blanket",424,346,452,364],["block",444,3,346,452,5,364,"linen"]],
 "well":[["cage",880,150,40],["drip",880,150,9,30],["wax",836,130],["wax",838,172],["wax",922,176],["stone",846,192,"n",36]],
 "burial":[["wagon",880,388,"w"]]+[["horse",x,z,"w"] for x in (808,752) for z in (372,404)]
   +[["skull",690,257,"s",42],["skull",740,257,"s",42],["stone",940,290,"w",40],["stone",944,320,"w",30],["cloth",820,249,"s",58,9,40],["wax",930,404],["harness",900,262,"s"]],
 "work":[["coffin",464,446,"e",3],["coffin",464,556,"e",2],["coffin",464,592,"e",1],["coffin",606,596,"e",0],["cage",540,470,30],["block",560,0,392,612,13,406,"dplank"],["block",564,13,394,580,16,402,"dtimber"],["block",596,13,396,606,18,400,"iron"],["block",452,0,476,464,20,520,"dplank"],["block",452,20,480,462,28,514,"dtimber"],["coil",590,416]],
 "hoard":[["block",812,0,512,848,8,528,"cstone"],["block",809,8,509,851,11,531,"sashlar"],["mound",790,508,12,9,"gold"],["mound",872,514,14,11,"gold"],["cloth",830,593,"n",50,9,34],["skull",776,481,"s",42],["skull",884,481,"s",42],["wax",812,540],["wax",850,540]],
 "king":[["runner",352,416,470,444],["runner",530,416,600,444],["cloth",420,226,"s",92,9,44],["cloth",560,226,"s",92,9,44],["cloth",420,634,"n",92,9,44],["cloth",560,634,"n",92,9,44],["block",632,0,394,640,88,466,"dplaster"],["block",604,0,404,632,4,456,"sashlar"],["block",620,4,410,632,34,450,"sashlar"],["block",628,0,366,640,74,378,"sashlar"],["block",628,0,482,640,74,494,"sashlar"]]
   +[["bowl",x,z] for x,z,*_ in KB]+[["bearer",bx,bz,s,tall,0] for _,_,bx,bz,s,tall in KB],
}
GL={
 "forecourt":[[214,30,110,"ffb468",2.2,7],[120,52,110,"dfeaff",6.0,12],[150,30,60,"cfdcf0",2.2,8],[130,30,160,"cfdcf0",2.0,8]],
 "nave":[[730,34,110,"ffb060",3.0,10],[500,20,190,"ff9a50",2.0,6]],
 "chapel":[[850,30,196,"ffb468",5.0,9]],
 "near":[[470,40,110,"8fb8d8",2.2,9],[500,44,56,"cfe2ff",3.0,6],[500,44,164,"cfe2ff",3.0,6],[522,34,110,"a8d0f0",1.6,6]],
 "gully":[[600,30,196,"ffb060",2.2,8],[574,60,110,"8fc4e0",2.4,10]],
 "far":[[752,34,38,"ffd8a0",3.4,10],[690,50,110,"9cc0d8",2.2,9]],
 "low":[[366,26,110,"ffc080",1.8,6]],
 "well":[[880,96,150,"cfe4ff",5.0,14],[846,26,186,"bcd4f4",2.6,6],[880,46,132,"e4eeff",4.0,6]],
 "burial":[[850,56,360,"dfe8ff",5.0,14],[720,30,400,"ff9a50",2.6,8]],
 "work":[[470,30,430,"ff8a3a",3.4,10],[446,30,500,"ffb060",1.6,6]],
 "hoard":[[830,40,516,"ffd070",3.6,9]],
 "draughts":[[224,34,430,"ffb060",2.4,7],[60,50,430,"a8d0ff",2.0,9]],
 "king":[[612,56,430,"ffa050",7.0,16],[500,70,430,"e8c090",2.4,12],[470,34,430,"ffc890",3.4,6]],
}
LK={"last_stair":["ffb468",3.6,9],"rise":["9fc4ff",2.0,8],"foot":["ffb468",1.5,7],"work_stair":["9fc4ff",3.2,9]}
for L in (L0,L1):
    for n,rm in L["rooms"].items():
        if n in SH: rm["shapes"]=SH[n]
        if n in GL: rm["light"]["glow"]=GL[n]
        if n in LK: rm["light"]["link"]=LK[n]
for L in (L0,L1):
    for n,rm in L["rooms"].items(): rm["skin"]=SK[n]
D={"format":"realm-site-preset","schema_version":1,"id":"last_procession",
 "doc":"The Last Procession: a barrow about one thing, fire carried in order. From the long nave a window shows the king on his seat below; the way there goes down past the bearers' bowls and comes back under it. A trial of the new direction for dungeons; it stands nowhere in the world yet (`place` is empty).",
 "kind":"barrow","tier":2,"size":"hold","faction":"restless_dead","danger":0.3,"boss_id":"barrow_king",
 "era_layers":[{"era":"builder","culture":"steppe_riders","years_ago":620,"style":"axial"}],"place":{},"quiet":True,
 "story":{"reason":"wight_rising","reward":"relic"},"levels":[L0,L1],
 "links":[{"from":"last_stair","to":"foot","kind":"stair"},{"from":"rise","to":"work_stair","kind":"stair"},{"from":"king","to":"forecourt","kind":"lift","way_out":True}],
 "short_ways":[{"from":"forecourt","to":"near","after":"bridge"}],
 "mission":{"posts":{"rests":[{"room":"near","at":[452,46],"alone":True}],
   "loads":[{"id":"bale","room":"far","by":"near","at":[520,24],"over":[640,76],"hang":46,"roof":68,"r_m":1.1,"share":1.2,"roll":[[616,97,76],[605,25,76]],
     "words":{"far":"[@interact] Let the rope go. (The stones hang over the far bank. Nobody is under them now.)","under":"[@interact] Let the rope go: it is under the stones!",
       "hit":"The stones come down on it. Nothing gets up.","miss":"The stones come down on bare floor and roll into the drop.","done":"The rope is slack. The stones are down."}}]},"boss":"king","rewards":[{"room":"king","kind":"relic","tier":3},{"room":"hoard","kind":"hoard","tier":3},{"room":"robbers","kind":"hoard","tier":1},{"room":"groom","kind":"relic","secret":True,"tier":2}],
  "traps":[],"set_pieces":["burial"],"lord":{"pieces":[{"id":"bowl%d"%i,"kind":"bowl","at":p,"tall":i,"states":["lit","cold"],"on":{"key":"lit"},"hand":hand(b)} for i,b in enumerate(KB) for p in [[b[0],b[1]]]],
   "dark_s":45,"intro":"\"Who carries fire to me?\"","prompt":"[@interact] Kindle the bearer's bowl",
   "early":"A smaller bearer is still dark.","lit":"",
   "done":"The king throws his arm before his face.","glance":"The blade slides off him. The cold bowls flare.",
   "waited":"The bowls take fire again by themselves."},"moment":{"type":"procession","room":"chapel"},"choice":"rest","way_out":"hoist"},
 "stores":{"0":[["healing_draught",1],["bandages",1]],"1":[["healing_draught",1],["bandages",2]]},
 "packs":[
  {"room":"nave","role":"guard","species":"skeleton","count":[1,1],"scene":{"at":[[650,110,270]],"doing":"rest","walk":[[[340,110]]]}},
  {"room":"low","role":"guard","species":"skeleton","count":[3,3],"scene":{"at":[[238,27,0],[330,193,180],[292,112,90]],"doing":"rest","asleep":True}},
  {"room":"far","role":"guard","species":"skeleton","count":[2,2],"scene":{"at":[[640,50,270],[674,182,270]],"doing":"rest","walk":[[[640,140]],[]]}},
  {"room":"burial","role":"guard","species":"barrow_wight","count":[1,1],"scene":{"at":[[716,386,0]],"doing":"rest","walk":[[[716,276]]]}},
  {"room":"work","role":"guard","species":"mummy","count":[1,1],"scene":{"at":[[486,440,225]],"doing":"feed","unaware":True}},
  {"room":"work","role":"guard","species":"skeleton","count":[2,2],"scene":{"at":[[600,430,0],[480,580,180]],"walk":[[[600,580]],[[480,500],[560,500],[560,580]]]}},
  {"room":"draughts","role":"guard","species":"restless_ghost","count":[1,1],"scene":{"at":[[190,400,270]],"doing":"rest","asleep":True}},
  {"room":"king","role":"boss","species":"barrow_wight","count":[1,1],"escort":[2,2],"escort_species":"skeleton"}],
 "puzzles":[
  Z("lesson","chapel",[1,0],"Two bearers","Two bearers in lime on the wall, a small one and a tall one, and a cold bowl under each.","Somewhere under the floor a weight lets go.",
    {"sign":[902,110,"w"],"fire0":[884,88,"w"],"fire1":[884,132,"w"],"heart":[806,150,"e"]},{"at":[-22,22],"y":14,"scale":10,"back":12,"tells":True},text="The small one goes first."),
  Z("bridge","near",[2,0,3,1],"Four bearers","Four bearers stand over four bowls, and no two of them are of a height.","The bridge comes round on its pin. Behind you a grate falls open, and a ladder goes up to the daylight.",
    {"sign":[527,110,"w"],"fire0":[500,42,"w"],"fire1":[500,70,"w"],"fire2":[500,150,"w"],"fire3":[500,178,"w"],"heart":[420,196,"e"]},{"at":[-68,-40,40,68],"y":18,"scale":7},text="From the smallest to the tallest."),
  Z("hoard","hoard",[2,0,3,1],"The bowls without bearers","Four bowls, and over them the wall has come down. The same four bearers stood over the bridge.","The lid of the hoard shifts in its bed.",
    {"sign":[830,578,"n"],"fire0":[788,556,"n"],"fire1":[816,556,"n"],"fire2":[844,556,"n"],"fire3":[872,556,"n"],"heart":[776,530,"e"]},text="They are the four from the bridge."),
  Z("draughts","draughts",[1,3,0,2],"The bearers in the wind","Four bearers, and a wind that comes in by two shutters and lies across two of the bowls.","No flame moves. The seal lets go.",
    {"sign":[34,430,"e"],"fire0":[62,466,"e"],"fire1":[62,442,"e"],"fire2":[62,418,"e"],"fire3":[62,394,"e"],"lever0":[88,352,"e"],"lever1":[88,508,"e"],"heart":[172,508,"w"]},{"at":[-36,-12,12,36],"y":20,"scale":7},gusts=[(0,0),(3,1)],shut=2,text="From the smallest to the tallest, and out of the wind."),
 ],
 "secrets":{"sec0":{"tell":"A breath of cold comes through this wall, and it smells of horses.","note_room":"robbers","note":"Scratched into a plank: 'The groom would not leave them. They walled him in on the west side, where the last horse could hear him.'"}},"notes":[{"id":"robber","room":"robbers","reveals":"","text":"'Light the small ones first, Hob said. Hob did not say what else wakes.'"}],
 "words":{"name":"the Last Procession","title":"The Last Procession","short":"A king was carried in by fire, and those who carried him were never let out.","entrance":"A long mound with its door pulled out of it. A rope goes in.",
  "notice":"{near}: there is light under the old mound at night, one flame after another, always in the same order. We would pay to have it dark.",
  "rumours":["They carried the old king in by firelight, the smallest bearer first."],
  "journal_open":"Fires are being lit under the old mound near {near}, one after another.","journal_done":"It is dark under the old mound near {near}, and quiet.",
  "history":["The riders of the steppe laid a king here with the horses that drew him."],
  "moment":"The dead in the niches turn their faces from the light, one after another.","way_out_prompt":"[@interact] Climb out by the bearers' ropes","shortcut":"Ropes hang here from a slot in the roof. They go up to the daylight."}}
json.dump(D,open('data/themes/fantasy/dungeons/handmade/last_procession.json','w',encoding='utf8',newline='\n'),indent=1,ensure_ascii=False)
p='data/themes/fantasy/dungeons/handmade/index.json'; t=open(p,encoding='utf8',newline='').read()
if 'last_procession' not in t: open(p,'w',encoding='utf8',newline='').write(t.replace('"drowned_choir"','"drowned_choir",\n  "last_procession"'))
p='data/themes/fantasy/dungeons/puzzles.json'; t=open(p,encoding='utf8',newline='').read()
if 'bearers_fires' not in t:
    fam='''    "bearers_fires": {
      "model": "train",
      "grade_mul": 1.0,
      "info_bonus": 1.0,
      "clue": "local",
      "alternatives": {
        "force": {}
      },
      "skip": {
        "burn_through": {
          "price": {
            "damage": 10
          },
          "effect": "opens"
        }
      },
      "hooks": [
        "laid out by hand only (SitePreset): no kind draws it"
      ]
    },
'''
    t=t.replace('    "brazier_ring": {\n      "model"',fam+'    "brazier_ring": {\n      "model"',1)
    t=t.replace('    "puzzle.brazier_ring.name"','''    "puzzle.bearers_fires.name": "The bearers' fires",
    "puzzle.bearers_fires.intro": "Bearers on the wall, no two of a height, and a cold bowl under each.",
    "puzzle.bearers_fires.clue.order": "From the smallest to the tallest.",
    "puzzle.bearers_fires.solved": "Every flame stands.",
    "puzzle.brazier_ring.name"''',1)
    open(p,'w',encoding='utf8',newline='').write(t)
