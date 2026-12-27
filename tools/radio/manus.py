"""Manuset till Radio Skavsår. Ändra texten här och kör `python tools/make_radio.py`.

Klipp(id, sort, sv, en, bädd, villkor)
  sort: jingel | prat | reklam | info        villkor: bana="street", lat="slask.ogg" ("own" = spelarens egna låtar), efter="i_gosta1" (bara när det klippet nyss har gått)
Rad: (vem, text) = replik, ("*", ljud) = ljudeffekt, ("*", 0.5) = tystnad i sekunder.
Vem: dj Ronny Halka, rek reklamrösten, korv Korv-Göte, hot receptionen, gosta Gösta i liften, rob pistsystemet, kor robotkören
"""
STATION = "Radio Skavsår"
FREKVENS = "97,4"
KLIPP = []


def Klipp(id, sort, sv, en, badd="", **villkor):
    KLIPP.append(dict(id=id, sort=sort, sv=sv, en=en, badd=badd, villkor=villkor))

# ------------------------------------------------------------------ jinglar
Klipp("j_sitter", "jingel",
      [("kor", "Radio Skavsår!"), ("rek", "Nittiosju komma fyra. Den sitter där den sitter.")],
      [("kor", "Radio Skavsår!"), ("rek", "Ninety seven point four. That is Swedish for blister.")], "ackord")
Klipp("j_sladden", "jingel",
      [("*", "svep"), ("kor", "Skavsår!"), ("dj", "Vi sänder tills någon hittar sladden.")],
      [("*", "svep"), ("kor", "Skavsår!"), ("dj", "On the air until somebody finds the plug.")], "ackord")
Klipp("j_mindre", "jingel",
      [("rob", "Radio Skavsår. Mer musik. Mindre Ronny."), ("*", 0.35), ("dj", "Vem fan har spelat in den där?")],
      [("rob", "Radio Skavsår. More music. Less Ronny."), ("*", 0.35), ("dj", "Who the hell recorded that one?")], "puls")

# ------------------------------------------------------------------ Ronny pratar
Klipp("d_morgon", "prat",
      [("dj", "God morgon. Klockan är... ja. Det är ljust i alla fall."), ("dj", "Ronny Halka här, Radio Skavsår. Jag har sovit i skidförrådet, och jag har aldrig mått bättre."), ("dj", "Det säger en del om resten av mitt liv.")],
      [("dj", "Good morning. The time is... well. It is light outside, anyway."), ("dj", "Ronny Halka here, Radio Skavsår. I slept in the ski storage, and I have never felt better."), ("dj", "That says a lot about the rest of my life.")])
Klipp("d_mandag", "prat",
      [("dj", "Jag ser er från fönstret här uppe."), ("dj", "Ni åker som om ni inte har något jobb att gå till på måndag."), ("*", 0.3), ("dj", "Jag är så jävla stolt.")],
      [("dj", "I can see you from the window up here."), ("dj", "You ride like people with no job to go to on Monday."), ("*", 0.3), ("dj", "I am so damn proud.")])
Klipp("d_chips", "prat",
      [("*", "burk"), ("dj", "Det där var en påse chips. Till er som lyssnar från kommunen."), ("*", "klunk"), ("dj", "En väldigt rinnig påse chips."), ("*", "rap")],
      [("*", "burk"), ("dj", "That was a bag of crisps. For those of you listening at the town hall."), ("*", "klunk"), ("dj", "A very wet bag of crisps."), ("*", "rap")])
Klipp("d_hotell", "prat",
      [("dj", "Någon frågade om jag kan åka själv."), ("dj", "Det är klart jag kan. Jag har åkt ut från tre hotell bara i år.")],
      [("dj", "Somebody asked if I do any riding myself."), ("dj", "Of course. This year alone I have been thrown off two lifts and out of three hotels.")])
Klipp("d_ligg", "prat",
      [("dj", "Ett tips till dig som just ramlade. Ligg kvar en stund."), ("dj", "Då ser det ut som att du vilar."), ("*", 0.25), ("dj", "Så har jag gjort sedan nittiosju.")],
      [("dj", "A tip for you who just fell over. Stay down for a while."), ("dj", "Then it looks like you are resting."), ("*", 0.25), ("dj", "I have been doing that since ninety seven.")])
