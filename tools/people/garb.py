# Writes game/people/data/garb.json: what the ten peoples wear, by rank and calling (read by game/rig/figure/figure_garb.gd).
# Edit the tables here, then: python tools/people/garb.py      Colours are ramps, lit to dark; mute() keeps them off neon.
import os
import json
R={ # lit to dark
 "snow":["#f4f0e4","#ddd6c4","#b7ae9b","#8b8374"],"cream":["#eadfc0","#cfc19c","#a69877","#7b7058"],"sand":["#d9c193","#bb9f6e","#92794f","#6a5638"],
 "russet":["#a85a34","#894626","#68331a","#472312"],"forest":["#4f7444","#3c5b34","#2b4326","#1d2e1a"],"ochre":["#d39a3a","#b27c28","#8a5d1c","#614013"],
 "crimson":["#b8302c","#961f21","#701618","#4c0f11"],"royal":["#7a3f92","#5f2e76","#462157","#2f163b"],"sky":["#6fa8c4","#5088a6","#3a6780","#284a5d"],
 "teal":["#2f9a94","#227a77","#195b5a","#113f3f"],"turquoise":["#3fb3b0","#2b908f","#1f6d6d","#154c4d"],"navy":["#34466f","#273657","#1c2740","#131b2d"],
 "slate":["#6c7c88","#53616c","#3d4851","#2a3239"],"ink":["#3b3a40","#2b2a30","#1f1e23","#141317"],"ember":["#d8702e","#b2541f","#863d17","#5c2a10"],
 "rose":["#cf7f86","#b0626b","#8a4851","#623239"],"heath":["#87768d","#6a5c70","#504555","#352d39"],"heather":["#8d6f96","#6f5578","#543f5b","#3a2b3f"],"leaf":["#8aa348","#6c8436","#4f6327","#36441b"],
 "bark":["#7c5a3c","#60442c","#46311f","#2f2115"],"ash":["#8f8a80","#706c64","#54514b","#3a3834"],"ivory":["#f1e6cc","#d8c9a6","#b09f7c","#84765a"],
 "ermine":["#f2ece0","#dcd3c2","#b5ab99","#8a8172"],"plumgold":["#8c3a5c","#6e2b47","#511f34","#381524"],"mossy":["#7d8a4a","#626e38","#495229","#32391c"],
}
import colorsys
def mute(h):
    r,g,b=[int(h[i:i+2],16)/255 for i in (1,3,5)]
    H,S,V=colorsys.rgb_to_hsv(r,g,b); S*=0.86 if S>.45 else .96; V*=.95 if S>.45 else 1
    return '#%02x%02x%02x'%tuple(round(c*255) for c in colorsys.hsv_to_rgb(H,S,V))
