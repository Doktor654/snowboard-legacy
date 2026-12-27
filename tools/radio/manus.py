"""Manuset till Radio Skavsår. Ändra texten här och kör `python tools/make_radio.py`.

Klipp(id, sort, rader, bädd, villkor)
  sort: jingel | prat | reklam | info        villkor: bana="street", lat="slask.ogg" ("own" = spelarens egna låtar), efter="i_gosta1" (bara när det klippet nyss har gått)
Rad: (vem, text) = en hel tur, sagd i ett andetag. ("*", ljud) = ljudeffekt. ("*", 0.5) = tystnad i sekunder, ("*", -0.2) = nästa hugger in lite för tidigt.
Vem: dj Ronny Halka, rek reklamrösten, korv Korv-Göte, hot receptionen, gosta Gösta i liften, rob pistrapporten, kor gänget som ropar namnet
Skriv som folk pratar, och siffror med bokstäver.
"""
STATION = "Radio Skavsår"
FREKVENS = "97,4"
KLIPP = []


def Klipp(id, sort, rader, badd="", **villkor):
    KLIPP.append(dict(id=id, sort=sort, rader=rader, badd=badd, villkor=villkor))

# ------------------------------------------------------------------ jinglar
Klipp("j_sitter", "jingel",
      [("kor", "Radio Skavsår!"), ("rek", "Nittiosju komma fyra! Den sitter... där den sitter.")], "ackord")
Klipp("j_sladden", "jingel",
      [("*", "svep"), ("kor", "Skavsår!"), ("dj", "Ja, du... vi sänder tills någon hittar sladden.")], "ackord")
Klipp("j_mindre", "jingel",
      [("rob", "Radio Skavsår. Mer musik. Mindre Ronny."), ("dj", "Va? Men... vem fan har spelat in den där?")], "puls")

# ------------------------------------------------------------------ Ronny pratar
Klipp("d_morgon", "prat",
      [("dj", "God morgon! Klockan är, öh... ja, det är ljust ute i alla fall. Det är Ronny Halka här, på Radio Skavsår. Jag sov i skidförrådet i natt, och alltså... jag har aldrig mått bättre. Vilket säger en del om resten av mitt liv.")])
Klipp("d_mandag", "prat",
      [("dj", "Jag ser er från fönstret här uppe, va. Och alltså... ni åker som om ni inte har något jobb att gå till på måndag. Jag är så jävla stolt.")])
Klipp("d_chips", "prat",
      [("*", "burk"), ("dj", "Öh... det där var en påse chips. Till er som lyssnar från kommunen."), ("*", "klunk"), ("dj", "Ja, du. En väldigt rinnig påse chips."), ("*", "rap")])
Klipp("d_hotell", "prat",
      [("dj", "Det var någon som frågade om jag kan åka själv. Ja, du... det är klart jag kan. Jag har åkt ut från tre hotell. Bara i år!")])
Klipp("d_ligg", "prat",
      [("dj", "Ett litet tips till dig som ramlade nyss. Ligg kvar. Ligg kvar en stund, bara. Då ser det ut som att du vilar. Så har jag gjort sen... ja, sen nittiosju.")])
Klipp("d_unders", "prat",
      [("dj", "Vi har gjort en sån där lyssnarundersökning. Och, öh... sju av tio tycker att jag ska prata mindre."), ("*", "klunk"), ("dj", "De andra tre, det är jag.")])
Klipp("d_vader", "prat",
      [("dj", "Chefen säger att vi måste ha med vädret. Ja, men då så. Då kör vi vädret. Titta upp."), ("*", 0.8), ("dj", "Sådär. Det var vädret.")])

# ------------------------------------------------------------------ Ronny om låten som just var
Klipp("l_slask", "prat",
      [("dj", "Det där var Slask, med låten Slask. Den handlar om, öh... slask. De är väl inte så djupa, de där grabbarna. Men de har alltid öl med sig.")], lat="slask.ogg")
Klipp("l_hagel", "prat",
      [("dj", "Hagel Lo-Fi var det där. Bra musik, alltså... om man vill somna i en lift. Fråga Gösta.")], lat="hagel_lofi.ogg")
Klipp("l_ratta", "prat",
      [("dj", "Det där var Råtta. Inspelad i en källare. Av en råtta. Med två andra råttor på trummor."), ("*", "pip"), ("dj", "Nä men, alltså... man hör att de menar det.")], lat="ratta.ogg")
Klipp("l_egen", "prat",
      [("dj", "Ja, du... den där låten har du lagt in själv."), ("*", 0.45), ("dj", "Det är modigt. Mer säger jag inte, för vi har en policy.")], lat="own")

# ------------------------------------------------------------------ Ronny om banan
Klipp("b_pelle", "prat",
      [("dj", "Hörni, ni som är i backen! Parken är öppen, rälsen är hal, och sjukvårdaren heter Pelle. Han är egentligen snickare, men... han har plåster.")], bana="hill")
Klipp("b_klockan", "prat",
      [("dj", "Slaskköping by night! Kommunen vill påminna om att det är förbjudet att åka på räckena. Och kommunen, öh... går och lägger sig klockan nio.")], bana="street")
Klipp("b_margit", "prat",
      [("dj", "Du som gled ner för hela räcket nyss! Margit på tredje våningen såg dig. Du fick en sexa. Hon tyckte att armarna var, ja... slarviga.")], bana="street")
