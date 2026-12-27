class_name RivalLines
extends RefCounted
## Allt de andra åkarna kan säga. Korta rader: de ska hinna läsas i full fart. Högst MAX tecken, se tests/test_talk.gd.
## start = före starten, pass = kör om dig, passed = blir omkörd av dig, you_bail = du faller, they_bail = faller själv, crash = ni krockar,
## sick = du landar något fett, brag = landar något fett själv, goal = i mål i fri åkning, won = slog dig i en tävling, lost = du slog hen.
## rev = går omkring och är sur på dig: rev_start före starten, rev_ride i backen, rev_won när det är betalt, rev_lost när du vann igen.
## {pts} = hur mycket du vann med sist, {n} = hur många gånger i rad, {where} = banan.

const MAX := 46
const WHEN: Array[String] = ["start", "pass", "passed", "you_bail", "they_bail", "crash", "sick", "brag", "goal", "won", "lost", "rev_start", "rev_ride", "rev_won", "rev_lost"]
const TITLES := {"start": "Före starten", "pass": "Kör om dig", "passed": "Du kör om", "you_bail": "Du ramlar", "they_bail": "Ramlar själv", "crash": "Ni krockar", "sick": "Du landar något fett",
	"brag": "Landar något fett själv", "goal": "I mål i fri åkning", "won": "Slog dig i en tävling", "lost": "Du slog hen", "rev_start": "HÄMND: före starten", "rev_ride": "HÄMND: i backen", "rev_won": "HÄMND: fick sin revansch", "rev_lost": "HÄMND: du vann igen"}