R={k:[mute(c) for c in v] for k,v in R.items()}
# a value with | is one of these, by the person's seed. "": leave it out.
C={}
C["hearthfolk"]={
 "tint":{"tunic":"undyed|russet|slate|mossy|ochre|bark|cream|forest|undyed|russet|slate","trim":"cream|bark"},
 # working clothes: what the trade's dirt and purse allow (the lead, 22 December: half the farmers and both smiths wore rose)
 "trades":{"farmer":"undyed|bark|mossy|ochre|russet|slate","smith":"bark|ash|slate|russet","artisan":"russet|slate|ochre|bark|undyed","baker":"cream|undyed|ochre|slate",
  "innkeeper":"russet|ochre|forest|slate","healer":"cream|slate|forest|undyed","miner":"ash|bark|slate|russet","fisher":"slate|ash|undyed|slate","woodcutter":"mossy|bark|russet|forest",
  "hunter":"mossy|forest|bark","herder":"undyed|bark|ash|mossy","bard":"ochre|russet|heather|forest"},
 "any":{"collar":"closed|open"},
 "poor":{"m":{"tint":{"tunic":"bark|ash|cream|mossy"},"hat":"|hood|cap|straw","legs":"wraps|"},"f":{"tint":{"tunic":"bark|ash|cream|mossy","over":"cream"},"hat":"coif|kerchief","over":"apron"}},
 "common":{"m":{"bands":[["yoke","trim",0]],"hat":"|cap|chaperon|straw|brim"},"f":{"garb":"dress","hat":"wimple|kerchief||coif","over":"apron|waistcoat||","tint":{"over":"cream|bark"}}},
 "wealthy":{"m":{"over":"coat","tint":{"tunic":"cream","over":"forest|crimson|navy|ochre","hat":"crimson|navy"},"extras":["fur_edge"],"hat":"chaperon|brim","chest":"chain"},
   "f":{"garb":"dress","over":"","tint":{"tunic":"crimson|forest|navy|royal|rose","trim":"ivory","hat":"ivory"},"bands":[["hem","trim",0.9,"DIAMOND",1.1,"tunic"],["neck","trim",0]],"hat":"hennin|wimple","sash":"trim","hem":1.3}},
 "noble":{"m":{"garb":"tunic","over":"cloak","tint":{"tunic":"royal|crimson","over":"crimson|navy","trim":"gold"},"extras":["ermine_cape","chain"],"bands":[["hem","trim",0.5],["cuff","trim",0.6]]},
   "f":{"garb":"dress","over":"cloak","tint":{"tunic":"crimson|royal|forest","over":"navy","trim":"gold"},"extras":["ermine_cape"],"bands":[["hem","trim",1.0,"DIAMOND",1.1,"tunic"]],"hat":"hennin|circlet"}},
 "ruler":{"garb":"robe","over":"cloak","tint":{"tunic":"royal","over":"crimson","trim":"gold"},"extras":["ermine_cape","chain"],"bands":[["hem","trim",1.0,"DIAMOND",1.0,"tunic"],["front","trim",0]],"hat":"high_crown"},
 "priest":{"garb":"robe","over":"stole","tint":{"tunic":"cream","over":"forest","trim":"gold"},"hat":"mitre","wide":True},
 "guard":{"tint":{"tunic":"russet","over":"forest","trim":"cream"},"hat":"helmet","over":"tabard"},
 "merchant":{"over":"coat","tint":{"over":"navy|crimson|forest","hat":"crimson|ochre","tunic":"cream"},"extras":["fur_edge","chain"],"hat":"chaperon"}}
