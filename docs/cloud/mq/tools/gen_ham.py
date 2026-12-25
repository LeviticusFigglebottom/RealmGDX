# Writes data/themes/fantasy/hamlets/matters.json of a tree:  python3 gen_ham.py <tree>   (state of claude/cloud-mq-hamlets11; if the JSON was edited by hand since, edit on there)
import sys
TREE=sys.argv[1]
import json
M=[]
def W(id,at,label,say,**k):
    if 'iff' in k: k['if']=k.pop('iff')
    d={"id":id,"at":at,"label":label}; d.update({x:k[x] for x in ("if","not","cost","pay","hours","marks","end") if x in k}); d["say"]=say; return d
def S(say,iff=None,nt=None,marks=None):
    d={}
    if iff:d["if"]=iff
    if nt:d["not"]=nt
    d["say"]=say
    if marks:d["marks"]=marks
    return d
def G(who,why,iff=None,nt=None):
    d={"who":who,"why":why}
    if iff:d["if"]=iff
    if nt:d["not"]=nt
    return d

# ------------------------------------------------------------------ grain
M.append({"id":"black_rye","trade":"grain","title":"The barred granary",
 "about":"the barred granary",
 "people":{"keeper":{"pick":["work"]},"mother":{"pick":["home"]},"baker":{"pick":["inn","home"],"in":"other"}},
 "sight":[["sack",-2.6,0.8,20],["sack",-3.4,0.9,80],["sack",-3.0,1.6,140],["barrel",2.8,0.7,0]],
 "overheard":[["Barred again?","Ask {keeper}. I did."],["That's rye out there.","And it stays there."]],
 "hint":"The granary? It was shut from one day to the next. {keeper} has the key, and {mother} has an opinion.",
 "says":{
  "keeper":[
   S("\"You've been out by {place}. Well. Then I needn't look for the words.\" {keeper} sits down on the nearest sack and gets up again at once. \"Black rye. The wet got into it in June. One loaf, and you see your dead grandmother; three, and you join her. If I say it aloud we eat nettles till spring. And that's not the worst. {other} bought forty sacks before I knew.\"",["found"],None,["owned"]),
   S("\"It's shut because I shut it. The rye's resting. Rye does that.\" {keeper} doesn't look at the sacks by the door. \"The harvest was good, stranger. You may tell that to anybody who asks.\"")],
  "mother":[
   S("\"My youngest ate the heel of a new loaf and talked to the wall until morning. The wall answered, too, if you ask the child. {keeper} took the bread out of my hand and barred the door, and not a word since. But I don't sleep now. Two nights running there was a handcart, going out by {place}.\"",None,None,["heard_cart"])],
  "baker":[
   S("\"{village}'s rye? Forty sacks, at a price that made me count them twice. We've eaten barley long enough. The first baking is for the children.\" ",None,["warned"],["bought"]),
   S("\"I've put the sacks where nobody trips over them or eats from them. Go and tell {keeper} what I said.\"",["warned"])]},
 "trace":{"needs":["heard_cart"],"name":"the turned earth","prop":[["sack",0,0,30],["crow_peck",0.9,0.4,60],["pail",-0.8,0.3,0]],
  "say":"Turf has been cut here and laid back, by somebody in a hurry, and the crows have had it open again. Under it is rye, a cartload of it, and between the grains stand long black horns. Two crows lie dead on top. A third is walking in a circle, very carefully, as if the ground might leave.","marks":["found"]},
 "ways":[
  W("warn","baker","Don't bake it. It's black rye.","{baker} goes to the store and comes back with flour on both hands, and a face to match. \"Tomorrow. We'd have baked tomorrow.\" A long breath. \"Tell {keeper} I want my money back. No. Tell {keeper} we've barley enough for two villages, if two villages will thresh it.\"",iff=["found"],nt=["warned"],marks=["warned"]) if False else
  {"id":"warn","at":"baker","label":"Don't bake it. It's black rye.","if":["found"],"not":["warned"],"marks":["warned"],"say":"{baker} goes to the store and comes back with flour on both hands, and a face to match. \"Tomorrow. We'd have baked tomorrow.\" A long breath. \"Tell {keeper} I want my money back. No. Tell {keeper} we've barley enough for two villages, if two villages will thresh it.\""},
  {"id":"share","at":"keeper","label":"{other} knows, and offers you its barley. Thresh it with them.","if":["owned","warned"],"end":"shared","hours":2,"say":"{keeper} takes the bar off the door and doesn't seem to know where to put it. \"They said that? After what I sold them?\" The black rye goes on the fire before noon. In the afternoon the first cart from {other} comes down the road, and nobody makes a speech."},
  {"id":"burn","at":"keeper","label":"Burn it. All of it, in the open.","if":["owned"],"end":"burnt","hours":3,"say":"It burns badly and stinks well. What was under the turf goes on too. The whole village stands round it and counts what it won't be eating. Then one of the old people brings out a chair for {keeper}."},
  {"id":"sell","at":"keeper","label":"Sell the rest, a long way from here. I never saw it. ({pay})","if":["owned"],"not":["warned"],"pay":"hush","end":"sold","say":"{keeper} counts the coins into your hand without once looking at your face. \"A long way,\" {keeper} says. \"Yes. People a long way off have to eat something too.\" It takes a moment before either of you hears what that means."}],
 "goal":[
  G("keeper","burn the rye, or thresh {other}'s barley with them. It's for you to say",["warned","found"]),
  G("baker","they have forty sacks of the black rye, and must be told before they bake",["owned"]),
  G("keeper","{keeper} knows what lies under the turf",["found"]),
  G("trace","a handcart went out there by night, twice",["heard_cart"]),
  G("mother","{keeper} says nothing; {mother} might")],
 "ends":{
  "shared":{"sum":"The black rye of {village} went on the fire, and {other} shared its barley.","price_bp":-800,
   "look":[["sack",-2.6,0.8,20],["basket_goods",-3.4,1.0,0],["cart_body",4.6,2.0,90]],"other_look":[["sack",2.8,0.9,40],["basket_goods",3.5,1.2,0]],
   "bark":["Barley again?","Barley. Be glad."],"folk":"The bar's off the granary door. Somebody has planted a bean up it.","other":"{village}'s people thresh with us now. They're slow, but they sing.",
   "road":"Two villages out there eat from one barn, {village} and {other}. I've never seen that hold. It holds.",
   "week":{"who":"baker","say":"\"We burnt our forty sacks too, in the end, on the same fire. The children thought it was a feast.\" {baker} puts something in your hand, wrapped in a cloth. \"I took it from the money I got back. Don't argue, I've had flour in my ears all day.\"","give":30}},
  "burnt":{"sum":"The black rye of {village} was burnt in the open, and everybody was told why.","price_bp":1500,
   "look":[["rubble",-3.2,1.6,0],["pail",-2.2,0.9,0],["basket",3.0,0.8,0]],"other_look":[],
   "bark":["Nettles today?","Nettles with a nettle."],"folk":[{"if":["warned"],"say":"{other} offered us barley, and {keeper} said not this year. So it's thin soup till spring, and there are some who look at {keeper} over the spoon. But I know what's in it, and I know who told me."},{"say":"It's thin soup here till spring. But I know what's in it, and I know who told me."}],
   "other":[S("{village} burnt its rye. The money for ours came back, in four bags, one of them all coppers.",["warned"]),S("Something was in {village}'s rye. We found out by eating it. Two are still in bed, and one isn't anywhere.")],
   "road":"They're hungry in {village} and they look you in the eye. I've been in fat villages where it's the other way about.",
   "week":{"who":"mother","say":"\"The little one sleeps through. The wall's gone quiet, too.\" {mother} is thinner than a week ago. \"We're down to turnips. Do you know what a turnip tastes like, when you know it's only a turnip? Wonderful.\"","give":0}},
  "sold":{"sum":"The rye of {village} was sold a long way off, and nobody was told why.","price_bp":-1200,
   "look":[["cart_body",4.6,2.0,90],["crate",-2.8,0.9,10],["crate",-3.4,1.5,50]],"other_look":[["grave",3.6,1.4,0],["grave",4.8,1.4,0]],"gone":["mother"],
   "bark":["New roof on the granary.","Hm."],"folk":"We've money for once. {mother} took the child and moved away in the night. Nobody was told why. Nobody asked, either, and that's what I keep thinking about.",
   "other":"There was a sickness here. It began at the bakehouse. {village} sent flowers. Flowers!",
   "road":"They're burying people in {other}. Bread, somebody said, and somebody else told him to be quiet.",
   "week":{"who":"keeper","say":"\"It's a good roof,\" says {keeper}, looking at it. \"I had the slates from the city.\" Then, without any change of voice: \"I hear carts at night. There aren't any. Take this, will you? I'd rather it was somewhere else.\"","give":25}},
  "left":{"sum":"Nobody said it aloud in {village}, and then the granary was opened again.","price_bp":600,
   "look":[["grave",-3.4,1.8,0],["grave",-4.6,1.8,0],["sack",2.8,0.8,0]],"other_look":[["grave",3.6,1.4,0]],"gone":["keeper"],
   "bark":["Who has the key now?","Nobody wants it."],"folk":"They opened the granary because people were hungry. Four days later we knew why it had been shut. {keeper} went up the road that same night and hasn't been seen.",
   "other":"{village}'s bread went round here too. We don't buy from them now. We don't even greet them.",
   "road":"Don't eat in {village}. Not the bread. Somebody there knew, they say, and only a stranger ever asked.",
   "week":{"who":"mother","say":"\"You were here. Before.\" {mother} looks at you for some time. \"You saw the sacks. Everybody saw the sacks. It's nothing against you. I only wanted to say it to somebody who'd seen them.\"","give":0}}}})