Klipp("d_unders", "prat",
      [("dj", "Vi har gjort en lyssnarundersökning. Sju av tio tycker att jag ska prata mindre."), ("*", "klunk"), ("dj", "De andra tre är jag.")],
      [("dj", "We did a listener survey. Seven out of ten want me to talk less."), ("*", "klunk"), ("dj", "The other three are me.")])
Klipp("d_vader", "prat",
      [("dj", "Chefen säger att vi måste ha med vädret. Så här kommer vädret."), ("dj", "Titta upp."), ("*", 0.7), ("dj", "Sådär. Det var vädret.")],
      [("dj", "The boss says we must have the weather. So here is the weather."), ("dj", "Look up."), ("*", 0.7), ("dj", "There you go. That was the weather.")])

# ------------------------------------------------------------------ Ronny om låten som just var
Klipp("l_slask", "prat",
      [("dj", "Det där var Slask, med låten Slask. Den handlar om slask."), ("dj", "De är inte så djupa. Men de har alltid öl med sig.")],
      [("dj", "That was Slask, with the song Slask. It is about slask. Slush, for the tourists."), ("dj", "They are not very deep. But they always bring beer.")], lat="slask.ogg")
Klipp("l_hagel", "prat",
      [("dj", "Det där var Hagel Lofi. Bra musik om man vill somna i en lift."), ("*", 0.25), ("dj", "Fråga Gösta.")],
      [("dj", "That was Hagel Lofi. Good music for falling asleep in a chair lift."), ("*", 0.25), ("dj", "Ask Gösta.")], lat="hagel_lofi.ogg")
Klipp("l_ratta", "prat",
      [("dj", "Råtta. Inspelad i en källare, av en råtta, med två andra råttor på trummor."), ("*", "pip"), ("dj", "Man hör att de menar det.")],
      [("dj", "Råtta. Recorded in a basement, by a rat, with two other rats on drums."), ("*", "pip"), ("dj", "You can hear that they mean it.")], lat="ratta.ogg")
Klipp("l_egen", "prat",
      [("dj", "Den där låten har du lagt in själv."), ("*", 0.5), ("dj", "Det är modigt. Mer säger jag inte. Vi har en policy.")],
      [("dj", "That song, you put in yourself."), ("*", 0.5), ("dj", "That is brave. I will not say more. We have a policy.")], lat="own")

# ------------------------------------------------------------------ Ronny om banan
Klipp("b_pelle", "prat",
      [("dj", "Till er i backen. Parken är öppen, rälsen är hal, och sjukvårdaren heter Pelle."), ("dj", "Han är egentligen snickare. Men han har plåster.")],
      [("dj", "To everybody on the hill. The park is open, the rails are slippery, and the medic is called Pelle."), ("dj", "He is really a carpenter. But he has plasters.")], bana="hill")
Klipp("b_klockan", "prat",
      [("dj", "Slaskköping by night. Kommunen vill påminna om att det är förbjudet att åka på räckena."), ("*", 0.3), ("dj", "Kommunen går och lägger sig klockan nio.")],
      [("dj", "Slaskköping by night. The council reminds you that riding the handrails is forbidden."), ("*", 0.3), ("dj", "The council goes to bed at nine.")], bana="street")
Klipp("b_margit", "prat",
      [("dj", "Till dig som gled ner för hela räcket nyss. Margit på tredje våningen såg dig."), ("dj", "Hon gav dig en sexa. Hon tyckte att armarna var slarviga.")],
      [("dj", "To you who just slid that whole rail. Margit on the third floor saw you."), ("dj", "She gave you a six. She thought the arms were sloppy.")], bana="street")
Klipp("b_tisdag", "prat",
      [("dj", "Ni som är på Berget. Djup snö, inga pister, ingen täckning."), ("dj", "Min terapeut kallar det för att fly från problemen. Jag kallar det för tisdag.")],
      [("dj", "You out there on Berget. Deep snow, no groomers, no signal."), ("dj", "My therapist calls it running away from my problems. I call it Tuesday.")], bana="berget")