C["fjordfolk"]={
 "tint":{"tunic":"madder|woad|undyed|slate|ochre","trous":"bark|ash|slate","trim":"cream|crimson|ochre"},
 "any":{"legs":"wraps"},
 "poor":{"m":{"tint":{"tunic":"undyed|ash|bark"},"hat":"|fur_cap|hood"},"f":{"garb":"dress","tint":{"tunic":"undyed|ash"},"over":"apron_dress","hat":"kerchief|"}},
 "common":{"m":{"bands":[["hem","trim",0.8,"ZIGZAG",0.9,"tunic"],["cuff","trim",0.7,"ZIGZAG",1.2,"tunic"],["neck","trim",0]],"hat":"|fur_cap|","extras":["armrings"]},
   "f":{"garb":"dress","over":"apron_dress","tint":{"tunic":"cream|undyed","over":"madder|woad|ochre|forest"},"extras":["brooches"],"bands":[["cuff","over",0.6]],"hat":"|kerchief|headband"}},
 "wealthy":{"m":{"over":"fur_cloak","tint":{"tunic":"crimson|navy","over":"bark|navy|forest","trim":"ochre"},"bands":[["hem","trim",1.0,"ZIGZAG",0.9,"tunic"],["cuff","trim",0.8,"ZIGZAG",1.2,"tunic"],["neck","trim",0]],"extras":["armrings","torc"],"hat":"fur_cap|"},
   "f":{"garb":"dress","over":"apron_dress","tint":{"tunic":"snow","over":"crimson|navy|teal","trim":"ochre"},"extras":["brooches","torc"],"bands":[["cuff","trim",0.7],["overhem","trim",0.8,"ZIGZAG",0.9,"over"]],"hat":"headband"}},
 "noble":{"m":{"over":"fur_cloak","tint":{"tunic":"crimson","over":"navy","trim":"gold"},"bands":[["hem","trim",1.0,"ZIGZAG",0.9,"tunic"],["cuff","trim",0.8],["neck","trim",0]],"extras":["armrings","torc"],"hat":"ring_crown"},
   "f":{"garb":"dress","over":"fur_cloak","tint":{"tunic":"navy","over":"crimson","trim":"gold"},"bands":[["hem","trim",1.0,"ZIGZAG",0.9,"tunic"]],"extras":["brooches","torc"],"hat":"ring_crown"}},
 "ruler":{"over":"fur_cloak","tint":{"tunic":"crimson","over":"ink","trim":"gold","fur":"ermine"},"bands":[["hem","trim",1.2,"ZIGZAG",0.8,"tunic"],["cuff","trim",0.9],["neck","trim",0]],"extras":["armrings","torc","fur_shoulders"],"hat":"raven_helm"},
 "priest":{"garb":"robe","over":"fur_cloak","tint":{"tunic":"undyed","over":"ash","trim":"crimson"},"extras":["charms","facepaint"],"hat":"antlers|bear_hood","bands":[["hem","trim",0.7,"ZIGZAG",0.9,"tunic"]]},
 "guard":{"tint":{"tunic":"woad","trim":"cream"},"over":"","mail":True,"hat":"spangen","extras":["fur_shoulders"],"bands":[["hem","trim",0.7,"ZIGZAG",0.9,"tunic"]]},
 "merchant":{"over":"fur_cloak","tint":{"over":"teal|crimson","trim":"gold"},"hat":"fur_cap","extras":["armrings","scales"]}}
C["wellfolk"]={
 "tint":{"tunic":"snow|sand|sky|cream","trim":"teal|indigo|saffron","sash":"saffron|madder|teal"},
 "any":{"garb":"robe","wide":True,"feet":"sandals","collar":"closed","sash":"sash"},
 "poor":{"m":{"tint":{"tunic":"sand|undyed"},"hat":"wrap","sash":"","over":""},"f":{"tint":{"tunic":"sand|undyed|sky"},"hat":"veil","sash":"","over":""}},
 "common":{"m":{"hat":"keffiyeh|wrap|turban","tint":{"hat":"snow|teal|madder"},"over":"|caftan","bands":[["hem","trim",0.5]]},
   "f":{"tint":{"tunic":"teal|sky|saffron|indigo","hat":"snow|saffron"},"hat":"veil","bands":[["hem","trim",0.9,"DIAMOND",1.0,"tunic"],["neck","trim",0]],"extras":["coins"],"over":""}},
 "wealthy":{"m":{"over":"caftan","tint":{"tunic":"snow","over":"indigo|teal|crimson","trim":"gold","hat":"snow"},"bands":[["overfront","trim",0]],"hat":"turban"},
   "f":{"over":"caftan","tint":{"tunic":"saffron|snow","over":"teal|indigo|crimson","trim":"gold","hat":"snow"},"bands":[["overfront","trim",0],["hem","trim",0.9,"DIAMOND",1.0,"tunic"]],"extras":["coins","bangles"],"hat":"veil"}},
 "noble":{"m":{"over":"caftan","tint":{"tunic":"saffron","over":"indigo","trim":"gold","hat":"snow"},"bands":[["overfront","trim",0],["hem","trim",0.8,"DIAMOND",1.0,"tunic"]],"extras":["jewel_turban"],"hat":"big_turban"},
   "f":{"over":"caftan","tint":{"tunic":"crimson","over":"teal","trim":"gold","hat":"saffron"},"bands":[["overfront","trim",0]],"extras":["coins","bangles"],"hat":"veil"}},
 "ruler":{"over":"caftan","tint":{"tunic":"snow","over":"indigo","trim":"gold","hat":"snow"},"pats":{"over":["DIAMOND",0.55,"trim"]},"bands":[["overfront","trim",0],["hem","trim",1.0,"DIAMOND",1.0,"tunic"]],"extras":["jewel_turban","chain"],"hat":"big_turban"},
 "priest":{"over":"caftan","tint":{"tunic":"snow","over":"snow","trim":"teal","hat":"snow"},"bands":[["overfront","trim",0],["hem","trim",1.0,"ZIGZAG",0.9,"tunic"]],"extras":["sun_disc"],"hat":"tall_cylinder"},
 "guard":{"garb":"tunic","over":"","tint":{"tunic":"indigo","trous":"snow","trim":"saffron","hat":"snow","sash":"saffron"},"sash":"sash","extras":["scale_vest"],"hat":"helm_wrap","feet":"boots"},
 "merchant":{"over":"caftan","tint":{"over":"crimson|teal|saffron","trim":"gold","hat":"saffron|snow"},"pats":{"over":["STRIPES",0.8,"trim"]},"hat":"turban","extras":["scales"]}}