# ------------------------------------------------------------------ fish
M.append({"id":"cut_nets","trade":"fish","title":"Nets in the grass",
 "about":"the cut nets",
 "people":{"fisher":{"pick":["work"]},"elder":{"pick":["elder","home"]},"finder":{"pick":["home","inn"],"in":"other"}},
 "sight":[["boat_hire",-4.4,2.4,75],["basket",2.6,0.8,0],["basket",3.3,1.0,40]],
 "overheard":[["Cut again. All three.","Not so loud."],["Who'd do that?","Eat your soup."]],
 "hint":"The nets? That's {fisher}'s to tell, at the water. And don't trouble {elder} with it. {elder} takes things to heart.",
 "says":{
  "fisher":[
   S("\"Three nights, three nets. Not torn. Cut, and by a hand that knows which cord carries the others.\" {fisher} has a knife in the belt that isn't for fish. \"They tell me it was {other}. I'd like it to be {other}. It would be so much simpler.\"",None,None,["cut"])],
  "elder":[
   S("{elder} looks at your boots, and the earth on them, and knows. \"The storm in the autumn. My youngest took a boat out that wasn't ours, to show that he could. The nets brought up a boot first. Then the rest. I buried what there was, and I told them he'd gone to his uncle's, because the boat was {fisher}'s. Every time they cast there I think: what will it bring up today?\"",["found"],None,["owned"]),
   S("\"Nets rot. I'm old, I sleep badly and I saw nobody.\" It comes too quickly, like something learnt by heart. \"Go and look at the hills. Look at anything. There's nothing to see by {place}.\"",None,None,["hinted"])],
  "finder":[
   S("\"{village} says we cut their nets? We haven't had a boat on that water since spring.\" {finder} jerks a thumb over the shoulder. \"We did find one. In the reeds, after the storm, with its side stove in. It's behind my house. I kept thinking somebody would come and ask. It's a queer thing, a boat nobody asks after.\"",None,None,["boat"])]},
 "trace":{"needs":["hinted"],"name":"the small grave","prop":[["grave",0,0,0],["pail",0.9,0.6,0]],
  "say":"A grave without a name, dug shallow and kept very neat. On it lies a coil of cut net, folded the way you'd fold a shirt, and one boot. It's a small boot. Somebody has greased the leather.","marks":["found"]},
 "ways":[
  {"id":"fetch","at":"fisher","label":"It was {elder}'s boy who had your boat. It lies in {other}. Let's fetch it, all of us.","if":["owned","boat"],"end":"fetched","hours":4,"say":"{fisher} says nothing at all, and then takes the knife out of the belt, the one that isn't for fish, and drives it into the doorpost, and leaves it there. They go over to {other} in the afternoon, {fisher} and {elder} on one cart. They come back with three men more than they left with, carrying a boat between them. Nobody casts a net that evening."},
  {"id":"tell","at":"fisher","label":"It was {elder}. Let me tell you why.","if":["owned"],"not":["boat"],"end":"told","say":"\"That was my boat,\" says {fisher}, after a time. \"And that was {elder}'s boy. And I've been sharpening a knife all week for whoever did it.\" {fisher} walks across to {elder}'s door, stands before it, and can't knock. In the end it opens by itself."},
  {"id":"hush","at":"elder","label":"I'll tell them the water's bad there. They'll cast further down.","if":["owned"],"end":"kept","say":"\"You'd say that?\" {elder} holds your sleeve a little longer than is comfortable. \"They're bad fishing grounds, further down.\" You tell {fisher} about a sickness in the water. You tell it well. {fisher} thanks you."},
  {"id":"blame","at":"fisher","label":"It was {other}. I saw them on the water. ({pay})","if":["cut"],"not":["owned"],"pay":"hush","end":"blamed","say":"\"I knew it!\" {fisher} presses the coins on you, and looks ten years younger. By evening there are spears leaning at the landing, where the rods used to lean. {elder} watches it from a doorway and goes in."}],
 "goal":[
  G("finder","the boy's boat was never found. Ask who has seen it",["owned"],["boat"]),
  G("fisher","{fisher} is sharpening a knife. Say whose boat it was, and where it lies",["owned"]),
  G("elder","{elder} knows who lies there",["found"]),
  G("trace","{elder} would rather nobody looked there",["hinted"]),
  G("elder","{elder} sleeps badly, they say, and lives near the water",["cut"]),
  G("fisher","{fisher} has the cut nets")],
 "ends":{
  "fetched":{"sum":"{village} and {other} carried the drowned boy's boat home together.","price_bp":-800,
   "look":[["boat_hire",-4.4,2.4,75],["grave",-6.2,3.4,0],["basket_goods",2.6,0.8,0]],"other_look":[["basket_goods",2.8,0.9,0]],
   "bark":["Who's mending that boat?","Everybody. Badly."],"folk":"The boat has two planks from {other} in it now, and his name on the bow. {elder} did the letters.","other":"We fish with {village} on two days of the week. It began with a boat nobody had asked about.",
   "road":"There's a boat in {village} with a boy's name on it, and two villages fishing from it. I had the best perch of my life there.",
   "week":{"who":"elder","say":"\"I went out with them. At my age.\" {elder} is mending a net, in the open, where anyone can see. \"We cast there. I held the rope myself. Do you know what came up? Fish. Only fish.\" ","give":20}},
  "told":{"sum":"{village} was told who cut its nets, and why, and laid them down for a week.","price_bp":700,
   "look":[["grave",-5.4,3.0,0],["basket",2.6,0.8,0]],"other_look":[],
   "bark":["No nets today?","Not till Sunday."],"folk":"We've had no fish for a week, and nobody has said a word about it. That's how you know that we're sorry.","other":"{village} thought it was us. They came and said so. That can't have been easy.",
   "road":"They've stopped fishing in {village}, for a dead boy. A village that lives on fish. Think of that.",
   "week":{"who":"fisher","say":"\"{elder} ties my knots now. Better than mine, they always were.\" {fisher} looks at the water. \"There's still a boat of mine out there somewhere. I find I don't want it back.\"","give":0}},
  "kept":{"sum":"{village} casts its nets further down, and thinks it knows why.","price_bp":900,
   "look":[["boat_hire",-4.4,2.4,75],["basket",2.6,0.8,0]],"other_look":[],
   "bark":["Three. Three fish!","It's the bad water."],"folk":"Poor catches. The good water has gone sick, a traveller found it out. We were lucky that somebody told us, I suppose.","other":"{village} says the lake is sick. We drink from it. We've never been better.",
   "road":"Thin years in {village}. The best stretch of water for miles, and they row past it.",
   "week":{"who":"elder","say":"{elder} waits until the others have gone by. \"He's quiet now. I'm not. Every evening they come in with empty baskets and tell me about the bad water.\" Something small and heavy goes into your hand. \"It was to be for his own boat.\"","give":35}},
  "blamed":{"sum":"{village} set spears against {other}, on a stranger's word.","price_bp":1200,
   "look":[["old_spears",-2.6,0.7,0],["patrol_barrier",4.2,3.0,90],["basket",2.6,0.8,0]],"other_look":[["old_spears",2.6,0.7,0]],"gone":["elder"],
   "bark":["Anything from over there?","Smoke. Just supper."],"folk":"We keep watch at the landing now. Two nights ago the nets were cut again, with four of us sitting there. {elder} moved away. Couldn't bear the quarrel, I expect.","other":"One of ours went over to {village} to sell eggs. He came back without the eggs and without two teeth.",
   "road":"Keep to the middle of the road between {village} and {other}. They throw things, both of them.",
   "week":{"who":"fisher","say":"\"We caught one of them! At the nets, at night!\" {fisher} doesn't sound as glad as the words. \"He says he was only looking for his dog. There was a dog. It came afterwards.\"","give":0}},
  "left":{"sum":"{fisher} of {village} caught the one who cut the nets.","price_bp":500,
   "look":[["grave",-5.4,3.0,0],["grave",-6.6,3.0,0],["basket",2.6,0.8,0]],"other_look":[],"gone":["elder"],
   "bark":["It was dark. That's all.","It was very dark."],"folk":"{fisher} waited by the nets with a knife. It was dark, and it was {elder}. There was no quarrel between them. There never had been.","other":"They carried an old body up the hill in {village}. Nets, they say. Over nets.",
   "road":"Somebody was killed in {village} for cutting a net. The one who did it has fished for {elder}'s household ever since, and won't be paid.",
   "week":{"who":"fisher","say":"\"You asked about the nets, that time. Or did you only look?\" {fisher} isn't angry. \"I've gone through everybody who might've told me. I'm nearly at the end of the list.\"","give":0}}}})