Klipp("b_stugan", "prat",
      [("dj", "Till dig som hoppade över stugan. Det bor faktiskt någon där."), ("*", 0.35), ("dj", "Det är jag. Skorstenen var ny.")],
      [("dj", "To you who jumped over the cabin. Somebody actually lives there."), ("*", 0.35), ("dj", "It is me. The chimney was new.")], bana="berget")
Klipp("b_tunnel", "prat",
      [("dj", "Vi har fått frågor om en hemlig tunnel i ravinen. Det finns ingen tunnel."), ("*", 0.4), ("dj", "Särskilt inte på höger sida.")],
      [("dj", "People ask about a secret tunnel in the ravine. There is no tunnel."), ("*", 0.4), ("dj", "Especially not on the right side.")], bana="berget")

# ------------------------------------------------------------------ reklam
Klipp("r_folkol", "reklam",
      [("*", "burk"), ("rek", "Folköl! Smakar som öl, fast i smyg."), ("rek", "Tre komma fem procent alkohol. Nittiosex komma fem procent hopp."), ("rek", "Folköl. Ta sex. Då känns det nästan.")],
      [("*", "burk"), ("rek", "Folköl! It tastes like beer, but in secret."), ("rek", "Three point five percent alcohol. Ninety six point five percent hope."), ("rek", "Folköl. Have six. Then you almost feel it.")], "polka")
Klipp("r_kladd", "reklam",
      [("rek", "Kladd! Vallan som fastnar på allt. Brädan. Händerna. Hunden."), ("rek", "Kladd. Nu även i håret.")],
      [("rek", "Kladd! The wax that sticks to everything. Your board. Your hands. The dog."), ("rek", "Kladd. Now also in your hair.")], "punk")
Klipp("r_slask", "reklam",
      [("rek", "Är du blöt? Är du kall? Då har du redan Slask på dig."), ("rek", "Slask. Kläder som släpper in naturen.")],
      [("rek", "Are you wet? Are you cold? Then you are already wearing Slask."), ("rek", "Slask. Clothes that let nature in.")], "surf")
Klipp("r_hagel", "reklam",
      [("*", "vind"), ("rek", "Hagel. Jackan för dig som aldrig fryser."), ("rek", "Och för dig som fryser, men är för stolt för att säga det."), ("rek", "Hagel. Håll käften och åk.")],
      [("*", "vind"), ("rek", "Hagel. The jacket for people who never get cold."), ("rek", "And for people who do, but are too proud to say it."), ("rek", "Hagel. Shut up and ride.")], "doom")
Klipp("r_gnag", "reklam",
      [("rek", "Gnag. Pjäxan som aldrig släpper taget."), ("rek", "Dag ett: ont. Dag två: ondare. Dag tre: du känner ingenting."), ("*", 0.2), ("rek", "Det är kvalitet. Gnag. Stolt sponsor av Radio Skavsår.")],
      [("rek", "Gnag. The boot that never lets go."), ("rek", "Day one: pain. Day two: more pain. Day three: you feel nothing."), ("*", 0.2), ("rek", "That is quality. Gnag. Proud sponsor of Radio Skavsår.")], "doom")
Klipp("r_duvslag", "reklam",
      [("*", "duva"), ("rek", "Duvslag. Luvtröjan för dig som sitter på ett räcke hela dagen och glor."), ("rek", "Nu med ficka för brödet."), ("*", "duva")],
      [("*", "duva"), ("rek", "Duvslag. The hoodie for people who sit on a rail all day and stare."), ("rek", "Now with a pocket for the bread."), ("*", "duva")], "surf")
Klipp("r_ratta", "reklam",
      [("*", "pip"), ("rek", "Råtta! Mode från gatans lägsta nivå. Vi har inget lager. Vi har ett hål."), ("rek", "Råtta. Ta det innan någon annan gör det."), ("*", "pip")],
      [("*", "pip"), ("rek", "Råtta! Fashion from the lowest level of the street. We have no warehouse. We have a hole."), ("rek", "Råtta. Take it before somebody else does."), ("*", "pip")], "punk")
Klipp("r_korv", "reklam",
      [("*", "tut"), ("korv", "Hallå, hallå. Korv-Göte här. Korv, tjugofem kronor. Korv med bröd, tjugofem kronor."), ("korv", "Bröd utan korv, åttio kronor."), ("*", 0.35), ("korv", "Det är principen.")],
      [("*", "tut"), ("korv", "Hello, hello. Hot Dog Göte here. Hot dog, twenty five kronor. Hot dog with bread, twenty five kronor."), ("korv", "Bread without hot dog, eighty kronor."), ("*", 0.35), ("korv", "It is the principle.")])