C["fenfolk"]={
 "tint":{"tunic":"slate|ink|cream|navy","trous":"ink|slate","trim":"snow","hat":"ink"},
 "any":{"collar":"closed"},
 "poor":{"m":{"tint":{"tunic":"slate|ash"},"legs":"breeches","hat":"cap|tall_hat"},"f":{"garb":"dress","tint":{"tunic":"slate|ash","over":"cream"},"over":"apron","hat":"winged_cap"}},
 "common":{"m":{"pats":{"tunic":["STRIPES",1.3,"trim"]},"tint":{"tunic":"navy|slate"},"legs":"breeches","over":"waistcoat","hat":"tall_hat|cap|"},
   "f":{"garb":"dress","tint":{"tunic":"navy|slate|crimson","over":"snow","hat":"snow"},"over":"apron","bands":[["yoke","trim",0]],"hat":"winged_cap"}},
 "wealthy":{"m":{"over":"coat","tint":{"tunic":"ink","over":"ink","trim":"snow"},"extras":["fall_collar","white_cuffs"],"legs":"breeches","hat":"tall_hat"},
   "f":{"garb":"dress","over":"","tint":{"tunic":"ink","trim":"snow","hat":"snow"},"extras":["ruff","white_cuffs"],"hat":"winged_cap"}},
 "noble":{"m":{"over":"cloak","tint":{"tunic":"ink","over":"ink","trim":"gold"},"extras":["ruff","white_cuffs","chain"],"legs":"breeches","hat":"tall_hat"},
   "f":{"garb":"dress","over":"","tint":{"tunic":"ink","trim":"gold","hat":"snow"},"bands":[["front","trim",0],["hem","trim",0.5]],"extras":["ruff","white_cuffs"],"hat":"winged_cap"}},
 "ruler":{"over":"cloak","tint":{"tunic":"ink","over":"navy","trim":"gold","fur":"ermine"},"extras":["ruff","white_cuffs","chain","fur_edge"],"bands":[["hem","trim",0.5]],"legs":"breeches","hat":"tall_hat","plume":True},
 "priest":{"garb":"robe","over":"","tint":{"tunic":"ink","trim":"snow","hat":"ink"},"extras":["fall_collar"],"hat":"tall_hat","wide":True},
 "guard":{"tint":{"tunic":"woad","trim":"ochre"},"over":"","extras":["breastplate","fall_collar"],"legs":"breeches","hat":"kettle","sash":"trim"},
 "merchant":{"over":"coat","tint":{"tunic":"ochre","over":"ink","trim":"snow"},"extras":["fall_collar","white_cuffs"],"legs":"breeches","hat":"tall_hat"}}