# ------------------------------------------------------------------ timber
M.append({"id":"hung_saw","trade":"timber","title":"The saw that hangs",
 "about":"the saw that hangs still",
 "people":{"sawyer":{"pick":["work"]},"mate":{"pick":["home"]},"smith":{"pick":["work","inn"],"in":"other"}},
 "sight":[["cart_wheel_broken",-2.6,0.7,10],["crate",-3.4,1.0,0],["hammer",2.6,0.8,0]],
 "overheard":[["Saw's still hung up.","Let it hang."],["How's the hand?","Lighter."]],
 "hint":"Nobody saws. {sawyer} will tell you about iron in the trees. {mate} can show you what it does.",
 "says":{
  "sawyer":[
   S("{sawyer} looks at the wall for some time. \"They bought that wood over our heads. {other} did. Roots and all, with a seal on it. So I thought, let them come with their saws. Two pails of spikes, one to a trunk, at the height where it hurts.\" The voice goes. \"And then {mate} got up early to fell a few for me. As a kindness.\"",["bought"],None,["owned"]),
   S("\"One blade gone in a morning, and three of {mate}'s fingers with it. There's iron in the trees. Somebody walked through my best stand with a hammer.\" {sawyer} speaks fast and looks past you. \"I won't cut there. And there's nowhere else to cut.\"",None,None,["spikes"])],
  "mate":[
   S("\"Three. You count them. You go on counting them.\" {mate} holds up the hand quite calmly. \"I picked one of those spikes out afterwards. New, and square. Nobody here makes them square. They do in {other}. And it was {other}'s people who were up by {place} all last month, with a cord.\"",None,None,["square"])],
  "smith":[
   S("\"Square ones, that's right, I sold those.\" {smith} turns the spike over. \"Two pails. I remember it, because nobody ever wants two pails. {sawyer} came over for them, from your {village}. Paid at once and forgot the change.\" Slowly {smith} puts the spike down. \"Why? What did you build with them?\"",["found"],None,["bought"]),
   S("\"We've bought a wood. With a seal and a string and everything. As soon as {village} is done sulking we'll go and cut it.\"")]},
 "trace":{"needs":["square"],"name":"the pail under the root","prop":[["pail",0,0,0],["hammer",0.6,0.3,70],["crate",-0.9,0.2,20]],
  "say":"Under a root stands a pail, half full of new square spikes. From here a line of stakes runs straight through the trees, and every stake has the mark of {other} cut into it. The spikes and the stakes don't belong together. Whoever drove the stakes wants the wood. Whoever drove the spikes would sooner see it spoilt.","marks":["found"]},
 "ways":[
  {"id":"pull","at":"sawyer","label":"Then we pull them out again. Every one, today.","if":["owned"],"not":["pulled"],"hours":5,"marks":["pulled"],"say":"It takes until your hands won't close. {mate} comes up at noon, sees {sawyer} with the tongs, and understands it without anybody saying a word. Then {mate} sits down on a stump and holds the pail with the good hand. A hundred and six. Now somebody would have to talk to {other}."},
  {"id":"halve","at":"smith","label":"The spikes are out. Half the wood for you, half for them.","if":["pulled"],"end":"halved","say":"\"Half? We've paid for the whole of it.\" {smith} looks at your hands, at the blisters. \"How many were there?\" You say it. {smith} thinks about somebody from here, with a saw, early in the morning. \"Half,\" says {smith}."},
  {"id":"tell","at":"mate","label":"It was {sawyer} who drove them in.","if":["owned"],"not":["pulled"],"end":"split","say":"{mate} doesn't get up. \"{sawyer} held my arm,\" says {mate}. \"All the way down the hill. Held it up, so I shouldn't lose more. And didn't say anything.\" By evening {sawyer}'s house is empty, and the saw hangs where it hung."},
  {"id":"burn","at":"sawyer","label":"Pull up {other}'s stakes and burn them.","if":["spikes","found"],"not":["owned"],"end":"line_burnt","hours":2,"say":"The stakes burn quickly, they're good dry ash. {sawyer} is loud and cheerful and sets the saw going the same afternoon, in the other half of the wood, as fast as it'll run. Whatever is to be cut must be cut before {other} comes to look."}],
 "goal":[
  G("smith","{other} bought the wood; they could still share it",["pulled"]),
  G("sawyer","{sawyer} has something to say about two pails of spikes",["bought"]),
  G("smith","somebody in {other} sells square spikes",["found"]),
  G("trace","people of {other} went up there with a cord",["square"]),
  G("mate","{mate} was hurt at the saw",["spikes"]),
  G("sawyer","{sawyer} has hung up the saw")],
 "ends":{
  "halved":{"sum":"{village} and {other} cut one wood between them, half each.","price_bp":-900,
   "look":[["cart_body",4.4,2.2,90],["crate",-3.0,0.9,0],["bench",2.8,0.8,0]],"other_look":[["crate",2.8,0.8,0],["cart_body",-4.2,2.2,90]],
   "bark":["Their half's smaller!","It has better trees."],"folk":"The saw's going again. {mate} keeps the tally now, with the good hand. {sawyer} does the lifting for both.","other":"We plant one for each we fell. {village} thought of that. I'd have thought of it too, tomorrow.",
   "road":"You'll hear the saw of {village} a mile off. Two villages pull it, one at each end.",
   "week":{"who":"mate","say":"\"{sawyer} told me. Before you could, and before I'd asked.\" {mate} looks at the hand. \"It didn't grow anything back. But I sleep.\" A purse, not a heavy one. \"Tally-keeper's wages. I've no use for gloves.\"","give":25}},
  "split":{"sum":"{village} was told who had spiked the wood, and the sawyer went away.","price_bp":1100,
   "look":[["rubble",-3.0,0.9,0],["cart_wheel_broken",-2.4,0.7,10]],"other_look":[["crate",2.8,0.8,0]],"gone":["sawyer"],
   "bark":["Can you work the saw?","With seven fingers?"],"folk":"We know now. I'm not sure what we've got from it. The saw needs {sawyer}, and {sawyer} is gone.","other":"We've started on our wood. Slowly. We tap every trunk first.",
   "road":"The yard at {village} is shut. The best sawyer for miles is sleeping in barns and won't say the name of the place.",
   "week":{"who":"mate","say":"\"I went to look for {sawyer}. Yes, I did. I had a good sentence ready, I'd worked on it for days.\" {mate} shrugs. \"Couldn't find anybody to say it to.\"","give":0}},
  "line_burnt":{"sum":"{village} burnt the stakes of {other} and cut the wood down in a week.","price_bp":-1000,
   "look":[["cart_body",4.4,2.2,90],["rubble",-3.0,1.0,0],["old_spears",2.6,0.7,0]],"other_look":[["old_spears",-2.6,0.7,0]],
   "bark":["Sleep when it's felled.","It never stops!"],"folk":"We've never sold so much timber. There's a hillside of stumps up there. The rain comes straight down it into the lane.","other":"We had a wood. We had a paper with a seal. Now we have the paper.",
   "road":"Buy your boards in {village} now. In a month there won't be any, nor a tree to make them from.",
   "week":{"who":"sawyer","say":"\"Look at that yard! Full to the fence!\" {sawyer} laughs, and stops when {mate} walks by. \"Here. That's your part.\" The voice drops. \"Did {smith}, over there, ever say who bought the spikes? No? No. Good.\"","give":40}},
  "left":{"sum":"{other} came with its seal and its saws, and took the wood by {village}.","price_bp":900,
   "look":[["rubble",-3.0,0.9,0],["crate",2.8,0.8,40]],"other_look":[["cart_body",-4.2,2.2,90],["grave",4.8,2.4,0]],
   "bark":["They're felling up there.","I've got ears."],"folk":"{other} cut the whole stand. One of them hit a spike and bled to death before they had him on the road. {sawyer} went to the burying and stood right at the back.","other":"We lost a man in that wood. Iron in the trunk. If I ever find out who.",
   "road":"One killed at the felling by {village}. A spike in the tree, of all things. {sawyer} there buys drinks for anybody from {other}, and drinks nothing.",
   "week":{"who":"mate","say":"\"You had a look at my hand when you came through.\" {mate} turns it over. \"I've been thinking about that spike. New, and square. I don't think I'll go on thinking about it.\"","give":0}}}})

# ------------------------------------------------------------------ stone
M.append({"id":"sent_back","trade":"stone","title":"A load sent back",
 "about":"the stones by the door",
 "people":{"quarrier":{"pick":["work"]},"hewer":{"pick":["home"]},"mason":{"pick":["home","inn"],"in":"other"}},
 "sight":[["cart_body",4.4,2.0,90],["rubble",-2.8,1.0,0],["rubble",-3.9,1.4,70],["rubble",-3.2,2.2,140]],
 "overheard":[["They sent it back. All.","Don't touch it."],["Not one word, he said.","He just tipped it out."]],
 "hint":"It came this morning. The driver from {other} tipped it out and left without a word. {quarrier} cut that stone. {hewer} hauled it.",
 "says":{
  "quarrier":[
   S("{quarrier} listens until you've finished with the old graves. \"The best stone in the whole hill, and it lies under the fever year. My mother's down there. We struck one block, one, and it rang like a bell, and I went home and couldn't eat.\" A nod at the heap. \"So I cut the bad face again. And I knew it. You needn't say it.\"",["found"],None,["owned"]),
   S("\"Stone for a gable, over in {other}. It stood four days.\" {quarrier} hasn't touched the heap. \"I don't know what they expect. Am I to put it back in the hill?\"",None,None,["returned"])],
  "hewer":[
   S("\"A good stone rings. You knock and it answers. That one says 'tock'.\" {hewer} shows you, on the wall, twice. \"There's water in the face. I said so in spring. The good stone's out by {place}, but nobody will dig there and nobody will tell you why, so don't say you heard it from me.\"",None,None,["knew"])],
  "mason":[
   S("\"It came down at supper. My brother was sitting where he always sits.\" {mason} is picking slates out of the rubble and doesn't stop. \"He'll live, they tell me. They say it as if I ought to clap. That stone split like old bread, and somebody who cut it knew that.\"",None,None,["hurt"])]},
 "trace":{"needs":["knew"],"name":"the open cut","prop":[["rubble",0,0,0],["grave",1.4,0.6,0],["pail",-0.9,0.4,0]],
  "say":"The turf has been rolled back here and one block struck out, clean as cheese. The stone rings under your knuckles. In the wall of the cut you can see how the ground was filled, long ago and all at once, and what it was filled with. Somebody has put flowers in the hole. They're a week old.","marks":["found"]},
 "ways":[
  {"id":"rebuild","at":"quarrier","label":"Then go over and build that gable up again yourself.","if":["owned","hurt"],"not":["willing"],"marks":["willing"],"say":"\"With what? With that?\" {quarrier} looks at the heap and then toward the hill. \"There's the one good block. And there's the front step of this house, that rings too. My grandfather laid it. There's a front step at every house here.\" A pause. \"They'll set the dogs on me. Will you go first?\""},
  {"id":"let","at":"mason","label":"{quarrier} wants to come and build it again. Will you allow it?","if":["willing"],"end":"built","hours":3,"say":"{mason} lays two more slates. \"My brother says he wants to see the face of whoever comes.\" It turns out he wants to see it because he can't move his head and is bored to death. By dusk {quarrier} is on the scaffold, he's telling {quarrier} what's crooked, and both are enjoying it."},
  {"id":"shut","at":"quarrier","label":"Shut the bad face. And tell {other} why.","if":["knew"],"end":"shut","hours":2,"say":"{quarrier} thinks about it for as long as it takes to look at every house in the street. \"Then we've no trade,\" says {quarrier}. \"Then we're just some people on a hill.\" But the barrier goes up before evening, and {quarrier} walks over to {other} alone, on foot, without the cart."},
  {"id":"dig","at":"quarrier","label":"Dig out there. The dead don't build gables.","if":["owned"],"end":"dug","hours":3,"say":"They do it at once, so as not to have to decide it twice. Whatever comes up is put in sacks, and the sacks are carried round the back, where nobody has to walk past them. By evening the first cart is loaded. The stone is beautiful. Everybody says so, several times."},
  {"id":"hush","at":"hewer","label":"I never heard it say 'tock'. ({pay})","if":["knew"],"not":["found"],"pay":"hush","end":"hushed","say":"\"Neither did I, then,\" says {hewer}, and fetches the money from under a stone that rings. The heap by the door is loaded up again after dark. There are other villages. Most of them need a wall."}],
 "goal":[
  G("mason","{mason} has to let {quarrier} come",["willing"]),
  G("quarrier","shut the bad face, dig up the graves, or build the gable again",["owned","hurt"]),
  G("mason","a wall of that stone fell there. Ask who was under it",["owned"],["hurt"]),
  G("quarrier","{quarrier} knows what lies in the cut",["found"]),
  G("trace","there's better stone out there, and nobody will dig it",["knew"]),
  G("hewer","{hewer} hauled that stone",["returned"]),
  G("quarrier","{quarrier} cut the stone that was sent back")],
 "ends":{
  "built":{"sum":"The quarrier of {village} went to {other} and built the fallen gable up again.","price_bp":-600,
   "look":[["works_scaffold",-4.6,2.4,0],["crate",2.8,0.8,0]],"other_look":[["works_scaffold",4.6,2.4,0]],
   "bark":["Where's our front step?","In {other}. It rings."],"folk":"Half the front steps here are missing. We gave them for the gable. You have to step up now, like a goat.","other":"The gable's straight. My brother-in-law looked at it for a whole day to find something, and couldn't.",
   "road":"There's a gable in {other} made of other people's doorsteps. Go and see it, it's the finest thing for miles.",
   "week":{"who":"mason","say":"\"{quarrier} is here every other day. Nobody needs it, the thing's been finished since Tuesday.\" {mason} seems to be trying to look annoyed. \"They play dice, my brother and that one. I'm to give you this. It's what {quarrier} lost.\"","give":25}},
  "shut":{"sum":"{village} shut its quarry, and told {other} the reason.","price_bp":1300,
   "look":[["patrol_barrier",-3.4,1.6,0],["rubble",3.4,1.6,0]],"other_look":[],
   "bark":["Any work going?","Turnips. In {other}."],"folk":"No quarry, no carts, no money. The young ones hire out for the harvest. It's quiet. I'd forgotten that we have birds.","other":"{quarrier} stood in our street and said it, straight out. My cousin threw something. It missed. I believe on purpose.",
   "road":"{village} shut its own quarry. Nobody made them. I'd trust a stone from there now, if there were any.",
   "week":{"who":"quarrier","say":"\"I've started on a wall. Only a garden wall, from what's lying about. Every stone knocked on first.\" {quarrier} knocks on one, to show you. It rings. \"It's slow. You'd not believe how slow it is, if you don't lie.\"","give":0}},
  "dug":{"sum":"{village} opened a new quarry where its dead lay.","price_bp":-1200,
   "look":[["cart_body",4.4,2.0,90],["crate",-2.8,0.9,0],["sack",-6.0,3.6,0],["sack",-6.6,3.9,60]],"other_look":[["crate",2.8,0.8,0]],"gone":["hewer"],
   "bark":["What's in those sacks?","Don't sit there."],"folk":"The best stone in the country, and carts from the city come for it. {hewer} left. Said the new stone rings all right, it rings all night.","other":"Good stone, from {village}. It's in our new gable. My brother won't sit under it all the same.",
   "road":"They're rich in {village}. And they've sacks behind the houses, and every one of them tells you that it's lime.",
   "week":{"who":"quarrier","say":"\"We'll bury them again. Of course we will. Once there's time.\" {quarrier} counts out some money, new coins. \"I looked for my mother's sack. Nobody had put any names on them. I ought to have thought of that, oughtn't I?\"","give":45}},
  "hushed":{"sum":"The stone that was sent back to {village} was sold to somebody else.","price_bp":-900,
   "look":[["cart_body",4.4,2.0,90],["crate",-2.8,0.9,0]],"other_look":[["rubble",3.4,1.6,0],["patrol_barrier",4.6,2.4,0]],
   "bark":["All sold?","All sold. Don't ask."],"folk":"It went for a bridge, that load. A small bridge. I don't think anybody uses it.","other":"They've sold that stone again. We heard. We've written to people, but who reads?",
   "road":"Have you come over the new bridge? You have? Good. I went round by the ford. I'd seen where the stone came from.",
   "week":{"who":"hewer","say":"\"Were you ever at that bridge?\" {hewer} has a drink before noon. \"I was. I went out there and knocked on it, one after another. A child asked me what I was doing. I said, I'm listening whether anyone's at home.\"","give":0}},
  "left":{"sum":"The stone that was sent back to {village} was used again, and fell again.","price_bp":700,
   "look":[["rubble",-3.0,1.2,0],["grave",-5.2,2.8,0]],"other_look":[["rubble",3.4,1.6,0]],"gone":["quarrier"],
   "bark":["Who built that wall?","He's under it."],"folk":"There was a heap of stone by the door, so somebody used it. He was one of ours, this time. {quarrier} went off to {other} to give it all up to them, and they kept him there.","other":"{quarrier} of {village} is digging our ditches. Asked to. Nobody knows quite what to do about it.",
   "road":"Second wall down, out of {village}'s stone. It killed one of their own. You'd think a heap that comes back would tell people something.",
   "week":{"who":"hewer","say":"\"'Tock',\" says {hewer}. \"I should've shouted it. I should've gone from door to door like a madman and shouted 'tock'.\"","give":0}}}})