Klipp("b_tisdag", "prat",
      [("dj", "Ni som är uppe på Berget. Djup snö, inga pister, ingen täckning. Min terapeut säger att det är att fly från problemen. Alltså... jag säger att det är tisdag.")], bana="berget")
Klipp("b_stugan", "prat",
      [("dj", "Du som hoppade över stugan nyss! Det bor faktiskt någon där."), ("*", 0.35), ("dj", "Det är jag. Och skorstenen, den var ny.")], bana="berget")
Klipp("b_tunnel", "prat",
      [("dj", "Folk ringer och frågar om en hemlig tunnel i ravinen. Nä. Nä, det finns ingen tunnel."), ("*", 0.45), ("dj", "Särskilt inte på höger sida.")], bana="berget")

# ------------------------------------------------------------------ reklam
Klipp("r_folkol", "reklam",
      [("*", "burk"), ("rek", "Folköl! Smakar som öl, fast i smyg! Tre komma fem procent alkohol. Nittiosex komma fem procent hopp! Folköl. Ta sex, så känns det nästan.")], "polka")
Klipp("r_kladd", "reklam",
      [("rek", "Kladd! Vallan som fastnar på allt! Brädan! Händerna! Hunden! Kladd. Nu även i håret.")], "punk")
Klipp("r_slask", "reklam",
      [("rek", "Är du blöt? Är du kall? Då har du redan Slask på dig! Slask. Kläder som släpper in naturen.")], "surf")
Klipp("r_hagel", "reklam",
      [("*", "vind"), ("rek", "Hagel! Jackan för dig som aldrig fryser. Och för dig som fryser, men är för stolt för att säga det. Hagel. Håll käften och åk.")], "doom")
Klipp("r_gnag", "reklam",
      [("rek", "Gnag! Pjäxan som aldrig släpper taget. Dag ett, ont. Dag två, ondare. Dag tre, du känner ingenting! Det är kvalitet. Gnag! Stolt sponsor av Radio Skavsår.")], "doom")
Klipp("r_duvslag", "reklam",
      [("*", "duva"), ("rek", "Duvslag! Luvtröjan för dig som sitter på ett räcke hela dagen och glor. Nu med ficka för brödet!"), ("*", "duva")], "surf")
Klipp("r_ratta", "reklam",
      [("*", "pip"), ("rek", "Råtta! Mode från gatans lägsta nivå! Vi har inget lager. Vi har ett hål. Råtta! Ta det innan någon annan gör det."), ("*", "pip")], "punk")
Klipp("r_korv", "reklam",
      [("*", "tut"), ("korv", "Hallå, hallå! Korv-Göte här. Korv, tjugofem spänn. Korv med bröd, också tjugofem spänn. Men bröd utan korv? Åttio! ...Det är principen.")])
Klipp("r_korv2", "reklam",
      [("*", "tut"), ("korv", "Göte igen! Det är någon som har frågat vad det är i korven."), ("*", 0.5), ("korv", "Den personen får inte köpa korv."), ("*", "fras")])
Klipp("r_hotell", "reklam",
      [("*", "klocka"), ("hot", "Hej och välkommen till Hotell Slask. Vi har säng, och vi har dörr. I vissa rum har vi faktiskt båda. Frukosten serveras tills den är slut. Den är slut. Hotell Slask. Fem stjärnor... om man går ut och tittar upp.")], "hiss")

# ------------------------------------------------------------------ information
Klipp("i_pist", "info",
      [("*", "plong"), ("rob", "Pistrapport. Stora backen, öppen. Lilla backen, öppen. Berget... öppet, men det var inte vår idé. Barnbacken, stängd. Barnen vann. Ja. Slut på rapport.")])
Klipp("i_hittegods", "info",
      [("*", "plong"), ("dj", "Hittegods! Vi har, öh... en vänsterhandske. En vänsterhandske. Och en... vänsterhandske. Och ett löständer. Saknar du allt det här, då vill vi väldigt gärna träffa dig.")])
Klipp("i_gosta1", "info",
      [("dj", "Vi har visst en lyssnare på linjen. Hallå?"), ("*", "klick"), ("gosta", "Ja, hej... det är Gösta. Jag sitter i liften."), ("*", -0.1), ("dj", "Jaha, vad trevligt! Vart ska du, då?"), ("*", 0.3), ("gosta", "Jaa, jag är på väg hem. Sen i tisdags."), ("*", -0.15), ("dj", "Härligt, härligt. Vad vill du höra, då?"), ("*", 0.55), ("gosta", "En motor.")])
Klipp("i_gosta2", "info",
      [("*", "klick"), ("dj", "Gösta är kvar på linjen. Hur, öh... hur är läget i liften?"), ("*", 0.15), ("gosta", "Jo... det är en fågel här nu."), ("*", -0.1), ("dj", "Jaha! Är den snäll?"), ("*", 0.35), ("gosta", "Nja... den har tagit min macka. Men den lyssnar.")], efter="i_gosta1")
Klipp("i_gosta3", "info",
      [("*", "klick"), ("gosta", "Hej, det är Gösta igen. De har startat liften!"), ("*", -0.2), ("dj", "Nämen, grattis!"), ("*", 0.4), ("gosta", "Jo, tack... den går baklänges."), ("*", "tuut")], efter="i_gosta2")