C["canopy_kin"]={
 "tint":{"skirt":"hibiscus|saffron|indigo|turquoise|leaf","trim":"ivory|saffron|ink"},
 "any":{"garb":"wrap_skirt","feet":"bare","over":""},
 "poor":{"m":{"tint":{"tunic":"","skirt":"leaf|bark|undyed"},"hat":"|headband"},"f":{"tint":{"skirt":"leaf|bark|undyed"},"hat":"|headband"}},
 "common":{"m":{"tint":{"tunic":""},"pats":{"skirt":["ZIGZAG",0.7,"trim"]},"extras":["bib","facepaint"],"hat":"headband||feathers"},
   "f":{"pats":{"skirt":["ZIGZAG",0.7,"trim"],"tunic":["DIAMOND",0.9,"trim"]},"extras":["bib","bangles"],"hat":"flowers|headband|"}},
 "wealthy":{"m":{"tint":{"tunic":""},"pats":{"skirt":["DIAMOND",0.6,"trim"]},"extras":["bib","bangles","armrings","facepaint"],"sash":"trim","hat":"feathers"},
   "f":{"pats":{"skirt":["DIAMOND",0.6,"trim"],"tunic":["ZIGZAG",0.8,"trim"]},"extras":["bib","bangles","armrings"],"sash":"trim","hat":"flowers|feathers"}},
 "noble":{"any":{"over":"cloak","tint":{"over":"feather_cape","skirt":"crimson","trim":"gold","tunic":""},"pats":{"over":["SCALES",0.55,"trim"],"skirt":["ZIGZAG",0.6,"trim"]},"extras":["bib","bangles","armrings","facepaint"],"hat":"feather_crown"}},
 "ruler":{"over":"cloak","tint":{"over":"turquoise","skirt":"crimson","trim":"gold","tunic":""},"pats":{"over":["SCALES",0.5,"saffron"],"skirt":["ZIGZAG",0.6,"trim"]},"extras":["bib","bangles","armrings","facepaint"],"hat":"great_feather_crown"},
 "priest":{"tint":{"skirt":"ivory","trim":"ink","tunic":""},"pats":{"skirt":["DIAMOND",0.6,"trim"]},"extras":["bib","facepaint","leaf_cape"],"hat":"mask_up"},
 "guard":{"tint":{"skirt":"indigo","trim":"saffron","tunic":""},"pats":{"skirt":["STRIPES",0.8,"trim"]},"extras":["wood_vest","armrings","facepaint"],"hat":"feathers"},
 "merchant":{"tint":{"skirt":"saffron","trim":"indigo","tunic":"ivory"},"pats":{"skirt":["CHECK",0.8,"trim"]},"extras":["bib","bangles","waistcoat"],"hat":"leaf_hat"}}
C["forgefolk"]={
 "tint":{"tunic":"ash|ink|bark|russet","trous":"ink|bark","trim":"ember|copper"},
 "any":{"extras":["broad_belt"]},
 "poor":{"m":{"over":"leather_apron","hat":"cap|","rolled":True},"f":{"garb":"dress","over":"leather_apron","hat":"kerchief|"}},
 "common":{"m":{"over":"leather_apron|leather_apron|","bands":[["cuff","trim",0.6,"DIAMOND",1.1,"tunic"],["hem","trim",0.7,"DIAMOND",1.0,"tunic"]],"hat":"goggles|skullcap|"},
   "f":{"garb":"dress","over":"leather_apron|","bands":[["cuff","trim",0.6,"DIAMOND",1.1,"tunic"],["hem","trim",0.8,"DIAMOND",1.0,"tunic"]],"hat":"goggles|skullcap|"}},
 "wealthy":{"any":{"over":"coat","tint":{"tunic":"crimson|ember","over":"ink","trim":"copper"},"bands":[["overfront","trim",0],["overhem","trim",0.8,"DIAMOND",1.0,"over"]],"extras":["broad_belt","chain"],"hat":"skullcap"}},
 "noble":{"any":{"over":"coat","tint":{"tunic":"crimson","over":"ink","trim":"gold"},"bands":[["overfront","trim",0],["overhem","trim",1.0,"DIAMOND",0.9,"over"]],"extras":["broad_belt","chain","fur_shoulders"],"hat":"iron_crown"}},
 "ruler":{"over":"cloak","tint":{"tunic":"crimson","over":"ember","trim":"gold"},"bands":[["hem","trim",1.0,"DIAMOND",0.9,"tunic"]],"extras":["broad_belt","chain","fur_shoulders","breastplate"],"hat":"great_iron_crown"},
 "priest":{"garb":"robe","over":"stole","tint":{"tunic":"ink","over":"ember","trim":"gold"},"bands":[["hem","trim",0.9,"DIAMOND",0.9,"tunic"]],"extras":["broad_belt","sun_disc"],"hat":"flame_mitre"},
 "guard":{"tint":{"tunic":"russet","trim":"copper"},"over":"","mail":True,"extras":["broad_belt","breastplate"],"hat":"mask_helm"},
 "merchant":{"over":"coat","tint":{"over":"russet","tunic":"ash","trim":"copper"},"bands":[["overfront","trim",0]],"extras":["broad_belt","scales"],"hat":"goggles"}}