# ------------------------------------------------------------------ iron
M.append({"id":"night_hammer","trade":"iron","title":"A hammer in the night",
 "about":"the hammering at night",
 "people":{"smith":{"pick":["work"]},"neighbour":{"pick":["home"]},"host":{"pick":["inn","home"],"in":"other"}},
 "sight":[["sack",-2.6,0.8,0],["sack",-3.3,1.1,60],["pail",2.6,0.8,0],["barrel",3.3,0.9,0]],
 "overheard":[["Did you sleep?","With that hammer?"],["What is it, all night?","Horseshoes. So I'm told."]],
 "hint":"Every night, from dusk till the cock crows. Ask {smith}, and then ask {neighbour}, who lives next to it, and see if it's the same story.",
 "says":{
  "smith":[
   S("{smith} sees the red thread in your fingers and puts the hammer down for the first time today. \"That's my father's hair. There's a lock with every bag, so I'll know they still have him. Eleven blades, they said, and he walks home. I've made nine.\" {smith} wipes both hands, and goes on wiping them. \"I know what they do with them. I'm not stupid. I hammer all night, so they hear me at it. I'm as slow as I dare to be.\"",["found"],None,["owned"]),
   S("\"Horseshoes.\" The answer is there before the question. \"A large order. At night you see the colour of the iron better, any smith'll tell you that.\" It's true, too. There isn't a single horseshoe in sight.",None,None,["shoes"])],
  "neighbour":[
   S("\"Horseshoes! I've got a window, haven't I? Long, thin, and a hook at the end. You won't get that on a horse.\" {neighbour} leans closer. \"And someone leaves a bag for it, out by {place}. The smith goes out there at dusk and comes back looking like sour milk.\"",None,None,["seen"])],
  "host":[
   S("\"Robbed twice since the new moon, on that road there, and once at my own door. One of them broke his blade in it. Look.\" It's long and thin, with a hook at the end. {host} taps the stump. \"There's a smith's mark. I'd give {pay} to anybody who can read it to me.\"",None,None,["blade"])]},
 "trace":{"needs":["seen"],"name":"the flat stone","prop":[["waycairn",0,0,0],["sack",0.9,0.3,20]],
  "say":"A flat stone with a hollow under it. In the hollow are a bag of coins, a strip of leather with eleven notches, nine of them crossed through, and a lock of grey hair tied with red thread. The grass has been trodden flat by people who stood here and waited, and weren't in any hurry.","marks":["found"]},
 "ways":[
  {"id":"rise","at":"neighbour","label":"They have the smith's father. Wake everybody. We go up there tonight.","if":["owned"],"end":"fetched","hours":8,"say":"{neighbour} is out of the door before you've finished, and it turns out that a village which hasn't slept for a fortnight is in exactly the right mood. There were seven of them up there and thirty of you. One doesn't come back: the old carter, who went first because he was deaf and didn't hear the others say wait. The smith's father walks home on his own feet and complains the whole way."},
  {"id":"brittle","at":"smith","label":"Quench the last two too cold. And the next eleven.","if":["owned"],"end":"brittle","say":"{smith} looks at you, then at the trough. \"They'd ring right,\" says {smith} slowly. \"They'd shine. And the first time they met anything harder than a purse...\" The hammer starts again before dusk. It sounds the same as ever. You'd have to be a smith to hear that it's laughing."},
  {"id":"finish","at":"smith","label":"Make the last two. I'll carry them up myself.","if":["owned"],"end":"eleven","hours":6,"say":"You lay them under the stone, all wrapped, and wait where you were told to wait. At dawn an old man comes down the path, blinking. Nobody else shows himself. Somewhere above you somebody tries a blade on a branch, and it goes through like water."},
  {"id":"betray","at":"host","label":"That's the mark of the smith of {village}. ({pay})","if":["blade"],"pay":"hush","end":"betrayed","say":"{host} pays at once, and doesn't ask how you know. Toward evening some twenty people set out for {village}, with torches, though it's still light."}],
 "goal":[
  G("host","ask what blades the robbers carry, on the road to {other}",["owned"],["blade"]),
  G("smith","make the last two, spoil them, or go up and fetch the old man",["owned"]),
  G("smith","{smith} will know whose hair that is",["found"]),
  G("trace","somebody leaves a bag for {smith} there",["seen"]),
  G("neighbour","{neighbour} has a window on the smithy",["shoes"]),
  G("smith","{smith} hammers all night")],
 "ends":{
  "fetched":{"sum":"{village} went up by night and fetched the smith's father home.","price_bp":-700,
   "look":[["old_spears",-2.6,0.7,0],["bench",2.8,0.8,0],["grave",-5.4,3.0,0]],"other_look":[["basket_goods",2.8,0.8,0]],
   "bark":["Quiet tonight.","I can't sleep for it."],"folk":"The old man sits before the smithy and tells everybody that they hold the hammer wrong. We lost the carter. We've put him where he can see the road.","other":"The road's safe. {village} did that. In their nightshirts, if you believe the half of it.",
   "road":"Seven robbers above {village}, and the whole village went up in its nightshirts and fetched them. I'd have paid to see it.",
   "week":{"who":"smith","say":"\"I've nine blades here that nobody ought to have.\" {smith} is beating one of them flat. \"They'll be scythes. The carter's widow gets the first. And you get the bag that was under the stone. It's your bag, I should think, if it's anybody's.\"","give":40}},
  "brittle":{"sum":"The smith of {village} went on making blades, and they broke.","price_bp":300,
   "look":[["patrol_barrier",-3.0,1.4,0],["rubble",3.0,1.0,0]],"other_look":[["rubble",3.4,1.4,0]],"gone":["smith"],
   "bark":["No hammer?","Not since Tuesday."],"folk":"They came down in the end, with three broken swords and a question. {smith} had gone by then, with the old man on a borrowed mule. They'd counted on somebody opening the door.","other":"They came again, and one hit my door with his sword, and it flew into pieces. He looked at it. I've never laughed so much in all my life.",
   "road":"The robbers up there have become very polite. They ask first. I heard that their swords break.",
   "week":{"who":"neighbour","say":"\"There's a letter. Well, a horseshoe, with a string on it and a bit of red thread.\" {neighbour} has hung it over the door. \"They're alive, then. It's the first horseshoe I ever saw from that smithy.\"","give":0}},
  "eleven":{"sum":"The smith of {village} made all eleven blades, and the old man came home.","price_bp":-300,
   "look":[["sack",-2.6,0.8,0],["bench",2.8,0.8,0],["guild_strongbox",-3.6,1.0,0]],"other_look":[["grave",3.8,1.8,0],["grave",5.0,1.8,0],["patrol_barrier",6.4,3.2,90]],
   "bark":["Eleven more, I hear.","Hush. He's home."],"folk":"The father's home, and the hammer still goes at night. There was another bag under the stone, you see. Without any hair in it. Only money.","other":"Don't take the road after noon. They've good swords now, every one of them. Good swords! Where do such people get good swords?",
   "road":"I pay a toll above {village}. To gentlemen with new swords. They all have the same smith's mark, and I'd rather not have noticed it.",
   "week":{"who":"smith","say":"\"He won't eat at my table. My father. He asked what it cost, and I told him.\" {smith} holds out a bag you've seen before. \"I'd like you to have some of it. I'd like everybody to have some of it.\"","give":50}},
  "betrayed":{"sum":"{other} was told whose mark was on the robbers' blades.","price_bp":1500,
   "look":[["rubble",-2.8,1.0,0],["rubble",2.9,1.1,50],["patrol_barrier",4.6,2.6,90]],"other_look":[["old_spears",2.6,0.7,0]],"gone":["smith"],
   "bark":["Who'll shoe the horses?","{other}. For double."],"folk":"They pulled the smithy half down, and took {smith} along with them. Three days later we found the old man, out by the stone. Nobody had told us there was an old man.","other":"We've got the one who made the blades. Never said a word about a father until it was over. Why would anyone keep quiet about that?",
   "road":"They've locked up a smith in {other}. The robberies go on. They've nine swords, and that's enough, if you know how to hold them.",
   "week":{"who":"neighbour","say":"\"I told you about the window,\" says {neighbour}. \"Nobody else. I thought you'd do something about it.\" The shutters on that side are nailed up. \"Well, you did.\"","give":0}},
  "left":{"sum":"The eleventh blade was fetched from {village}, and nobody came home for it.","price_bp":800,
   "look":[["pail",2.6,0.8,0],["grave",-5.4,3.0,0]],"other_look":[["grave",3.8,1.8,0]],
   "bark":["The hammer's going.","There's nothing under it."],"folk":"There was a father, it turns out. They found him by the stone, after the last blade. {smith} hammers every night as before, only there's no iron on the anvil.","other":"Two dead on the road, and good swords did it. We ask everybody who comes through. Nobody has ever seen anything.",
   "road":"If you sleep in {village}, stop your ears. There's a smith who beats an empty anvil, and nobody has the heart to go in.",
   "week":{"who":"neighbour","say":"\"I could see it all from my window.\" {neighbour} speaks very low. \"I told people that there was something wrong. I told it as a funny story.\"","give":0}}}})