Klipp("r_korv2", "reklam",
      [("*", "tut"), ("korv", "Göte igen. Någon har frågat vad det är i korven."), ("*", 0.5), ("korv", "Den personen får inte köpa korv."), ("*", "fras")],
      [("*", "tut"), ("korv", "Göte again. Somebody asked what is in the hot dog."), ("*", 0.5), ("korv", "That person can not buy a hot dog."), ("*", "fras")])
Klipp("r_hotell", "reklam",
      [("*", "klocka"), ("hot", "Välkommen till Hotell Slask. Vi har säng och vi har dörr. I vissa rum har vi båda."), ("hot", "Frukosten serveras tills den är slut. Den är slut."), ("hot", "Hotell Slask. Fem stjärnor. Om man går ut och tittar upp.")],
      [("*", "klocka"), ("hot", "Welcome to Hotell Slask. We have beds and we have doors. In some rooms we have both."), ("hot", "Breakfast is served until it is gone. It is gone."), ("hot", "Hotell Slask. Five stars. If you go outside and look up.")], "hiss")

# ------------------------------------------------------------------ information
Klipp("i_pist", "info",
      [("*", "plong"), ("rob", "Pistrapport. Stora backen: öppen. Lilla backen: öppen. Berget: öppet, men det var inte vår idé."), ("rob", "Barnbacken: stängd. Barnen vann."), ("rob", "Slut på rapport.")],
      [("*", "plong"), ("rob", "Piste report. Big hill: open. Small hill: open. Berget: open, but that was not our idea."), ("rob", "Children's hill: closed. The children won."), ("rob", "End of report.")])
Klipp("i_hittegods", "info",
      [("*", "plong"), ("dj", "Hittegods. En vänsterhandske. En vänsterhandske. En vänsterhandske."), ("dj", "Och ett löständer."), ("*", 0.3), ("dj", "Saknar du allt det här, så vill vi gärna träffa dig.")],
      [("*", "plong"), ("dj", "Lost and found. One left glove. One left glove. One left glove."), ("dj", "And a set of false teeth."), ("*", 0.3), ("dj", "If all of this is yours, we would love to meet you.")])
Klipp("i_gosta1", "info",
      [("dj", "Vi har en lyssnare på linjen. Hallå?"), ("*", "klick"), ("gosta", "Ja hej, det är Gösta. Jag sitter i liften."), ("dj", "Trevligt. Vart ska du?"), ("gosta", "Hem. Sedan i tisdags."), ("dj", "Härligt. Vad vill du höra?"), ("gosta", "En motor.")],
      [("dj", "We have a listener on the line. Hello?"), ("*", "klick"), ("gosta", "Yes hello, this is Gösta. I am in the chair lift."), ("dj", "Lovely. Where are you going?"), ("gosta", "Home. Since Tuesday."), ("dj", "Wonderful. What do you want to hear?"), ("gosta", "An engine.")])
Klipp("i_gosta2", "info",
      [("*", "klick"), ("dj", "Gösta är kvar på linjen. Hur är läget i liften?"), ("gosta", "Det är en fågel här nu."), ("dj", "Är den snäll?"), ("gosta", "Den har tagit min macka. Men den lyssnar.")],
      [("*", "klick"), ("dj", "Gösta is still on the line. How are things in the lift?"), ("gosta", "There is a bird here now."), ("dj", "Is it nice?"), ("gosta", "It took my sandwich. But it listens.")], efter="i_gosta1")
Klipp("i_gosta3", "info",
      [("*", "klick"), ("gosta", "Hej, det är Gösta. De har startat liften!"), ("dj", "Men grattis!"), ("*", 0.3), ("gosta", "Den går baklänges."), ("*", "tuut")],
      [("*", "klick"), ("gosta", "Hello, it is Gösta. They started the lift!"), ("dj", "Congratulations!"), ("*", 0.3), ("gosta", "It is going backwards."), ("*", "tuut")], efter="i_gosta2")