C["imperial"]={
 "tint":{"tunic":"snow|cream|undyed|russet","trim":"crimson|royal|navy"},
 "any":{"legs":"bare","feet":"sandals","rolled":True,"collar":"open"},
 "poor":{"m":{"tint":{"tunic":"undyed|bark|ash"},"hat":"|straw"},"f":{"garb":"dress","tint":{"tunic":"undyed|ash|sand"},"hat":"|palla"}},
 "common":{"m":{"bands":[["clavi","trim",0]],"hat":""},"f":{"garb":"dress","tint":{"tunic":"snow|cream|undyed|sky|snow|cream|undyed|rose","over":"ochre|teal|crimson"},"extras":["palla"],"bands":[["hem","trim",0.6]],"hat":"|palla"}},
 "wealthy":{"m":{"garb":"robe","over":"","tint":{"tunic":"cream","over":"snow","trim":"crimson"},"extras":["toga"],"bands":[["clavi","trim",0]],"hat":"laurel|"},
   "f":{"garb":"dress","tint":{"tunic":"snow|sky","over":"crimson|teal|ochre","trim":"gold"},"extras":["palla","bangles"],"bands":[["hem","trim",0.7]],"hat":"diadem|"}},
 "noble":{"m":{"garb":"robe","over":"","tint":{"tunic":"cream","over":"snow","trim":"royal"},"extras":["toga"],"bands":[["clavi","trim",0],["hem","trim",0.6]],"hat":"laurel"},
   "f":{"garb":"dress","tint":{"tunic":"snow","over":"royal","trim":"gold"},"extras":["palla","bangles"],"bands":[["hem","trim",0.9]],"hat":"diadem"}},
 "ruler":{"garb":"robe","over":"","tint":{"tunic":"snow","over":"royal","trim":"gold"},"extras":["toga"],"bands":[["hem","trim",0.9],["clavi","trim",0]],"hat":"gold_laurel"},
 "priest":{"garb":"robe","over":"","tint":{"tunic":"snow","over":"snow","trim":"crimson"},"extras":["toga"],"bands":[["hem","trim",0.7]],"hat":"palla"},
 "guard":{"tint":{"tunic":"crimson","trim":"gold","over":"crimson"},"over":"cloak","extras":["segmentata"],"hat":"galea"},
 "merchant":{"tint":{"tunic":"ochre|teal","trim":"snow","over":"russet|navy"},"bands":[["hem","trim",0.7],["clavi","trim",0]],"extras":["palla","bangles"],"hat":""}}