# ------------------------------------------------------------------ cloth
M.append({"id":"eleven_sheep","trade":"cloth","title":"Eleven sheep too many",
 "about":"the flock",
 "people":{"shepherd":{"pick":["work"]},"lender":{"pick":["inn","home"]},"weaver":{"pick":["home","inn"],"in":"other"}},
 "sight":[["yarn_basket",-2.6,0.8,0],["yarn_basket",-3.3,1.1,60],["basket",2.6,0.8,0],["pail",3.2,1.0,0]],
 "overheard":[["Count them again.","I'd rather not."],["Nice ears, they have.","Fresh ears."]],
 "hint":"We're wool people, we can all count sheep. There are eleven too many. {shepherd} says fog. {lender} says something else, and says it every evening.",
 "says":{
  "shepherd":[
   S("\"So {weaver} told you.\" {shepherd} breathes out. \"I didn't ask, that night. You hear a flock in the lane at three in the morning, and somebody crying who doesn't want to be heard. You open the gate. What would you do, ask for a paper?\"",["owned"]),
   S("\"They came in with the fog. Sheep do that.\" {shepherd} stands so that you can't see the fold, or thinks so. \"I've told everybody. If somebody misses eleven sheep, somebody can come and say it.\"",None,None,["fog"])],
  "lender":[
   S("\"Came in with the fog, and with their ears cut fresh?\" {lender} smiles, not very far up. \"I lent money to a weaver in {other}, against eleven sheep. The night before I came for them, they walked off. And here I'm not allowed to count. Prove whose they are, and there's {pay} in it. Somebody was up to something out by {place}; there's wool all over the thorns.\"",None,None,["debt"])],
  "weaver":[
   S("{weaver} sees the thread with the ears on it, and draws you round the corner by the sleeve. \"If {lender} takes the flock, I've a loom and nothing to put on it. So I walked them over in the night. {shepherd} opened the gate and didn't ask me one single question.\" {weaver} has to stop for a moment. \"Do you know how seldom that happens?\"",["found"],None,["owned"]),
   S("\"Sheep? I had some. They died.\" {weaver}'s fingers go on working at something that isn't there. \"Everything dies. Good day to you.\"")]},
 "trace":{"needs":["debt"],"name":"the trodden pen","prop":[["basket",0,0,0],["pail",0.9,0.4,0],["yarn_basket",-0.9,0.5,0]],
  "say":"Somebody wove a pen here out of living branches, for one night. There's wool on every thorn. On a stake hang eleven scraps of ear on a thread, side by side and all with the same notch, the mark of a house in {other}. Whoever did it cut as little as possible. There's a rag, too, with salve on it.","marks":["found"]},
 "ways":[
  {"id":"pay","at":"lender","label":"What does {weaver} owe you? I'll pay it. ({cost})","if":["owned"],"cost":"debt","end":"paid","say":"{lender} counts it, and then again, and is visibly put out. \"And what do you get from it?\" You can't think of an answer that {lender} would understand. The next morning {weaver} comes over with the loom on a cart, since the sheep have got used to it here."},
  {"id":"shear","at":"shepherd","label":"Shear them all, every sheep here. And nick every ear.","if":["owned"],"end":"shorn","hours":4,"say":"Half the village turns up with shears, and nobody has asked them to. They do the whole flock, so that one naked sheep looks like another. By dark the first of {weaver}'s debt is lying in the shed, in bales. The sheep are standing about, looking insulted."},
  {"id":"point","at":"lender","label":"They're in {shepherd}'s fold. All eleven. ({pay})","if":["found"],"pay":"hush","end":"seized","say":"\"There, you see,\" says {lender}, and pays in small coins, so that it takes longer. The sheep are driven out by the front gate at noon, when everybody's in the street. {shepherd} holds the gate open for them. {shepherd} looks at you, not at {lender}."}],
 "goal":[
  G("shepherd","hide the flock, or see {lender} paid. It's for you to say",["owned"]),
  G("weaver","the notch is a weaver's mark, from {other}. Ask whose sheep they are",["found"]),
  G("trace","there's wool on the thorns there",["debt"]),
  G("lender","{lender} has another story than the fog",["fog"]),
  G("shepherd","{shepherd} has eleven sheep too many")],
 "ends":{
  "paid":{"sum":"The flock was paid for, and the weaver of {other} set up the loom in {village}.","price_bp":-1000,
   "look":[["loom",-3.2,1.2,0],["yarn_basket",2.6,0.8,0],["yarn_basket",3.3,1.0,60],["bench",4.6,1.2,0]],"other_look":[["yarn_basket",2.8,0.8,0]],
   "bark":["Is that a loom?","That's three, now."],"folk":"There's a loom going by the fold from morning till night. {lender} is the best customer. Complains about every ell, and buys it.","other":"Our weaver works over in {village} now, and comes home on Saturdays with cloth on the arm. We've never had such trousers.",
   "road":"If you need a cloak, go to {village}. Somebody paid a stranger's debt there, and they've been showing off ever since.",
   "week":{"who":"weaver","say":"\"Hold still.\" {weaver} measures you across the shoulders with a cord, without asking. \"I can't pay it back. Not this year. But this is the first piece off the loom, and I've sold it, and half is yours. Don't pull such a face. I know how to count too.\"","give":35}},
  "shorn":{"sum":"{village} sheared every sheep it had in one day, and nobody there could say whose it was.","price_bp":-400,
   "look":[["sack",-2.6,0.8,0],["sack",-3.4,0.9,60],["sack",-3.0,1.7,20],["bench",2.8,0.8,0]],"other_look":[["yarn_basket",2.8,0.8,0]],
   "bark":["Cold day to be a sheep.","I didn't see a sheep."],"folk":"{lender} has asked every one of us. Every one of us has a bad memory. It runs in the village.","other":"{weaver} is paying {lender} off now, in wool, a bale at a time. Nobody knows where it comes from. We all know where it comes from.",
   "road":"Never seen such naked sheep as in {village}. I asked whose they were. The whole street began to talk about the weather.",
   "week":{"who":"shepherd","say":"\"{lender} came with a man from the court. He looked at the sheep for a long time, and he said that he couldn't take evidence from anything so ugly.\" {shepherd} grins. \"Our own wool's sold. We took a vote. The first of the money is yours.\"","give":20}},
  "seized":{"sum":"The flock was found in {village} and driven off by the lender.","price_bp":800,
   "look":[["pail",3.2,1.0,0],["patrol_barrier",-3.8,1.8,0]],"other_look":[["loom",3.4,1.6,40]],"gone":["shepherd"],
   "bark":["Quiet, that fold.","There's nobody in it."],"folk":"{shepherd} gave up the fold. Said a gate's no use if it's always the wrong one who comes through. {lender} is keeping the sheep. They don't thrive.","other":"There's a loom standing in the road, if you want it. {weaver} put it there and went away. It's been rained on.",
   "road":"Somebody sold a weaver's sheep for silver, over in {village}. They'll tell you what the fellow looked like, too. A good deal like you, as it happens.",
   "week":{"who":"lender","say":"\"Business is business,\" says {lender}, \"and people here used to know that.\" Nobody else is standing anywhere near. \"Have something on me. Stay a while. You needn't talk, if you'd rather not.\"","give":10}},
  "left":{"sum":"The lender came to the fold of {village} with four men, by night.","price_bp":600,
   "look":[["rubble",-3.0,1.0,0],["patrol_barrier",-4.2,2.0,30]],"other_look":[["loom",3.4,1.6,40]],"gone":["shepherd"],
   "bark":["They broke the gate.","It wasn't even locked."],"folk":"{lender} hired four men from the city. {shepherd} stood in the gate. That's all, stood there. They say the arm will never be straight.","other":"{weaver} walked over to {village} when it was too late, to say that it wasn't {shepherd}'s doing. People do things like that when it's too late.",
   "road":"Four men with sticks against one shepherd, in {village}. And the gate was open the whole time, that's what gets me.",
   "week":{"who":"lender","say":"\"I never said that they should hit anybody.\" {lender} says it to the ground. \"I said, be firm. I've gone through it again and again. That's what I said, be firm.\"","give":0}}}})