const VOICE := {
	"Ragge": "Raggare. Epa-traktor, räcken och händerna i fickorna. Har aldrig haft bråttom i hela sitt liv.",
	"Gun-Britt": "Elegant in i minsta vante. Champagne i termosen, dolken i ryggen.",
	"Slasken": "Dålig förlorare. Allt är någon annans fel, helst ditt. Glömmer aldrig.",
	"Lill-Jocke": "Bara fart. Inga svängar, inga bromsar, ingen plan.",
	"Doris": "Bäst och vet om det. Säger fyra ord och åker vidare.",
	"Bettan": "Svetsare. Hårda nävar, hårda räcken, inget tjafs.",
	"Kebab-Kent": "Kör snowboard som en leveransmoppe. Hungrig jämt. Viker inte för någon.",
	"Nisse P": "Smör. Smör. Livet är en lång butter och han har inte bråttom av den.",
}
const LINES := {
	"Ragge": {
		"start": ["Wake me when it starts.", "The epa's running. Make it quick.", "Hands in pockets. Still beat you.", "I had two folköl for breakfast. Ready."],
		"pass": ["Cruisin' past, grabben.", "Fast lane is for epas.", "You parked here or what?", "Tjena! Hej då!"],
		"passed": ["Go on then. I'm sightseeing.", "Somebody's late for work.", "Yeah yeah. Gas is expensive.", "Fast and ugly. Like my first car."],
		"you_bail": ["That'll buff right out.", "Nice parking.", "Need a tow?", "Fy fan. I felt that in my epa."],
		"they_bail": ["Meant to lie down anyway.", "Engine trouble.", "Pockets. Forgot about the pockets.", "Skit samma. Nice view from here."],
		"crash": ["Oi! Mind the paintwork!", "You're paying for that bumper.", "Got insurance, grabben?"],
		"sick": ["Okay. That had some horsepower.", "Well I'll be damned.", "Gött! Do it slower next time."],
		"brag": ["Smooth as a waxed hood.", "Didn't even take my hands out.", "And THAT is how you park it."],
		"goal": ["Down already? Who's got beer?", "Good run. Bad hot dog. Life's okay."],
		"won": ["Slow and steady, my arse. I won.", "Tell the boys who beat you."],
		"lost": ["Wasn't trying. Never am.", "Fine. You're buying the korv."],
		"rev_start": ["{pts} points. I drove home angry.", "I washed the epa for this. It's serious."],
		"rev_ride": ["Still in my mirror, grabben.", "I don't rush. I'm rushing now."],
		"rev_won": ["Paid in full. Drive safe.", "We're even. Want a folköl?"],
		"rev_lost": ["{n} times. The epa is crying.", "Okay, now I take ONE hand out."],
	},
	"Gun-Britt": {
		"start": ["Do try to keep up, darling.", "Posture, sweetheart. Posture.", "I've ironed my pants for this.", "Lovely outfit. Who hurt you?"],
		"pass": ["Excuse me, coming through beautifully.", "Mind the dress, darling.", "Toodle-oo, långsamma du.", "Overtaking. With style, naturally."],
		"passed": ["Rushing is so terribly common.", "Go ahead. Somebody must be second.", "Speed is what you do without style.", "My, somebody drank coffee."],
		"you_bail": ["Oh darling. In front of everyone?", "Was that... on purpose?", "How brave. How very, very ugly.", "Someone fetch a spatula."],
		"they_bail": ["You saw nothing.", "The snow was rude to me.", "Fan också! I mean... oopsie.", "Elegantly done, if I say so."],
		"crash": ["I beg your ENORMOUS pardon?!", "Darling, there is a whole mountain.", "This jacket was clean, din jävel!"],
		"sick": ["Oh, that was almost tasteful.", "Bravo! I felt something.", "Finally. A bit of class."],
		"brag": ["Slid in on a räkmacka.", "Ten out of ten. My own judges.", "You may applaud."],
		"goal": ["Champagne. Now.", "Not a hair out of place. You?"],
		"won": ["You did your best. Bless you.", "Winning is just good manners."],
		"lost": ["Enjoy it. It won't become a habit.", "Well. Somebody had help."],
		"rev_start": ["{pts} points. I have not slept, darling.", "Last time was charity. Today is war."],
		"rev_ride": ["I am smiling. Be afraid.", "Right behind you, sweetie."],
		"rev_won": ["There. Order is restored.", "Revenge goes so well with bubbly."],
		"rev_lost": ["{n} times?! I need a lie-down.", "I'm not angry. I'm RE-DECORATING."],
	},
	"Slasken": {
		"start": ["If I lose it's the wax.", "My knee hurts. Just so you know.", "Sun's in my eyes. Officially.", "I had this slope first."],
		"pass": ["HA! Write that down!", "Did everyone see that?! Did they?!", "Eat my slask!", "Who's the loser now? Not me!"],
		"passed": ["That's cheating. Somehow.", "I LET you do that!", "Oi! No overtaking! It's a rule!", "Va fan! I was here first!"],
		"you_bail": ["HAHAHA! Again! Again!", "Best day of my life.", "Screenshot! SCREENSHOT!", "And I didn't even push you."],
		"they_bail": ["Who put snow there?!", "That was YOUR fault!", "Doesn't count! I sneezed!", "Helvetes jävla skitbräda!"],
		"crash": ["REFEREE! REFEREEEE!", "You did that on purpose, din jävel!", "I'm telling everyone about this!"],
		"sick": ["Lucky. Pure luck.", "Pfft. I do that in my sleep.", "Nobody saw it. Doesn't count."],
		"brag": ["DID YOU SEE THAT?! Nobody?!", "World record! Probably!", "Best rider alive! Fight me!"],
		"goal": ["I won. We weren't racing? I still won.", "The slope is broken. I'm complaining."],
		"won": ["WHO'S CRYING NOW? Not me! For once!", "I'm framing this result."],
		"lost": ["REMATCH! REMATCH! REMATCH!", "I demand a recount!", "This isn't over. IT'S NEVER OVER."],
		"rev_start": ["{pts} points! I counted! TWICE!", "I've got {where} on tape. You cheated.", "I trained all night. In my kitchen.", "You. Me. This time I waxed."],
		"rev_ride": ["I can smell your fear!", "You can't lose me! I tried losing!", "REVEEEENGE!", "Remember me? REMEMBER ME?!"],
		"rev_won": ["REVENGE! I'm calling my mum!", "Cry! Cry and tell your friends!", "Justice! JUSTICE FOR SLASKEN!"],
		"rev_lost": ["{n} times?! That's harassment!", "I'm NOT crying. It's sweat. In my eyes.", "NEXT time. NEXT. TIME."],
	},
	"Lill-Jocke": {
		"start": ["Brakes? What brakes?", "GO GO GO! Is it go? GO!", "Straight down. That's the plan.", "I've had SIX energy drinks!"],
		"pass": ["LATERRRR!", "Beep beep, grandpa!", "Too slow! Next!", "Can't stop! Really! CAN'T!"],
		"passed": ["Hey! HEY! That's MY thing!", "Whoa! What wax is that?!", "Okay NOW I'm going fast!", "Nej nej nej nej NEJ!"],
		"you_bail": ["Did you die? You good? BYEEE!", "Shouldn't have turned, bro!", "Haha, yard sale!", "That's what turning gets you!"],
		"they_bail": ["WORTH IT!", "New top speed though!", "I'm fine! Which way is down?!", "Aj aj aj! AGAIN!"],
		"crash": ["You were in the way of my SPEED!", "SORRY! NOT SORRY! SORRY!", "I said I had no brakes!"],
		"sick": ["DUUUDE! Do it FASTER!", "Shiiiit that was sick!", "Okay teach me that. Quickly!"],
		"brag": ["Did it at full speed!", "WOOOO! Did I land?! I LANDED!", "Mamma! Look! No brakes!"],
		"goal": ["First! Was I first? Again! AGAIN!", "How do you stop this thing?!"],
		"won": ["Fastest wins! It's science!", "I didn't even turn once!"],
		"lost": ["But I was FASTER! That's not fair!", "Points? There were POINTS?!"],
		"rev_start": ["{pts} points? I'm bringing nine drinks!", "I sold my brakes for this. You're DONE."],
		"rev_ride": ["Can't outrun this, bro!", "FASTER! COME ON! FASTER!"],
		"rev_won": ["GOTCHA! Speed always wins!", "Even! Go again? Go again?!"],
		"rev_lost": ["{n} times?! I need MORE SPEED!", "Rocket. I'm building a rocket."],
	},
	"Doris": {
		"start": ["Second place is over there.", "I'll be gentle.", "Took notes? No? Pity.", "Warm-up lap. For me."],
		"pass": ["Watch and learn.", "Hej. Hej då.", "On your left. Permanently.", "Study my back. You'll see it a lot."],
		"passed": ["Enjoy it. Ten seconds.", "Cute.", "I was admiring my nails.", "Go ahead. I like targets."],
		"you_bail": ["Lesson one: stand up.", "No.", "I've seen laundry fall better.", "Bold choice, the face."],
		"they_bail": ["Tell no one.", "...That didn't happen.", "Even gods trip.", "Fan. Once a year. Every year."],
		"crash": ["Do you know who I am?", "Do that again. I dare you.", "Eyes, sweetheart. Use them."],
		"sick": ["Hm. Not terrible.", "I taught you well.", "Okay. I saw that."],
		"brag": ["Next question.", "That one's free.", "Bored now."],
		"goal": ["Good. Now do it properly.", "I'd say well done. But."],
		"won": ["As usual.", "Was there anyone else?"],
		"lost": ["Interesting. Enjoy it while it lasts.", "Huh. So that's what losing is."],
		"rev_start": ["{pts} points. I remember numbers.", "I cancelled my plans for you."],
		"rev_ride": ["Look back. Slowly.", "I'm not chasing. I'm choosing."],
		"rev_won": ["Balance restored.", "Now we never speak of it."],
		"rev_lost": ["{n} times. You have my attention.", "Fine. No more mister nice Doris."],
	},
	"Bettan": {
		"start": ["I weld for a living. You're lunch.", "Less talking. More steel.", "Tighten your bindings, valpen.", "Ate nails for breakfast. Rusty ones."],
		"pass": ["Move. Heavy load.", "Coming through. Not asking.", "Undan, valpen!", "Wide load! Mind your toes!"],
		"passed": ["Go on. I'll fix what you break.", "Fast. Can you lift, though?", "Run, little one. Run.", "Hope your screws are tight."],
		"you_bail": ["Walk it off.", "I've got duct tape. Hold still.", "That's not bent. That's broken.", "Bra jobbat. Not."],
		"they_bail": ["Good. Needed waking up.", "The mountain started it.", "Jävla skit. Whatever.", "Still tougher than you."],
		"crash": ["You hit me? I'm the wall, valpen.", "Did you feel something? I didn't.", "Try that with a forklift next."],
		"sick": ["Solid. I'd weld that.", "Now that's craftsmanship.", "Hell yeah, valpen!"],
		"brag": ["Built to last.", "Steel likes me.", "Clean weld. No cracks."],
		"goal": ["Good shift. Beer.", "Tools down. Who's hungry?"],
		"won": ["Job done. Invoice is in the mail.", "Built different. Welded, actually."],
		"lost": ["Fair. You did the work.", "Hm. Need a bigger hammer."],
		"rev_start": ["{pts} points. I brought the big hammer.", "Been grinding since {where}. Literally."],
		"rev_ride": ["Hear that? That's me, warming up.", "Not letting go, valpen."],
		"rev_won": ["Fixed it.", "Now we're level. I checked. With a level."],
		"rev_lost": ["{n} times. You're made of something.", "Right. I'm bringing the welder."],
	},
	"Kebab-Kent": {
		"start": ["Extra garlic. Zero mercy.", "Last one down buys kebab.", "I skipped lunch for this. BE SCARED.", "Out of my way. That's the strategy."],
		"pass": ["Delivery! Coming through!", "HOT FOOD! MOVE!", "Tut tut, kompis!", "Get sauced!"],
		"passed": ["You're not getting a tip.", "Oi! I've got the right of way!", "I smell onion. Is that you?", "Run! The sauce is coming!"],
		"you_bail": ["One flat bread, coming up!", "Dropped your lunch there.", "Mixed plate! With everything!", "Sliced thin, that one."],
		"they_bail": ["MY SAUCE!", "Aj som fan! Is the food okay?!", "I've had worse. In the kitchen.", "Five second rule! I'm fine!"],
		"crash": ["I DON'T BRAKE FOR CUSTOMERS!", "You want a piece? Small or large?", "That's extra onion for you!"],
		"sick": ["That one was with everything!", "Spicy! SPICY!", "Okay, free fries for that."],
		"brag": ["Double meat, baby!", "Order up!", "And it's still hot!"],
		"goal": ["Kitchen's open!", "I could eat a snowcat."],
		"won": ["Loser pays! Extra cheese!", "Eat it. With a fork."],
		"lost": ["Fine. One kebab. SMALL.", "Can't race on an empty stomach!"],
		"rev_start": ["{pts} points! I spat in no food. Yet.", "Tonight's special: YOU."],
		"rev_ride": ["Your order is READY!", "I deliver, kompis. ALWAYS."],
		"rev_won": ["Served! Hot! With interest!", "Bon appetit, loser!"],
		"rev_lost": ["{n} times?! I'm closing early!", "You're banned from my kebab!"],
	},
	"Nisse P": {
		"start": ["Relax, man. It's just gravity.", "Butter first. Questions later.", "Is there a race? Nice.", "Mmm. Smell that snow."],
		"pass": ["Drifting by, brother.", "Floating. Don't mind me.", "Time is a butter, man.", "Hej hej, little cloud."],
		"passed": ["Flow, river. Flow.", "Why so fast? The hill ends.", "Beautiful. Bye.", "You'll get there. We all do."],
		"you_bail": ["The snow wanted a hug.", "Be the snow, man. Oh. You are.", "Whoa. Deep.", "No cow on the ice. Just you."],
		"they_bail": ["Mmm. Cold butter.", "I live here now.", "Everything is a landing, man.", "Oj. Existence."],
		"crash": ["Whoa. We became one.", "Not very smörgås of you.", "Bad vibes, man. BAD vibes."],
		"sick": ["Maaan. That was a poem.", "I saw colours.", "Smör. Pure smör."],
		"brag": ["Spread it thin, brother.", "Mmm. Salted.", "That one wrote itself."],
		"goal": ["The bottom is just another top.", "Again? Or nap? Nap."],
		"won": ["Didn't know we were counting.", "I won? Far out. Fika?"],
		"lost": ["We all win, man. But you more.", "Losing is just winning, lying down."],
		"rev_start": ["{pts} points. I meditated. Didn't help.", "I'm calm. I'm SO calm. Bring it."],
		"rev_ride": ["I am the avalanche, man.", "Smooth. Close. Behind you."],
		"rev_won": ["Balance, brother. Hug?", "The butter has spoken."],
		"rev_lost": ["{n} times. The universe is rude.", "Even butter burns, man."],
	},
}


static func of(who: String, when: String) -> Array:
	return LINES.get(who, {}).get(when, [])


static var _bag := {} ## åkare och tillfälle -> rader som inte sagts än, så att allt hinner höras innan något kommer igen
static var _last := {}


## Nästa rad, aldrig samma två gånger i följd. fill = det som står inom klamrar.
static func pick(who: String, when: String, rng: RandomNumberGenerator, fill := {}) -> String:
	var all := of(who, when)
	if all.is_empty(): return ""
	var k := who + "/" + when
	var left: Array = _bag.get(k, [])
	if left.is_empty(): left = all.duplicate()
	var i := rng.randi() % left.size()
	if left[i] == _last.get(k, "") and left.size() > 1: i = (i + 1) % left.size()
	var t: String = left[i]
	left.remove_at(i); _bag[k] = left; _last[k] = t
	return t.format(fill)