C["clanfolk"]={
 "tint":{"skirt":"forest|navy|crimson|heath|ochre","trim":"ink|crimson|forest|ochre","tunic":"cream|undyed|heath"},
 "any":{"legs":"argyle"},
 "poor":{"m":{"garb":"kilt","over":"plaid","tint":{"skirt":"ash|mossy|bark","over":"=skirt"},"hat":"|bonnet"},"f":{"garb":"dress","tint":{"tunic":"ash|mossy","over":"bark|ash"},"over":"shawl","hat":"kerchief|"}},
 "common":{"m":{"garb":"kilt","over":"plaid","tint":{"over":"=skirt"},"hat":"bonnet|bonnet|","extras":["brooch"]},"f":{"garb":"dress","tint":{"tunic":"cream|heath|undyed","over":"forest|navy|crimson"},"over":"shawl","extras":["brooch"],"hat":"|kerchief"}},
 "wealthy":{"m":{"garb":"kilt","over":"plaid","tint":{"tunic":"snow","over":"=skirt","trim":"ochre"},"extras":["brooch","waistcoat"],"hat":"bonnet","plume":True},"f":{"garb":"dress","tint":{"tunic":"forest|navy","over":"crimson","trim":"ochre"},"over":"shawl","extras":["brooch","fall_collar"],"hat":""}},
 "noble":{"any":{"garb":"kilt","over":"plaid","tint":{"tunic":"snow","skirt":"crimson","over":"=skirt","trim":"gold"},"extras":["brooch","fur_shoulders"],"hat":"bonnet","plume":True}},
 "ruler":{"garb":"kilt","over":"fur_cloak","tint":{"tunic":"snow","skirt":"crimson","trim":"gold","over":"forest"},"extras":["brooch","torc","chain"],"hat":"eagle_bonnet"},
 "priest":{"garb":"robe","over":"shawl","tint":{"tunic":"snow","over":"mossy","trim":"ink"},"extras":["charms","facepaint"],"hat":"oak_crown"},
 "guard":{"garb":"kilt","over":"plaid","tint":{"tunic":"undyed","skirt":"navy","over":"=skirt","trim":"crimson"},"extras":["studded_vest","facepaint"],"hat":"bonnet","plume":True},
 "merchant":{"garb":"kilt","over":"coat","tint":{"tunic":"cream","over":"heather|forest","skirt":"ochre"},"extras":["brooch"],"hat":"bonnet"}}
C["hedgefolk"]={
 "tint":{"tunic":"plum|mossy|ochre|teal|mossy|russet|ochre|teal|rose","trous":"bark|ink","trim":"ochre|plumgold|leaf","hat":"plum|mossy|russet|teal"},
 "any":{"legs":"stripes","feet":"curl"},
 "poor":{"any":{"extras":["patchwork"],"hat":"crooked_hat|pointed_hood|leaf_hat"}},
 "common":{"m":{"over":"waistcoat","tint":{"over":"russet|forest|ochre"},"extras":["patchwork","leaf_collar"],"hat":"crooked_hat|crooked_hat|pointed_hood|mushroom"},"f":{"garb":"dress","over":"waistcoat|apron","tint":{"over":"russet|forest|cream"},"extras":["patchwork","leaf_collar"],"hat":"crooked_hat|mushroom|flowers"}},
 "wealthy":{"any":{"over":"coat","tint":{"over":"plum|teal|forest","trim":"ochre"},"bands":[["overfront","trim",0],["overhem","trim",0.6,"DOTS",1.2,"over"]],"extras":["leaf_collar"],"hat":"crooked_hat"}},
 "noble":{"any":{"over":"cloak","tint":{"over":"forest","tunic":"plum","trim":"ochre"},"pats":{"over":["SCALES",0.6,"leaf"]},"extras":["leaf_collar"],"hat":"flowers|crooked_hat"}},
 "ruler":{"garb":"robe","over":"cloak","tint":{"over":"forest","tunic":"plum","trim":"gold"},"pats":{"over":["SCALES",0.6,"leaf"]},"bands":[["hem","trim",0.8,"DOTS",1.0,"tunic"]],"extras":["leaf_collar"],"hat":"antler_crown"},
 "priest":{"garb":"robe","over":"","tint":{"tunic":"mossy","trim":"ochre"},"pats":{"tunic":["DOTS",0.7,"trim"]},"extras":["charms","leaf_cape"],"hat":"crooked_hat","wide":True},
 "guard":{"tint":{"tunic":"mossy","trim":"ochre"},"extras":["studded_vest","leaf_collar"],"over":"","hat":"acorn_helm"},
 "merchant":{"over":"coat","tint":{"over":"plum","trim":"ochre","tunic":"cream"},"pats":{"over":["DOTS",0.8,"trim"]},"extras":["scales"],"hat":"crooked_hat"}}