# ------------------------------------------------------------------ trade
M.append({"id":"no_driver","trade":"trade","title":"The cart without a driver",
 "about":"the cart",
 "people":{"trader":{"pick":["work"]},"porter":{"pick":["home"]},"waiting":{"pick":["home","inn"],"in":"other"}},
 "sight":[["cart_body",4.4,2.0,90],["crate",-2.6,0.8,0],["crate",-3.4,1.0,30],["sack",2.7,0.8,0]],
 "overheard":[["Whose cart is that?","Nobody's. Unload it."],["Did he sing?","There was no he."]],
 "hint":"It came in at dawn two days ago, by itself. The mule knew the way. {trader} has the goods, and {porter} had the washing of the cart.",
 "says":{
  "trader":[
   S("{trader} reads the bill twice, although it's short. \"To be paid in {other}. So he'd already sold it.\" The crates behind {trader} are half unpacked, and very neatly. \"I said to myself, he'll have run off. They do run off. I said it several times a day.\"",["found"],None,["owned"]),
   S("\"It came by itself. The mule walked in at dawn and stood before my door, so I ask you, whose is it?\" {trader} is ticking off a list. \"Some of it spoils. Should I let it rot, out of respect? Respect for whom?\"",None,None,["goods"])],
  "porter":[
   S("\"There was blood on the brake. I washed it off. {trader} said the mule must've cut itself.\" {porter} rubs one palm with the other thumb. \"I looked that mule over twice. There isn't a scratch on it. But it was wet up to the belly, and there's one way only that's as wet as that, and it goes by {place}.\"",None,None,["blood"])],
  "waiting":[
   S("\"Late? He's always late. He sings when he comes to the last bend, so that we've time to put the pot on.\" {waiting} is carrying two bowls, and wipes one of them, which is dry. \"I've put it on twice already. It's all right. It's soup, it only gets better.\"",None,["told"],["pot"]),
   S("\"Yes,\" says {waiting}. \"I know. You told me.\" There's only one bowl now.",["told"])]},
 "trace":{"needs":["blood"],"name":"the man by the way","prop":[["rubble",0,0,0],["lantern",0.7,0.4,0],["bedroll",-0.9,0.2,40]],
  "say":"He's sitting with his back against a stone, as if he were having a rest. He's been dead for three days. The wheel must've gone over the leg, and he tied it up himself, and very nearly got it right. In his coat are a bill for the whole load, to be paid in {other}, and a wooden horse, not quite finished. He'd got as far as the ears.","marks":["found"]},
 "ways":[
  {"id":"bury","at":"trace","label":"Bury him here, and take the horse along","if":["found"],"not":["buried"],"hours":2,"marks":["buried"],"say":"The ground is soft, at least. You put the lantern at the head end, for want of anything better. The horse goes into your pocket. It has a very serious face for a horse."},
  {"id":"tell","at":"waiting","label":"He won't come. I found him.","if":["found"],"not":["told"],"marks":["told"],"say":"{waiting} sets the one bowl into the other, very carefully, and stands there with them. \"Did he sing?\" You don't know what to say to that. \"No. No, how could you know.\" Then, much later: \"There was a load. It was for all of us here, for the winter. Half of it would do, if somebody's got it. Half would do. I don't want any trouble.\""},
  {"id":"send","at":"trader","label":"It's their winter that's in those crates. Send it. All of it.","if":["owned"],"end":"sent","hours":2,"say":"\"All of it,\" says {trader}, and looks at the bill, and tears it across. It takes an hour to load what took two days to unpack. {porter} drives. On the last bend before {other} {porter} doesn't know whether to sing, and then does, and badly, and all the doors open."},
  {"id":"halve","at":"trader","label":"They're asking for half. They don't want any trouble.","if":["owned","told"],"end":"halved","say":"\"Half,\" says {trader}, quickly, before you can think of a different number. \"That's very decent. That's decent on both sides, isn't it?\" The better half stays on the shelves. It isn't a lie, nobody asked which half."},
  {"id":"keep","at":"trader","label":"Nobody else has seen this bill. ({pay})","if":["owned"],"not":["told"],"pay":"hush","end":"kept","say":"{trader} holds the bill to the lamp, and it's a surprisingly small flame. Then you get your money. Then {trader} asks whether you'd like a drink, and you both stand there and wait for somebody to say something to drink to."}],
 "goal":[
  G("trader","the winter of {other} is in those crates. Say what becomes of it",["found","told"]),
  G("waiting","somebody in {other} is waiting for him; and {trader} has the goods",["owned"]),
  G("trader","{trader} should see the bill",["found"]),
  G("trace","the mule was wet to the belly, and only that way is so wet",["blood"]),
  G("porter","{porter} washed the cart",["goods"]),
  G("trader","{trader} is unloading a cart that nobody came with")],
 "ends":{
  "sent":{"sum":"The dead driver's load went on from {village} to {other}, whole.","price_bp":400,
   "look":[["cart_pennant",4.4,2.0,0],["crate",-2.6,0.8,0],["hitching_rail",3.0,3.2,0]],"other_look":[["cart_body",4.4,2.0,90],["crate",2.8,0.8,0],["basket_goods",-2.8,0.8,0]],
   "bark":["Shelves are bare!","So they are."],"folk":"{trader} made a loss and tells everybody about it, rather proudly. The mule lives here now. It's called Late.","other":[S("The whole winter's stores, down to the last nail. And somebody had buried him decently. {waiting} goes out there on Sundays.",["buried"]),S("The whole winter's stores, down to the last nail. We went and fetched him home ourselves.")],
   "road":"An honest trader, in {village}! I took a detour to look. Seems quite an ordinary person.",
   "week":{"who":"waiting","say":[S("{waiting} has the wooden horse along. Somebody has finished the ears. \"They're too long,\" says {waiting}. \"I'm no good at it. They've got to stay like that now.\" The other hand holds some coins, counted. \"The village put it together. Do take it. We're bad at owing.\"",["buried"]),S("People take turns here to come and eat with {waiting}. \"I've never had so much company,\" says {waiting}. \"He'd have hated it. Here, the village put this together. We're bad at owing.\"")],"give":35}},
  "halved":{"sum":"The dead driver's load was shared between {village} and {other}, though not evenly.","price_bp":-500,
   "look":[["cart_body",4.4,2.0,90],["crate",-2.6,0.8,0]],"other_look":[["crate",2.8,0.8,0],["pail",3.6,1.0,0]],
   "bark":["Decent of {trader}.","Hm. Which half?"],"folk":"It was all done very properly. {porter} loaded the half for {other}, and hasn't spoken to {trader} since.","other":"They sent us half. It's the half with the ribbons and the pepper. We'd hoped for the half with the salt.",
   "road":"They've pepper on their porridge in {other} this winter. No salt, no oil, but pepper!",
   "week":{"who":"porter","say":"\"I went over, with my own cart,\" says {porter}. \"With the salt. It fell off a shelf, you see. A lot falls off shelves at our place, just now.\" A small shrug. \"{trader} counts it every evening and doesn't say anything.\"","give":0}},
  "kept":{"sum":"{village} kept the load of a cart that nobody had come with.","price_bp":-1400,
   "look":[["cart_body",4.4,2.0,90],["crate",-2.6,0.8,0],["crate",-3.4,1.0,30],["guild_strongbox",2.8,0.8,0]],"other_look":[["rubble",3.4,1.6,0]],"gone":["porter"],
   "bark":["Cheap, isn't it?","Don't ask why."],"folk":"Everything's cheap at {trader}'s. The cart's been painted green. {porter} has gone to work somewhere else.","other":"{waiting} still puts out two bowls. We've had to share out the last of the oil. The cart never came. They do run off, the drivers.",
   "road":"There's a green cart in {village}, with a mule that stops at every bend and listens. I didn't buy anything.",
   "week":{"who":"trader","say":"\"Somebody from {other} was here. Bought salt.\" {trader} arranges things that are quite straight already. \"Our salt. I mean, theirs. Counted out the money in tiny coins, and thanked me. Here, take something. Take it, and don't come in here for a while.\"","give":30}},
  "left":{"sum":"{other} came looking for its driver, and found the cart in {village}.","price_bp":900,
   "look":[["cart_body_raided",4.4,2.0,90],["rubble",-3.0,1.0,0],["patrol_barrier",3.2,3.4,0]],"other_look":[["grave",3.8,1.8,0]],"gone":["trader"],
   "bark":["Is the shop shut?","The shop's gone."],"folk":"They came over from {other}, a dozen of them, and there was his cart. {trader} swore he'd known nothing. Perhaps he hadn't. They took everything, the shelves too.","other":"We found him ourselves, in the end. He'd been sitting there for a fortnight, with his leg tied up. A fortnight, and {village} was selling our salt.",
   "road":"They smashed up the trading post at {village}. On account of a mule that knew the way.",
   "week":{"who":"porter","say":"\"I washed it off,\" says {porter}. \"The blood. I told you that, or was it somebody else? I've told a lot of people by now. It doesn't get any less.\"","give":0}}}})

# what hangs on the home town's board of each, and what one says of it in a breath
N={
"black_rye":("Who can open a barred door?","The granary of {village} is barred, the harvest was good, and nobody will say why. We ask for somebody with two legs and no cousins here. {mother}, {village}, {dir} of Belorgard.","they've barred their granary, and nobody says why"),
"cut_nets":("Three nets in three nights","Cut, not torn. Everybody in {village} knows who did it, and everybody knows somebody different. We ask for a stranger. {fisher}, {village}, {dir} of Belorgard.","somebody cuts the nets there, every night"),
"hung_saw":("The saw of {village} hangs still","There's iron in our trees, and it didn't grow there. It has had one blade and three fingers. Whoever isn't afraid of a wood: {sawyer}, {village}, {dir} of Belorgard.","there's iron in the trees there, and it didn't grow"),
"sent_back":("A load of stone, returned","Whoever knows something about stone, or about people: come to {village}, {dir} of Belorgard, and have a look at what stands before our door. Nobody here will touch it. {hewer}.","a load of stone came back there, and nobody will touch it"),
"night_hammer":("For the love of sleep","In {village} a hammer goes all night. We've asked. We were told horseshoes. We've counted our horses. Somebody should come and ask better: {neighbour}, {village}, {dir} of Belorgard.","a hammer goes there all night, and nobody knows at what"),
"eleven_sheep":("Lost: eleven sheep","Pledged to me, and gone in one night. In {village}, {dir} of Belorgard, eleven too many came in with the fog, and nobody there will let me count. A fee for whoever can. {lender}.","eleven sheep came in there with the fog, and nobody has lost any"),
"no_driver":("One cart, one mule, no driver","It came into {village} by itself. Does nobody miss him? Whoever knows the roads {dir} of Belorgard is asked to come and look. {porter}, {village}.","a cart came in there by itself, and nobody asks after the driver"),
}
for m in M: m["notice"]={"title":N[m["id"]][0],"offer":N[m["id"]][1]}; m["breath"]=N[m["id"]][2]
def Er(id,pick,title,offer,why,label,say): return {"id":id,"pick":pick,"title":title,"offer":offer,"why":why,"label":label,"say":say}
ERR=[
Er("letter",["home"],"A letter nobody will carry","It has lain at the Flagon for nine days, and it's for {who} in {village}, {dir} of here. {pay} on delivery. It isn't heavy. It only looks at you.","a letter from the Flagon is for {who}","There's a letter for you.","{who} reads it standing. \"It's from my brother. He says I mustn't open the other letter.\" A long look at you, and at your pockets. \"What other letter?\""),
Er("scythe",["home","elder"],"One whetstone, borrowed","From {who} of {village}, two years ago. We're ashamed to bring it back ourselves. Whoever goes {dir} anyway: {pay}, and not a word about who it was.","somebody's ashamed to bring back {who}'s whetstone","I've brought your whetstone back.","\"Two years!\" {who} weighs it in one hand. \"I bought another.\" The thumb goes along the edge of it. \"This was the better one. Who had it? No. Don't tell me, or I'll have to stop liking them.\""),
Er("alive",["elder","home"],"Is {who} still alive?","My aunt in {village} writes every month. This month nothing came. {Dir} of here, half a day there and back. {pay} for a true answer.","somebody here wants to know whether {who} is alive","They want to know whether you're alive.","\"I'd nothing to say this month,\" says {who}. \"Is that forbidden?\" You both think about it. \"Tell them I'm dead. No, don't. They'd come.\""),
Er("bet",["inn","home"],"To settle a bet","Does the innkeeper of {village} water the beer, or is that the river? Two of us have stopped speaking over it. Ask {who}, {dir} of here, to the face. {pay} from the loser.","two people here have a bet about {who}'s beer","Do you water the beer?","{who} puts the jug down, very gently. \"Who's asking? The fat one or the one with the ear?\" You say that you can't tell. \"Then you may tell them this: yes. But only for the two of them.\""),
Er("hat",["home"],"The wrong hat","After the last market I went home to Belorgard with somebody else's hat. Mine is green. This one belongs to {who} of {village}, {dir} of here: it's in the lining. {pay}, and bring me word how mine is.","{who}'s hat has been hanging in the wrong town","Is this your hat?","\"So that's where it was.\" {who} is wearing a green one and makes no move to take it off. \"Tell him his fits me better. He can keep mine. Tell him we've both improved.\""),
Er("tooth",["work","home"],"A warning for {who}","The tooth-puller sets out for {village} tomorrow, and {who} is on his list. We think it only fair that somebody should walk {dir} and say so. {pay}. The tooth-puller mustn't hear of this.","the tooth-puller has {who} on his list","The tooth-puller's coming. Tomorrow.","{who} shuts the mouth at once and doesn't open it again. There's some pointing: at you, at the heart, at a purse. Then {who} goes in, and you hear a bolt."),
Er("wedding",["home","inn"],"A wedding, and no answer","We invited the whole of {village}. Nobody has answered. Are we to bake for forty or for four? {who} would know, {dir} of here. {pay}, and a place at the table.","a wedding here still waits for {village}'s answer","Are you coming to the wedding or not?","\"But we answered!\" says {who}. \"We told your cousin.\" Whose cousin? {who} thinks, and goes rather pale. \"Somebody's cousin. He ate with us. He stayed for four days. Forty, tell them. Say forty.\""),
Er("recipe",["elder","home"],"Wanted: a secret","The cheese from {village} is better than ours, and it's the same cow. Whoever gets it out of {who}, {dir} of here, how it's done, has {pay} from me and may name the first wheel.","somebody here would give a lot for {who}'s secret","How do you make that cheese?","{who} looks up the street and down it. \"We forget it,\" whispers {who}. \"In the cellar. That's all. My mother forgot one, and hers did. You have to really forget it, mind. It can tell.\""),
]
# clean: no trailing blanks inside quotes
def clean(x):
    if isinstance(x,str): return x.strip()
    if isinstance(x,list): return [clean(y) for y in x]
    if isinstance(x,dict): return {k:clean(v) for k,v in x.items()}
    return x
ARR={"black_rye":"{village}: {mother} keeps looking from the barred granary to you, and back.",
"cut_nets":"{village}: {fisher} holds up a cut net, for anybody who'll look.",
"hung_saw":"{village}: {sawyer} stands beside a saw that isn't going.",
"sent_back":"{village}: {quarrier} walks round a heap of stone and won't touch it.",
"night_hammer":"{village}: {smith} is asleep on both feet, with a hammer in one hand.",
"eleven_sheep":"{village}: {shepherd} is counting sheep, and doesn't care for the answer.",
"no_driver":"{village}: {trader} is unloading a cart that nobody came with."}
GREET={
"black_rye":{"shared":"There's soup! Real soup!","burnt":"The soup's thin. Sit down!","sold":"Oh. It's you.","left":"You're late. We're not."},
"cut_nets":{"fetched":"Come and see the boat!","told":"No fish. Come in anyway.","kept":"How's the water, stranger?","blamed":"Friend or theirs?","left":"Mind the wet boards."},
"hung_saw":{"halved":"Mind your fingers! Welcome!","split":"Looking for a sawyer?","line_burnt":"Boards! Cheap boards!","left":"No wood here. None."},
"sent_back":{"built":"Step up! There's no step!","shut":"Knock on that. Go on!","dug":"Not behind the houses!","hushed":"You've heard nothing, eh?","left":"Not under the wall!"},
"night_hammer":{"fetched":"Slept well? So did we!","brittle":"Smith's gone. You knew.","eleven":"New swords on the road.","betrayed":"No horse shoed here now.","left":"You'll hear it tonight."},
"eleven_sheep":{"paid":"Hold still, I need your size!","shorn":"We never saw you. Welcome!","seized":"You. Shut the gate.","left":"The gate's off. Walk in."},
"no_driver":{"sent":"The mule's asking for you!","halved":"Pepper? We've only pepper.","kept":"Everything's cheap. Look.","left":"The shop's gone. Sorry."}}
for m in M:
    m["arrive"]=ARR[m["id"]]
    assert set(GREET[m["id"]])==set(m["ends"]),m["id"]
    for e,l in GREET[m["id"]].items():
        assert len(l)<=30,l
        m["ends"][e]["greet"]=l
M=clean(M)
assert all("breath" in m for m in M)
# what he does with his own hands, by what the village lives by (lead, 25 Dec): way -> the work
HANDS={
("black_rye","burn"):{"at":"here","n":4,"model":"sack","prompt":"[@interact] Carry a sack to the fire","why":"carry the black rye out to the fire",
 "begin":[{"if":["warned"],"say":"\"Tell {other} thank you, and no,\" says {keeper}. \"I'll not eat their barley. Not this year. They can have their money back first.\" Then {keeper} lifts the bar off the door, and turns round, and tells them. In the open street, what it is, and since when, and who has bought of it. There is shouting. {keeper} waits until it stops. Then, to you, not very steadily: \"Would you take the other end?\""},{"say":"\"All of it,\" says {keeper}, and lifts the bar off the door, and turns round, and tells them. In the open street, what it is, and since when, and who has bought of it. There is shouting. {keeper} waits until it stops. Then, to you, not very steadily: \"Would you take the other end?\""}],
 "steps":["The first sack goes on. It weighs what bread weighs.","A child holds its nose, and then its sister's.","The one who shouted loudest takes the other end.","The last one. Somebody coughs, and it isn't the smoke."]},
("cut_nets","fetch"):{"at":"other","n":3,"one":True,"model":"boat_hire","prompt":"[@interact] Take hold of the boat","why":"haul the drowned boy's boat out",
 "begin":"{fisher} says nothing at all, and then takes the knife out of the belt, the one that isn't for fish, and drives it into the doorpost, and leaves it there. \"I'll get {elder},\" says {fisher}. \"Go ahead of us. Take hold of it, so nobody says we stole it.\"",
 "steps":["It's stuck fast in the mud. It gives by a hand's breadth.","{elder} takes hold beside you, on the side where the boy must've sat.","It comes free all at once, and everybody sits down in the wet."]},
("hung_saw","pull"):{"at":"trace","n":5,"model":"timber_stack","prompt":"[@interact] Draw the spikes from this one","why":"draw the spikes out of the wood",
 "begin":"\"Every one,\" says {sawyer}, and hands you the longer tongs. \"I know which trees. I wish I didn't. I'll start at the far end.\"",
 "steps":["The first comes out screaming. So does the second.","Twenty. Your palms have noticed.","{mate} comes up with the bread, sees the tongs, and understands.","{mate} sits on a stump and holds the pail, with the good hand.","That's the last. {sawyer} counts them, and then counts them again."]},
("sent_back","let"):{"at":"other","n":4,"model":"rubble","prompt":"[@interact] Lift a stone up to {quarrier}","why":"lift the stones up to {quarrier}",
 "begin":"{mason} chips the old mortar off two more stones before answering. \"My brother says he wants to see the face of whoever comes.\" A pause. \"The ladder's there. Somebody'll have to lift.\"",
 "steps":["{quarrier} knocks on it, listens, and lays it.","This one was a doorstep once. It's worn in the middle.","\"Left!\" calls the brother from his bed. He's right.","The last one rings like a bell, and the whole lane hears it."]},
("night_hammer","finish"):{"at":"here","n":3,"one":True,"model":"hammer","prompt":"[@interact] Strike, while {smith} holds","why":"strike the last two blades with {smith}",
 "begin":"\"I can't hold and strike any more,\" says {smith}. \"Not both. You strike, I'll hold. Where I tap, there. Not where you think.\"",
 "steps":["You strike where you thought. {smith} says nothing, and taps again.","Now it rings right. Along the street a shutter opens, and closes.","That's eleven. {smith} doesn't look at it."]},
("eleven_sheep","shear"):{"at":"here","n":4,"model":"yarn_basket","prompt":"[@interact] Shear the next one","why":"shear the flock, before anybody comes to count it",
 "begin":"{shepherd} looks at the flock, and at you, and begins to grin. \"All of them. Ours too, ears and all, before {lender} has finished dinner. Then let {lender} find eleven.\" You're handed a pair of shears. \"Hold the head. They forgive you, if you hold the head.\"",
 "steps":["The first looks like a badly made bed.","People come out with shears of their own.","A snip of the ear for ours, to match. They take it badly.","Naked, and all with one short ear, they're all related. {shepherd} can't tell them apart."]},
("no_driver","send"):{"at":"here","n":4,"model":"crate","prompt":"[@interact] Load a crate","why":"load their winter back on the cart",
 "begin":"\"All of it,\" says {trader}, and looks at the bill, and tears it across. \"You take the crates, then. If I touch them again I'll start counting.\"",
 "steps":["Candles. A whole winter of evenings.","Salt, and something wrapped in a child's shirt.","{porter} takes one off your shoulder without a word.","The last one. {trader} puts something on top and won't say what."]}}