C["steppe_riders"]={
 "tint":{"over":"turquoise|navy|crimson|ochre|bark","trim":"saffron|crimson|cream","sash":"saffron|crimson|ember","tunic":"cream","trous":"bark|ink"},
 "any":{"over":"wrap_coat","feet":"curl","sash":"sash","bands":[["overwrap","trim",0],["overhem","trim",0.7],["cuff","trim",0.7]]},
 "poor":{"any":{"tint":{"over":"felt|bark|sand"},"bands":[["overwrap","trim",0]],"hat":"felt_cone|fur_hat|"}},
 "common":{"any":{"hat":"felt_cone|fur_hat|felt_cone"}},
 "wealthy":{"m":{"tint":{"over":"turquoise|crimson","trim":"saffron"},"extras":["fur_edge"],"hat":"felt_cone"},"f":{"tint":{"over":"crimson|turquoise","trim":"saffron"},"extras":["coins"],"hat":"boqta"}},
 "noble":{"m":{"tint":{"over":"navy","trim":"gold"},"pats":{"over":["DOTS",0.55,"trim"]},"extras":["fur_shoulders","broad_belt"],"hat":"felt_cone"},"f":{"tint":{"over":"crimson","trim":"gold"},"pats":{"over":["DOTS",0.55,"trim"]},"extras":["coins"],"hat":"boqta"}},
 "ruler":{"tint":{"over":"navy","trim":"gold","fur":"ermine"},"pats":{"over":["DOTS",0.5,"trim"]},"extras":["fur_shoulders","broad_belt","fur_edge"],"hat":"khan_hat"},
 "priest":{"tint":{"over":"cream","trim":"crimson"},"extras":["charms","facepaint","ribbons"],"hat":"fringe_crown"},
 "guard":{"tint":{"over":"crimson","trim":"ink"},"extras":["lamellar"],"hat":"plume_helm"},
 "merchant":{"tint":{"over":"ochre","trim":"crimson"},"extras":["scales","fur_edge"],"hat":"felt_cone"}}
doc={"format":"realm-garb/1","doc":"How each people dresses the sculpted figures (game/rig/figure/figure_garb.gd): culture -> tint (colours by role), any (all of them), then by wealth (poor, common, wealthy, noble; m, f or any) and by calling (ruler, priest, guard, merchant), which lies over the wealth; trades: the tunic of a working person of common means, by trade. Keys: garb, over, hat, hem, tint {role: palette group or ramp below}, bands [[where, role, width, pattern, size, second role]] with where = hem cuff neck yoke front clavi overhem overfront overwrap, pats {role: [pattern, size, second role]}, extras (FigureGarb's functions), legs, feet, sash, collar, wide, rolled, mail, plume. A value with | is one of these by the person's seed; an empty one leaves the thing out; =role is that role's colour. Looks only: nothing in the simulation reads this file.","ramps":R,"cultures":C}
open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','game','people','data','garb.json'),'w',encoding='utf8',newline='\n').write(json.dumps(doc,indent=1)+"\n")
hats=set(); ex=set()
def walk(d):
    if isinstance(d,dict):
        for k,v in d.items():
            if k=='hat' and isinstance(v,str) : hats.update(v.split('|'))
            if k=='extras': ex.update(v)
            walk(v)
for c in C.values(): walk(c)
print(sorted(hats)); print(sorted(ex)); print({k for c in C.values() for k in c})