SAY2={("cut_nets","fetch"):"They come home with three men more than they left with, carrying a boat between them. Nobody casts a net that evening.",
("hung_saw","pull"):"It took until your hands wouldn't close. A hundred and six. Now somebody would have to talk to {other}.",
("sent_back","let"):"By dusk the gable stands. {quarrier} is still up there, the brother is telling {quarrier} what's crooked, and both are enjoying it.",
("night_hammer","finish"):"You lay them under the stone, all wrapped, and wait where you were told to wait. At dawn an old man comes down the path, blinking. Nobody else shows himself. Somewhere above you somebody tries a blade on a branch, and it goes through like water.",
("eleven_sheep","shear"):"By dark the first of {weaver}'s debt is lying in the shed, in bales. The sheep are standing about, looking insulted.",
("no_driver","send"):"{porter} drives. On the last bend before {other} {porter} doesn't know whether to sing, and then does, and badly, and all the doors open."}
# (said the same evening; what stays there to be looked at: name, words; what they think of him)
EVE={
("black_rye","shared"):("They're threshing in {other} tonight, for us. I could hear it from the lane, or I wanted to.","the bean by the granary door","Somebody has planted a bean where the bar used to stand, and tied it up with the string from a sack. There's a scrap of wood by it, with a drawing on it of a person carrying something. It has your boots.",20),
("black_rye","burnt"):("My clothes stink of it, and I'm not washing them yet. I'd rather smell it than eat it.","the bar of the granary","The bar hangs on two nails now, over the door it used to keep shut. Notches are cut into it, one for every sack that burnt. Beside the last one somebody has cut your boot, quite a good likeness.",15),
("black_rye","sold"):("It's gone, then? Good. Don't tell me where to.","an empty hook","The hook where the bar hung. Somebody has tried to scrape something off the wall below it. You can still read the first half: ASK WHO.",-5),
("cut_nets","fetched"):("They've set it down by the landing. {elder} is sitting in it. Let {elder} sit.","the boat","The name on the bow has been painted by somebody who doesn't often write. Under the thwart, where only a rower would see them, are the names of everyone who hauled. Yours is spelled the way they say it here.",20),
("cut_nets","told"):("{fisher} went in there an hour ago. There's still a light.","the knife in the doorpost","It has been driven in up to the handle and nobody has pulled it out. Children hang their caps on it.",12),
("cut_nets","kept"):("Bad water, is it? Lucky you came by, then.","a painted board","BAD WATER, says the board, and an arrow points down the bank. Somebody has put a small dish of milk under it. It isn't for a cat.",12),
("cut_nets","blamed"):("Let them come over the water tonight. Just let them.","the spears at the landing","Eleven fish spears, ground on both sides. On the wood somebody has scratched the name of {other}, and under it a row of strokes, for later.",8),
("hung_saw","halved"):("I'll be woken by that saw tomorrow. I'm looking forward to it, isn't that stupid?","the pail of spikes","A hundred and six spikes in a pail, by the saw, where everybody has to walk past them. On the rim is written: COUNT THEM. Somebody has, and somebody else has corrected it.",18),
("hung_saw","split"):("{sawyer}'s door is open and the stove's cold. That was quick.","the hanging saw","It has a coat of rust already, thin as breath. Somebody has drawn a face in it, and then wiped the face out.",0),
("hung_saw","line_burnt"):("Did you see them burn? Good dry ash. {other} always did have good ash.","the burnt stakes","One stake has been left standing, burnt to a point. The mark of {other} can still be read on it, if you know what it was.",10),
("sent_back","built"):("They were singing up on that scaffold. {quarrier}, singing! We heard it was dreadful.","the missing step","Where the front step was there's a gap, and a plank across it. Cut into the doorpost, at the height of your hand: MIND THE STEP. YOU'LL FIND IT IN {other}.",18),
("sent_back","shut"):("There's a barrier across the quarry. I went and leaned on it. It holds.","the barrier","Every child of the village has knocked on the stone behind it, you can see the marks. By the good ones there's a cross. By the bad ones there's also a cross, but bigger.",12),
("sent_back","dug"):("They're beautiful, those blocks. I only wish they'd carried the sacks round the other way.","a block with a hollow","It was left lying because of the hollow in it. The hollow is about as long as a child. Rain stands in it, and somebody has put a flower on the water.",5),
("sent_back","hushed"):("What cart? I sleep soundly.","a stone in the grass","One was dropped when they loaded by night. You knock on it. It says 'tock'.",-5),
("night_hammer","fetched"):("Listen. No, listen! Nothing! Isn't it wonderful?","the old man's bench","It's been put where the sun comes first. A line of notches runs along the edge, one for each night the village didn't sleep. After the last somebody has carved a long, flat, snoring line.",25),
("night_hammer","brittle"):("It's at it again. Only, tonight it sounds pleased with itself.","a broken blade","It snapped a hand's breadth below the guard. The break is as grey and coarse as old bread. Somebody has hung it over the door the wrong way up, for luck.",8),
("night_hammer","eleven"):("The old man's back, did you see? {smith} is feeding him soup, and he says it's too thin.","a leather strip","Eleven notches, all crossed through. Under them a twelfth has been started.",10),
("night_hammer","betrayed"):("They took the bellows. What do they want with the bellows?","the anvil block","The anvil is gone and the block is still there, with two dents worn in the ground before it. They're deep. They fit a pair of feet that aren't yours.",-35),
("eleven_sheep","paid"):("You paid {lender}? With money? {lender} has been counting it ever since, out of pure grief.","the first cloth","A square of it hangs by the door, grey, and not quite straight on one side. Eleven small notches are woven into the edge. The twelfth figure has two legs, and your boots.",20),
("eleven_sheep","shorn"):("I've got blisters on my thumbs and I've seen nothing. Remember that. Nothing.","the wool on the nail","A tuft of wool on a nail by the fold, with a slip of wood: LAST ONE, DONE BY THE STRANGER. It was a very badly shorn sheep. They're proud of it.",25),
("eleven_sheep","seized"):("{shepherd} held the gate for them. Held it. I'd have dropped it on somebody's foot.","the gate","It has been taken off and leaned on the wall. The hinge side is worn quite smooth, by one hand.",-20),
("no_driver","sent"):("{porter} was practising, all the way down the street. A song! Somebody ought to tell {porter}.","the bill","The torn bill has been stuck together again and nailed up, with the sum crossed out. Under it, in another hand: PAID. And under that, a small horse, quite well finished, down to the hooves.",18),
("no_driver","halved"):("Half and half. That's fair, isn't it? They all keep asking me if it's fair.","the empty shelf","One shelf has been left empty, and a card stands on it: RESERVED FOR {other}. The dust on the card is thicker than the dust on the shelf.",8),
("no_driver","kept"):("New shelves, and all of them full. I don't ask. You don't either, I see.","the green cart","The paint is good, two coats. Where the driver's hand used to lie on the rail it won't hold. The wood there is too smooth.",5)}
for m in M:
    for w in m['ways']:
        h=HANDS.pop((m['id'],w['id']),None)
        if h: w['hands']=h; w['say']=SAY2.get((m['id'],w['id']),w['say'])
    for e,v in m['ends'].items():
        t=EVE.pop((m['id'],e),None)
        if t: v['eve'],v['regard']=t[0],t[3]; v['keep']={"name":t[1],"say":t[2]}
assert not HANDS and not EVE,(list(HANDS),list(EVE))

doc={"format":"realm-hamlet-matters","schema_version":1,
 "doc":"Cloud MQ (docs/cloud/mq/HAMLETS.md): what is going on in a hamlet of the near country, one matter for each trade, read by game/world/hamlets/hamlet_book.gd (HamletBook) and shown by valley_hamlets.gd. people: who it is, by their place in the cast (work, inn, home, elder; the first that is there), `in` other = in the neighbour hamlet. sight / look / other_look: props before the workhouse door, [model, metres to the side, metres out from the door, degrees]. says: what a person answers when asked, the first row whose `if` marks he has and whose `not` marks he has not. trace: what lies by the place between the villages, once `needs` is known. ways: rows in the talk with `at`. goal: the first row that fits. ends: what the village is afterwards; `left` is the end without him. A text may be a list of rows chosen like says. poor and rich are marks from the hamlet's wealth.",
 "rules":{"left_days":10,"asked_days":16,"after_days":7,"after_for":30,"in_m":14,"out_m":45,"minds_days":12,"road_from_m":300,"road_to_m":640,"road_ahead_m":110,"walk_mps":2.6,"walk_near_m":16,"road_days":20,"trace_off_m":7,"not_by":["bandit_camp","monster_lair","wolf_den","troll_bridge","necromancer_tower","plague_village","blight_heart","pirate_gibbets","bone_pit","lava_tube"]},
 "money":{"hush":[30,60],"debt":[40,70],"errand":[20,35]},
 "words":{"person_prompt":"[@interact] Speak with {who}","posted":"From {village}","out_there":"Ask about {village}, {dir} of here: {breath}. Their notice hangs on the board.","free_home":"{village}, {dir} of here: {breath}. Ask on the board, or go and see.","free_called":"{village}, {dir} by the road: {breath}.","objective_hands":"{place}: {why} ({done} of {all}).","objective_walk":"With {carrier}, on the road: {why}.","road_place":"the road to {village}","road_sub":"On the road to {village}","pin_road":"On the road to {village}: {title}","pin_hands":"{title}: {why}","card_talk":"Speak with {who} about {about}","card_talk_hint":"Not about the shop.","keep_prompt":"[@interact] Look at {thing}","free_road":"{village} is the nearest place from here, {dir} by the road.","errand_objective":"{who}, in {village}: {why}.","errand_paid":"{title}: done, and {pay} for it.","ask":"Ask about {about}","hint_head":"Even {head} has asked, and got no further.","trace_prompt":"[@interact] Look at {thing}","trace_sub":"By {place}","leave":"Leave it","go_on":"Go on",
  "no_money":"You go through your purse, and then once more. It isn't enough: {sum} is needed.","back":"Ask about something else.","pin":"{who}: {title}","pin_trace":"By {place}: {title}",
  "objective":"{who}, in {where}: {why}.","objective_trace":"By {place}: {why}.","journal":"{village}: {title}","seen_road":"Somebody has sat down by the road to {village}, with a cradle, and doesn't go on.","seen":"Something is wrong in {village}.","called":"{who} would like a word with you.","done":"{title}: settled."},
 "notices":{"first":["matter","matter","errand","matter"],"stays_days":3,"at_most":2},"errands":clean(ERR),"matters":M}
import sys; sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from road_matter import C
M.append(C)
doc=clean(doc)
json.dump(doc,open(TREE+'/data/themes/fantasy/hamlets/matters.json','w'),ensure_ascii=False,indent=1)
print(len(M),sum(len(m['ends']) for m in M))
